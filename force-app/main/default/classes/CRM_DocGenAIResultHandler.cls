/**
 * Persists prompt output onto CRM_DocGenAI_Prompt_Run__c rows.
 *
 * Payloads that fit go in CRM_Response_Payload__c, mirrored to CRM_Raw_Response__c. Anything larger is
 * stored as a linked file instead, and a 'confidence' key in the JSON is lifted into
 * CRM_Confidence_Score__c when the model supplies one.
 */
public with sharing class CRM_DocGenAIResultHandler {

    // LongTextArea caps at 131072; leave headroom.
    private static final Integer PAYLOAD_FIELD_MAX_LENGTH = 131000;

    // Prompt authors name this key differently per template; first match wins.
    private static final List<String> CONFIDENCE_KEYS = new List<String>{
        'confidence', 'overallConfidence', 'confidenceScore', 'Confidence'
    };

    private static final List<String> SUMMARY_KEYS = new List<String>{
        'summary', 'Summary', 'ExecutiveSummary', 'executiveSummary'
    };

    private static final Integer SUMMARY_LINE_MAX_LENGTH = 255;

    private static final List<String> DOCUMENT_TYPE_KEYS = new List<String>{
        'documentType', 'DocumentType', 'docType'
    };

    private static final List<String> KEY_POINTS_KEYS = new List<String>{
        'keyPoints', 'KeyPoints'
    };

    private static final String DOCUMENTS_KEY = 'documents';
    private static final String CLASSIFICATION_KEY = 'classification';

    // The keyPoints label, matched case-insensitively: prompts emit both "Document Type:" and
    // "Document type:".
    private static final String DOCUMENT_TYPE_LABEL = 'document type';

    private static final Integer DOCUMENT_TYPE_MAX_LENGTH = 80;

    private static final String RESPONSE_SOURCE_FIELD      = CRM_Constants.VAR_DOCGENAI_SOURCE_FIELD;
    private static final String RESPONSE_SOURCE_ATTACHMENT = CRM_Constants.VAR_DOCGENAI_SOURCE_ATTACHMENT;
    private static final String RESPONSE_SOURCE_NONE       = CRM_Constants.VAR_DOCGENAI_SOURCE_NONE;

    /** Stamps the response onto the in-memory row. The caller persists it. */
    public static void store(CRM_DocGenAI_Prompt_Run__c promptRun, String responseText) {

        // Reset these together, so a retry returning nothing cannot leave stale values behind.
        promptRun.CRM_Response_Payload__c = null;
        promptRun.CRM_Raw_Response__c = null;
        promptRun.CRM_AI_Summary_Line__c = null;
        promptRun.CRM_Is_Response_Stored_As_File__c = false;

        Decimal confidence = parseConfidence(responseText);
        if (confidence != null) {
            promptRun.CRM_Confidence_Score__c = confidence;
        }

        promptRun.CRM_AI_Summary_Line__c = parseSummaryLine(responseText);

        /*
         * Overwrite the placeholder the producer set ("EmailAttachment") with what the model
         * actually detected. Only when something was found - a response the parser cannot read
         * must leave the existing value alone rather than blanking it.
         *
         * Note this also reaches the follow-on summary row: buildFollowOnRequest() copies
         * CRM_Document_Type__c from the completed extraction run, and store() runs before it.
         */
        String detectedDocumentType = parseDocumentType(responseText);
        if (String.isNotBlank(detectedDocumentType)) {
            promptRun.CRM_Document_Type__c = detectedDocumentType;
        }

        if (responseText == null) {
            promptRun.CRM_Response_Source__c = RESPONSE_SOURCE_NONE;
            return;
        }

        if (responseText.length() <= PAYLOAD_FIELD_MAX_LENGTH) {
            promptRun.CRM_Response_Payload__c = responseText;
            promptRun.CRM_Raw_Response__c = responseText;
            promptRun.CRM_Response_Source__c = RESPONSE_SOURCE_FIELD;
        } else {
            promptRun.CRM_Response_Source__c = RESPONSE_SOURCE_ATTACHMENT;
            promptRun.CRM_Is_Response_Stored_As_File__c = true;
        }
    }

    /**
     * Attaches every oversized payload in a batch as a file: one insert for the versions,
     * one query to resolve their documents, one insert for the links.
     * Runs after the rows have Ids and have been flagged by store().
     */
    public static void attachOversizedResponses(
        List<CRM_DocGenAI_Prompt_Run__c> promptRuns,
        Map<Id, String> responseTextByRunId
    ) {
        if (promptRuns == null || promptRuns.isEmpty() || responseTextByRunId == null) {
            return;
        }

        List<ContentVersion> versionsToInsert = new List<ContentVersion>();
        List<Id> runIdPerVersion = new List<Id>();

        for (CRM_DocGenAI_Prompt_Run__c promptRun : promptRuns) {

            // Check the map first: a failed run has no entry, and skipping it here avoids
            // touching CRM_Is_Response_Stored_As_File__c on a row that never reached store().
            String responseText = promptRun.Id == null
                ? null : responseTextByRunId.get(promptRun.Id);

            if (String.isBlank(responseText) || promptRun.CRM_Is_Response_Stored_As_File__c != true) {
                continue;
            }

            versionsToInsert.add(new ContentVersion(
                Title        = 'CRM_DocGenAI Response ' + promptRun.Name,
                PathOnClient = 'CRM_DocGenAI_Response_' + promptRun.Id + '.json',
                VersionData  = Blob.valueOf(responseText)
            ));
            runIdPerVersion.add(promptRun.Id);
        }

        if (versionsToInsert.isEmpty()) {
            return;
        }

        insert versionsToInsert;

        Map<Id, Id> runIdByVersionId = new Map<Id, Id>();
        for (Integer index = 0; index < versionsToInsert.size(); index++) {
            runIdByVersionId.put(versionsToInsert[index].Id, runIdPerVersion[index]);
        }

        List<ContentDocumentLink> linksToInsert = new List<ContentDocumentLink>();
        for (ContentVersion insertedVersion : [
            SELECT Id, ContentDocumentId
            FROM ContentVersion
            WHERE Id IN :runIdByVersionId.keySet()
        ]) {
            linksToInsert.add(new ContentDocumentLink(
                ContentDocumentId = insertedVersion.ContentDocumentId,
                LinkedEntityId    = runIdByVersionId.get(insertedVersion.Id),
                ShareType         = CRM_Constants.VAR_DOCGENAI_SHARE_TYPE_VIEWER,
                Visibility        = CRM_Constants.VAR_DOCGENAI_VISIBILITY_ALL_USERS
            ));
        }

        if (!linksToInsert.isEmpty()) {
            insert linksToInsert;
        }
    }

    /*
     * Reads a stored response back from the field or the linked file. Commented out 29-Oct-2026:
     * no deployed class calls it - the only caller was CRM_DocGenAIServiceTest, which is not in
     * the org. Restore it when something needs to re-read a payload without re-running a prompt.
     *
     * public static String readResponse(CRM_DocGenAI_Prompt_Run__c promptRun) {
     *
     *     if (promptRun == null) {
     *         return null;
     *     }
     *
     *     if (promptRun.CRM_Is_Response_Stored_As_File__c != true) {
     *         return promptRun.CRM_Response_Payload__c;
     *     }
     *
     *     List<ContentDocumentLink> responseLinks = [
     *         SELECT ContentDocumentId
     *         FROM ContentDocumentLink
     *         WHERE LinkedEntityId = :promptRun.Id
     *         ORDER BY SystemModstamp DESC
     *         LIMIT 1
     *     ];
     *     if (responseLinks.isEmpty()) {
     *         return null;
     *     }
     *
     *     List<ContentVersion> responseVersions = [
     *         SELECT VersionData
     *         FROM ContentVersion
     *         WHERE ContentDocumentId = :responseLinks[0].ContentDocumentId
     *         AND IsLatest = true
     *         LIMIT 1
     *     ];
     *     return responseVersions.isEmpty() ? null : responseVersions[0].VersionData.toString();
     * }
     */

    @TestVisible
    private static Decimal parseConfidence(String responseText) {

        if (String.isBlank(responseText)) {
            return null;
        }

        try {
            Object parsedResponse = JSON.deserializeUntyped(responseText);
            if (!(parsedResponse instanceof Map<String, Object>)) {
                return null;
            }

            Map<String, Object> responseByKey = (Map<String, Object>) parsedResponse;

            for (String confidenceKey : CONFIDENCE_KEYS) {
                if (!responseByKey.containsKey(confidenceKey)) {
                    continue;
                }
                Decimal confidence = toDecimal(responseByKey.get(confidenceKey));
                if (confidence != null) {
                    return confidence;
                }
            }
        } catch (Exception parseError) {
            // Non-JSON response; leave the field untouched rather than failing a stored result.
        }

        return null;
    }

    /**
     * Lifts the summary text out of the payload for display in a related list. Tries several key
     * names because the prompts are edited in Prompt Builder and have changed shape repeatedly -
     * a renamed key leaves this blank rather than breaking anything.
     */
    @TestVisible
    private static String parseSummaryLine(String responseText) {

        if (String.isBlank(responseText)) {
            return null;
        }

        try {
            Object parsedResponse = JSON.deserializeUntyped(responseText);
            if (!(parsedResponse instanceof Map<String, Object>)) {
                return null;
            }

            Map<String, Object> responseByKey = (Map<String, Object>) parsedResponse;

            for (String summaryKey : SUMMARY_KEYS) {
                Object summaryValue = responseByKey.get(summaryKey);
                if (!(summaryValue instanceof String) || String.isBlank((String) summaryValue)) {
                    continue;
                }
                return truncateToLimit(((String) summaryValue).trim());
            }
        } catch (Exception parseError) {
            // Non-JSON response; leave the field blank rather than failing a stored result.
        }

        return null;
    }

    /**
     * Lifts the detected document type out of the payload. The three live prompts each express it
     * differently, so all three shapes are tried in order:
     *
     *   1. top-level "documentType"                      - testprompt v1/v2
     *   2. documents[].classification.documentType        - CRM_DocGenAIExtraction
     *   3. a keyPoints entry "Document Type: <value>"     - CRM_DocGenAIEmailSummary, testprompt v3
     *
     * A file holding several documents yields several types, joined - the field is Text(80), so
     * the result is truncated rather than allowed to throw STRING_TOO_LONG.
     */
    @TestVisible
    private static String parseDocumentType(String responseText) {

        if (String.isBlank(responseText)) {
            return null;
        }

        try {
            Object parsedResponse = JSON.deserializeUntyped(responseText);
            if (!(parsedResponse instanceof Map<String, Object>)) {
                return null;
            }

            Map<String, Object> responseByKey = (Map<String, Object>) parsedResponse;

            String topLevelType = firstStringValue(responseByKey, DOCUMENT_TYPE_KEYS);
            if (String.isNotBlank(topLevelType)) {
                return clipDocumentType(topLevelType);
            }

            String documentsType = typeFromDocumentsArray(responseByKey);
            if (String.isNotBlank(documentsType)) {
                return clipDocumentType(documentsType);
            }

            String keyPointsType = typeFromKeyPoints(responseByKey);
            if (String.isNotBlank(keyPointsType)) {
                return clipDocumentType(keyPointsType);
            }

        } catch (Exception parseError) {
            // Non-JSON response; leave the producer's value in place.
        }

        return null;
    }

    /** Walks documents[] and collects each document's classified type, in order, without repeats. */
    private static String typeFromDocumentsArray(Map<String, Object> responseByKey) {

        Object documentsValue = responseByKey.get(DOCUMENTS_KEY);
        if (!(documentsValue instanceof List<Object>)) {
            return null;
        }

        List<String> detectedTypes = new List<String>();
        Set<String> alreadySeen = new Set<String>();

        for (Object documentValue : (List<Object>) documentsValue) {
            if (!(documentValue instanceof Map<String, Object>)) {
                continue;
            }
            Map<String, Object> documentByKey = (Map<String, Object>) documentValue;

            // Normally under classification; tolerated at the document root too.
            String detectedType;
            Object classificationValue = documentByKey.get(CLASSIFICATION_KEY);
            if (classificationValue instanceof Map<String, Object>) {
                detectedType = firstStringValue(
                    (Map<String, Object>) classificationValue, DOCUMENT_TYPE_KEYS);
            }
            if (String.isBlank(detectedType)) {
                detectedType = firstStringValue(documentByKey, DOCUMENT_TYPE_KEYS);
            }

            if (String.isNotBlank(detectedType) && !alreadySeen.contains(detectedType)) {
                alreadySeen.add(detectedType);
                detectedTypes.add(detectedType);
            }
        }

        return detectedTypes.isEmpty() ? null : String.join(detectedTypes, ', ');
    }

    /** Finds the "Document Type: <value>" entry in keyPoints, whatever its capitalisation. */
    private static String typeFromKeyPoints(Map<String, Object> responseByKey) {

        for (String keyPointsKey : KEY_POINTS_KEYS) {

            Object keyPointsValue = responseByKey.get(keyPointsKey);
            if (!(keyPointsValue instanceof List<Object>)) {
                continue;
            }

            for (Object keyPointValue : (List<Object>) keyPointsValue) {
                if (!(keyPointValue instanceof String)) {
                    continue;
                }

                String keyPoint = (String) keyPointValue;
                Integer separatorIndex = keyPoint.indexOf(':');
                if (separatorIndex <= 0) {
                    continue;
                }

                String label = keyPoint.substring(0, separatorIndex).trim();
                if (!label.equalsIgnoreCase(DOCUMENT_TYPE_LABEL)) {
                    continue;
                }

                String detectedType = keyPoint.substring(separatorIndex + 1).trim();
                if (String.isNotBlank(detectedType)) {
                    return detectedType;
                }
            }
        }

        return null;
    }

    /** First non-blank String among the candidate keys. */
    private static String firstStringValue(
        Map<String, Object> valuesByKey,
        List<String> candidateKeys
    ) {
        for (String candidateKey : candidateKeys) {
            Object candidateValue = valuesByKey.get(candidateKey);
            if (candidateValue instanceof String && String.isNotBlank((String) candidateValue)) {
                return ((String) candidateValue).trim();
            }
        }
        return null;
    }

    private static String clipDocumentType(String documentType) {
        return documentType.length() > DOCUMENT_TYPE_MAX_LENGTH
            ? documentType.substring(0, DOCUMENT_TYPE_MAX_LENGTH)
            : documentType;
    }

    /** Trims at a word boundary where possible, so the preview does not end mid-word. */
    private static String truncateToLimit(String summaryText) {

        if (summaryText.length() <= SUMMARY_LINE_MAX_LENGTH) {
            return summaryText;
        }

        String clipped = summaryText.substring(0, SUMMARY_LINE_MAX_LENGTH - 1);
        Integer lastSpace = clipped.lastIndexOf(' ');

        // Only honour the word boundary if it is not cutting the text in half.
        if (lastSpace > SUMMARY_LINE_MAX_LENGTH / 2) {
            clipped = clipped.substring(0, lastSpace);
        }

        return clipped + '…';
    }

    /** deserializeUntyped types 0.95 as Double, 1 as Integer and "0.95" as String. */
    private static Decimal toDecimal(Object rawValue) {

        if (rawValue instanceof Decimal) {
            return (Decimal) rawValue;
        }
        if (rawValue instanceof Integer) {
            return Decimal.valueOf((Integer) rawValue);
        }
        if (rawValue instanceof Double) {
            // Via String, because Decimal.valueOf(Double) loses precision.
            return Decimal.valueOf(String.valueOf(rawValue));
        }
        if (rawValue instanceof String && String.isNotBlank((String) rawValue)) {
            try {
                return Decimal.valueOf((String) rawValue);
            } catch (Exception ignored) {
                return null;
            }
        }
        return null;
    }
}
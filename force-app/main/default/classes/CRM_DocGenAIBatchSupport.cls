/** Config, the Einstein call, result storage and logging for the DocGenAI batch path. */
// Keeps that path dependent on nothing but this class and CRM_Constants.
// Parses the flat summary/keyPoints/confidence shape, never the extraction prompt's documents[].
public with sharing class CRM_DocGenAIBatchSupport {

    public class BatchException extends Exception {}

    // Test seams: ConnectApi.EinsteinLLM cannot be mocked, and the guard below blocks real runs.
    @TestVisible
    private static String mockPromptResponse;

    // Forces the failure branch, which is otherwise unreachable without a real outage.
    @TestVisible
    private static String mockPromptError;

    private static final Integer BYTES_PER_MB = 1024 * 1024;
    private static final Integer PAYLOAD_FIELD_MAX_LENGTH = 131000;
    private static final Integer SUMMARY_LINE_MAX_LENGTH = 255;
    private static final Integer DOCUMENT_TYPE_MAX_LENGTH = 80;

    // Short lists, so a key renamed in Prompt Builder blanks a field rather than breaking storage.
    private static final List<String> CONFIDENCE_KEYS = new List<String>{
        'confidence', 'overallConfidence'
    };
    private static final List<String> SUMMARY_KEYS = new List<String>{
        'summary', 'overallSummary'
    };
    private static final List<String> KEY_POINTS_KEYS = new List<String>{
        'keyPoints', 'KeyPoints'
    };
    private static final String DOCUMENT_TYPE_LABEL = 'document type';

    // ------------------------------------------------------------------ config

    /** Size ceiling for an upload. No query: the batch path reads no custom metadata. */
    public static Long maxFileSizeBytes() {
        return (Long) (CRM_Constants.VAR_DOCGENAI_MAX_FILE_SIZE_MB * BYTES_PER_MB);
    }

    /** Groundable types, from the CRM_DocGenAI_Supported_File_Types label; editable without a deploy. */
    public static Set<String> supportedFileTypes() {

        Set<String> fileTypes = new Set<String>();

        String configuredTypes = System.Label.CRM_DocGenAI_Supported_File_Types;
        if (String.isBlank(configuredTypes)) {
            return fileTypes;
        }

        for (String fileType
                : configuredTypes.split(CRM_Constants.VAR_DOCGENAI_FILE_TYPE_DELIMITER)) {

            String normalisedType = fileType.trim().toLowerCase();

            // FileExtension carries no dot, but the org's other file-type label uses ".pdf", so strip it.
            if (normalisedType.startsWith('.')) {
                normalisedType = normalisedType.substring(1);
            }

            if (String.isNotBlank(normalisedType)) {
                fileTypes.add(normalisedType);
            }
        }

        return fileTypes;
    }

    /** Attempt cap from the CRM_DocGenAI_Max_Attempts label; editable without a deploy. */
    public static Integer maxAttempts() {

        String configuredMax = System.Label.CRM_DocGenAI_Max_Attempts;
        if (String.isBlank(configuredMax)) {
            return CRM_Constants.VAR_DOCGENAI_DEFAULT_MAX_ATTEMPTS;
        }

        try {
            Integer parsedMax = Integer.valueOf(configuredMax.trim());

            // The label can lower the cap but never raise it past the agreed 3 attempts.
            if (parsedMax < 1) {
                return 1;
            }
            return parsedMax > CRM_Constants.VAR_DOCGENAI_DEFAULT_MAX_ATTEMPTS
                ? CRM_Constants.VAR_DOCGENAI_DEFAULT_MAX_ATTEMPTS
                : parsedMax;

        } catch (Exception parseError) {
            // A typo in the label falls back to the default rather than stopping all processing.
            return CRM_Constants.VAR_DOCGENAI_DEFAULT_MAX_ATTEMPTS;
        }
    }

    // ------------------------------------------------------------------ the prompt call

    /** Calls one Flex template with one grounded file; a ContentVersion Id is never grounded. */
    public static String invokePrompt(String templateDeveloperName, Id contentDocumentId) {

        if (Test.isRunningTest()) {
            if (mockPromptError != null) {
                throw new BatchException(mockPromptError);
            }
            if (mockPromptResponse != null) {
                return mockPromptResponse;
            }
        }

        ConnectApi.WrappedValue fileValue = new ConnectApi.WrappedValue();
        fileValue.value = new Map<String, String>{
            CRM_Constants.VAR_DOCGENAI_FILE_ID_KEY => String.valueOf(contentDocumentId)
        };

        ConnectApi.EinsteinPromptTemplateGenerationsInput generationsInput =
            new ConnectApi.EinsteinPromptTemplateGenerationsInput();
        generationsInput.isPreview = false;
        generationsInput.inputParams = new Map<String, ConnectApi.WrappedValue>{
            CRM_Constants.VAR_DOCGENAI_SLOT_INPUT_FILE => fileValue
        };

        // Must name an AI application registered in the org; an arbitrary value is rejected.
        ConnectApi.EinsteinLlmAdditionalConfigInput additionalConfig =
            new ConnectApi.EinsteinLlmAdditionalConfigInput();
        additionalConfig.applicationName = CRM_Constants.VAR_DOCGENAI_AI_APPLICATION;
        generationsInput.additionalConfig = additionalConfig;

        ConnectApi.EinsteinPromptTemplateGenerationsRepresentation generationsResponse =
            ConnectApi.EinsteinLLM.generateMessagesForPromptTemplate(
                templateDeveloperName, generationsInput);

        if (generationsResponse == null
                || generationsResponse.generations == null
                || generationsResponse.generations.isEmpty()) {
            throw new BatchException(String.format(
                CRM_Constants.VAR_DOCGENAI_MSG_NO_GENERATIONS,
                new List<String>{ templateDeveloperName }));
        }

        return generationsResponse.generations[0].text;
    }

    // ------------------------------------------------------------------ result storage

    /** Stamps the response onto the in-memory row; the caller's bulk update persists it. */
    public static void store(CRM_DocGenAI_Prompt_Run__c promptRun, String responseText) {

        // Reset together, so a retry returning nothing cannot leave stale values behind.
        promptRun.CRM_Response_Payload__c = null;
        promptRun.CRM_Raw_Response__c = null;
        promptRun.CRM_AI_Summary_Line__c = null;
        promptRun.CRM_Is_Response_Stored_As_File__c = false;

        Map<String, Object> responseByKey = parseJsonObject(responseText);

        if (responseByKey != null) {
            Decimal confidence = toDecimal(firstPresentValue(responseByKey, CONFIDENCE_KEYS));
            if (confidence != null) {
                promptRun.CRM_Confidence_Score__c = confidence;
            }

            Object summaryValue = firstPresentValue(responseByKey, SUMMARY_KEYS);
            if (summaryValue instanceof String && String.isNotBlank((String) summaryValue)) {
                promptRun.CRM_AI_Summary_Line__c =
                    clipSummaryLine(((String) summaryValue).trim());
            }

            // This path's prompt reports the type inside keyPoints, not as its own key.
            String detectedDocumentType = documentTypeFromKeyPoints(responseByKey);
            if (String.isNotBlank(detectedDocumentType)) {
                promptRun.CRM_Document_Type__c = detectedDocumentType;
            }
        }

        if (responseText == null) {
            promptRun.CRM_Response_Source__c = CRM_Constants.VAR_DOCGENAI_SOURCE_NONE;
            return;
        }

        if (responseText.length() <= PAYLOAD_FIELD_MAX_LENGTH) {
            promptRun.CRM_Response_Payload__c = responseText;
            promptRun.CRM_Raw_Response__c = responseText;
            promptRun.CRM_Response_Source__c = CRM_Constants.VAR_DOCGENAI_SOURCE_FIELD;
        } else {
            promptRun.CRM_Response_Source__c = CRM_Constants.VAR_DOCGENAI_SOURCE_ATTACHMENT;
            promptRun.CRM_Is_Response_Stored_As_File__c = true;
        }
    }

    /** Stores oversized payloads as files: one insert, one query, one insert for the whole scope. */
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

            // Map checked first: a failed run has no entry and never reached store().
            String responseText = promptRun.Id == null
                ? null : responseTextByRunId.get(promptRun.Id);

            if (String.isBlank(responseText)
                    || promptRun.CRM_Is_Response_Stored_As_File__c != true) {
                continue;
            }

            versionsToInsert.add(new ContentVersion(
                Title        = String.format(CRM_Constants.VAR_DOCGENAI_RESPONSE_FILE_TITLE,
                                   new List<String>{ promptRun.Name }),
                PathOnClient = String.format(CRM_Constants.VAR_DOCGENAI_RESPONSE_FILE_NAME,
                                   new List<String>{ promptRun.Id }),
                VersionData  = Blob.valueOf(responseText)
            ));
            runIdPerVersion.add(promptRun.Id);
        }

        if (versionsToInsert.isEmpty()) {
            return;
        }

        // Rethrown so the caller's log names the stage; the runs are already saved.
        try {
            insert versionsToInsert;
        } catch (Exception versionInsertError) {
            throw new BatchException(String.format(
                CRM_Constants.VAR_DOCGENAI_MSG_RESPONSE_FILE_FAILED,
                new List<String>{
                    String.valueOf(versionsToInsert.size()),
                    versionInsertError.getMessage()
                }), versionInsertError);
        }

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

        if (linksToInsert.isEmpty()) {
            return;
        }

        // The file exists; only its link is missing, so the payload is recoverable by title.
        try {
            insert linksToInsert;
        } catch (Exception linkInsertError) {
            throw new BatchException(String.format(
                CRM_Constants.VAR_DOCGENAI_MSG_RESPONSE_LINK_FAILED,
                new List<String>{
                    String.valueOf(linksToInsert.size()),
                    linkInsertError.getMessage()
                }), linkInsertError);
        }
    }

    // ------------------------------------------------------------------ parsing helpers

    private static Map<String, Object> parseJsonObject(String responseText) {
        if (String.isBlank(responseText)) {
            return null;
        }
        try {
            Object parsed = JSON.deserializeUntyped(responseText);
            return parsed instanceof Map<String, Object> ? (Map<String, Object>) parsed : null;
        } catch (Exception parseError) {
            // Non-JSON response; the payload is still stored verbatim.
            return null;
        }
    }

    private static Object firstPresentValue(Map<String, Object> valuesByKey, List<String> candidateKeys) {
        for (String candidateKey : candidateKeys) {
            Object candidateValue = valuesByKey.get(candidateKey);
            if (candidateValue != null) {
                return candidateValue;
            }
        }
        return null;
    }

    /** Finds the "Document Type: <value>" entry, whatever its capitalisation. */
    private static String documentTypeFromKeyPoints(Map<String, Object> responseByKey) {

        Object keyPointsValue = firstPresentValue(responseByKey, KEY_POINTS_KEYS);
        if (!(keyPointsValue instanceof List<Object>)) {
            return null;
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

            if (!keyPoint.substring(0, separatorIndex).trim()
                    .equalsIgnoreCase(DOCUMENT_TYPE_LABEL)) {
                continue;
            }

            String detectedType = keyPoint.substring(separatorIndex + 1).trim();
            if (String.isNotBlank(detectedType)) {
                return detectedType.length() > DOCUMENT_TYPE_MAX_LENGTH
                    ? detectedType.substring(0, DOCUMENT_TYPE_MAX_LENGTH)
                    : detectedType;
            }
        }

        return null;
    }

    /** Trims at a word boundary where possible, so the preview does not end mid-word. */
    private static String clipSummaryLine(String summaryText) {

        if (summaryText.length() <= SUMMARY_LINE_MAX_LENGTH) {
            return summaryText;
        }

        String clipped = summaryText.substring(0, SUMMARY_LINE_MAX_LENGTH - 1);
        Integer lastSpace = clipped.lastIndexOf(' ');

        if (lastSpace > SUMMARY_LINE_MAX_LENGTH / 2) {
            clipped = clipped.substring(0, lastSpace);
        }

        return clipped + CRM_Constants.VAR_DOCGENAI_ELLIPSIS;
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

    // ------------------------------------------------------------------ logging

    /** Buffers CRM_Integration_Log__c rows into one DML. Instance members: Apex forbids inner statics. */
    public class BatchLogger {

        private final Integer descriptionMaxLength = 31999;
        private final List<CRM_Integration_Log__c> bufferedLogs =
            new List<CRM_Integration_Log__c>();

        public void addFailure(CRM_DocGenAI_Prompt_Run__c promptRun, String description) {
            bufferedLogs.add(new CRM_Integration_Log__c(
                CRM_Flow_Name__c   = CRM_Constants.VAR_DOCGENAI_FLOW_NAME,
                CRM_Case__c        = promptRun == null ? null : promptRun.CRM_Case__c,
                CRM_Description__c = buildDescription(promptRun, description)
            ));
        }

        public void addFailure(String description) {
            addFailure(null, description);
        }

        /** Never throws - an audit record must not cost document processing. */
        public void flush() {
            if (bufferedLogs.isEmpty()) {
                return;
            }
            try {
                insert bufferedLogs;
            } catch (Exception logWriteError) {
                // Swallowed on purpose, so a log-write failure is silent.
            }
            bufferedLogs.clear();
        }

        // CRM_Integration_Log__c is shared org-wide, so a bare message is unattributable.
        private String buildDescription(
            CRM_DocGenAI_Prompt_Run__c promptRun,
            String description
        ) {
            String message = description == null
                ? CRM_Constants.VAR_DOCGENAI_MSG_UNKNOWN_ERROR : description;

            if (promptRun != null) {
                message = 'Run: ' + promptRun.Name
                    + ' | Prompt: ' + promptRun.CRM_Prompt_Identifier__c
                    + ' | Document: ' + promptRun.CRM_Document_Name__c
                    + ' | Attempts: ' + promptRun.CRM_Retry_Count__c
                    + '\n' + message;
            }

            return message.length() > descriptionMaxLength
                ? message.substring(0, descriptionMaxLength)
                : message;
        }
    }
}
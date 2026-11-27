/**
 * Enqueues one AI extraction run per attachment when a file reaches a Case - either uploaded
 * directly, or attached to an inbound EmailMessage belonging to that Case.
 *
 * Gates applied here and in CRM_DocGenAIService.enqueueRuns():
 *   - size: files over Default_Max_File_Size_MB__c are skipped and leave no row
 *   - type: unsupported extensions produce a visible Failed row and call no prompt
 *
 * Every query sits outside the loops, so one attachment and thirty attachments cost the same.
 */
public with sharing class CRM_DocGenAIContentDocLinkHandler {

    // The type allowlist on each setting decides which accepts a file. One entry today, because
    // CRM_DocGenAIExtraction handles documents and images alike.
    private static final List<String> EXTRACTION_PROMPT_DEVELOPER_NAMES = new List<String>{
        CRM_Constants.VAR_DOCGENAI_SETTING_ATTACHMENT_EXTRACTION
    };

    private static final String DOCUMENT_TYPE_EMAIL_ATTACHMENT =
        CRM_Constants.VAR_DOCGENAI_DOCUMENT_TYPE_EMAIL_ATTACHMENT;
    private static final Integer BYTES_PER_MB = 1024 * 1024;

    /**
     * Active entry point, called from CRM_ContentVersionTriggerHandler.AfterInsert.
     *
     * ContentVersion is inserted as one bulk DML, so this runs once however many attachments
     * arrive. The ContentDocumentLink entry point below ran once per attachment, which combined
     * with the org's own email automation breached the 100-query limit and rolled back the
     * inbound email entirely.
     */
    public static void onContentVersionAfterInsert(List<ContentVersion> contentVersions) {

        Set<Id> contentDocumentIds = new Set<Id>();
        for (ContentVersion contentVersion : contentVersions) {
            if (contentVersion.ContentDocumentId != null) {
                contentDocumentIds.add(contentVersion.ContentDocumentId);
            }
        }

        if (contentDocumentIds.isEmpty()) {
            return;
        }

        // ContentDocumentLink rows already exist here, because FirstPublishLocationId creates
        // them in the same save. One query replaces the former per-link trigger firings.
        enqueueExtractionForLinks([
            SELECT ContentDocumentId, LinkedEntityId
            FROM ContentDocumentLink
            WHERE ContentDocumentId IN :contentDocumentIds
        ]);
    }

    /** Legacy entry point, retained as a fallback. The call in CRM_ContentDocumentLink is commented out. */
    public static void onAfterInsert(List<ContentDocumentLink> documentLinks) {
        enqueueExtractionForLinks(documentLinks);
    }

    private static void enqueueExtractionForLinks(List<ContentDocumentLink> documentLinks) {

        Map<Id, Id> caseIdByDocumentId = new Map<Id, Id>();
        Map<Id, Id> emailMessageIdByDocumentId = new Map<Id, Id>();
        Set<Id> emailMessageIds = new Set<Id>();

        // Salesforce also creates an owner link to the uploading User; it falls through both
        // branches and is ignored.
        for (ContentDocumentLink documentLink : documentLinks) {

            if (documentLink.LinkedEntityId == null || documentLink.ContentDocumentId == null) {
                continue;
            }

            Schema.SObjectType linkedEntityType = documentLink.LinkedEntityId.getSObjectType();

            if (linkedEntityType == Case.SObjectType) {
                caseIdByDocumentId.put(documentLink.ContentDocumentId, documentLink.LinkedEntityId);
            } else if (linkedEntityType == EmailMessage.SObjectType) {
                emailMessageIds.add(documentLink.LinkedEntityId);
                emailMessageIdByDocumentId.put(
                    documentLink.ContentDocumentId, documentLink.LinkedEntityId);
            }
        }

        if (caseIdByDocumentId.isEmpty() && emailMessageIds.isEmpty()) {
            return;
        }

        resolveEmailAttachmentsToCases(
            emailMessageIds, emailMessageIdByDocumentId, caseIdByDocumentId);

        if (caseIdByDocumentId.isEmpty()) {
            return;
        }

        Long maxFileSizeBytes =
            (Long) (CRM_DocGenAIConfig.get().defaultMaxFileSizeMb * BYTES_PER_MB);

        List<CRM_DocGenAIService.ExecutionRequest> extractionRequests =
            new List<CRM_DocGenAIService.ExecutionRequest>();
        List<String> oversizedFileDescriptions = new List<String>();

        for (ContentVersion contentVersion : [
            SELECT Id, ContentDocumentId, Title, FileExtension, ContentSize
            FROM ContentVersion
            WHERE ContentDocumentId IN :caseIdByDocumentId.keySet()
            AND IsLatest = true
        ]) {
            Id caseId = caseIdByDocumentId.get(contentVersion.ContentDocumentId);
            if (caseId == null) {
                continue;
            }

            // Collected rather than logged here, so the DML stays outside this loop.
            if (contentVersion.ContentSize == null
                    || contentVersion.ContentSize > maxFileSizeBytes) {
                oversizedFileDescriptions.add(contentVersion.Title
                    + ' (' + contentVersion.ContentSize + ' bytes, Case ' + caseId + ')');
                continue;
            }

            String fileType = contentVersion.FileExtension == null
                ? '' : contentVersion.FileExtension.toLowerCase();

            for (String promptDeveloperName : EXTRACTION_PROMPT_DEVELOPER_NAMES) {
                extractionRequests.add(
                    buildExtractionRequest(contentVersion, caseId, fileType,
                        emailMessageIdByDocumentId.get(contentVersion.ContentDocumentId),
                        promptDeveloperName));
            }
        }

        logOversizedSkips(oversizedFileDescriptions, maxFileSizeBytes);

        if (extractionRequests.isEmpty()) {
            return;
        }

        List<Id> createdRunIds = CRM_DocGenAIService.enqueueRuns(extractionRequests);

        if (!createdRunIds.isEmpty()) {
            CRM_DocGenAIJobManager.kickDispatcher();
        }
    }

    /** Inbound attachments link to the EmailMessage, so hop to its parent Case. */
    private static void resolveEmailAttachmentsToCases(
        Set<Id> emailMessageIds,
        Map<Id, Id> emailMessageIdByDocumentId,
        Map<Id, Id> caseIdByDocumentId
    ) {
        if (emailMessageIds.isEmpty()) {
            return;
        }

        Map<Id, Id> caseIdByEmailMessageId = new Map<Id, Id>();
        for (EmailMessage emailMessage : [
            SELECT Id, ParentId, Incoming
            FROM EmailMessage
            WHERE Id IN :emailMessageIds
        ]) {
            if (emailMessage.Incoming == true
                    && emailMessage.ParentId != null
                    && emailMessage.ParentId.getSObjectType() == Case.SObjectType) {
                caseIdByEmailMessageId.put(emailMessage.Id, emailMessage.ParentId);
            }
        }

        for (Id contentDocumentId : emailMessageIdByDocumentId.keySet()) {

            // A direct Case link already won, so a file linked to both is not processed twice.
            if (caseIdByDocumentId.containsKey(contentDocumentId)) {
                continue;
            }

            Id caseId = caseIdByEmailMessageId.get(
                emailMessageIdByDocumentId.get(contentDocumentId));

            if (caseId != null) {
                caseIdByDocumentId.put(contentDocumentId, caseId);
            }
        }
    }

    /**
     * Records oversized files that produced no run row. Unlike the type gate, the size gate
     * cannot leave a Failed row - it rejects before a request exists - so without this the file
     * would vanish with no trace anywhere. One DML, and only when something was actually skipped.
     */
    private static void logOversizedSkips(
        List<String> oversizedFileDescriptions,
        Long maxFileSizeBytes
    ) {
        if (oversizedFileDescriptions.isEmpty()) {
            return;
        }

        CRM_DocGenAIService.IntegrationLogger logger =
            new CRM_DocGenAIService.IntegrationLogger();
        logger.addFailure('Skipped ' + oversizedFileDescriptions.size()
            + ' file(s) over the ' + maxFileSizeBytes + ' byte limit'
            + ' (Default_Max_File_Size_MB__c). No extraction was attempted: '
            + String.join(oversizedFileDescriptions, '; '));
        logger.flush();
    }

    private static CRM_DocGenAIService.ExecutionRequest buildExtractionRequest(
        ContentVersion contentVersion,
        Id caseId,
        String fileType,
        String emailMessageId,
        String promptDeveloperName
    ) {
        CRM_DocGenAIService.ExecutionRequest request = new CRM_DocGenAIService.ExecutionRequest();
        request.documentType     = DOCUMENT_TYPE_EMAIL_ATTACHMENT;
        request.documentName     = contentVersion.Title;
        request.documentId       = contentVersion.ContentDocumentId;
        request.contentVersionId = contentVersion.Id;
        request.fileType         = fileType;
        request.caseId           = caseId;
        // Null for a direct Case upload, which did not arrive by email.
        request.emailMessageId      = emailMessageId;
        request.promptDeveloperName = promptDeveloperName;
        request.forceRefresh        = false;
        return request;
    }
}
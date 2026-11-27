/** Creates one Pending CRM_DocGenAI_Prompt_Run__c per attachment for the DocGenAI batch path. */
// CRM_Prompt_Identifier__c separates these rows from the Queueable path's on the shared object.
// All queries and DML sit outside the loops, so one attachment and thirty cost the same.
public with sharing class CRM_DocGenAIBatchProducer {

    private static final String BATCH_PROMPT_IDENTIFIER =
        CRM_Constants.VAR_DOCGENAI_BATCH_PROMPT_IDENTIFIER;
    private static final String STATUS_PENDING = CRM_Constants.VAR_DOCGENAI_STATUS_PENDING;
    private static final String STATUS_FAILED = CRM_Constants.VAR_DOCGENAI_STATUS_FAILED;
    private static final String DOCUMENT_TYPE_EMAIL_ATTACHMENT =
        CRM_Constants.VAR_DOCGENAI_DOCUMENT_TYPE_EMAIL_ATTACHMENT;

    private static final Integer SUMMARY_LINE_MAX_LENGTH = 255;

    /** Entry point, called from CRM_ContentVersionTriggerHandler.AfterInsert. */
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

        createPendingRuns([
            SELECT ContentDocumentId, LinkedEntityId
            FROM ContentDocumentLink
            WHERE ContentDocumentId IN :contentDocumentIds
        ]);
    }

    private static void createPendingRuns(List<ContentDocumentLink> documentLinks) {

        Map<Id, Id> caseIdByDocumentId = new Map<Id, Id>();
        Map<Id, Id> emailMessageIdByDocumentId = new Map<Id, Id>();
        Set<Id> emailMessageIds = new Set<Id>();

        // Salesforce also creates an owner link to the uploading User; it matches neither branch.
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

        Long maxFileSizeBytes = CRM_DocGenAIBatchSupport.maxFileSizeBytes();
        Set<String> supportedFileTypes = CRM_DocGenAIBatchSupport.supportedFileTypes();

        List<CRM_DocGenAI_Prompt_Run__c> runsToInsert = new List<CRM_DocGenAI_Prompt_Run__c>();
        List<String> gatedFileDescriptions = new List<String>();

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

            // Skipped silently: the live producer already logs this same skip for this upload.
            if (contentVersion.ContentSize == null
                    || contentVersion.ContentSize > maxFileSizeBytes) {
                continue;
            }

            String fileType = contentVersion.FileExtension == null
                ? '' : contentVersion.FileExtension.toLowerCase();

            AttachmentContext attachment = new AttachmentContext(
                contentVersion,
                caseId,
                emailMessageIdByDocumentId.get(contentVersion.ContentDocumentId),
                fileType);

            // An unreadable type never reaches the prompt: ungrounded, the model fabricates.
            if (!supportedFileTypes.contains(fileType)) {
                runsToInsert.add(buildGatedFailure(attachment, supportedFileTypes));
                gatedFileDescriptions.add(String.format(
                    CRM_Constants.VAR_DOCGENAI_FILE_DESCRIPTION_FORMAT,
                    new List<String>{ contentVersion.Title, fileType }));
                continue;
            }

            runsToInsert.add(buildPendingRun(attachment));
        }

        CRM_DocGenAIBatchSupport.BatchLogger logger = new CRM_DocGenAIBatchSupport.BatchLogger();

        if (!runsToInsert.isEmpty()) {
            try {
                // Partial commit: one rejected row must not cost the whole upload its AI runs.
                List<Database.SaveResult> saveResults = Database.insert(runsToInsert, false);

                List<String> insertFailures = new List<String>();
                for (Integer index = 0; index < saveResults.size(); index++) {
                    if (!saveResults[index].isSuccess()) {
                        // Named by file, so the log says which upload lost its run.
                        insertFailures.add(runsToInsert[index].CRM_Document_Name__c + ': '
                            + saveResults[index].getErrors()[0].getMessage());
                    }
                }

                if (!insertFailures.isEmpty()) {
                    logger.addFailure(String.format(
                        CRM_Constants.VAR_DOCGENAI_MSG_RUN_INSERT_FAILED,
                        new List<String>{
                            String.valueOf(insertFailures.size()),
                            String.join(insertFailures, CRM_Constants.VAR_DOCGENAI_LIST_DELIMITER)
                        }));
                }
            } catch (Exception insertError) {
                // Caught so this cannot roll back the user's upload; the files survive without a run.
                logger.addFailure(String.format(
                    CRM_Constants.VAR_DOCGENAI_MSG_RUN_INSERT_FAILED,
                    new List<String>{
                        String.valueOf(runsToInsert.size()),
                        insertError.getMessage()
                    }));
            }
        }

        addGatedFileLog(logger, gatedFileDescriptions, supportedFileTypes);
        logger.flush();
    }

    /** Buffers one entry for the whole upload, written by the caller's flush. */
    private static void addGatedFileLog(
        CRM_DocGenAIBatchSupport.BatchLogger logger,
        List<String> gatedFileDescriptions,
        Set<String> supportedFileTypes
    ) {
        if (gatedFileDescriptions.isEmpty()) {
            return;
        }

        logger.addFailure(String.format(
            CRM_Constants.VAR_DOCGENAI_MSG_BATCH_GATED_SKIPS,
            new List<String>{
                String.valueOf(gatedFileDescriptions.size()),
                String.join(gatedFileDescriptions, CRM_Constants.VAR_DOCGENAI_LIST_DELIMITER),
                String.join(sortedFileTypes(supportedFileTypes),
                    CRM_Constants.VAR_DOCGENAI_FILE_TYPE_DELIMITER)
            }));
    }

    /** The shape of every run this producer creates; the gate below overrides what differs. */
    private static CRM_DocGenAI_Prompt_Run__c buildPendingRun(AttachmentContext attachment) {
        return new CRM_DocGenAI_Prompt_Run__c(
            CRM_Case__c               = attachment.caseId,
            CRM_Email_Message_Id__c   = attachment.emailMessageId,
            CRM_Document_Id__c        = attachment.contentVersion.ContentDocumentId,
            CRM_Content_Version_Id__c = attachment.contentVersion.Id,
            CRM_Document_Name__c      = attachment.contentVersion.Title,
            CRM_Document_Type__c      = DOCUMENT_TYPE_EMAIL_ATTACHMENT,
            CRM_File_Type__c          = attachment.fileType,
            CRM_Prompt_Identifier__c  = BATCH_PROMPT_IDENTIFIER,
            CRM_Execution_Status__c   = STATUS_PENDING,
            // Attempts made, which the processor increments as it retries; nothing tried yet.
            CRM_Retry_Count__c        = 0
        );
    }

    /** A visible Failed row carrying the reason, so a gated upload is never invisible. */
    private static CRM_DocGenAI_Prompt_Run__c buildGatedFailure(
        AttachmentContext attachment,
        Set<String> supportedFileTypes
    ) {
        String rejectionReason = String.isBlank(attachment.fileType)
            ? CRM_Constants.VAR_DOCGENAI_MSG_NO_EXTENSION
            : String.format(CRM_Constants.VAR_DOCGENAI_MSG_UNSUPPORTED_TYPE,
                new List<String>{ attachment.fileType });

        String gatePayload = JSON.serialize(new Map<String, Object>{
            CRM_Constants.VAR_DOCGENAI_KEY_PROMPTS_CALLED => 0,
            CRM_Constants.VAR_DOCGENAI_KEY_SKIPPED_GATE =>
                CRM_Constants.VAR_DOCGENAI_GATE_FILE_TYPE,
            CRM_Constants.VAR_DOCGENAI_KEY_FILE_TYPE => attachment.fileType,
            CRM_Constants.VAR_DOCGENAI_KEY_ALLOWED_TYPES => String.join(
                sortedFileTypes(supportedFileTypes), CRM_Constants.VAR_DOCGENAI_FILE_TYPE_DELIMITER),
            CRM_Constants.VAR_DOCGENAI_KEY_ERROR => rejectionReason
        });

        // The ordinary row, failed on arrival and with every attempt already spent.
        CRM_DocGenAI_Prompt_Run__c gatedRun = buildPendingRun(attachment);
        gatedRun.CRM_Execution_Status__c = STATUS_FAILED;
        gatedRun.CRM_Retry_Count__c = CRM_DocGenAIBatchSupport.maxAttempts();
        gatedRun.CRM_Response_Payload__c = gatePayload;
        gatedRun.CRM_Raw_Response__c = gatePayload;
        gatedRun.CRM_AI_Summary_Line__c = clipSummaryLine(
            CRM_Constants.VAR_DOCGENAI_MSG_NOT_PROCESSED_PREFIX + rejectionReason);

        return gatedRun;
    }

    /** Gathered once per file, so neither run builder takes a long parameter list. */
    private class AttachmentContext {

        private final ContentVersion contentVersion;
        private final Id caseId;
        private final Id emailMessageId;
        private final String fileType;

        private AttachmentContext(
            ContentVersion contentVersion,
            Id caseId,
            Id emailMessageId,
            String fileType
        ) {
            this.contentVersion = contentVersion;
            this.caseId = caseId;
            this.emailMessageId = emailMessageId;
            this.fileType = fileType;
        }
    }

    private static List<String> sortedFileTypes(Set<String> supportedFileTypes) {
        List<String> allowedTypes = new List<String>(supportedFileTypes);
        allowedTypes.sort();
        return allowedTypes;
    }

    /** CRM_AI_Summary_Line__c is Text(255) so it can serve as a related-list column. */
    private static String clipSummaryLine(String reason) {
        return reason.length() > SUMMARY_LINE_MAX_LENGTH
            ? reason.substring(0, SUMMARY_LINE_MAX_LENGTH)
            : reason;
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
            SELECT Id, ParentId FROM EmailMessage WHERE Id IN :emailMessageIds
        ]) {
            if (emailMessage.ParentId != null
                    && emailMessage.ParentId.getSObjectType() == Case.SObjectType) {
                caseIdByEmailMessageId.put(emailMessage.Id, emailMessage.ParentId);
            }
        }

        for (Id documentId : emailMessageIdByDocumentId.keySet()) {
            Id caseId = caseIdByEmailMessageId.get(emailMessageIdByDocumentId.get(documentId));

            // A direct Case link already resolved wins; it is the more specific of the two.
            if (caseId != null && !caseIdByDocumentId.containsKey(documentId)) {
                caseIdByDocumentId.put(documentId, caseId);
            }
        }
    }
}
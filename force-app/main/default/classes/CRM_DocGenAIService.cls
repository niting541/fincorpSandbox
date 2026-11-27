/**
 * Core orchestration service for AI document extraction.
 *
 * Producer: enqueueRuns() gates requests and inserts Pending CRM_DocGenAI_Prompt_Run__c rows.
 * Consumer: executeRuns() is called by the dispatcher, makes the prompt callouts and stores results.
 *
 * Both are bulk by design - every query and every DML sits outside the per-record loops, so cost
 * is constant whether one attachment arrives or thirty.
 */
public with sharing class CRM_DocGenAIService {

    public class CRM_DocGenAIException extends Exception {}

    private static final String STATUS_PENDING     = CRM_Constants.VAR_DOCGENAI_STATUS_PENDING;
    private static final String STATUS_IN_PROGRESS = CRM_Constants.VAR_DOCGENAI_STATUS_IN_PROGRESS;
    private static final String STATUS_COMPLETED   = CRM_Constants.VAR_DOCGENAI_STATUS_COMPLETED;
    private static final String STATUS_FAILED      = CRM_Constants.VAR_DOCGENAI_STATUS_FAILED;
    private static final String STATUS_OBSOLETE    = CRM_Constants.VAR_DOCGENAI_STATUS_OBSOLETE;

    private static final String RESPONSE_SOURCE_FIELD = CRM_Constants.VAR_DOCGENAI_SOURCE_FIELD;
    private static final String RESPONSE_SOURCE_NONE  = CRM_Constants.VAR_DOCGENAI_SOURCE_NONE;

    private static final Integer ERROR_PAYLOAD_MAX_LENGTH = 130000;

    // CRM_AI_Summary_Line__c is Text(255), deliberately, so it can be a related-list column.
    private static final Integer SUMMARY_LINE_MAX_LENGTH = 255;

    // ---------------------------------------------------------------- producer

    /** Convenience wrapper. Prefer enqueueRuns() - never call this inside a loop. */
    public static Id enqueueRun(ExecutionRequest request) {
        List<Id> createdRunIds = enqueueRuns(new List<ExecutionRequest>{ request });
        return createdRunIds.isEmpty() ? null : createdRunIds[0];
    }

    /** One dedupe query and one insert, however many requests arrive. */
    public static List<Id> enqueueRuns(List<ExecutionRequest> requests) {

        List<Id> createdRunIds = new List<Id>();

        if (requests == null || requests.isEmpty()) {
            return createdRunIds;
        }

        // Keyed by hash so duplicate requests in one batch collapse to a single row.
        Map<String, CRM_DocGenAI_Prompt_Run__c> runsByInputHash =
            new Map<String, CRM_DocGenAI_Prompt_Run__c>();
        Set<String> inputHashesToDedupe = new Set<String>();
        Set<String> unusablePromptSettings = new Set<String>();

        for (ExecutionRequest request : requests) {

            if (request == null || String.isBlank(request.promptDeveloperName)) {
                continue;
            }

            CRM_DocGenAI_Prompt_Setting__mdt promptSetting =
                settingByDeveloperName(request.promptDeveloperName);

            /*
             * Collected, not skipped silently. A renamed, deleted or deactivated setting means
             * every file is dropped with no row and no error - the whole feature stops working
             * and nothing says so. This org has already had that metadata reverted once.
             */
            if (promptSetting == null || promptSetting.Active__c != true) {
                unusablePromptSettings.add(request.promptDeveloperName
                    + (promptSetting == null ? ' (not found)' : ' (Active__c = false)'));
                continue;
            }

            String inputHash = computeInputHash(request, promptSetting.Prompt_Identifier__c);

            if (runsByInputHash.containsKey(inputHash)) {
                continue;
            }

            // Rejected types get a visible Failed row rather than vanishing; no prompt is called
            // because the dispatcher only ever claims Pending rows.
            if (!isFileTypeSupported(promptSetting, request.fileType)) {
                runsByInputHash.put(inputHash,
                    buildUnsupportedTypeRun(request, promptSetting, inputHash));
                continue;
            }

            if (promptSetting.Cache_Enabled__c == true && request.forceRefresh != true) {
                inputHashesToDedupe.add(inputHash);
            }

            runsByInputHash.put(inputHash, buildPendingRun(request, promptSetting, inputHash));
        }

        logUnusablePromptSettings(unusablePromptSettings);

        if (runsByInputHash.isEmpty()) {
            return createdRunIds;
        }

        if (!inputHashesToDedupe.isEmpty()) {
            for (CRM_DocGenAI_Prompt_Run__c existingRun : [
                SELECT CRM_Input_Hash__c
                FROM CRM_DocGenAI_Prompt_Run__c
                WHERE CRM_Input_Hash__c IN :inputHashesToDedupe
                AND CRM_Execution_Status__c IN (:STATUS_PENDING, :STATUS_IN_PROGRESS, :STATUS_COMPLETED)
            ]) {
                runsByInputHash.remove(existingRun.CRM_Input_Hash__c);
            }
        }

        if (runsByInputHash.isEmpty()) {
            return createdRunIds;
        }

        List<CRM_DocGenAI_Prompt_Run__c> runsToInsert = runsByInputHash.values();
        insert runsToInsert;

        for (CRM_DocGenAI_Prompt_Run__c insertedRun : runsToInsert) {
            createdRunIds.add(insertedRun.Id);
        }

        return createdRunIds;
    }

    /**
     * Records prompt settings that could not be used, so a misconfigured or reverted metadata row
     * is visible instead of silently disabling extraction. One DML, and only when something was
     * actually unusable.
     */
    private static void logUnusablePromptSettings(Set<String> unusablePromptSettings) {

        if (unusablePromptSettings.isEmpty()) {
            return;
        }

        IntegrationLogger logger = new IntegrationLogger();
        logger.addFailure('No usable CRM_DocGenAI_Prompt_Setting__mdt for: '
            + String.join(new List<String>(unusablePromptSettings), '; ')
            + '. Files referencing these settings were not queued for extraction.');
        logger.flush();
    }

    private static CRM_DocGenAI_Prompt_Run__c buildPendingRun(
        ExecutionRequest request,
        CRM_DocGenAI_Prompt_Setting__mdt promptSetting,
        String inputHash
    ) {
        CRM_DocGenAI_Prompt_Run__c promptRun = new CRM_DocGenAI_Prompt_Run__c();
        promptRun.CRM_Document_Id__c        = request.documentId;
        promptRun.CRM_Document_Type__c      = request.documentType;
        promptRun.CRM_Document_Name__c      = request.documentName;
        promptRun.CRM_Content_Version_Id__c = request.contentVersionId;
        promptRun.CRM_File_Type__c          = request.fileType;
        promptRun.CRM_Case__c               = request.caseId;
        promptRun.CRM_Email_Message_Id__c   = request.emailMessageId;
        promptRun.CRM_Source_Text__c        = request.text;
        promptRun.CRM_Prompt_Identifier__c  = promptSetting.Prompt_Identifier__c;
        promptRun.CRM_Prompt_Group__c       = promptSetting.Prompt_Group__c;
        promptRun.CRM_Order__c              = promptSetting.Default_Order__c == null
            ? 1 : promptSetting.Default_Order__c;
        promptRun.CRM_Execution_Status__c   = STATUS_PENDING;
        promptRun.CRM_Response_Source__c    = RESPONSE_SOURCE_NONE;
        promptRun.CRM_Input_Hash__c         = inputHash;
        promptRun.CRM_Retry_Count__c        = 0;
        return promptRun;
    }

    private static CRM_DocGenAI_Prompt_Run__c buildUnsupportedTypeRun(
        ExecutionRequest request,
        CRM_DocGenAI_Prompt_Setting__mdt promptSetting,
        String inputHash
    ) {
        CRM_DocGenAI_Prompt_Run__c promptRun = buildPendingRun(request, promptSetting, inputHash);

        // A missing extension and an unlisted extension need different fixes, so name which.
        String rejectionReason = String.isBlank(request.fileType)
            ? 'File has no extension, so its type could not be determined.'
            : 'Unsupported file type "' + request.fileType + '". No extraction prompt accepts it.';

        String errorPayload = JSON.serialize(new Map<String, Object>{
            'error'         => rejectionReason,
            'skippedGate'   => 'fileType',
            'fileType'      => request.fileType,
            'allowedTypes'  => promptSetting.Supported_File_Types__c,
            'promptsCalled' => 0
        });

        promptRun.CRM_Execution_Status__c = STATUS_FAILED;
        promptRun.CRM_Response_Payload__c = errorPayload;
        promptRun.CRM_Raw_Response__c     = errorPayload;
        promptRun.CRM_Response_Source__c  = RESPONSE_SOURCE_FIELD;

        // Readable in a related list, where nobody opens the payload to find out why.
        promptRun.CRM_AI_Summary_Line__c = summaryLineFor(rejectionReason);
        return promptRun;
    }

    /** Fits a rejection reason into CRM_AI_Summary_Line__c's Text(255). */
    private static String summaryLineFor(String reason) {
        String summaryLine = 'Not processed - ' + reason;
        return summaryLine.length() > SUMMARY_LINE_MAX_LENGTH
            ? summaryLine.substring(0, SUMMARY_LINE_MAX_LENGTH)
            : summaryLine;
    }

    // ---------------------------------------------------------------- consumer

    /** Convenience wrapper. Prefer executeRuns() - never call this inside a loop. */
    public static void executeRun(Id runId) {
        if (runId == null) {
            return;
        }
        executeRuns(new List<Id>{ runId });
    }

    /**
     * Executes a batch of run rows. The prompt callout is unavoidably per-record, but every
     * query and DML is hoisted out of the loop: 1 query for the rows, 1 update to claim them,
     * then 1 update, 1 follow-on insert and 1 log insert after the loop finishes.
     */
    public static void executeRuns(List<Id> runIds) {

        if (runIds == null || runIds.isEmpty()) {
            return;
        }

        List<CRM_DocGenAI_Prompt_Run__c> claimedRuns = [
            SELECT Id, Name, CRM_Document_Id__c, CRM_Document_Type__c, CRM_Document_Name__c,
                   CRM_Content_Version_Id__c, CRM_File_Type__c, CRM_Case__c, CRM_Email_Message_Id__c,
                   CRM_Source_Text__c, CRM_Prompt_Identifier__c, CRM_Prompt_Group__c, CRM_Order__c,
                   CRM_Execution_Status__c, CRM_Input_Hash__c, CRM_Retry_Count__c,
                   // Read by attachOversizedResponses(). A failed run never reaches store(),
                   // so without it here that read throws and the batch loses its follow-ons.
                   CRM_Is_Response_Stored_As_File__c
            FROM CRM_DocGenAI_Prompt_Run__c
            WHERE Id IN :runIds
            AND CRM_Execution_Status__c NOT IN (:STATUS_COMPLETED, :STATUS_OBSOLETE)
            FOR UPDATE
        ];

        if (claimedRuns.isEmpty()) {
            return;
        }

        for (CRM_DocGenAI_Prompt_Run__c promptRun : claimedRuns) {
            promptRun.CRM_Execution_Status__c = STATUS_IN_PROGRESS;
        }
        update claimedRuns;

        IntegrationLogger logger = new IntegrationLogger();
        List<ExecutionRequest> followOnRequests =
            new List<ExecutionRequest>();
        Map<Id, String> responseTextByRunId = new Map<Id, String>();
        Integer maxAttempts = CRM_DocGenAIConfig.get().retryLimit + 1;

        for (CRM_DocGenAI_Prompt_Run__c promptRun : claimedRuns) {

            CRM_DocGenAI_Prompt_Setting__mdt promptSetting =
                settingByIdentifier(promptRun.CRM_Prompt_Identifier__c);

            if (promptSetting == null) {
                applyFailure(promptRun, 'No active prompt setting for ' + promptRun.CRM_Prompt_Identifier__c);
                logger.addFailure(promptRun, 'No active prompt setting.');
                continue;
            }

            String lastErrorMessage;
            String responseText;

            for (Integer attempt = 1; attempt <= maxAttempts; attempt++) {
                try {
                    PromptContext promptContext = buildContext(promptRun);
                    IContextBuilder contextBuilder = (IContextBuilder)
                        Type.forName(promptSetting.Apex_Class_Name__c).newInstance();

                    // Request tags temporarily disabled to isolate the 21-Oct Prompt Engine
                    // network errors. Restore the 4-arg call below to re-enable them.
                    responseText = CRM_DocGenAIExecutor.invoke(
                        promptSetting.Prompt_Identifier__c,
                        contextBuilder.buildInputParams(promptContext),
                        promptSetting.Executor_Type__c);
                    // responseText = CRM_DocGenAIExecutor.invoke(
                    //     promptSetting.Prompt_Identifier__c,
                    //     contextBuilder.buildInputParams(promptContext),
                    //     promptSetting.Executor_Type__c,
                    //     CRM_DocGenAIExecutor.buildRequestTags(
                    //         promptRun.CRM_Case__c, promptRun.CRM_Content_Version_Id__c));
                    break;
                } catch (Exception promptError) {
                    lastErrorMessage = promptError.getMessage();
                    responseText = null;
                    promptRun.CRM_Retry_Count__c = attempt;
                }
            }

            if (responseText == null) {
                applyFailure(promptRun, lastErrorMessage);
                logger.addFailure(promptRun, lastErrorMessage);
                continue;
            }

            CRM_DocGenAIResultHandler.store(promptRun, responseText);
            promptRun.CRM_Execution_Status__c = STATUS_COMPLETED;
            responseTextByRunId.put(promptRun.Id, responseText);

            if (String.isNotBlank(promptSetting.Next_Prompt__c)) {
                followOnRequests.add(
                    buildFollowOnRequest(promptRun, promptSetting.Next_Prompt__c, responseText));
            }
        }

        update claimedRuns;

        // Chain BEFORE attaching. A follow-on row is the pipeline continuing; an attachment is a
        // storage detail. Doing it the other way round meant one attachment error silently lost
        // every summary in the batch.
        if (!followOnRequests.isEmpty()) {
            enqueueRuns(followOnRequests);
        }

        // Oversized payloads become files; bulked so many runs cost the same DML as one.
        try {
            CRM_DocGenAIResultHandler.attachOversizedResponses(claimedRuns, responseTextByRunId);
        } catch (Exception attachError) {
            logger.addFailure('Oversized response attachment failed: ' + attachError.getMessage());
        }

        logger.flush();
    }

    private static ExecutionRequest buildFollowOnRequest(
        CRM_DocGenAI_Prompt_Run__c completedRun,
        String nextPromptDeveloperName,
        String previousResponse
    ) {
        ExecutionRequest request = new ExecutionRequest();
        request.documentType     = completedRun.CRM_Document_Type__c;
        request.documentName     = completedRun.CRM_Document_Name__c;
        request.documentId       = completedRun.CRM_Document_Id__c;
        request.contentVersionId = completedRun.CRM_Content_Version_Id__c;
        request.fileType         = completedRun.CRM_File_Type__c;
        request.caseId           = completedRun.CRM_Case__c;
        // Carried forward, or a query by email would return extraction rows but no summaries.
        request.emailMessageId      = completedRun.CRM_Email_Message_Id__c;
        request.text                = previousResponse;
        request.promptDeveloperName = nextPromptDeveloperName;
        request.forceRefresh        = false;
        return request;
    }

    private static PromptContext buildContext(CRM_DocGenAI_Prompt_Run__c promptRun) {
        PromptContext promptContext = new PromptContext();
        promptContext.documentType = promptRun.CRM_Document_Type__c;
        promptContext.documentName = promptRun.CRM_Document_Name__c;
        promptContext.documentId   = String.isBlank(promptRun.CRM_Document_Id__c)
            ? null : (Id) promptRun.CRM_Document_Id__c;
        promptContext.text     = promptRun.CRM_Source_Text__c;
        promptContext.fileType = promptRun.CRM_File_Type__c;
        promptContext.inputs.put('contentVersionId', promptRun.CRM_Content_Version_Id__c);
        promptContext.inputs.put('caseId', promptRun.CRM_Case__c);
        return promptContext;
    }

    /** Stamps failure onto the in-memory row; the caller's bulk update persists it. */
    private static void applyFailure(CRM_DocGenAI_Prompt_Run__c promptRun, String errorMessage) {
        String errorNote = errorMessage == null ? 'Unknown error' : errorMessage;
        if (errorNote.length() > ERROR_PAYLOAD_MAX_LENGTH) {
            errorNote = errorNote.substring(0, ERROR_PAYLOAD_MAX_LENGTH);
        }
        String errorPayload = JSON.serialize(new Map<String, Object>{
            'error'    => errorNote,
            'attempts' => promptRun.CRM_Retry_Count__c
        });

        promptRun.CRM_Execution_Status__c = STATUS_FAILED;
        promptRun.CRM_Response_Payload__c = errorPayload;
        promptRun.CRM_Raw_Response__c     = errorPayload;
        promptRun.CRM_Response_Source__c  = RESPONSE_SOURCE_FIELD;
    }

    @TestVisible
    private static void markFailed(CRM_DocGenAI_Prompt_Run__c promptRun, String errorMessage) {
        applyFailure(promptRun, errorMessage);
        update promptRun;
    }

    // ---------------------------------------------------------------- settings

    private static Map<String, CRM_DocGenAI_Prompt_Setting__mdt> settingsByDeveloperName;
    private static Map<String, CRM_DocGenAI_Prompt_Setting__mdt> settingsByPromptIdentifier;

    // Custom Metadata reads cost no SOQL, so this is free and cached per transaction.
    private static void loadPromptSettings() {
        if (settingsByDeveloperName != null) {
            return;
        }
        settingsByDeveloperName    = new Map<String, CRM_DocGenAI_Prompt_Setting__mdt>();
        settingsByPromptIdentifier = new Map<String, CRM_DocGenAI_Prompt_Setting__mdt>();

        for (CRM_DocGenAI_Prompt_Setting__mdt promptSetting
                : CRM_DocGenAI_Prompt_Setting__mdt.getAll().values()) {
            settingsByDeveloperName.put(promptSetting.DeveloperName, promptSetting);
            if (String.isNotBlank(promptSetting.Prompt_Identifier__c)) {
                settingsByPromptIdentifier.put(promptSetting.Prompt_Identifier__c, promptSetting);
            }
        }
    }

    @TestVisible
    private static CRM_DocGenAI_Prompt_Setting__mdt settingByDeveloperName(String developerName) {
        loadPromptSettings();
        return settingsByDeveloperName.get(developerName);
    }

    @TestVisible
    private static CRM_DocGenAI_Prompt_Setting__mdt settingByIdentifier(String promptIdentifier) {
        loadPromptSettings();
        return settingsByPromptIdentifier.get(promptIdentifier);
    }

    @TestVisible
    private static Boolean isFileTypeSupported(
        CRM_DocGenAI_Prompt_Setting__mdt promptSetting,
        String fileType
    ) {
        // A blank allowlist accepts everything, which is how the summary settings pass through.
        if (String.isBlank(promptSetting.Supported_File_Types__c)) {
            return true;
        }
        if (String.isBlank(fileType)) {
            return false;
        }
        for (String allowedType : promptSetting.Supported_File_Types__c.toLowerCase().split(',')) {
            if (allowedType.trim() == fileType.toLowerCase().trim()) {
                return true;
            }
        }
        return false;
    }

    @TestVisible
    private static String computeInputHash(
        ExecutionRequest request,
        String promptIdentifier
    ) {
        // Keyed on the version so a re-upload re-runs, but re-processing the same version does not.
        String cacheDiscriminator = String.isNotBlank(request.contentVersionId)
            ? request.contentVersionId
            : (request.text == null ? '' : request.text);

        String hashSource = String.join(new List<String>{
            request.documentId == null ? '' : request.documentId,
            request.documentType == null ? '' : request.documentType,
            promptIdentifier == null ? '' : promptIdentifier,
            cacheDiscriminator
        }, '|');

        return EncodingUtil.convertToHex(
            Crypto.generateDigest('SHA-256', Blob.valueOf(hashSource)));
    }

    // ------------------------------------------------- shared types and helpers
    //
    // These live here as inner types because they are the framework's shared vocabulary - every
    // other class speaks in terms of them. CRM_DocGenAIConfig stays a separate top-level class
    // because Apex forbids static members in inner classes, and a cached static accessor is its
    // entire purpose.

    /** Request carried into the framework. Serializable so it survives async hops. */
    public class ExecutionRequest {
        @AuraEnabled public String  documentType;
        @AuraEnabled public String  documentName;
        @AuraEnabled public String  documentId;         // ContentDocument Id
        @AuraEnabled public String  contentVersionId;   // per-version cache key
        @AuraEnabled public String  fileType;
        @AuraEnabled public Id      caseId;
        @AuraEnabled public String  emailMessageId;     // null for direct Case uploads
        @AuraEnabled public String  text;               // predecessor output, for a chained run
        @AuraEnabled public String  promptDeveloperName;
        @AuraEnabled public Boolean forceRefresh;
    }

    /**
     * What a context builder receives, instead of the SObject row. Keeping builders away from the
     * record means they cannot depend on a field the service did not query.
     */
    public class PromptContext {
        public String documentType;
        public String documentName;
        public Id     documentId;
        public String text;
        public String fileType;

        public Map<String, Object> inputs = new Map<String, Object>();

        public Object getInput(String key) {
            switch on key {
                when 'documentType' { return documentType; }
                when 'documentName' { return documentName; }
                when 'documentId'   { return documentId; }
                when 'text'         { return text; }
                when 'fileType'     { return fileType; }
                when else           { return inputs.get(key); }
            }
        }
    }

    /**
     * Contract every prompt's context builder implements. This is what makes resolving a builder
     * from the Apex_Class_Name__c string safe.
     */
    public interface IContextBuilder {
        Map<String, ConnectApi.WrappedValue> buildInputParams(PromptContext promptContext);
    }

    /**
     * Collects CRM_Integration_Log__c records and writes them in a single DML, so a dispatcher
     * processing many runs never issues DML inside its loop. All members are instance-level
     * because Apex forbids statics in inner classes.
     */
    public class IntegrationLogger {

        private final String flowName = CRM_Constants.VAR_DOCGENAI_FLOW_NAME;
        private final Integer descriptionMaxLength = 31999;
        private final List<CRM_Integration_Log__c> bufferedLogs =
            new List<CRM_Integration_Log__c>();

        public void addFailure(CRM_DocGenAI_Prompt_Run__c promptRun, String description) {
            bufferedLogs.add(new CRM_Integration_Log__c(
                CRM_Flow_Name__c   = flowName,
                CRM_Case__c        = promptRun == null ? null : promptRun.CRM_Case__c,
                CRM_Description__c = buildDescription(promptRun, description)
            ));
        }

        public void addFailure(String description) {
            addFailure(null, description);
        }

        /**
         * Writes everything buffered so far. Never throws - a user without create access to
         * CRM_Integration_Log__c must not lose document processing over an audit record.
         */
        public void flush() {
            if (bufferedLogs.isEmpty()) {
                return;
            }
            try {
                insert bufferedLogs;
            } catch (Exception logWriteError) {
                // Swallowed on purpose: an audit record must not cost document processing.
                // Nothing is emitted, so a log-write failure is now silent.
            }
            bufferedLogs.clear();
        }

        public Integer getBufferedCount() {
            return bufferedLogs.size();
        }

        // CRM_Integration_Log__c is shared org-wide, so a bare message is unattributable.
        private String buildDescription(CRM_DocGenAI_Prompt_Run__c promptRun, String description) {
            String message = description == null ? 'Unknown error' : description;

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
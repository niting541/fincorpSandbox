/** Runs the DocGenAI batch path: claims rows, calls one prompt each, stores the result. */
// Self-chains from finish(), so start it once with startChain() and add no cron.
// Scope 5 sits under the 120-second cumulative callout ceiling at 10-25s per grounded call.
public with sharing class CRM_DocGenAIBatchProcessor
    implements Database.Batchable<SObject>, Database.AllowsCallouts, Schedulable {

    private static final String BATCH_PROMPT_IDENTIFIER =
        CRM_Constants.VAR_DOCGENAI_BATCH_PROMPT_IDENTIFIER;
    private static final String STATUS_PENDING = CRM_Constants.VAR_DOCGENAI_STATUS_PENDING;
    private static final String STATUS_IN_PROGRESS = CRM_Constants.VAR_DOCGENAI_STATUS_IN_PROGRESS;
    private static final String STATUS_COMPLETED = CRM_Constants.VAR_DOCGENAI_STATUS_COMPLETED;
    private static final String STATUS_FAILED = CRM_Constants.VAR_DOCGENAI_STATUS_FAILED;

    private static final Integer SCOPE_SIZE = 5;
    private static final Integer INTERVAL_MINUTES = 2;
    private static final Integer ERROR_PAYLOAD_MAX_LENGTH = 30000;
    private static final Integer SUMMARY_LINE_MAX_LENGTH = 255;

    // Twice the interval, so a batch still running cannot have its own rows reclaimed underneath it.
    private static final Integer STALE_CLAIM_MINUTES = INTERVAL_MINUTES * 2;

    // Named per millisecond so a re-schedule cannot collide with the link it replaces.
    private static final String JOB_NAME_PREFIX = CRM_Constants.VAR_DOCGENAI_BATCH_JOB_NAME + ' ';

    /** Claims only this path's rows; without the identifier filter it would steal the queue's. */
    public Database.QueryLocator start(Database.BatchableContext batchableContext) {

        // An uncatchable limit exception strands a claimed row In Progress with nothing watching it.
        DateTime staleCutoff = DateTime.now().addMinutes(-STALE_CLAIM_MINUTES);

        // A failed run stays Failed and is retried on count alone; a gate spends every attempt.
        Integer maxAttempts = CRM_DocGenAIBatchSupport.maxAttempts();

        return Database.getQueryLocator([
            // Document_Name, Prompt_Identifier, Retry_Count and Case are read back by BatchLogger.
            SELECT Id, Name, CRM_Document_Id__c, CRM_Content_Version_Id__c, CRM_Document_Name__c,
                   CRM_Case__c, CRM_Prompt_Identifier__c, CRM_Execution_Status__c,
                   CRM_Retry_Count__c, CRM_Response_Payload__c, CRM_Is_Response_Stored_As_File__c
            FROM CRM_DocGenAI_Prompt_Run__c
            WHERE CRM_Prompt_Identifier__c = :BATCH_PROMPT_IDENTIFIER
            AND (CRM_Execution_Status__c = :STATUS_PENDING
                 OR (CRM_Execution_Status__c = :STATUS_FAILED
                     AND CRM_Retry_Count__c < :maxAttempts)
                 OR (CRM_Execution_Status__c = :STATUS_IN_PROGRESS
                     AND LastModifiedDate < :staleCutoff))
            ORDER BY CreatedDate ASC
        ]);
    }

    public void execute(
        Database.BatchableContext batchableContext,
        List<CRM_DocGenAI_Prompt_Run__c> scopeRuns
    ) {
        if (scopeRuns == null || scopeRuns.isEmpty()) {
            return;
        }

        CRM_DocGenAIBatchSupport.BatchLogger logger = new CRM_DocGenAIBatchSupport.BatchLogger();
        Integer maxAttempts = CRM_DocGenAIBatchSupport.maxAttempts();

        // Decided before the claim: a run that makes no callout must not spend an attempt.
        Map<Id, String> gateDetailByRunId = findGatedRuns(scopeRuns);

        // Read before the claim loop overwrites the status it looks at.
        logReclaimedRuns(logger, scopeRuns);

        Set<Id> runIdsToCall = new Set<Id>();

        // Claimed in one DML up front, so a mid-scope timeout cannot leave a charged row Pending.
        for (CRM_DocGenAI_Prompt_Run__c promptRun : scopeRuns) {

            // Only new work is claimed; a retry keeps the status it arrived with.
            if (STATUS_PENDING.equals(promptRun.CRM_Execution_Status__c)) {
                promptRun.CRM_Execution_Status__c = STATUS_IN_PROGRESS;
            }

            if (gateDetailByRunId.containsKey(promptRun.Id)
                    || attemptsUsed(promptRun) >= maxAttempts) {
                continue;
            }

            promptRun.CRM_Retry_Count__c = attemptsUsed(promptRun) + 1;
            runIdsToCall.add(promptRun.Id);
        }

        try {
            update scopeRuns;
        } catch (Exception claimError) {
            // Returning is safe: nothing was claimed, so the next link picks the same rows up.
            logger.addFailure(String.format(
                CRM_Constants.VAR_DOCGENAI_MSG_CLAIM_FAILED,
                new List<String>{ String.valueOf(scopeRuns.size()), claimError.getMessage() }));
            logger.flush();
            return;
        }

        Map<Id, String> responseTextByRunId = new Map<Id, String>();

        for (CRM_DocGenAI_Prompt_Run__c promptRun : scopeRuns) {

            String gateDetail = gateDetailByRunId.get(promptRun.Id);
            if (gateDetail != null) {
                applyGatedFailure(promptRun, CRM_Constants.VAR_DOCGENAI_GATE_FILE_DELETED,
                    gateDetail, maxAttempts);
                logger.addFailure(promptRun, gateDetail);
                continue;
            }

            // Reclaimed or hand-edited at the cap: terminal without spending a prompt call.
            if (!runIdsToCall.contains(promptRun.Id)) {
                applyExhaustedFailure(promptRun,
                    CRM_Constants.VAR_DOCGENAI_MSG_CAP_ALREADY_REACHED, maxAttempts, maxAttempts);
                logger.addFailure(promptRun, CRM_Constants.VAR_DOCGENAI_MSG_CAP_ALREADY_REACHED);
                continue;
            }

            Integer attemptNumber = attemptsUsed(promptRun);

            try {
                // Must be the ContentDocument Id; a ContentVersion Id is never grounded.
                String responseText = CRM_DocGenAIBatchSupport.invokePrompt(
                    BATCH_PROMPT_IDENTIFIER, (Id) promptRun.CRM_Document_Id__c);

                CRM_DocGenAIBatchSupport.store(promptRun, responseText);
                promptRun.CRM_Execution_Status__c = STATUS_COMPLETED;

                if (String.isNotBlank(responseText)) {
                    responseTextByRunId.put(promptRun.Id, responseText);
                }

            } catch (Exception promptError) {
                // No inline retry: the next link 15 minutes out outlasts a transient outage.
                if (attemptNumber < maxAttempts) {
                    applyRetryableFailure(
                        promptRun, promptError.getMessage(), attemptNumber, maxAttempts);
                } else {
                    applyExhaustedFailure(
                        promptRun, promptError.getMessage(), attemptNumber, maxAttempts);
                }
                logger.addFailure(promptRun, promptError.getMessage());
            }
        }

        // Partial success: prompts are charged already, so a rejected row must not lose the rest.
        List<String> saveFailures = new List<String>();
        try {
            List<Database.SaveResult> saveResults = Database.update(scopeRuns, false);

            for (Integer index = 0; index < saveResults.size(); index++) {
                if (!saveResults[index].isSuccess()) {
                    saveFailures.add(scopeRuns[index].Name + ': '
                        + saveResults[index].getErrors()[0].getMessage());
                }
            }
        } catch (Exception saveError) {
            saveFailures.add(saveError.getMessage());
        }

        if (!saveFailures.isEmpty()) {
            logger.addFailure(String.format(
                CRM_Constants.VAR_DOCGENAI_MSG_RESULT_SAVE_FAILED,
                new List<String>{
                    String.valueOf(saveFailures.size()),
                    String.join(saveFailures, CRM_Constants.VAR_DOCGENAI_LIST_DELIMITER)
                }));
        }

        // After the save, so every row's flag is persisted before files are attached.
        try {
            CRM_DocGenAIBatchSupport.attachOversizedResponses(scopeRuns, responseTextByRunId);
        } catch (Exception attachError) {
            logger.addFailure(CRM_Constants.VAR_DOCGENAI_MSG_ATTACH_FAILED
                + attachError.getMessage());
        }

        logger.flush();
    }

    /** Always schedules the next link: nothing else starts this batch, so stopping strands work. */
    public void finish(Database.BatchableContext batchableContext) {
        scheduleNextRun();
    }

    /** Launches the batch BEFORE aborting its own trigger, so a failed launch keeps the schedule. */
    public void execute(SchedulableContext schedulableContext) {

        Database.executeBatch(new CRM_DocGenAIBatchProcessor(), SCOPE_SIZE);

        if (schedulableContext != null && schedulableContext.getTriggerId() != null) {
            try {
                System.abortJob(schedulableContext.getTriggerId());
            } catch (Exception abortError) {
                // Already finished or not abortable; finish() still schedules the next link.
            }
        }
    }

    /** Starts the chain. Run once from anonymous Apex; every later run schedules itself. */
    public static Id startChain() {
        return scheduleNextRun();
    }

    private static Id scheduleNextRun() {

        String namePattern = JOB_NAME_PREFIX + CRM_Constants.VAR_DOCGENAI_LIKE_WILDCARD;

        // A fired link has NextFireTime null, so only a live one blocks a second chain.
        List<CronTrigger> pendingLinks = [
            SELECT Id
            FROM CronTrigger
            WHERE CronJobDetail.Name LIKE :namePattern
            AND NextFireTime != NULL
            LIMIT 1
        ];
        if (!pendingLinks.isEmpty()) {
            return null;
        }

        DateTime fireTime = DateTime.now().addMinutes(INTERVAL_MINUTES);

        try {
            return System.schedule(
                JOB_NAME_PREFIX + fireTime.getTime(),
                fireTime.format(CRM_Constants.VAR_DOCGENAI_BATCH_CRON_FORMAT),
                new CRM_DocGenAIBatchProcessor());
        } catch (Exception scheduleError) {
            // Nothing else restarts this path, so a broken chain must be logged, never swallowed.
            CRM_DocGenAIBatchSupport.BatchLogger logger =
                new CRM_DocGenAIBatchSupport.BatchLogger();
            logger.addFailure(CRM_Constants.VAR_DOCGENAI_MSG_CHAIN_BROKEN
                + scheduleError.getMessage()
                + CRM_Constants.VAR_DOCGENAI_MSG_CHAIN_RESTART);
            logger.flush();
            return null;
        }
    }

    /** Surviving ContentDocuments for the scope; absent Ids are recycled or purged. */
    private static Set<Id> findLiveDocumentIds(List<CRM_DocGenAI_Prompt_Run__c> scopeRuns) {

        Set<Id> documentIds = new Set<Id>();
        for (CRM_DocGenAI_Prompt_Run__c promptRun : scopeRuns) {
            if (String.isNotBlank(promptRun.CRM_Document_Id__c)) {
                documentIds.add((Id) promptRun.CRM_Document_Id__c);
            }
        }

        Set<Id> liveDocumentIds = new Set<Id>();
        if (documentIds.isEmpty()) {
            return liveDocumentIds;
        }

        for (ContentDocument contentDocument : [
            SELECT Id FROM ContentDocument WHERE Id IN :documentIds
        ]) {
            liveDocumentIds.add(contentDocument.Id);
        }
        return liveDocumentIds;
    }

    /** Surviving ContentVersions, checked separately so a replaced file reads differently. */
    private static Set<Id> findLiveVersionIds(List<CRM_DocGenAI_Prompt_Run__c> scopeRuns) {

        Set<Id> versionIds = new Set<Id>();
        for (CRM_DocGenAI_Prompt_Run__c promptRun : scopeRuns) {
            if (String.isNotBlank(promptRun.CRM_Content_Version_Id__c)) {
                versionIds.add((Id) promptRun.CRM_Content_Version_Id__c);
            }
        }

        Set<Id> liveVersionIds = new Set<Id>();
        if (versionIds.isEmpty()) {
            return liveVersionIds;
        }

        for (ContentVersion contentVersion : [
            SELECT Id FROM ContentVersion WHERE Id IN :versionIds
        ]) {
            liveVersionIds.add(contentVersion.Id);
        }
        return liveVersionIds;
    }

    /** Null when the file is still present; the ContentDocument is what grounding needs. */
    private static String describeMissingFile(
        CRM_DocGenAI_Prompt_Run__c promptRun,
        Set<Id> liveDocumentIds,
        Set<Id> liveVersionIds
    ) {
        if (!liveDocumentIds.contains((Id) promptRun.CRM_Document_Id__c)) {
            return String.format(CRM_Constants.VAR_DOCGENAI_MSG_FILE_DELETED,
                new List<String>{ promptRun.CRM_Document_Id__c });
        }

        if (String.isNotBlank(promptRun.CRM_Content_Version_Id__c)
                && !liveVersionIds.contains((Id) promptRun.CRM_Content_Version_Id__c)) {
            return String.format(CRM_Constants.VAR_DOCGENAI_MSG_VERSION_DELETED,
                new List<String>{ promptRun.CRM_Document_Id__c, promptRun.CRM_Content_Version_Id__c });
        }

        return null;
    }

    /** Records a gate that stopped the run before any prompt call, across all three fields. */
    private static void applyGatedFailure(
        CRM_DocGenAI_Prompt_Run__c promptRun,
        String gateName,
        String detail,
        Integer maxAttempts
    ) {
        String gatePayload = JSON.serialize(new Map<String, Object>{
            CRM_Constants.VAR_DOCGENAI_KEY_PROMPTS_CALLED => 0,
            CRM_Constants.VAR_DOCGENAI_KEY_SKIPPED_GATE => gateName,
            CRM_Constants.VAR_DOCGENAI_KEY_DOCUMENT_ID => promptRun.CRM_Document_Id__c,
            CRM_Constants.VAR_DOCGENAI_KEY_CONTENT_VERSION_ID => promptRun.CRM_Content_Version_Id__c,
            CRM_Constants.VAR_DOCGENAI_KEY_ERROR => detail
        });

        promptRun.CRM_Execution_Status__c = STATUS_FAILED;
        // Spends every attempt, so start() never re-picks a file it cannot read.
        promptRun.CRM_Retry_Count__c = maxAttempts;
        promptRun.CRM_Response_Payload__c = gatePayload;
        promptRun.CRM_Raw_Response__c = gatePayload;
        promptRun.CRM_Confidence_Score__c = null;
        promptRun.CRM_Is_Response_Stored_As_File__c = false;
        promptRun.CRM_AI_Summary_Line__c =
            clipSummaryLine(CRM_Constants.VAR_DOCGENAI_MSG_NOT_PROCESSED_PREFIX + detail);
    }

    /** Leaves the run Failed with attempts left, so the next link attempts it again. */
    private static void applyRetryableFailure(
        CRM_DocGenAI_Prompt_Run__c promptRun,
        String errorMessage,
        Integer attemptNumber,
        Integer maxAttempts
    ) {
        String errorNote = clipErrorNote(errorMessage);

        String retryPayload = JSON.serialize(new Map<String, Object>{
            CRM_Constants.VAR_DOCGENAI_KEY_PROMPTS_CALLED => 1,
            CRM_Constants.VAR_DOCGENAI_KEY_PROMPT_IDENTIFIER => BATCH_PROMPT_IDENTIFIER,
            CRM_Constants.VAR_DOCGENAI_KEY_ATTEMPT => attemptNumber,
            CRM_Constants.VAR_DOCGENAI_KEY_MAX_ATTEMPTS => maxAttempts,
            CRM_Constants.VAR_DOCGENAI_KEY_WILL_RETRY => true,
            CRM_Constants.VAR_DOCGENAI_KEY_ERROR => errorNote
        });

        // Stays Failed: start() re-picks it on retry count alone, so the status never has to lie.
        promptRun.CRM_Execution_Status__c = STATUS_FAILED;
        promptRun.CRM_Response_Payload__c = retryPayload;
        promptRun.CRM_Raw_Response__c = retryPayload;
        promptRun.CRM_AI_Summary_Line__c = clipSummaryLine(
            String.format(CRM_Constants.VAR_DOCGENAI_MSG_RETRY_SCHEDULED,
                new List<String>{ String.valueOf(attemptNumber), String.valueOf(maxAttempts) })
            + errorNote);
    }

    /** Terminal once the attempts are spent, so it reads differently from a gate. */
    private static void applyExhaustedFailure(
        CRM_DocGenAI_Prompt_Run__c promptRun,
        String errorMessage,
        Integer attemptNumber,
        Integer maxAttempts
    ) {
        String errorNote = clipErrorNote(errorMessage);

        String errorPayload = JSON.serialize(new Map<String, Object>{
            CRM_Constants.VAR_DOCGENAI_KEY_PROMPTS_CALLED => 1,
            CRM_Constants.VAR_DOCGENAI_KEY_PROMPT_IDENTIFIER => BATCH_PROMPT_IDENTIFIER,
            CRM_Constants.VAR_DOCGENAI_KEY_ATTEMPT => attemptNumber,
            CRM_Constants.VAR_DOCGENAI_KEY_MAX_ATTEMPTS => maxAttempts,
            CRM_Constants.VAR_DOCGENAI_KEY_WILL_RETRY => false,
            CRM_Constants.VAR_DOCGENAI_KEY_ERROR => errorNote
        });

        promptRun.CRM_Execution_Status__c = STATUS_FAILED;
        promptRun.CRM_Response_Payload__c = errorPayload;
        promptRun.CRM_Raw_Response__c = errorPayload;
        promptRun.CRM_AI_Summary_Line__c = clipSummaryLine(
            String.format(CRM_Constants.VAR_DOCGENAI_MSG_ATTEMPTS_EXHAUSTED,
                new List<String>{ String.valueOf(attemptNumber), String.valueOf(maxAttempts) })
            + errorNote);
    }

    /** Keeps a stack-trace-length error inside the payload field. */
    private static String clipErrorNote(String errorMessage) {
        String errorNote = errorMessage == null
            ? CRM_Constants.VAR_DOCGENAI_MSG_UNKNOWN_ERROR : errorMessage;
        return errorNote.length() > ERROR_PAYLOAD_MAX_LENGTH
            ? errorNote.substring(0, ERROR_PAYLOAD_MAX_LENGTH)
            : errorNote;
    }

    /** CRM_Retry_Count__c counts attempts consumed; legacy rows can hold null. */
    private static Integer attemptsUsed(CRM_DocGenAI_Prompt_Run__c promptRun) {
        return promptRun.CRM_Retry_Count__c == null
            ? 0 : promptRun.CRM_Retry_Count__c.intValue();
    }

    /** One entry per run that cannot be grounded; the two existence queries run once each. */
    private static Map<Id, String> findGatedRuns(List<CRM_DocGenAI_Prompt_Run__c> scopeRuns) {

        Set<Id> liveDocumentIds = findLiveDocumentIds(scopeRuns);
        Set<Id> liveVersionIds = findLiveVersionIds(scopeRuns);

        Map<Id, String> gateDetailByRunId = new Map<Id, String>();

        for (CRM_DocGenAI_Prompt_Run__c promptRun : scopeRuns) {

            if (String.isBlank(promptRun.CRM_Document_Id__c)) {
                gateDetailByRunId.put(promptRun.Id, CRM_Constants.VAR_DOCGENAI_MSG_NO_DOCUMENT_ID);
                continue;
            }

            // A file deleted since upload grounds nothing, and an ungrounded prompt fabricates.
            String deletionDetail = describeMissingFile(
                promptRun, liveDocumentIds, liveVersionIds);

            if (deletionDetail != null) {
                gateDetailByRunId.put(promptRun.Id, deletionDetail);
            }
        }

        return gateDetailByRunId;
    }

    /** A reclaimed row means an earlier run died mid-scope, which is worth seeing in the log. */
    private static void logReclaimedRuns(
        CRM_DocGenAIBatchSupport.BatchLogger logger,
        List<CRM_DocGenAI_Prompt_Run__c> scopeRuns
    ) {
        List<String> reclaimedNames = new List<String>();

        // A normal row arrives Pending, so In Progress here means start() reclaimed it.
        for (CRM_DocGenAI_Prompt_Run__c promptRun : scopeRuns) {
            if (STATUS_IN_PROGRESS.equals(promptRun.CRM_Execution_Status__c)) {
                reclaimedNames.add(promptRun.Name);
            }
        }

        if (reclaimedNames.isEmpty()) {
            return;
        }

        logger.addFailure(String.format(
            CRM_Constants.VAR_DOCGENAI_MSG_STALE_RECLAIMED,
            new List<String>{
                String.valueOf(reclaimedNames.size()),
                String.join(reclaimedNames, CRM_Constants.VAR_DOCGENAI_LIST_DELIMITER)
            }));
    }

    /** CRM_AI_Summary_Line__c is Text(255) so it can serve as a related-list column. */
    private static String clipSummaryLine(String reason) {
        return reason.length() > SUMMARY_LINE_MAX_LENGTH
            ? reason.substring(0, SUMMARY_LINE_MAX_LENGTH)
            : reason;
    }
}
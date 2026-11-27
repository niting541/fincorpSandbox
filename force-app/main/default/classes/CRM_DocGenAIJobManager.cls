/**
 * Flex-queue-aware dispatch coordinator, plus the async jobs it starts.
 *
 * Producers never enqueue one Queueable per attachment - that would exhaust the org's 100-job
 * Apex Flex Queue under a burst of email, and System.enqueueJob past the ceiling throws an
 * UNCATCHABLE LimitException that would roll back the inbound email. Producers create Pending
 * rows and call kickDispatcher(), which starts AT MOST ONE job and only when the queue has
 * headroom. Without headroom it defers to a one-shot schedule, so work is paced, not lost.
 *
 * The dispatcher and scheduler are inner classes. Note that AsyncApexJob.ApexClass.Name then
 * reports THIS class for their jobs, which is why DISPATCHER_CLASS_NAMES below lists both the
 * outer name and the former top-level names.
 */
public with sharing class CRM_DocGenAIJobManager {

    private static final Set<String> ACTIVE_JOB_STATUSES = new Set<String>{
        CRM_Constants.VAR_DOCGENAI_JOB_STATUS_QUEUED,
        CRM_Constants.VAR_DOCGENAI_JOB_STATUS_PREPARING,
        CRM_Constants.VAR_DOCGENAI_JOB_STATUS_PROCESSING,
        CRM_Constants.VAR_DOCGENAI_JOB_STATUS_HOLDING
    };

    private static final Set<String> QUEUED_JOB_STATUSES = new Set<String>{
        CRM_Constants.VAR_DOCGENAI_JOB_STATUS_QUEUED,
        CRM_Constants.VAR_DOCGENAI_JOB_STATUS_HOLDING
    };

    // Tolerant of either reporting form, so the guard cannot silently stop matching.
    private static final Set<String> DISPATCHER_CLASS_NAMES = new Set<String>{
        'CRM_DocGenAIJobManager',
        'CRM_DocGenAIDispatcherQueueable',
        'CRM_DocGenAIDispatchScheduler'
    };

    private static final String STATUS_PENDING = CRM_Constants.VAR_DOCGENAI_STATUS_PENDING;
    private static final String JOB_TYPE_QUEUEABLE = CRM_Constants.VAR_DOCGENAI_JOB_TYPE_QUEUEABLE;
    private static final Integer DEFER_MINUTES = 1;
    private static final String JOB_NAME_PREFIX = 'CRM_DocGenAI Dispatch Retry ';

    /*
     * ContentDocumentLink inserts are not bulkified, so a producer driven from that trigger can
     * call kickDispatcher() once per attachment. Without this flag each call re-ran two queries
     * only to conclude a dispatcher was already running, which breached the query limit on a
     * multi-attachment email and rolled the whole transaction back.
     */
    private static Boolean dispatcherStartedThisTransaction = false;

    /** Starts a dispatcher if none is running and the queue has room; otherwise schedules a retry. */
    public static void kickDispatcher() {

        if (dispatcherStartedThisTransaction) {
            return;
        }

        if (!hasPendingRuns()) {
            return;
        }

        if (isDispatcherActive()) {
            dispatcherStartedThisTransaction = true;
            return;
        }

        startDispatcherOrDefer();
    }

    /** Called by a finishing dispatcher to continue draining the queue. */
    public static void continueDispatch() {

        if (!hasPendingRuns()) {
            return;
        }

        // Chaining a Queueable from a running Queueable is forbidden in tests ("max stack depth").
        if (Test.isRunningTest()) {
            return;
        }

        startDispatcherOrDefer();
    }

    private static void startDispatcherOrDefer() {
        /*
         * Queueable consumer DISABLED 22-Oct-2026 while the parallel single-prompt batch path
         * (CRM_DocGenAIBatchProcessor) is under test. Both consumers query Pending on the same
         * object, so leaving this live would let the Queueable claim rows the batch should own.
         *
         * While this is commented out, the two-prompt path's Pending rows accumulate unprocessed.
         * Uncomment the block below to restore it.
         *
         * if (hasFlexQueueCapacity()) {
         *     System.enqueueJob(new DispatcherQueueable());
         * } else {
         *     scheduleOneShot();
         * }
         */
        dispatcherStartedThisTransaction = true;
    }

    /** Schedules a single retry shortly from now, named per millisecond so kicks never collide. */
    public static void scheduleOneShot() {

        DateTime fireTime = DateTime.now().addMinutes(DEFER_MINUTES);
        String cronExpression = fireTime.format('ss mm HH dd MM ? yyyy');
        String scheduledJobName = JOB_NAME_PREFIX + fireTime.getTime();

        try {
            System.schedule(scheduledJobName, cronExpression, new DispatchScheduler());
        } catch (Exception scheduleError) {
            // Duplicate name means another kick already scheduled this moment - work is covered.
        }
    }

    @TestVisible
    private static Boolean hasPendingRuns() {
        Integer pendingCount = [
            SELECT COUNT()
            FROM CRM_DocGenAI_Prompt_Run__c
            WHERE CRM_Execution_Status__c = :STATUS_PENDING
        ];
        return pendingCount > 0;
    }

    /** Org-wide queued/holding count against the configurable safe threshold, not the hard 100. */
    @TestVisible
    private static Boolean hasFlexQueueCapacity() {
        Integer safeLimit = CRM_DocGenAIConfig.get().flexQueueSafeLimit;
        Integer queuedJobCount = [
            SELECT COUNT()
            FROM AsyncApexJob
            WHERE JobType = :JOB_TYPE_QUEUEABLE
            AND Status IN :QUEUED_JOB_STATUSES
        ];
        return queuedJobCount < safeLimit;
    }

    // A bound Set, because SOQL cannot take a bare Apex expression inside an IN list.
    private static final Set<String> DISPATCH_JOB_TYPES = new Set<String>{
        CRM_Constants.VAR_DOCGENAI_JOB_TYPE_QUEUEABLE,
        CRM_Constants.VAR_DOCGENAI_JOB_TYPE_SCHEDULED
    };

    @TestVisible
    private static Boolean isDispatcherActive() {
        Integer activeDispatcherCount = [
            SELECT COUNT()
            FROM AsyncApexJob
            WHERE JobType IN :DISPATCH_JOB_TYPES
            AND Status IN :ACTIVE_JOB_STATUSES
            AND ApexClass.Name IN :DISPATCHER_CLASS_NAMES
        ];
        return activeDispatcherCount > 0;
    }

    /**
     * Drains up to Max_Items_Per_Job Pending runs in CRM_Order__c order, so every extraction
     * completes before any summary that depends on it. Hands the whole batch to the service in
     * one call, keeping queries and DML outside the per-record loop.
     */
    public class DispatcherQueueable implements Queueable, Database.AllowsCallouts {

        public void execute(QueueableContext context) {

            Integer batchSize = CRM_DocGenAIConfig.get().maxItemsPerJob;

            List<CRM_DocGenAI_Prompt_Run__c> pendingRuns = [
                SELECT Id
                FROM CRM_DocGenAI_Prompt_Run__c
                WHERE CRM_Execution_Status__c = :STATUS_PENDING
                ORDER BY CRM_Order__c ASC, CreatedDate ASC
                LIMIT :batchSize
            ];

            if (pendingRuns.isEmpty()) {
                return;
            }

            List<Id> runIdsToExecute = new List<Id>();
            for (CRM_DocGenAI_Prompt_Run__c pendingRun : pendingRuns) {
                runIdsToExecute.add(pendingRun.Id);
            }

            try {
                CRM_DocGenAIService.executeRuns(runIdsToExecute);
            } catch (Exception batchError) {
                CRM_DocGenAIService.IntegrationLogger logger = new CRM_DocGenAIService.IntegrationLogger();
                logger.addFailure('Dispatcher batch of ' + runIdsToExecute.size()
                    + ' run(s) failed: ' + batchError.getMessage());
                logger.flush();
            }

            // Always chain, even after a failure, or the remaining queue would stall indefinitely.
            continueDispatch();
        }
    }

    /**
     * One-shot fallback used when the flex queue has no headroom. Aborts its own schedule so it
     * cannot linger, then re-kicks the dispatcher, which re-checks capacity.
     */
    public class DispatchScheduler implements Schedulable {

        public void execute(SchedulableContext schedulableContext) {

            if (schedulableContext != null && schedulableContext.getTriggerId() != null) {
                try {
                    System.abortJob(schedulableContext.getTriggerId());
                } catch (Exception abortError) {
                    // Already gone or not abortable; the re-kick below still matters.
                }
            }

            kickDispatcher();
        }
    }
}
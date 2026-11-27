/**
 * Runs Case creation after the Call Log transaction commits so managed tdc_360CTI.CallLogTrigger
 * can finish linking a generic shell Case first; the handler then inserts our document Case and
 * overwrites Case__c on the Call Log and, when the log already references a Case, 360 CTI related-object fields;
 * repoints the CTI Task WhatId only in that Case-linked scenario.
 */
public without sharing class CRM_CallLogCaseQueueable implements Queueable {
    private class SimulatedLockException extends Exception {}
    private static final Integer MAX_LOCK_RETRIES = 1;
    @TestVisible
    private static Boolean simulateLockFailureForTest = false;
    private final Set<Id> callLogIds;
    private final Integer lockRetryCount;

    /**
     * Stores Call Log Ids to process after the original transaction commits.
     * Called from {@code CRM_CallLogTriggerHandler.enqueueCaseCreationForCallLogs} (non-test path)
     * and from {@code CRM_CallLogTriggerHandlerTest.queueable_execute_processesPersistedCallLog}.
     */
    public CRM_CallLogCaseQueueable(Set<Id> callLogIds) {
        this(callLogIds, 0);
    }

    @TestVisible
    private CRM_CallLogCaseQueueable(Set<Id> callLogIds, Integer lockRetryCount) {
        this.callLogIds = callLogIds == null ? new Set<Id>() : callLogIds.clone();
        this.lockRetryCount = lockRetryCount == null ? 0 : lockRetryCount;
    }

    /**
     * Reloads the persisted Call Logs and delegates Case creation to {@code CRM_CallLogTriggerHandler.processCallLogsForCases}.
     * Called by the Salesforce Queueable runtime after enqueue, and directly from unit tests.
     */
    public void execute(QueueableContext context) {
        if (callLogIds.isEmpty()) {
            return;
        }
        try {
            if (Test.isRunningTest() && simulateLockFailureForTest) {
                throw new SimulatedLockException('UNABLE_TO_LOCK_ROW: simulated test lock failure');
            }
            List<tdc_360CTI__Call_Log__c> callLogRows = [
                SELECT Id, tdc_360CTI__Opportunity__c, tdc_360CTI__Call_Tag__c, tdc_360CTI__Call_From__c,
                       tdc_360CTI__Related_Task_Id__c, tdc_360CTI__Related_Object__c,
                       tdc_360CTI__Related_Object_Id__c, tdc_360CTI__Answered_Seconds__c
                FROM tdc_360CTI__Call_Log__c
                WHERE Id IN :callLogIds
            ];
            CRM_CallLogTriggerHandler.processCallLogsForCases(callLogRows);
        } catch (Exception error) {
            if (isUnableToLockRow(error) && lockRetryCount < MAX_LOCK_RETRIES) {
                System.enqueueJob(new CRM_CallLogCaseQueueable(callLogIds, lockRetryCount + 1));
                return;
            }
            if (isUnableToLockRow(error)) {
                logLockFailure(error);
                return;
            }
            throw error;
        }
    }

    private static Boolean isUnableToLockRow(Exception error) {
        return error != null &&
            error.getMessage() != null &&
            error.getMessage().contains('UNABLE_TO_LOCK_ROW');
    }

    private void logLockFailure(Exception error) {
        String errorMsg =
            'CRM_CallLogCaseQueueable: Call Log lock failed after retry before IVR Case creation. ' +
            'RetryCount=' + lockRetryCount +
            ', Message=' + error.getMessage() +
            ', Type=' + error.getTypeName() +
            ', StackTrace=' + error.getStackTraceString();
        CRM_Integration_Log__c log = new CRM_Integration_Log__c(
            CRM_Flow_Name__c = CRM_Constants.VAR_CRM_CALL_LOG_CASE_INSERT,
            CRM_Description__c = errorMsg.length() > 32000 ? errorMsg.substring(0, 31999) : errorMsg
        );
        insert log;
    }
}
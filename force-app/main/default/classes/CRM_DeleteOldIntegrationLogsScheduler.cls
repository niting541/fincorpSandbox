global class CRM_DeleteOldIntegrationLogsScheduler implements Schedulable{
    
    global void execute(SchedulableContext sc) {
        Database.executeBatch(new CRM_DeleteOldIntegrationLogsBatch(), Integer.valueOf(System.Label.CRM_Integration_Log_Batch_Size));
    }
}
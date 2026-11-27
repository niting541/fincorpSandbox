global class CRM_Soa_PennyBatch_Scheduler implements Schedulable{
    global void execute(SchedulableContext sc) {
        Database.executeBatch(new CRM_Soa_PennyRetryBatch(), 10);
    }

}
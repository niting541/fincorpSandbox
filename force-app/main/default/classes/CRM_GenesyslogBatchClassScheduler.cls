global class CRM_GenesyslogBatchClassScheduler implements Schedulable{
    global void execute(SchedulableContext SC) {
        CRM_GenesyslogBatchClass genesysLog = new CRM_GenesyslogBatchClass();
        Database.executeBatch(genesysLog,Integer.ValueOf(Label.CRM_Batch_Size));
    }
}
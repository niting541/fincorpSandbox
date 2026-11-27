global class CRM_SMSHistoryWhatsApp_Scheduler implements Schedulable {
    global void execute(SchedulableContext SC) {
        
        List<AsyncApexJob> jobs = new List<AsyncApexJob>();
        CRM_Schedular_CustomSetting__c scheduleSetting = CRM_Schedular_CustomSetting__c.getInstance('WhatsApp Schedular');
        if(scheduleSetting!=null && scheduleSetting.ScheduledTime__c != null && scheduleSetting.SchedularRecords__c != null ){
    jobs = [select id from AsyncApexJob where status IN ('Processing' , 'Holding' , 'Queued' , 'Preparing' ) AND ApexClass.Name = 'CRM_SMSHistoryWhatsApp_Batch' AND JobType ='BatchApex'];
    CRM_SMSHistoryWhatsApp_Batch  whatsAppBatch=new CRM_SMSHistoryWhatsApp_Batch();
        if(jobs == null  || jobs.size() == 0){
        ID batchprocessid = Database.executeBatch(whatsAppBatch, Integer.valueOf(scheduleSetting.SchedularRecords__c));
            }
        }
    }
}
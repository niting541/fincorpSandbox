global class CRM_SMSHistoryWhatsApp_TimeScheduler implements Schedulable {
    global void execute(SchedulableContext SC) {
       List<AsyncApexJob> jobs = new List<AsyncApexJob>();
       CRM_Schedular_CustomSetting__c scheduleSetting = CRM_Schedular_CustomSetting__c.getInstance('WhatsApp Schedular');
       if(scheduleSetting!=null && scheduleSetting.ScheduledTime__c != null && scheduleSetting.SchedularRecords__c != null ){
           jobs = [select id from AsyncApexJob where status IN ('Processing' , 'Holding' , 'Queued' , 'Preparing' ) AND ApexClass.Name IN ( 'CRM_SMSHistoryWhatsApp_Batch' , 'CRM_SMSHistoryWhatsApp_Scheduler' ) AND JobType IN  ('BatchApex' , 'ScheduledApex' ) ];
           CRM_SMSHistoryWhatsApp_Scheduler  whatsAppScheduler=new CRM_SMSHistoryWhatsApp_Scheduler();
           if(jobs == null  || jobs.size() == 0){
               whatsAppScheduler.execute(null);
           }
       }
    }
}
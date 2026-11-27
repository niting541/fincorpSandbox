@isTest
public class CRM_SMSHistoryWhatsApp_Batch_Test {
    
    @isTest
    static void testme(){
        CRM_GenericConfiguration__c genericConfig = New CRM_GenericConfiguration__c();
        genericConfig.Name='CRM_Retry_Limit_In_Days';
        genericConfig.Value__c='5';
        insert genericConfig;
        Integer retryLimitDays = Integer.valueOf(genericConfig.value__c);
 
         Case cases = new Case();
         cases.CRM_Document_Public_Url__c ='https://tinyurl.com/2zlslhho';
        cases.CRM_Problem_Description__c ='CRM_SMSHistoryWhatsApp_Batch_Test_TestClass';
         insert cases;
        
        tdc_tsw__Message__c TestSmsHistory = New tdc_tsw__Message__c();
        TestSmsHistory.tdc_tsw__Status__c = 'Failed';
        TestSmsHistory.tdc_tsw__Channel__c = 'WhatsApp';
        TestSmsHistory.tdc_tsw__Message_Text_New__c = 'Dear Customer, please click on link https://tinyurl.com/2ow2c8s4 to download Statement of Account Required for your LAN # WARTWL00100000263316. Hero FinCorp	';
        TestSmsHistory.tdc_tsw__ToNumber__c = '9911593828';
        TestSmsHistory.tdc_tsw__Case__c= cases.id;
        insert TestSmsHistory;
        
        CRM_Schedular_CustomSetting__c scheduleSetting = new CRM_Schedular_CustomSetting__c();
        scheduleSetting.ScheduledTime__c = 2; 
        scheduleSetting.SchedularRecords__c = 10;
        scheduleSetting.Name = 'WhatsApp Schedular';
        insert scheduleSetting; 
        
         Test.startTest();
        CRM_SMSHistoryWhatsApp_Batch ba= new CRM_SMSHistoryWhatsApp_Batch();
        Id jobid= Database.executeBatch(ba,5);
        Test.stopTest();
        
        List<CronTrigger> jobs = [SELECT Id, CronJobDetail.Name FROM CronTrigger WHERE CronJobDetail.Name LIKE 'WhatsApp--%' Order by CreatedDate desc limit 50];
        System.assert(jobs.size() > 0, 'Scheduler job was not created.');
        for (CronTrigger job : jobs) { System.abortJob(job.Id); }
        

    }
    
    
}
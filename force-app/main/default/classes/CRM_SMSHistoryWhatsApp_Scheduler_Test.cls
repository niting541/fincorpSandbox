/*****************************************************
* Class Name : CRM_SMSHistoryWhatsApp_Scheduler_Test
* Author     : Jilan Sheik
* Description: Scheduler Test Class
* Created Date: 17/08/2023
*/
@isTest
public with sharing class CRM_SMSHistoryWhatsApp_Scheduler_Test {
    static testmethod void testExecute(){    
        Test.startTest();
        CRM_Schedular_CustomSetting__c scheduleSetting = new CRM_Schedular_CustomSetting__c(name='WhatsApp Schedular',SchedularRecords__c=10,ScheduledTime__c=10);
         insert scheduleSetting;
        
        CRM_GenericConfiguration__c genericConfig = New CRM_GenericConfiguration__c();
        genericConfig.Name='CRM_Retry_Limit_In_Days';
        genericConfig.Value__c='5';
        insert genericConfig;
        Integer retryLimitDays = Integer.valueOf(genericConfig.value__c);
        
         String str='0 00 * * * ?';
         CRM_SMSHistoryWhatsApp_Scheduler obj1=new CRM_SMSHistoryWhatsApp_Scheduler();
         System.schedule('Schedule Test WhatsApp Batch 2', str, obj1);
        CRM_SMSHistoryWhatsApp_TimeScheduler obj2=new CRM_SMSHistoryWhatsApp_TimeScheduler();
         System.schedule('Schedule Test WhatsApp Batch 3', str, obj2);
         Test.stopTest();
     }
 
}
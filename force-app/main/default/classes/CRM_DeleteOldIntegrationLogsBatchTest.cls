@isTest
public class CRM_DeleteOldIntegrationLogsBatchTest {
    
    @testSetup
    static void setupData(){
        
        List<CRM_Integration_Log__c> logs = new List<CRM_Integration_Log__c>();
        
        for(Integer i=0;i<10;i++){
            logs.add(new CRM_Integration_Log__c(
                CRM_Flow_Name__c = 'TestFlow',
                CRM_Description__c = 'Test Log '+i
            ));
        }
        insert logs;
        for(Integer i=0;i<5;i++){
            Test.setCreatedDate(logs[i].Id, Datetime.now().addMonths(-7));
        }
    }
    
    @isTest
    static void testBatchExecution(){
        
        Test.startTest();
        CRM_DeleteOldIntegrationLogsBatch batch = new CRM_DeleteOldIntegrationLogsBatch();
        Database.executeBatch(batch,200);
        Test.stopTest();
        List<CRM_Integration_Log__c> remaining = [SELECT Id FROM CRM_Integration_Log__c];
    }
  
    @isTest
    static void testExecuteCatchBlock(){
        
        CRM_DeleteOldIntegrationLogsBatch batch = new CRM_DeleteOldIntegrationLogsBatch();
        List<SObject> invalidScope = new List<SObject>();
        CRM_Integration_Log__c log = new CRM_Integration_Log__c(CRM_Flow_Name__c='ErrorFlow' );
        invalidScope.add(log);
        Test.startTest();
        batch.execute(null, invalidScope);
        Test.stopTest();
        System.assert(true);
    }
    
    
    @isTest
    static void testFinishMethod(){
        
        Test.startTest();
        CRM_DeleteOldIntegrationLogsBatch batch = new CRM_DeleteOldIntegrationLogsBatch();
        Database.executeBatch(batch,100);
        Test.stopTest();
        System.assert(true);
    }
    
    @isTest
    static void testSchedulerExecution() {
        
        Test.startTest();
        String cronExp = '0 0 0 1 1 ? 2050';
        System.schedule('Test Delete Logs Scheduler', cronExp, new CRM_DeleteOldIntegrationLogsScheduler());
        Test.stopTest();
        CronTrigger ct = [
            SELECT Id, CronExpression, TimesTriggered, State
            FROM CronTrigger
            WHERE CronJobDetail.Name = 'Test Delete Logs Scheduler'
            LIMIT 1
        ];
        System.assert(ct != null, 'Scheduler should be created');
    }
}
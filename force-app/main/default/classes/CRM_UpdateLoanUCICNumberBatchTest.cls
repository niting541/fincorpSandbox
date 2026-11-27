/*
Author : Jilan
Created On : May-22-2024
JIRA : LCPS-202
* @description: Apex Unit Test to Cover these classes CRM_UpdateLoanUCICNumberScheduler, CRM_UpdateLoanUCICNumberBatch, CRM_CustomerController.
*/
@isTest
private class CRM_UpdateLoanUCICNumberBatchTest {
    @testSetup static void setupMethod() {
        Id recId = Schema.SObjectType.Account.getRecordTypeInfosByName().get('Retail').getRecordTypeId();
        Account acc = (Account)CRM_TestDataFactory.createSObject('Account',new Map<String,Object>{
            'Description' => 'Test',
                'CRM_Is_Office_Address_Mailing__c' => true,
                'CRM_UCIC_Number__c' => '1234',
                'RecordTypeId' => recId
                });
        //Get Opportunity record from TestDataFactory class
        Opportunity opp = (Opportunity)CRM_TestDataFactory.createSObject('Opportunity',new Map<String,Object>{
            'AccountId' => acc.Id
                });
    }
    
    @isTest
    static void testScheduler() {
        Account acc = [SELECT Id, CRM_UCIC_Number__c, RecordType.DeveloperName, LastModifiedDate FROM Account Limit 1];
        acc.CRM_UCIC_Number__c = '54325';
        Update acc;
        Opportunity opp = [Select Id, Name, AccountId, Account.CRM_UCIC_Number__c,Account.RecordType.DeveloperName, CRM_UCIC_Number__c, StageName from Opportunity Limit 1];
        
        String ucicStartDate = System.label.CRM_UCIC_Start_Date;
        String ucicEndDate = System.Label.CRM_UCIC_End_Date;
        
        if( ucicStartDate != 'null' && ucicEndDate !='null' ){
            Test.startTest();
            String str='0 00 * * * ?';
            CRM_UpdateLoanUCICNumberScheduler obj1 = new CRM_UpdateLoanUCICNumberScheduler();
            System.schedule('Schedule Test UCIC Batch', str, obj1);
            Test.stopTest();
        }
        
    }
    
    @isTest
    static void testExecuteMethod() {
        Account acc = [SELECT Id, CRM_UCIC_Number__c, RecordType.DeveloperName, LastModifiedDate FROM Account Limit 1];
        acc.CRM_UCIC_Number__c = '54325';
        Update acc;
        Opportunity opp = [Select Id, Name, AccountId, Account.CRM_UCIC_Number__c,Account.RecordType.DeveloperName, CRM_UCIC_Number__c, StageName from Opportunity Limit 1];
        
        String ucicStartDate = 'null';
        String ucicEndDate = 'null';
        
        Test.startTest();
        CRM_UpdateLoanUCICNumberBatch cc = new CRM_UpdateLoanUCICNumberBatch(ucicStartDate, ucicEndDate);
        Id jobId = Database.executeBatch(cc, 20);
        Test.stopTest();
    }
    @isTest
    static void testgetIndirectLoansOfCustomer(){
        Test.startTest();
        Account acc = [Select id, CRM_UCIC_Number__c, RecordType.DeveloperName from Account Limit 1];
        Opportunity opp = [Select Id, Name, AccountId, Account.CRM_UCIC_Number__c, Account.RecordType.DeveloperName, CRM_UCIC_Number__c, StageName from Opportunity Limit 1];
        
        CRM_CustomerController.getIndirectLoansOfCustomer(acc.Id);
        CRM_CustomerController.getIndirectLoansOfCustomer(null);
        Test.stopTest();
    }    
}
/* 
Author : Rajesh sahu   
Created On : 11/07/2023
JIRA US : 
Purpose : 
Dependent Test Class : CRM_CreateLoanDealerBatch
*/
@isTest
public class CRM_CreateLoanDealerBatch_Test {
    
    static  testmethod void createLoanDealerRecords(){
        Account acc = (Account)CRM_TestDataFactory.createSObject('Account',new Map<String,Object>{
            'Description' => 'Test',
                'CRM_Is_Office_Address_Mailing__c' => true
                });
        
        //Get Opportunity record from TestDataFactory class
        Opportunity opp = (Opportunity)CRM_TestDataFactory.createSObject('Opportunity',new Map<String,Object>{
            'AccountId' => acc.Id,
                'CRM_LAN_Loan_Account_No__c' => 'TS1546',
                'CRM_LMS_ApplicationId__c' => '1546'
                });
        CRM_Staging_Dealer_Detail__c dealer = (CRM_Staging_Dealer_Detail__c)CRM_TestDataFactory.createSObject('CRM_Staging_Dealer_Detail__c',new Map<String,Object>{
            'Name' => 'Test name',
                'CRM_Dealer_Description__c'=>'testing', 
                'CRM_Lan_No__c'=>'1546'
                });
         CRM_Staging_Dealer_Detail__c dealer2 = (CRM_Staging_Dealer_Detail__c)CRM_TestDataFactory.createSObject('CRM_Staging_Dealer_Detail__c',new Map<String,Object>{
            'Name' => 'Test name',
                'CRM_Dealer_Description__c'=>'testing', 
                'CRM_Lan_No__c'=>'1234'
                });
        Test.startTest();
        database.executeBatch(new CRM_CreateLoanDealerBatch(), 200);
        Test.stopTest();
        
    }
}
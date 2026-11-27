/* 
Author : Rajesh sahu   
Created On : 11/07/2023
JIRA US : 
Purpose : 
Dependent Test Class : CRM_DeleteCustomerBatchScheduleTest
*/
@isTest
public class CRM_DeleteCustomerBatchScheduleTest {
    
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
        CRM_Customer_Staging__c cstmr = (CRM_Customer_Staging__c)CRM_TestDataFactory.createSObject('CRM_Customer_Staging__c',new Map<String,Object>{
            	'Name' => 'Test name',
                'CRM_Is_Upsert__c'=>true
                });
        CRM_Loan_Staging__c loanStg = (CRM_Loan_Staging__c)CRM_TestDataFactory.createSObject('CRM_Loan_Staging__c',new Map<String,Object>{
            	'Name' => 'Test name',
                'CRM_Is_Upsert__c'=>true
                });
        CRM_Customer_Loan_Relationship_Staging__c loanResStg = (CRM_Customer_Loan_Relationship_Staging__c)CRM_TestDataFactory.createSObject('CRM_Customer_Loan_Relationship_Staging__c',new Map<String,Object>{
            	'Name' => 'Test name',
                'CRM_Is_Upsert__c'=>true
                });
        CRM_Staging_Dealer_Detail__c dealer = (CRM_Staging_Dealer_Detail__c)CRM_TestDataFactory.createSObject('CRM_Staging_Dealer_Detail__c',new Map<String,Object>{
            'Name' => 'Test name',
                'CRM_Dealer_Description__c'=>'testing', 
                'CRM_Lan_No__c'=>'1546',
                'CRM_Is_Upsert__c'=>true
                });
         CRM_Staging_Dealer_Detail__c dealer2 = (CRM_Staging_Dealer_Detail__c)CRM_TestDataFactory.createSObject('CRM_Staging_Dealer_Detail__c',new Map<String,Object>{
            'Name' => 'Test name',
                'CRM_Dealer_Description__c'=>'testing', 
                'CRM_Lan_No__c'=>'1234',
                'CRM_Is_Upsert__c'=>true
                });
        Test.startTest();
        	CRM_DeleteCustomerBatchSchedule sch = new CRM_DeleteCustomerBatchSchedule();
        	sch.execute(null);
        Test.stopTest();
        
    }
}
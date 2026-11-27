/*
Class Name          :   CRM_LoanCustomerDealandRelBatch_Test 
Created By          :   Birlasoft(Rajesh)
Creation date       :   27/07/2023 
Dependent Test Class : CRM_DeleteCustomerBatch , CRM_DeleteLoanBatch , CRM_DeleteCustomerLoanRelationBatch , CRM_DeleteLoanDealerBatch
*/
@isTest
public class CRM_LoanCustomerDealandRelBatch_Test {
    static  testmethod void LoanandCustomerStagingMapCheck(){
        CRM_Customer_Staging__c cusStaging = (CRM_Customer_Staging__c)CRM_TestDataFactory.createSObject('CRM_Customer_Staging__c',new Map<String,Object>{
            'CRM_CUSTOMER_First_NAME__c' => 'Test',
                'CRM_CUSTOMER_LAST_NAME__c' => 'Test',
                'CRM_INDV_CORP_FLAG__c' => 'I',
                'CRM_Customer_Id__c' => 'Test-12345',
                'CRM_Is_Upsert__c' => true
                });
        
         CRM_Loan_Staging__c loanStaging = (CRM_Loan_Staging__c)CRM_TestDataFactory.createSObject('CRM_Loan_Staging__c',new Map<String,Object>{
            'CRM_App_Id__c' => 'Test',
                'CRM_CustomerId__c' => 'Test-12345',
                'CRM_Customer_Type__c' => 'Retail',
                'CRM_Is_Upsert__c' => true
                });
        
        CRM_Customer_Loan_Relationship_Staging__c relationshipStaging = (CRM_Customer_Loan_Relationship_Staging__c)CRM_TestDataFactory.createSObject('CRM_Customer_Loan_Relationship_Staging__c',new Map<String,Object>{
            'CRM_Customer_Id__c	' => 'Test-12345',
                'CRM_LMS_Application_ID__c	' => 'Test',
                'CRM_Relationship_Type__c' => 'Guarantor',
                'CRM_Is_Upsert__c' => true
                });
        
        CRM_Staging_Dealer_Detail__c dealer2 = (CRM_Staging_Dealer_Detail__c)CRM_TestDataFactory.createSObject('CRM_Staging_Dealer_Detail__c',new Map<String,Object>{
            'Name' => 'Test name',
                'CRM_Dealer_Description__c'=>'testing',
                'CRM_Is_Upsert__c' => true
                });
        
        Test.startTest();
        CRM_DeleteCustomerBatchSchedule schCls = new CRM_DeleteCustomerBatchSchedule();
        String sch = '0 0 23 * * ?'; 
        system.schedule('Test schCls Check', sch, schCls);
        Test.stopTest();
        
    }
}
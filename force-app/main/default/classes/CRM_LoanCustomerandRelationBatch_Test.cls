/* 
Author : Ritesh Jaiswal    
Created On :
JIRA US : 
Purpose : 
Dependent Test Class : 
*/
@isTest
public class CRM_LoanCustomerandRelationBatch_Test {
    static  testmethod void LoanandCustomerStagingMapCheck()
    {
        CRM_Customer_Staging__c cusStaging = (CRM_Customer_Staging__c)CRM_TestDataFactory.createSObject('CRM_Customer_Staging__c',new Map<String,Object>{
            'CRM_CUSTOMER_First_NAME__c' => 'Test',
                'CRM_CUSTOMER_LAST_NAME__c' => 'Test',
                'CRM_INDV_CORP_FLAG__c' => 'I',
                'CRM_Customer_Id__c' => 'Test-12345',
               'CRM_Custadr3_Mailing_Address_Flag__c'=>true,
                'CRM_Custadr2_Mailing_Address_Flag__c'=>false,
               'CRM_Custadr1_Mailing_Address_Flag__c' =>false
                });
         CRM_Customer_Staging__c cusStaging2 = (CRM_Customer_Staging__c)CRM_TestDataFactory.createSObject('CRM_Customer_Staging__c',new Map<String,Object>{
            'CRM_CUSTOMER_First_NAME__c' => 'Test1',
                'CRM_CUSTOMER_LAST_NAME__c' => 'Test1',
                'CRM_INDV_CORP_FLAG__c' => 'I',
                'CRM_Customer_Id__c' => 'Test-123456',
               'CRM_Custadr3_Mailing_Address_Flag__c'=>false,
                'CRM_Custadr2_Mailing_Address_Flag__c'=>true,
               'CRM_Custadr1_Mailing_Address_Flag__c' =>true
                });
        CRM_Customer_Staging__c cusStaging3 = (CRM_Customer_Staging__c)CRM_TestDataFactory.createSObject('CRM_Customer_Staging__c',new Map<String,Object>{
            'CRM_CUSTOMER_First_NAME__c' => 'Test1',
                'CRM_CUSTOMER_LAST_NAME__c' => 'Test1',
                'CRM_INDV_CORP_FLAG__c' => 'I',
                'CRM_Customer_Id__c' => 'Test-123456'
                });
        
         CRM_Loan_Staging__c loanStaging = (CRM_Loan_Staging__c)CRM_TestDataFactory.createSObject('CRM_Loan_Staging__c',new Map<String,Object>{
            'CRM_App_Id__c' => 'Test',
                'CRM_CustomerId__c' => 'Test-12345',
                'CRM_Customer_Type__c' => 'Retail'
                });
        
        CRM_Customer_Loan_Relationship_Staging__c relationshipStaging = (CRM_Customer_Loan_Relationship_Staging__c)CRM_TestDataFactory.createSObject('CRM_Customer_Loan_Relationship_Staging__c',new Map<String,Object>{
            'CRM_Customer_Id__c	' => 'Test-12345',
                'CRM_LMS_Application_ID__c	' => 'Test',
                'CRM_Relationship_Type__c' => 'Guarantor'
                });
        
        
        Test.startTest();
        CRM_CreateCustomerBatch obj = new CRM_CreateCustomerBatch();
        CRM_CreateCustomerBatchSchedule schCls = new CRM_CreateCustomerBatchSchedule();
        String sch = '0 0 23 * * ?'; 
        system.schedule('Test schCls Check', sch, schCls); 
        DataBase.executeBatch(obj);
        Test.stopTest();
        
    }
}
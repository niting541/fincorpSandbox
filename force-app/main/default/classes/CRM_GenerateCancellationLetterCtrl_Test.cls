@isTest
public with sharing class CRM_GenerateCancellationLetterCtrl_Test {
    @testSetup static void setup() {
        Account acc = (Account)CRM_TestDataFactory.createSObject('Account',new Map<String,Object>{
            'Description' => 'Test',
                'CRM_Is_Office_Address_Mailing__c' => true,
                'RecordtypeId' => Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName().get('Retail').getRecordTypeId()
                });
        //Get Opportunity record from TestDataFactory class
        Opportunity opp = (Opportunity)CRM_TestDataFactory.createSObject('Opportunity',new Map<String,Object>{
            'AccountId' => acc.Id,
                'CRM_LAN_Loan_Account_No__c' => '1546',
                'CRM_Deal_Id__c' => 'DEAL1234',
                'CRM_Product__c' => 'TWL',
                'CRM_Cancellation_Date__c' => Date.newInstance(2024, 02, 2)
                });    
    }
    public static testMethod void generateCancellationLetterApiCall1(){
        
        Account acc = [Select Id, CRM_Is_Residential_Address_Mailing__c, CRM_Is_Office_Address_Mailing__c, CRM_Is_Permanent_Address_Mailing__c  from account Limit 1];      
        //Get Opportunity record from TestDataFactory class
        Opportunity opp = [SELECT Id, Name, CRM_LAN_Loan_Account_No__c, CRM_LMS_ApplicationId__c, CRM_Cancellation_Date__c FROM Opportunity where AccountId =: acc.Id LIMIT 1];
        
        ApexPages.currentPage().getParameters().put(CRM_Constants.VAR_LOANID,opp.id);
        Test.StartTest();
        CRM_GenerateCancellationLetterCtrl wc = new CRM_GenerateCancellationLetterCtrl();
        wc.callAPI();
        Test.StopTest();
    }
    public static testMethod void generateCancellationLetterApiCall2(){
        Account acc = [Select Id, CRM_Is_Office_Address_Mailing__c, CRM_Is_Residential_Address_Mailing__c, CRM_Residential_Address_Line_1__c, CRM_Residential_Address_Line_2__c, CRM_Residential_Address_Line_3__c from account Limit 1];
        acc.CRM_Is_Office_Address_Mailing__c = false;
        acc.CRM_Is_Residential_Address_Mailing__c = true;
        acc.CRM_Residential_Address_Line_1__c = 'testing';
        acc.CRM_Residential_Address_Line_2__c = 'testing';
        acc.CRM_Residential_Address_Line_3__c = 'Testing House';
        update acc;
        
        //Get Opportunity record from TestDataFactory class
        Opportunity opp = [SELECT Id, CRM_Disbursal_Date__c, CRM_Cancellation_Date__c, CRM_State__c, CRM_Product__c, CRM_Product_External_ID__c, CRM_LMS_ApplicationId__c, CRM_LAN_Loan_Account_No__c, Account.Name, AccountId, Account.Phone, 
                           Account.CRM_Is_Permanent_Address_Mailing__c, Account.CRM_Permanent_Address_Line_1__c, Account.CRM_Permanent_Address_Line_2__c, Account.CRM_Permanent_Address_Line_3__c, Account.BillingCity, Account.BillingState, Account.BillingPostalCode, 
                           Account.CRM_Is_Office_Address_Mailing__c, Account.CRM_Office_Address_Line_1__c, Account.CRM_Office_Address_Line_2__c, Account.CRM_Office_Address_Line_3__c, Account.PersonMailingCity, Account.PersonMailingPostalCode, Account.PersonMailingState, 
                           Account.CRM_Is_Residential_Address_Mailing__c, Account.CRM_Residential_Address_Line_1__c, Account.CRM_Residential_Address_Line_2__c, Account.CRM_Residential_Address_Line_3__c, Account.ShippingCity, Account.ShippingPostalCode, Account.ShippingState 
                           FROM Opportunity WHERE AccountId =: acc.Id LIMIT 1];
        
        ApexPages.currentPage().getParameters().put(CRM_Constants.VAR_LOANID,opp.id);
        Test.StartTest();
        CRM_GenerateCancellationLetterCtrl wc = new CRM_GenerateCancellationLetterCtrl();
        wc.callAPI();
        Test.StopTest();
    }
    public static testMethod void generateCancellationLetterApiCall3(){
        
        Account acc = [Select Id,CRM_Is_Office_Address_Mailing__c, CRM_Is_Permanent_Address_Mailing__c, CRM_Permanent_Address_Line_1__c, CRM_Permanent_Address_Line_2__c, CRM_Permanent_Address_Line_3__c From account Limit 1];
        acc.CRM_Is_Office_Address_Mailing__c = false;
        acc.CRM_Is_Permanent_Address_Mailing__c = true;
        acc.CRM_Permanent_Address_Line_1__c = 'Testing House';
        acc.CRM_Permanent_Address_Line_2__c = 'testing';
        acc.CRM_Permanent_Address_Line_3__c = 'testing';
        update acc;
        //Get Opportunity record from TestDataFactory class
        Opportunity opp = [SELECT Id, CRM_Disbursal_Date__c, CRM_Cancellation_Date__c, CRM_State__c, CRM_Product__c, CRM_Product_External_ID__c, CRM_LMS_ApplicationId__c, CRM_LAN_Loan_Account_No__c, Account.Name, AccountId, Account.Phone, 
                           Account.CRM_Is_Permanent_Address_Mailing__c, Account.CRM_Permanent_Address_Line_1__c, Account.CRM_Permanent_Address_Line_2__c, Account.CRM_Permanent_Address_Line_3__c, Account.BillingCity, Account.BillingState, Account.BillingPostalCode, 
                           Account.CRM_Is_Office_Address_Mailing__c, Account.CRM_Office_Address_Line_1__c, Account.CRM_Office_Address_Line_2__c, Account.CRM_Office_Address_Line_3__c, Account.PersonMailingCity, Account.PersonMailingPostalCode, Account.PersonMailingState, 
                           Account.CRM_Is_Residential_Address_Mailing__c, Account.CRM_Residential_Address_Line_1__c, Account.CRM_Residential_Address_Line_2__c, Account.CRM_Residential_Address_Line_3__c, Account.ShippingCity, Account.ShippingPostalCode, Account.ShippingState 
                           FROM Opportunity WHERE AccountId =: acc.Id LIMIT 1];
          
        ApexPages.currentPage().getParameters().put(CRM_Constants.VAR_LOANID,opp.id);
        Test.StartTest();
        CRM_GenerateCancellationLetterCtrl wc = new CRM_GenerateCancellationLetterCtrl();
        wc.callAPI();
        Test.StopTest();
    }
}
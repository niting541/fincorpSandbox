/* 
Author : Rajesh sahu   
Created On : 05/07/2023
JIRA US : 
Purpose : 
Dependent Test Class : CRM_GenerateTaxInvoiceCtrl
*/
@isTest
public class CRM_GenerateTaxInvoiceCtrl_Test {
    static testMethod void GenerateTaxInvoiceApiCall(){
        CRM_TestDataFactory.loadAllBaseData();
        //Get Opportunity record from TestDataFactory class
        Opportunity opp = [SELECT Id,Name, CRM_LAN_Loan_Account_No__c, CRM_LMS_ApplicationId__c FROM Opportunity  LIMIT 1];  
        
        ApexPages.currentPage().getParameters().put(CRM_Constants.VAR_LOANID,opp.id);
        ApexPages.currentPage().getParameters().put(CRM_Constants.VAR_STARTDATE,'2015-12-31');
        ApexPages.currentPage().getParameters().put(CRM_Constants.VAR_ENDDATE,'2023-12-31');
        Test.StartTest();
        CRM_GenerateTaxInvoiceCtrl wc=new CRM_GenerateTaxInvoiceCtrl();
        wc.callAPI();
        Test.StopTest();
    }
}
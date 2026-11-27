@isTest
public class CRM_GenerateClosureLetterCtrl_Test {
    public static testMethod void generateClosureLetterApiCall1(){
        CRM_TestDataFactory.loadAllBaseData();
        //Get Opportunity record from TestDataFactory class
        Opportunity opp = [SELECT Id,Name, CRM_LAN_Loan_Account_No__c, CRM_LMS_ApplicationId__c FROM Opportunity  LIMIT 1];  
        
        ApexPages.currentPage().getParameters().put(CRM_Constants.VAR_LOANID,opp.id);
        Test.StartTest();
        CRM_GenerateClosureLetterCtrl wc=new CRM_GenerateClosureLetterCtrl();
        wc.callAPI();
        Test.StopTest();
    }
    public static testMethod void generateClosureLetterApiCall2(){
        CRM_TestDataFactory.loadAllBaseData();
        //Get Account record from TestDataFactory class
        Account acc = [SELECT Id FROM Account LIMIT 1];
        acc.CRM_Is_Permanent_Address_Mailing__c=true;
        acc.CRM_Is_Office_Address_Mailing__c=false;
        update acc;
        //Get Opportunity record from TestDataFactory class
        Opportunity opp = [SELECT Id,Name, CRM_LAN_Loan_Account_No__c, CRM_LMS_ApplicationId__c FROM Opportunity  LIMIT 1];  
        
        ApexPages.currentPage().getParameters().put(CRM_Constants.VAR_LOANID,opp.id);
        Test.StartTest();
        CRM_GenerateClosureLetterCtrl wc=new CRM_GenerateClosureLetterCtrl();
        wc.callAPI();
        Test.StopTest();
    }
    public static testMethod void generateClosureLetterApiCall3(){
        CRM_TestDataFactory.loadAllBaseData();
        //Get Account record from TestDataFactory class
        Account acc = [SELECT Id FROM Account LIMIT 1];
        acc.CRM_Is_Residential_Address_Mailing__c=true;
        acc.CRM_Is_Office_Address_Mailing__c=false;
        update acc;
        //Get Opportunity record from TestDataFactory class
        Opportunity opp = [SELECT Id,Name, CRM_LAN_Loan_Account_No__c, CRM_LMS_ApplicationId__c FROM Opportunity  LIMIT 1];  
        
        ApexPages.currentPage().getParameters().put(CRM_Constants.VAR_LOANID,opp.id);
        Test.StartTest();
        CRM_GenerateClosureLetterCtrl wc=new CRM_GenerateClosureLetterCtrl();
        wc.callAPI();
        Test.StopTest();
    }
}
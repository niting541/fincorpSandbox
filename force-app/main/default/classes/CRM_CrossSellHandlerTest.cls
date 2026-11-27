@isTest
public class CRM_CrossSellHandlerTest {
    
    @testsetup
    static void testrecords(){
        CRM_TestDataFactory.crosssellrec1();
    }
    @isTest
    static void checkIfCrossSellAvailableTest(){
        Test.setMock(HttpCalloutMock.class, new CRM_CaseDetailsTestMock());
        Test.startTest();
        List<Opportunity> opp = [SELECT Id, CRM_LMS_ApplicationId__c, CRM_LAN_Loan_Account_No__c, CRM_Product_External_ID__c, CRM_Loan_Status__c, CRM_Disbursal_Date__c, CRM_Deal_Id__c, CRM_Loan_Maturity_Date__c, Amount, StageName, CloseDate FROM Opportunity];
        CRM_Cross_Sell__c crosssell = [SELECT Id, CRM_LPL_Eligible_Status__c, CRM_Customer_Response__c,  CRM_Loan_Opportunity__c, CRM_Loan_Opportunity__r.AccountId, CRM_Customer__c FROM CRM_Cross_Sell__c LIMIT 1];
     	CRM_CrossSellHandler.checkIfCrossSellAvailable(opp[0].Id);
        Test.stopTest();
    }
    @isTest
    static void submitCrossSellStatusTest(){
        Test.setMock(HttpCalloutMock.class, new CRM_CaseDetailsTestMock());
        Test.startTest();
        List<Opportunity> opp = [SELECT Id, CRM_LMS_ApplicationId__c, CRM_LAN_Loan_Account_No__c, CRM_Product_External_ID__c, CRM_Loan_Status__c, CRM_Disbursal_Date__c, CRM_Deal_Id__c, CRM_Loan_Maturity_Date__c, Amount, StageName, CloseDate FROM Opportunity];
        CRM_Cross_Sell__c crosssell = [SELECT Id, CRM_LPL_Eligible_Status__c, CRM_Customer_Response__c, CRM_Loan_Opportunity__c, CRM_Loan_Opportunity__r.AccountId, CRM_Customer__c FROM CRM_Cross_Sell__c LIMIT 1];
     	CRM_CrossSellHandler.submitCrossSellStatus(opp[0].Id, 'Pitched and Interested', 'remarkInput Test');
        Test.stopTest();
    }
}
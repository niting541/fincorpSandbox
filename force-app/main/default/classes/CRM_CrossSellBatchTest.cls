@isTest
public class CRM_CrossSellBatchTest {
    
    @testsetup
    static void testrecords(){
        CRM_TestDataFactory.accountrec();
        CRM_TestDataFactory.opportunityrec();
        CRM_TestDataFactory.crosssellrec1();
    }
    
    //below method is for crm_crosssellbatch main class and crm_calloututil class methods
    @isTest
    static void testScheduler(){
        Test.setMock(HttpCalloutMock.class, new CRM_CaseDetailsTestMock());
        Test.startTest();
        CRM_TestDataFactory.loadAllBaseData();
        CRM_CrossSellBatchScheduler sh1 = new CRM_CrossSellBatchScheduler();
        String sch = '0 0 23 * * ?'; 
        System.schedule('Test Territory Check', sch, sh1); 
        Test.stopTest();
    }
    //below method is for crm_calloututil class pending methods
    @isTest
    static void testPatchCrossSellData() {
       	Test.startTest();
        CRM_WebService__mdt apiDetails = CRM_WebService__mdt.getInstance('CRM_Cross_Sell_LPL_Data_Sync_Config');
        String testEndPointURL = 'https://hfclretail--fullcopy.sandbox.my.salesforce.com/services/oauth2/token';//Change for Prod
        String testAuthorizationHeader = 'Bearer';
        HttpRequest result = CRM_CalloutUtil.patchCrossSellData(apiDetails, testEndPointURL, testAuthorizationHeader);
        Test.stopTest();
    }
    //below method is for crm_crosssellutil class and methods
    @isTest
    static void patch(){
        Test.startTest();
        Opportunity opp = [SELECT Id, CRM_LMS_ApplicationId__c, CRM_LAN_Loan_Account_No__c, CRM_Product_External_ID__c, CRM_Loan_Status__c, CRM_Disbursal_Date__c, CRM_Deal_Id__c, CRM_Loan_Maturity_Date__c, Amount, StageName, CloseDate, Opportunity.AccountId FROM Opportunity LIMIT 1];
        Map<String, Object> testData = new Map<String, Object>();
        testData.put('Agency__c','OFFSHOOT');
        CRM_Cross_Sell__c crossSellData = CRM_CrossSellUtil.prepareDataMapping(testData, opp);
        Test.stopTest();
    }
    //below method is for crm_crosssellutil class and methods
    @isTest
    static void patchtest(){
        Test.setMock(HttpCalloutMock.class, new CRM_CaseDetailsTestMock());
        Test.startTest();
 		List<Opportunity> opp = [SELECT Id, CRM_LMS_ApplicationId__c, CRM_LAN_Loan_Account_No__c, CRM_Product_External_ID__c, CRM_Loan_Status__c, CRM_Disbursal_Date__c, CRM_Deal_Id__c, CRM_Loan_Maturity_Date__c, Amount, StageName, CloseDate FROM Opportunity];
        CRM_CrossSellUtil.crossSellStatusWrapper abc =new CRM_CrossSellUtil.crossSellStatusWrapper();
        abc.caseRecId='abcs';
        abc.crossSellRecId='edwefwef';
       
        Account abb = [SELECT Id, Name, CRM_Gender__c, PersonEmail, Type, CRM_Permanent_Address_Line_1__c, CRM_Permanent_Address_Line_2__c, CRM_Permanent_Phone__c FROM Account LIMIT 1];
		CRM_CrossSellUtil.crossSellInitWrapper def = new CRM_CrossSellUtil.crossSellInitWrapper();
        def.status='wefefwef';
        
        CRM_Cross_Sell__c crosssell = [SELECT Id, CRM_LPL_Eligible_Status__c, CRM_Customer_Response__c, CRM_Loan_Opportunity__c, CRM_Customer__c FROM CRM_Cross_Sell__c LIMIT 1];
     	def.crossSellRec=crosssell;        
        Map<String,CRM_Cross_Sell_Config__mdt> crossSelll = new Map<String,CRM_Cross_Sell_Config__mdt>();        
        def.crossSellMetadataMap=crossSelll;
        
        String lastRecId='abcdcefe';
        String getAllActiveCrossSell='wefwefwef';
        CRM_WebService__mdt crossSellDataConfig;
     	CRM_CrossSellUtil.productwrapper wrapper = new CRM_CrossSellUtil.productwrapper(lastRecId, crossSellDataConfig, getAllActiveCrossSell);   
        Test.stopTest();
    }
    @isTest
    static void patchTestMethod(){
        Test.startTest();
        List<CRM_Integration_Log__c> log = [SELECT Id, CRM_Description__c, CRM_Flow_Name__c, CRM_API_Parameters__c  FROM CRM_Integration_Log__c];
        CRM_Integration_Log__c logs = new CRM_Integration_Log__c();
        logs.CRM_Description__c	='{"error_Code":0,"error_type":"","error_Message":"","result":"test"}';
        logs.CRM_Flow_Name__c='CRM_NOC';
        logs.CRM_API_Parameters__c='{AssetMakeModel=, ClosureLetterTemplateCode=CLOSURELETTER, CustomerID=48439864, DigitalSignFlag=Y, Disbursaldate=, DuplicateNOCFlag=N, Form35TemplateCode=, GenerateClosureLetter=Y, GenerateForm35=N, GenerateNOCForCustomer=N, ...}';
        log.add(logs);
        insert log;
        list<CRM_Integration_Log__c> log1 = [SELECT Id, CRM_Description__c, CRM_Flow_Name__c, CRM_API_Parameters__c  FROM CRM_Integration_Log__c WHERE Id IN :log];
        Test.stopTest();
    }}
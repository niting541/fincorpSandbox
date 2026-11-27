@isTest
public class CRM_ELM_Data_Sync_Batch_Test {
    
    // Mock HTTP Response for ELM Token Request and POST Request
    public class MockHttpResponseGenerator implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HTTPResponse res = new HTTPResponse();
            if (req.getEndpoint().contains('token')) {
                res.setStatusCode(200);
                res.setBody('{"access_token": "mock_token"}');
            }else{
                res.setStatusCode(200);
                res.setBody('{"data": { }, "SuccessfulUpdates": { }, "FailedUpdates": {} }');
            }
            return res;
        }
    }
    
    @isTest
    public static void testBatchProcess() {
         DateTime tokenInitTime=System.NOW();
        // Setup test data
        Account account = new Account(
            Name = 'Test Account',
            Phone = '1234567890',
            CRM_Is_Permanent_Address_Mailing__c = true,
            CRM_Permanent_Address_Line_1__c = '123 Main St',
            CRM_Permanent_Address_Line_2__c = 'Apt 4B',
            CRM_Permanent_Address_Line_3__c = 'Some District',
            CRM_Permanent_Address_Line_4__c = 'Some State',
            BillingCity = 'Test City',
            BillingState = 'Test State',
            BillingPostalCode = '12345'
        );
        insert account;
        
        Opportunity opp=new Opportunity();
        opp.CRM_LMS_ApplicationId__c='2037135';
        opp.CRM_LAN_Loan_Account_No__c='6249203';
        opp.CRM_Product_External_ID__c='TWL';
        opp.CRM_Loan_Status__c='Active';
        opp.CRM_Disbursal_Date__c=Date.today();
        opp.CRM_Deal_Id__c='DEAL1234';
        opp.CRM_Loan_Maturity_Date__c=Date.newInstance(2025,07,20);
        opp.Amount=1000;
        opp.StageName='Closed Won';
        opp.CloseDate=Date.newInstance(2023,07,20);
        opp.AccountId = account.Id;
        insert opp;
        
        
        List<CRM_Cross_Sell__c> elmData = new List<CRM_Cross_Sell__c> ();
        CRM_Cross_Sell__c crosssell = new CRM_Cross_Sell__c();
        //crosssell.Name='Test Data for Demo 1';
        crosssell.CRM_Expiry_Date__c = System.Today() + 3;
        crosssell.CRM_LPL_Eligible_Status__c='Eligible';
        crosssell.CRM_Customer_Response__c='Interested';
        crosssell.CRM_Loan_Opportunity__c=opp.Id;
        crosssell.CRM_Customer__c=account.Id;
       // crosssell.CRM_Cross_Sell_Status__c = 'Pitched and Interested';
        crosssell.CRM_ELM_Upload_Status__c = False;
        insert crosssell;
        crosssell.CRM_Cross_Sell_Status__c = 'Pitched and Not Interested';
        update crosssell;
        elmData.add(crosssell);
        CRM_Cross_Sell__c crosssell1 = new CRM_Cross_Sell__c();
        //crosssell.Name='Test Data for Demo 1';
        crosssell1.CRM_Expiry_Date__c = System.Today() + 3;
        crosssell1.CRM_LPL_Eligible_Status__c='Eligible';
        crosssell1.CRM_Customer_Response__c='Interested';
        crosssell1.CRM_Loan_Opportunity__c=opp.Id;
        crosssell1.CRM_Customer__c=account.Id;
        crosssell1.CRM_Cross_Sell_Status__c = 'Pitched and Not Interested';
        crosssell1.CRM_ELM_Upload_Status__c = False;
        insert crosssell1;
        crosssell1.CRM_Cross_Sell_Status__c = 'Pitched and Interested';
        update crosssell1;
        elmData.add(crosssell1);
        
        // Setup test data for the case
        Case caseRec = new Case();
        caseRec.CRM_Query_Descriptions__c='Charge Related Information';
        caseRec.CRM_Sub_Query_Descriptions__c='Lead LPL';
        caseRec.Subject = 'Om Test';
        caseRec.AccountId = account.Id;
        caseRec.Status ='New';
        caseRec.Priority = 'Medium';
        caseRec.Origin = 'Email';
        caseRec.CRM_Source__c='Customer';
        caseRec.CRM_App_Id__c=opp.Id;
        caseRec.CreatedDate=system.now();
        caseRec.CRM_Cross_Sell__c=elmData[1].id;
        insert caseRec;
        
        // Simulate the CRM_CalloutUtil methods
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator());
        Test.startTest();
        CRM_ELM_Data_Sync_Batch obj = new CRM_ELM_Data_Sync_Batch();
        String sch = '0 0 23 * * ?'; 
        system.schedule('Test schCls Check', sch, obj); 
        DataBase.executeBatch(obj);
        Test.stopTest();
    }
}
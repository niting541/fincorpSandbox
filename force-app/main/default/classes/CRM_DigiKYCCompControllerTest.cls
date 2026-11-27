@isTest
public class CRM_DigiKYCCompControllerTest {
    @isTest
    static void testDigiKYCMethod_Success() {
        id recId = Schema.SObjectType.Account.getRecordTypeInfosByName().get('Person Account').getRecordTypeId();
        Account acc = (Account) CRM_TestDataFactory.createSObject('Account', new Map < String, Object > {
            'Description' => 'Test',
                'CRM_Is_Office_Address_Mailing__c' => true,
                'RecordTypeId' => recId 
                });
        
        //Get Opportunity record from TestDataFactory class
        Opportunity opp = (Opportunity) CRM_TestDataFactory.createSObject('Opportunity', new Map < String, Object > {
            'AccountId' => acc.Id,
                'CRM_LAN_Loan_Account_No__c' => '1546',
                'CRM_Product__c' => 'PDM',
                'CRM_LMS_ApplicationId__c' => '2111202329'
                });
        id recTypeId =  Schema.SObjectType.Case.getRecordTypeInfosByName().get('Retail').getRecordTypeId();
        Case cs = new Case(CRM_Query_Descriptions__c = 'Contact Details Updation', CRM_Sub_Query_Descriptions__c = 'Email Updation',
                           CRM_Query_Type__c = 'Request', Origin = 'Walk-in', CRM_Source__c = 'Customer', AccountId = acc.id,
                           CRM_App_Id__c = opp.id , CRM_Problem_Description__c = 'fffffffffffffffffffffffffffff',SuppliedEmail ='akhil7095453602@gmail.com.invalid',
                           CRM_Auto_Closure__c = true, CRM_Resolution_Type__c = 'Non-FTR',CRM_Action_Status__c = 'Create Task',
                           Status = 'Working', CRM_Manual_Task__c = false,RecordTypeId = recTypeId,CRM_Case_Action__c = 'Create Task',CRM_Email__c = 'manjeets@birla.com.invalid'
                           ,CRM_Is_Open_Task__c = false);
        
        insert cs;
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(200, '{"status":"success", "result": "http://KycProcessDummyLink.com"}'));
        Test.startTest();
        List<CRM_DIGIKYCCompController.KycRequest> requests = new List<CRM_DIGIKYCCompController.KycRequest>();
        CRM_DIGIKYCCompController.KycRequest req = new CRM_DIGIKYCCompController.KycRequest();
        
        req.mobile = '1234567890';
        req.name = 'John Doe';
        req.applicationId = 'app123';
        req.workflowId = 'workflow456';
        req.transactionId = 'trans789';
        req.recordId = cs.Id;
        requests.add(req);
        List<CRM_DIGIKYCCompController.ResultWrapper> results = CRM_DIGIKYCCompController.digiKYCMethod(requests);
        Test.stopTest();
        //Assert.areEqual(1, results.size(), 'results size should be 1');
        // Assert.areEqual(CRM_Constants.VAR_SUCCESS, results.get(0).status, 'results status should be SUCCESS');
    }
    
    @isTest
    static void testDigiKYCMethod_Failure() {
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(200, '{"status":"failure", "error": { "errorMessage" : "test error message"}}'));
        List<CRM_DIGIKYCCompController.KycRequest> requests = new List<CRM_DIGIKYCCompController.KycRequest>();
        
        CRM_DIGIKYCCompController.KycRequest req = new CRM_DIGIKYCCompController.KycRequest();
        req.mobile = '1234567890';
        req.name = 'John Doe';
        req.applicationId = 'app123';
        req.workflowId = 'workflow456';
        req.transactionId = 'trans789';
        requests.add(req);
        List<CRM_DIGIKYCCompController.ResultWrapper> results = CRM_DIGIKYCCompController.digiKYCMethod(requests);
        Assert.areEqual(1, results.size(), 'results size should be 1');
        Assert.areEqual(CRM_Constants.VAR_ERROR, results.get(0).status, 'results status should be error');
    }
    
    @isTest
    static void testDigiKYCMethod_Error() {
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(500, 'Internal Server Error'));
        List<CRM_DIGIKYCCompController.KycRequest> requests = new List<CRM_DIGIKYCCompController.KycRequest>();
        CRM_DIGIKYCCompController.KycRequest req = new CRM_DIGIKYCCompController.KycRequest();
        req.mobile = '1234567890';
        req.name = 'John Doe';
        req.applicationId = 'app123';
        req.workflowId = 'workflow456';
        req.transactionId = 'trans789';
        requests.add(req);
        List<CRM_DIGIKYCCompController.ResultWrapper> results = CRM_DIGIKYCCompController.digiKYCMethod(requests);
        Assert.areEqual(1, results.size(), 'results size should be 1');
        Assert.areEqual(CRM_Constants.VAR_ERROR, results.get(0).status, 'results status should be error');
    }
    
    private class MockHttpResponseGenerator implements HttpCalloutMock {
        private Integer statusCode;
        private String responseBody;
        
        MockHttpResponseGenerator(Integer statusCode, String responseBody) {
            this.statusCode = statusCode;
            this.responseBody = responseBody;
        }
        
        public HttpResponse respond(HttpRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(statusCode);
            res.setBody(responseBody);
            return res;
        }
    }
}
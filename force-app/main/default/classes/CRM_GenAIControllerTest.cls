@isTest
public class CRM_GenAIControllerTest {
    @isTest
    static void testGenAIMethod_Success() {
        id recTypeId =  Schema.SObjectType.Case.getRecordTypeInfosByName().get('Not Logged').getRecordTypeId();
        Case cs = new Case(Origin = 'Email', Status = 'New', CRM_Case_Source_Email__c = 'sejwalgeetika92@gmail.com',SuppliedEmail ='akhil7095453602@gmail.com.invalid',
                           CRM_Auto_Closure__c = true, CRM_Resolution_Type__c = 'Non-FTR',RecordTypeId = recTypeId,Subject = 'I want Soa',Description = 'Need Soa asap');
        
        insert cs;
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(200, '{"correlationId": "1ee41460-f411-11ef-85ff-005056a9ee50","status": "success","error": {"errorCode": "","errorType": "", "errorMessage": ""}}'));
        Test.startTest();
        List<CRM_GenAIController.genAIRequest> requests = new List<CRM_GenAIController.genAIRequest>();
        CRM_GenAIController.genAIRequest req = new CRM_GenAIController.genAIRequest();
        
        req.caseId = String.valueOf(cs.Id);                
        req.caseNumber = cs.CaseNumber;                    
        req.body = 'I want soa';                          
        req.fromAddresss = 'akhil7095453602@gmail.com.invalid';                   
        req.to = 'sejwalgeetika92@gmail.com';                               
        req.cc = '';                               
        req.subject = 'soa i want';                           
        req.hasAttachments = 'true';               
        req.caseSourceEmail = cs.CRM_Case_Source_Email__c;   
        requests.add(req);
        List<CRM_GenAIController.ResultWrapper> results = CRM_GenAIController.genAIMethod(requests);
        Test.stopTest();
        //Assert.areEqual(1, results.size(), 'results size should be 1');
        // Assert.areEqual(CRM_Constants.VAR_SUCCESS, results.get(0).status, 'results status should be SUCCESS');
    }
    @isTest
    static void testGenAIMethod_Failure() {
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(200, '{"correlationId": "1ee41460-f411-11ef-85ff-005056a9ee50","status": "failure","error": {"errorCode": "","errorType": "", "errorMessage": ""}}'));
        List<CRM_GenAIController.genAIRequest> requests = new List<CRM_GenAIController.genAIRequest>();
        
        CRM_GenAIController.genAIRequest req = new CRM_GenAIController.genAIRequest();
        req.caseId = 'qwertyui12345';                
        req.caseNumber = '01518504';                    
        req.body = 'I want soa';                          
        req.fromAddresss = 'akhil7095453602@gmail.com.invalid';                   
        req.to = 'sejwalgeetika92@gmail.com';                               
        req.cc = '';                               
        req.subject = 'soa i want';                           
        req.hasAttachments = 'true';               
        req.caseSourceEmail = 'sejwalgeetika92@gmail.com';   
        requests.add(req);
        List<CRM_GenAIController.ResultWrapper> results = CRM_GenAIController.genAIMethod(requests);
    }
    @isTest
    static void testGenAIMethod_Exception() {
        List<CRM_GenAIController.genAIRequest> requests = new List<CRM_GenAIController.genAIRequest>();
        CRM_GenAIController.genAIRequest req = new CRM_GenAIController.genAIRequest();
        List<CRM_GenAIController.ResultWrapper> results = CRM_GenAIController.genAIMethod(requests);
    }
    
    @isTest
    static void testStartGenAIFeedBack(){
        Account acc = (Account)CRM_TestDataFactory.createSObject('Account',new Map<String,Object>{
            'Description' => 'Test',
                'CRM_Is_Office_Address_Mailing__c' => true
                });
        Opportunity opp = (Opportunity)CRM_TestDataFactory.createSObject('Opportunity',new Map<String,Object>{
            'AccountId' => acc.Id,
                'CRM_LAN_Loan_Account_No__c' => '1546',
                'CRM_Purgingflag__c' => 'No'
                });
        id recTypeId =  Schema.SObjectType.Case.getRecordTypeInfosByName().get('Retail').getRecordTypeId();
        Case cs = new Case(Origin = 'Email', Status = 'Working', CRM_Case_Source_Email__c = 'sejwalgeetika92@gmail.com',SuppliedEmail ='akhil7095453602@gmail.com.invalid',
                           CRM_Auto_Closure__c = true, CRM_Resolution_Type__c = 'Non-FTR',RecordTypeId = recTypeId,Subject = 'I want Soa',Description = 'Need Soa asap',CRM_Query_Descriptions__c = 'Loan Details',
                           CRM_Sub_Query_Descriptions__c = 'Loan Detail Clarification',CRM_Query_Type__c = 'Enquiry',CRM_App_Id__c = opp.id,CRM_Source__c = 'Customer' );
        
        insert cs;
        cs.CRM_Query_Descriptions__c = 'Collection Related';
        cs.CRM_Sub_Query_Descriptions__c = 'Settlement Related';
        cs.CRM_Query_Type__c = 'Request';
        update cs;
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(200, '{"correlationId": "1ee41460-f411-11ef-85ff-005056a9ee50","status": "success","error": {"errorCode": "","errorType": "", "errorMessage": ""}}'));
        Test.startTest();
        Id caseId = cs.Id;
        CRM_GenAIFeedBack_Ctrl.genAIFeedBackWrapper wrapper = new CRM_GenAIFeedBack_Ctrl.genAIFeedBackWrapper();
        wrapper.recordId = caseId;
        
        List<CRM_GenAIFeedBack_Ctrl.genAIFeedBackWrapper> wrapperList = new List<CRM_GenAIFeedBack_Ctrl.genAIFeedBackWrapper>();
        wrapperList.add(wrapper);
        
        CRM_GenAIFeedBack_Ctrl.genAIFeedBack(wrapperList);
        Test.stopTest();    
    }
    
    @isTest
    static void testStartGenAIFeedBackFailure() {
        
        id recTypeId =  Schema.SObjectType.Case.getRecordTypeInfosByName().get('Retail').getRecordTypeId();
        Case cs = new Case(Origin = 'Email', Status = 'Working', CRM_Case_Source_Email__c = 'sejwalgeetika92@gmail.com',SuppliedEmail ='akhil7095453602@gmail.com.invalid',
                           CRM_Auto_Closure__c = true, CRM_Resolution_Type__c = 'Non-FTR',RecordTypeId = recTypeId,Subject = 'I want Soa',Description = 'Need Soa asap',CRM_Query_Descriptions__c = 'Loan Details',
                           CRM_Sub_Query_Descriptions__c = 'Loan Detail Clarification',CRM_Query_Type__c = 'Enquiry',CRM_Source__c = 'Customer' );
        
        insert cs;
        
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(200, '{"correlationId": "1ee41460-f411-11ef-85ff-005056a9ee50","status": "failure","error": {"errorCode": "","errorType": "", "errorMessage": ""}}'));
        Test.startTest();
        Id caseId = cs.Id;
        CRM_GenAIFeedBack_Ctrl.genAIFeedBackWrapper wrapper = new CRM_GenAIFeedBack_Ctrl.genAIFeedBackWrapper();
        wrapper.recordId = caseId;
        
        List<CRM_GenAIFeedBack_Ctrl.genAIFeedBackWrapper> wrapperList = new List<CRM_GenAIFeedBack_Ctrl.genAIFeedBackWrapper>();
        wrapperList.add(wrapper);
        
        CRM_GenAIFeedBack_Ctrl.genAIFeedBack(wrapperList);
        Test.stopTest();    

    }
    @isTest
    static void testGenAIFeedBack_Exception() {
        CRM_GenAIFeedBack_Ctrl.genAIFeedBackWrapper wrapper = new CRM_GenAIFeedBack_Ctrl.genAIFeedBackWrapper();
        List<CRM_GenAIFeedBack_Ctrl.genAIFeedBackWrapper> wrapperList = new List<CRM_GenAIFeedBack_Ctrl.genAIFeedBackWrapper>();
        wrapperList.add(wrapper);
        CRM_GenAIFeedBack_Ctrl.genAIFeedBack(wrapperList);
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
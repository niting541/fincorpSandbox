@IsTest
public class CRM_GenAIRetryBatchTest {
 @testSetup static void setup() {
     	id recTypeId =  Schema.SObjectType.Case.getRecordTypeInfosByName().get('Not Logged').getRecordTypeId();
        Case newcase1 = new case();
        newcase1.Origin = 'Email';
        newcase1.Status = 'New';
        newcase1.CRM_Case_Source_Email__c = 'sejwalgeetika92@gmail.com';
        newcase1.SuppliedEmail ='akhil7095453602@gmail.com.invalid';
    	newcase1.CRM_Resolution_Type__c = 'Non-FTR';
     	newcase1.RecordTypeId = recTypeId;
     	newcase1.Subject = 'I want Soa';
     	newcase1.Description = 'Need Soa asap';
     	newCase1.CRM_GenAI_Status__c = 'Failure';
     	newCase1.CRM_No_Of_CallOuts__c = 1;
        insert newcase1;
     	EmailMessage ems = new EmailMessage();
     	ems.ParentId = newcase1.id;
     	ems.FromAddress = 'akhil7095453602@gmail.com.invalid';
     	ems.ToAddress = 'sejwalgeetika92@gmail.com';
     	ems.CcAddress = '';
     	ems.Subject = 'I want Soa';
     	ems.TextBody = 'Need Soa asap';
     	ems.Incoming = true;
     	insert ems;

    }
    @istest
    public static void genAITestSuccess()
    {
        List<Case> c = [SELECT Id, CaseNumber,CRM_Case_Source_Email__c,CRM_No_Of_CallOuts__c,CRM_Response__c,CRM_GenAI_Status__c,CreatedDate, (SELECT TextBody FROM EmailMessages)
            FROM Case
            WHERE CRM_GenAI_Status__c  =: CRM_Constants.VAR_GENAI_FAILURE OR (CRM_GenAI_Status__c =: CRM_Constants.VAR_GENAI_AWAITING AND CreatedDate <= :System.now().addHours(-2))];
       	Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(200, '{"correlationId": "1ee41460-f411-11ef-85ff-005056a9ee50","status": "success","error": {"errorCode": "","errorType": "", "errorMessage": ""}}'));
        Test.startTest();
        CRM_GenAIRetryBatch genAIRetry = new CRM_GenAIRetryBatch();
        Database.executeBatch(genAIRetry);
        CRM_GenAIRetrySchedule schCls = new CRM_GenAIRetrySchedule();
        String sch = '0 0 3 * * ?'; 
        system.schedule('Test schCls Check', sch, schCls); 
        Test.StopTest();
    }
    @istest
    public static void genAITestFailure()
    {
        List<Case> c = [SELECT Id, CaseNumber,CRM_Case_Source_Email__c,CRM_No_Of_CallOuts__c,CRM_Response__c,CRM_GenAI_Status__c,CreatedDate, (SELECT TextBody FROM EmailMessages)
            FROM Case
            WHERE CRM_GenAI_Status__c  =: CRM_Constants.VAR_GENAI_FAILURE OR (CRM_GenAI_Status__c =: CRM_Constants.VAR_GENAI_AWAITING AND CreatedDate <= :System.now().addHours(-2))];
       	Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(200, '{"correlationId": "1ee41460-f411-11ef-85ff-005056a9ee50","status": "Failure","error": {"errorCode": "","errorType": "", "errorMessage": ""}}'));
        Test.startTest();
        CRM_GenAIRetryBatch genAIRetry = new CRM_GenAIRetryBatch();
        Database.executeBatch(genAIRetry);
        CRM_GenAIRetrySchedule schCls = new CRM_GenAIRetrySchedule();
        String sch = '0 0 3 * * ?'; 
        system.schedule('Test schCls Check', sch, schCls); 
        Test.StopTest();
    }
    @istest
    public static void genAITestException()
    {
        Test.startTest();
        CRM_GenAIRetryBatch genAIRetry = new CRM_GenAIRetryBatch();
        Database.executeBatch(genAIRetry);
        CRM_GenAIRetrySchedule schCls = new CRM_GenAIRetrySchedule();
        String sch = '0 0 3 * * ?'; 
        system.schedule('Test schCls Check', sch, schCls); 
        Test.StopTest();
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
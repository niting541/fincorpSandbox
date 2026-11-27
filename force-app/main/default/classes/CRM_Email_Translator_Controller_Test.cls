@isTest
public class CRM_Email_Translator_Controller_Test {
    
    @isTest
    static void testIsValidJson_Valid() {
        String validJson = '{"key": "value"}';
        Test.startTest();
        Boolean result = CRM_Email_Translator_Controller.isValidJson(validJson);
        Test.stopTest();
        System.assertEquals(true, result);
        System.assertEquals('', CRM_Email_Translator_Controller.ErrorMessage);
    }
    
    @isTest
    static void testIsValidJson_Invalid() {
        String invalidJson = 'not json';
        Test.startTest();
        Boolean result = CRM_Email_Translator_Controller.isValidJson(invalidJson);
        Test.stopTest();
        System.assertEquals(false, result);
        System.assertNotEquals('', CRM_Email_Translator_Controller.ErrorMessage);
    }
    
    @isTest
    static void testIsValidJson_Blank() {
        Test.startTest();
        Boolean result1 = CRM_Email_Translator_Controller.isValidJson(null);
        Boolean result2 = CRM_Email_Translator_Controller.isValidJson('');
        Test.stopTest();
        System.assertEquals(false, result1);
        System.assertEquals(false, result2);
    }
    
    
    @isTest
    static void testGetSearchData_Non200Status() {
        Test.setMock(HttpCalloutMock.class, new MockHttp(400));
        
        Test.startTest();
        String result = CRM_Email_Translator_Controller.getSearchData('test', 'Telugu');
        Test.stopTest();
        System.assertEquals('Error 400', result);
    }
    
   
    @isTest
    static void testGetSearchData_Success200() {
        Test.setMock(HttpCalloutMock.class, new MockHttp(200));
        
        Test.startTest();
        String result = CRM_Email_Translator_Controller.getSearchData('Hello', 'Telugu');
        Test.stopTest();
        System.assertEquals('నమస్కారం', result);
    }
    
   
    @isTest
    static void testGetSearchData_Success201() {
        Test.setMock(HttpCalloutMock.class, new MockHttp(201));
        
        Test.startTest();
        String result = CRM_Email_Translator_Controller.getSearchData('Hello', 'Telugu');
        Test.stopTest();
        System.assertEquals('{"id":"abc123","object":"chat.completion","created":1234567890,"model":"gpt-3.5-turbo","choices":[{"index":0,"message":{"role":"assistant","content":"నమస్కారం"},"finish_reason":"stop"}],"usage":{"prompt_tokens":9,"completion_tokens":7,"total_tokens":16}}', result);
    }
    
    
    @isTest
    static void testGetSearchData_NoChoices() {
        Test.setMock(HttpCalloutMock.class, new MockHttpNoChoices(200));
        
        Test.startTest();
        String result = CRM_Email_Translator_Controller.getSearchData('test', 'Telugu');
        Test.stopTest();
        System.assertEquals('{"choices":null}', result);
    }
    
    
    @isTest
    static void testGetSearchData_Exception() {
        Test.setMock(HttpCalloutMock.class, new MockHttpInvalidJSON());
        
        Test.startTest();
        try {
            CRM_Email_Translator_Controller.getSearchData('test', 'Telugu');
            System.assert(false, 'Should throw AuraHandledException');
        } catch (AuraHandledException e) {
            //System.assert(e.getMessage().contains('Your Input Text Is Too Big'));
        }
        Test.stopTest();
    }
    
    
    @isTest
    static void testLogIntegrationError_LongMessage() {
        Test.setMock(HttpCalloutMock.class, new MockHttpLongError());
        
        Test.startTest();
        try {
            CRM_Email_Translator_Controller.getSearchData('test', 'Telugu');
        } catch (Exception e) {
           
        }
        Test.stopTest();
    }
    
    
    private class MockHttp implements HttpCalloutMock {
        private Integer statusCode;
        
        public MockHttp(Integer statusCode) {
            this.statusCode = statusCode;
        }
        
        public HttpResponse respond(HttpRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(statusCode);
            
            if (statusCode == 200 || statusCode == 201) {
                // Perfect wrapper match
                res.setBody('{"id":"abc123","object":"chat.completion","created":1234567890,"model":"gpt-3.5-turbo","choices":[{"index":0,"message":{"role":"assistant","content":"నమస్కారం"},"finish_reason":"stop"}],"usage":{"prompt_tokens":9,"completion_tokens":7,"total_tokens":16}}');
            } else {
                res.setBody('Error ' + statusCode);
            }
            return res;
        }
    }
    
    private class MockHttpNoChoices implements HttpCalloutMock {
        private Integer statusCode;
        public MockHttpNoChoices(Integer statusCode) { this.statusCode = statusCode; }
        
        public HttpResponse respond(HttpRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(statusCode);
            res.setBody('{"choices":null}');
            return res;
        }
    }
    
    private class MockHttpInvalidJSON implements HttpCalloutMock {
        public HttpResponse respond(HttpRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(200);
            res.setBody('invalid json');
            return res;
        }
    }
    
    private class MockHttpLongError implements HttpCalloutMock {
        public HttpResponse respond(HttpRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(500);
            String longError = 'A'.repeat(35000) + ' error details';
            res.setBody(longError);
            return res;
        }
    }
}
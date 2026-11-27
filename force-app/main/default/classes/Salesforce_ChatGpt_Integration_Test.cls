@isTest
private class Salesforce_ChatGpt_Integration_Test {

    @isTest
    static void testGetSearchDataSuccess() {
        // Set the mock using the inner class below
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator());
        
        Test.startTest();
        // This call will execute the JSON.deserialize which covers the wrapper fields
        String result = Salesforce_ChatGpt_Integration.getSearchData('Hello', 100, 'gpt-4', 'English');
        Test.stopTest();

        Assert.areEqual('Hello! I am your AI assistant.', result, 'The AI response was not parsed correctly.');
    }

    /**
     * Specifically covers all fields in the Wrapper class 
     * to ensure 100% coverage and prevent future regressions.
     */
    @isTest
    static void testWrapperClassCoverage() {
        // Create a full JSON string matching your wrapper structure
        String fullJson = '{' +
            '"id": "chatcmpl-123", "objectType": "chat.completion", "created": 1677652288, "model": "gpt-4",' +
            '"choices": [{' +
                '"index": 0, "message": {"role": "assistant", "content": "Test", "refusal": null},' +
                '"finish_reason": "stop"' +
            '}],' +
            '"usage": {' +
                '"prompt_tokens": 10, "completion_tokens": 20, "total_tokens": 30,' +
                '"prompt_tokens_details": {"cached_tokens": 0, "audio_tokens": 0},' +
                '"completion_tokens_details": {"reasoning_tokens": 0, "audio_tokens": 0, "accepted_prediction_tokens": 0, "rejected_prediction_tokens": 0}' +
            '}' +
        '}';

        Test.startTest();
        ChatGPTResponseWrapper.ChatGPTResponse wrapper = (ChatGPTResponseWrapper.ChatGPTResponse) 
            JSON.deserialize(fullJson, ChatGPTResponseWrapper.ChatGPTResponse.class);
        Test.stopTest();

        // Assertions to verify wrapper mapping
        Assert.areEqual('chatcmpl-123', wrapper.id);
        Assert.areEqual(10, wrapper.usage.prompt_tokens);
        Assert.areEqual(0, wrapper.usage.completion_tokens_details.reasoning_tokens);
        Assert.areEqual('assistant', wrapper.choices[0].message.role);
    }

    @isTest
    static void testGetSearchDataError() {
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(401, 'Unauthorized Access'));

        Test.startTest();
        String result = Salesforce_ChatGpt_Integration.getSearchData('Hello', 100, 'gpt-4', 'English');
        Test.stopTest();

        Assert.areEqual('Unauthorized Access', result);
    }

    @isTest
    static void testJsonValidation() {
        Assert.isTrue(Salesforce_ChatGpt_Integration.isValidJson('{"test": "value"}'));
        Assert.isFalse(Salesforce_ChatGpt_Integration.isValidJson('{invalid}'));
    }

    /**
     * INNER MOCK CLASS
     */
    private class MockHttpResponseGenerator implements HttpCalloutMock {
        private Integer code;
        private String statusBody;

        public MockHttpResponseGenerator() {
            this.code = 200;
            // Basic JSON to satisfy the main class logic
            this.statusBody = '{"choices": [{"message": {"content": "Hello! I am your AI assistant."}}]}';
        }

        public MockHttpResponseGenerator(Integer statusCode, String body) {
            this.code = statusCode;
            this.statusBody = body;
        }

        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setBody(this.statusBody);
            res.setStatusCode(this.code);
            return res;
        }
    }
}
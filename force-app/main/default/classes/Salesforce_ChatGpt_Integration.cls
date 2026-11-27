public with sharing class Salesforce_ChatGpt_Integration {
    //private static ChatGPTKey__c customSetting = ChatGPTKey__c.getOrgDefaults(); //Custom Setting
    //private static final String ENDPOINT ='https://api.openai.com/v1/completions';
    //private static final String ENDPOINT = 'https://hfcl-genai-oai-ca-cin-002-uat.openai.azure.com/openai/v1/chat/completions';
    //private static final String OPENAI_API_KEY = 'a1e1ad689c5047d6b63263edc4d81e41';
    
    /**
     * Validates a JSON string by attempting to deserialize it.
     * Returns true when valid, false when invalid.
     */
    @TestVisible
    private static Boolean isValidJson(String jsonString) {
        if (String.isBlank(jsonString)) return false;
        try {
            JSON.deserializeUntyped(jsonString);
            return true;
        } catch (Exception e) {
            return false;
        }
    }
    
    @AuraEnabled
    public static String getSearchData(String prompt, String language){
        try{
            // 1. Fetch Metadata first so we can use its values
            CRM_WebService__mdt serviceDetails = [SELECT Id, CRM_ServiceEndPoint__c, CRM_Client_Secret_Key__c, 
                                                       CRM_RequestType__c, CRM_Header__c, CRM_TimeOutPeriod__c 
                                                FROM CRM_WebService__mdt 
                                                WHERE MasterLabel = :CRM_Constants.VAR_WEB_EMAIL_TRANS 
                                                LIMIT 1];
            // Use the actual prompt from user input, not hardcoded text
            String seachQueryEscaped = prompt.trim();
            Http http = new Http();            
            
            // Determine the system message based on selected language
            String systemMessage = CRM_Constants.VAR_EMAIL_TRANS_MSG1 + language + CRM_Constants.VAR_EMAIL_TRANS_MSG2;
            
            // Sanitize the user/system content to avoid breaking JSON: remove control/special chars
            // Remove characters that commonly break JSON when concatenated (unescaped quotes, backslashes, control chars)
            String cleanSystem = systemMessage
                .replaceAll('[\\u0000-\\u001F]', '') // strip control chars
                .replace('"','')                      // remove unescaped quotes
                .replace('\\','');                    // remove backslashes
            String cleanUser = seachQueryEscaped
                .replaceAll('[\\u0000-\\u001F]', '')
                .replace('"','')
                .replace('\\','');

            // Build request body
            String reqBody = CRM_Constants.VAR_EMAIL_TRANS_REQLINE1 + cleanSystem + CRM_Constants.VAR_EMAIL_TRANS_REQLINE2+ cleanUser + CRM_Constants.VAR_EMAIL_TRANS_REQLINE3;
            
            // Validate JSON before sending outbound request
            if (!isValidJson(reqBody)) {
                // Return early with a clear error message
                throw new AuraHandledException('Invalid JSON payload generated for outbound callout.');
            }
            
            HttpRequest request = new HttpRequest();
            request.setHeader(CRM_Constants.VAR_HEADER_AUTHORIZATION, CRM_Constants.VAR_BEARER + serviceDetails.CRM_Client_Secret_Key__c);
            request.setEndpoint(serviceDetails.CRM_ServiceEndPoint__c);
            request.setMethod(serviceDetails.CRM_RequestType__c);
            request.setHeader(CRM_Constants.VAR_HEADER_CONTENT_TYPE, CRM_Constants.VAR_HEADER_APP_JSON);
            request.setTimeout(Integer.valueOf(serviceDetails.CRM_TimeOutPeriod__c));
            request.setBody(reqBody);
            HttpResponse response = http.send(request);
            if(response.getStatusCode() != 200) {
                return response.getBody();
            }
            
            // Deserialize the response and extract just the content
            ChatGPTResponseWrapper.ChatGPTResponse chatResponse = (ChatGPTResponseWrapper.ChatGPTResponse) JSON.deserialize(response.getBody(), ChatGPTResponseWrapper.ChatGPTResponse.class);
            if(chatResponse != null && chatResponse.choices != null && !chatResponse.choices.isEmpty() && 
               chatResponse.choices[0] != null && chatResponse.choices[0].message != null) {
                return chatResponse.choices[0].message.content;
            }
            
            return response.getBody();
        }catch(Exception ex){
            String customErrorMessage = 'Your Input Text Is Too Big. Error details: ' + ex.getMessage();
            throw new AuraHandledException(customErrorMessage);
        }
    }
}
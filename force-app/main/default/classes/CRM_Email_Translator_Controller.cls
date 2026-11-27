public class CRM_Email_Translator_Controller {
    Public Static String ErrorMessage = ''; 
    @TestVisible
    public static Boolean isValidJson(String jsonString) {
        if (String.isBlank(jsonString)) return false;
        try {
            JSON.deserializeUntyped(jsonString);
            return true;
        } catch (Exception e) {
            ErrorMessage = e.getMessage();
            logIntegrationError(CRM_Constants.VAR_WEB_EMAIL_TRANS_JSON, ErrorMessage);
            return false;
        }
    }
    private static void logIntegrationError(String flowName, String errorMessage) {
    String trimmedMessage = (errorMessage != null && errorMessage.length() > 32000) 
                            ? errorMessage.substring(0, 31999) 
                            : errorMessage;

    CRM_Integration_Log__c intLog = new CRM_Integration_Log__c(
        CRM_Flow_Name__c = flowName,
        CRM_Description__c = trimmedMessage
    );
    
    insert intLog;
}
    
    @AuraEnabled
    public static String getSearchData(String prompt, String language){
        try{
            HttpResponse response = CRM_CalloutUtil.getEmailTranslateResponse(prompt,language);
            system.debug('getStatusCode++ '+response.getStatusCode());
              if(response.getStatusCode() != Integer.valueOf(CRM_Constants.VAR_200)) {
                return response.getBody();
            }
             CRM_Email_Translator_Wrapper.ChatGPTResponse chatResponse = (CRM_Email_Translator_Wrapper.ChatGPTResponse) JSON.deserialize(response.getBody(), CRM_Email_Translator_Wrapper.ChatGPTResponse.class);
             system.debug('chatResponse++ '+chatResponse);
            if (chatResponse.choices != null && response.getStatusCode() >= Integer.valueOf(CRM_Constants.VAR_200) && response.getStatusCode() <= Integer.valueOf(CRM_Constants.VAR_204)) {                
                system.debug('chatResponsechoice++ '+chatResponse.choices[0].message.content);
                 return chatResponse.choices[0].message.content;
            }
            
            return response.getBody();
        }catch(Exception ex){
            ErrorMessage = ex.getMessage();
            logIntegrationError(CRM_Constants.VAR_WEB_EMAIL_TRANS_JSON, ErrorMessage);
            String customErrorMessage = 'Your Input Text Is Too Big. Error details: ' + ErrorMessage;
            throw new AuraHandledException(customErrorMessage);
        }
    }

}
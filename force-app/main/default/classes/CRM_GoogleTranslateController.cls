/* 
Author : Shubham Puri	
Created On :13/01/2023
JIRA US :EC20-163
Purpose : Parsing the response from google translate API
Dependent Test Class :N/A
*/
public with sharing class CRM_GoogleTranslateController {
    @auraEnabled
    public static String getTranslatedText(String texts) {
        String translatedTexts = '';
        HTTPResponse resp = googleTranslateCallout(texts);
        if (resp != null) {
            String jsonResults = '';
            jsonResults = resp.getBody();
            JSONParser parser = JSON.createParser(jsonResults);
            while (parser.nextToken() != null) {
                if ((parser.getCurrentToken() == JSONToken.FIELD_NAME) &&
                    (parser.getText() == CRM_Constants.VAR_TRANSLATED_TEXT)) {
                        parser.nextToken();
                        translatedTexts =parser.getText();
                    }
            }
        }
        return translatedTexts;
    }
    
    public static void savelog(HttpResponse response, CRM_WebService__mdt googleTranslatemdt ){
            CRM_LoggerUtil.CRM_ApiParameterModel obj = new CRM_LoggerUtil.CRM_ApiParameterModel();
            obj.response = response;
            obj.apiDetails = googleTranslatemdt;
            CRM_LoggerUtil.apiIntegrationLog(obj,true);
    }
    /* 
Method Name :googleTranslateCallout
Parameter : Text i.e email body which is to be translated 
Purpose : To call google translate API 
Is Bulkified :
*/
    
    public static HTTPResponse googleTranslateCallout(String texts) {
        HTTPResponse resp = null;
        String urlText = texts;
        
        urlText = urlText.replace(' ', '%20');
        urlText = urlText.replace('/', '//');
        urlText = urlText.remove('\n');
        urlText = urlText.remove('\t');
        urlText = urlText.remove('\r');
        
        
        CRM_WebService__mdt googleTranslatemdt = [select Id, CRM_AuthorizationType__c, CRM_Call_Back_URL__c, CRM_ClientPassword__c,
                                                       CRM_ClientUsername__c, CRM_Client_Id__c, CRM_Client_Secret_Key__c, CRM_ContentType__c,
                                                       CRM_Field_Name__c, CRM_Header__c, CRM_JSONBody2__c, CRM_JSONBody__c, CRM_Login_Domain_URL__c, 
                                                       CRM_Mock_Response__c, CRM_RequestType__c, CRM_ServiceEndPoint__c, CRM_Service_URL__c, CRM_TimeOutPeriod__c, 
                                                       CRM_WebService_Grant_Type__c, CRM_DateFormat__c, CRM_isLogEnabled__c, CRM_isMock__c, CRM_isRequestId__c, MasterLabel, DeveloperName  from CRM_WebService__mdt where label='CRM_GoogleTranslate'];
        if (urlText != '' && googleTranslatemdt.CRM_ServiceEndPoint__c != '' && System.Label.CRM_GoogleTranslate_API_KEY != '') 
        {
            string endPointWithAPIKey = googleTranslatemdt.CRM_ServiceEndPoint__c.replace(CRM_Constants.VAR_KEY_VALUE,System.Label.CRM_GoogleTranslate_API_KEY);
            string url = endPointWithAPIKey + urlText;
            googleTranslatemdt.CRM_ServiceEndPoint__c = url;
            
            HttpRequest request = null;
            String emptyString = '';
            resp = CRM_CalloutUtil.apiCallout(googleTranslatemdt,emptyString,request);
            if(resp.getStatusCode() != 200){
                savelog(resp,googleTranslatemdt);
            }
        }
        return resp;
        
    }
}
/*
Class Name    		:	CRM_SMSHistoryWhatsAppCtrl
Created By    		:	Jilan
Creation date 		:	27/07/2023
Description   		: 	This Class is used to send SMS on WhatsApp chatbot using Gupshup API.
Change details		: 
*/
public class CRM_SMSHistoryWhatsAppCtrl {
    public static string updateMessageContent(String msg, tdc_tsw__Message__c reclist){
        system.debug('WhatsApp Message Content ==>> '+reclist);
        msg = msg.replace('{{1}}', reclist.tdc_tsw__Case__r.CRM_Document_Public_Url__c);
        if(msg.contains('{!case.crm_sub_query_descriptions__c}')){
            msg = msg.replace('{!case.crm_sub_query_descriptions__c}',String.isNotBlank(reclist?.tdc_tsw__Case__r?.crm_sub_query_descriptions__c) ? reclist.tdc_tsw__Case__r.crm_sub_query_descriptions__c : '' );
        }
        if(msg.contains('{!case.crm_lan_no__c}')){
            msg = msg.replace('{!case.crm_lan_no__c}',String.isNotBlank(reclist?.tdc_tsw__Case__r?.CRM_LAN_No__c)? reclist.tdc_tsw__Case__r.CRM_LAN_No__c :'');
        }
          
        return msg;
    }
    
 public static List<tdc_tsw__Message__c> sendSMS(String endPointURL, String smsId){
         List<tdc_tsw__Message__c> errorLists = new List<tdc_tsw__Message__c>() ;
  		 List<tdc_tsw__Message__c> sucessLists = new List<tdc_tsw__Message__c>();
         List<tdc_tsw__Message__c> updateLists = new List<tdc_tsw__Message__c>() ;
        try{
            if(endPointURL!=null){
                Http http = new HTTP();
                HttpRequest request = new HttpRequest();
                request.setEndpoint(endPointURL);
                System.debug(endPointURL);
                request.setMethod('GET');
                request.setHeader('Content-Type','text/html');
                HttpResponse response = http.send(request);
                System.debug('response of gupshup'+response.getBody());
                System.debug('status code of gupshup'+response.getStatusCode());
                //Deserialize the response and check for the errors
                Map<String, Object> m = (Map<String, Object>) JSON.deserializeUntyped(response.getBody());
                Map<String, Object> mresult= (Map<String, Object>)m.get('response');
                String jsonstatus = (String)mresult.get('status');
                String responseDetails = (String)mresult.get('details');
                System.debug('jsonstatus--> ' +jsonstatus);
                if(!String.isEmpty(jsonstatus) && jsonstatus.equalsIgnoreCase(Label.CRM_Success_Message) ){
                   // system.debug('Inside Success-->' +sucessLists.size() );
                    sucessLists.add(new tdc_tsw__Message__c(Id=smsId , tdc_tsw__Status__c = Label.CRM_Success_Message, tdc_tsw__Error_Message__c=''));
                }
                else{
                   // system.debug('Inside Error-->' + errorLists.size());
                    errorLists.add(new tdc_tsw__Message__c(Id=smsId , tdc_tsw__Status__c = Label.CRM_Constant_Failed, tdc_tsw__Error_Message__c=responseDetails));
                    
                }
                updateLists.addAll(sucessLists);
                updateLists.addAll(errorLists);

            }
            return updateLists;
        }catch(Exception ex){
            throw ex;
        }
       // return updateLists;
        
    } 
    public static String getSinchAPIBearerToken(String caseId) {
        CRM_WebService__mdt serviceDetails = CRM_Utility.getWebServiceDetails(CRM_Constants.VAR_SINCH_API_BEARER_TOKEN);
        Http http = new Http();
        HttpRequest request = new HttpRequest();
        Map<String, Object> fieldsToInsertIntLog = new Map<String, Object>();
        request.setEndpoint(serviceDetails.CRM_ServiceEndPoint__c);
        request.setMethod(serviceDetails.CRM_RequestType__c);
        request.setHeader(CRM_Constants.VAR_HEADER_CONTENT_TYPE, serviceDetails.CRM_ContentType__c);
        request.setHeader(CRM_Constants.VAR_CACHE_CONTROL, CRM_Constants.VAR_NO_CACHE);
        String body = CRM_Constants.VAR_GRANTTYPE + '=' + EncodingUtil.urlEncode(serviceDetails.CRM_WebService_Grant_Type__c, CRM_Constants.VAR_UTF)
                    + '&' + CRM_Constants.VAR_CLIENTID + '=' + EncodingUtil.urlEncode(serviceDetails.CRM_Client_Id__c, CRM_Constants.VAR_UTF)
                    + '&' + CRM_Constants.VAR_USERNAME + '=' + EncodingUtil.urlEncode(serviceDetails.CRM_ClientUsername__c, CRM_Constants.VAR_UTF)
        			+ '&' + CRM_Constants.VAR_PASSWORD + '=' + EncodingUtil.urlEncode(serviceDetails.CRM_ClientPassword__c, CRM_Constants.VAR_UTF);
        request.setBody(body);
        try {
            HttpResponse response = http.send(request);
             if (response.getStatusCode() >= Integer.valueOf(CRM_Constants.VAR_200) && response.getStatusCode() <= Integer.valueOf(CRM_Constants.VAR_204)) {
                Map<String, Object> jsonResponse = (Map<String, Object>) JSON.deserializeUntyped(response.getBody());
                return (String) jsonResponse.get(CRM_Constants.VAR_ACESS_TOKEN);
            }
        } catch (Exception ex) {
            String errMsg = ex.getMessage() + '::' + CRM_Constants.VAR_LINE_NO_BREAK + '::' + ex.getLineNumber();
            fieldsToInsertIntLog = new Map<String, Object>{
                            CRM_Constants.VAR_CRM_FLOW_NAME   => CRM_Constants.VAR_CORP_SINCH_API,
                            CRM_Constants.VAR_CRM_DESCRITPION   => errMsg,
                            CRM_Constants.VAR_CRM_CASE => caseId
                                };
            CRM_CalloutUtil.logIntegrationError(fieldsToInsertIntLog);
            
        }
        return null;
    }
    
    public static List<tdc_tsw__Message__c> sendCorpWhatsAppMessage(corpSinchAPIWrapper wrapper) {
        List<tdc_tsw__Message__c> errorLists = new List<tdc_tsw__Message__c>() ;
  		 List<tdc_tsw__Message__c> sucessLists = new List<tdc_tsw__Message__c>();
         List<tdc_tsw__Message__c> updateLists = new List<tdc_tsw__Message__c>() ;
        Map<String, Object> fieldsToInsertIntLog = new Map<String, Object>();
        CRM_Interest_Certificate_Setting__mdt sinchTokenMetadata = [select Id,DeveloperName,Value__c,Last_Modified_Timestamp__c  from CRM_Interest_Certificate_Setting__mdt where DeveloperName =: CRM_Constants.VAR_SINCH_API_BEARER_TOKEN_API];
        String token;
        try {
        CRM_WebService__mdt sinchApiDetails = CRM_Utility.getWebServiceDetails(CRM_Constants.VAR_SINCH_API);
            if (System.now() > sinchTokenMetadata.Last_Modified_Timestamp__c.addHours(9).addMinutes(30)) {
                token = getSinchAPIBearerToken(wrapper.caseId); 
            }
            else{
                token = String.valueOf(sinchTokenMetadata.Value__c);
            }
		String requestBody = sinchApiDetails.CRM_JSONBody__c
            .replace(CRM_Constants.VAR_API_MOBILE, wrapper.mobileNumber)
            .replace(CRM_Constants.VAR_DOC_URL, wrapper.documentUrl)
            .replace(CRM_Constants.VAR_SUB_QUERY_DESCRIPTION, wrapper.documentType)
            .replace(CRM_Constants.VAR_LAN_NUMBER, wrapper.lanNumber);
        Http http = new Http();
        HttpRequest request = new HttpRequest();

        request.setEndpoint(sinchApiDetails.CRM_ServiceEndPoint__c);
        request.setMethod(sinchApiDetails.CRM_RequestType__c);
        request.setHeader(CRM_Constants.VAR_HEADER_CONTENT_TYPE, sinchApiDetails.CRM_ContentType__c);
        request.setHeader(CRM_Constants.VAR_HEADER_AUTHORIZATION, CRM_Constants.VAR_BEARER + token);
        request.setBody(requestBody);
        
            HttpResponse response = http.send(request);
            Map<String, Object> m = (Map<String, Object>) JSON.deserializeUntyped(response.getBody());
                String jsonstatus = (String)m.get(CRM_Constants.VAR_SUCCESS);
            String responseDetails = (String)m.get(CRM_Constants.VAR_DETAILS);
            if(!String.isEmpty(jsonstatus) && jsonstatus == CRM_Constants.VAR_TRUEVAL){
                    sucessLists.add(new tdc_tsw__Message__c(Id = wrapper.smsId , tdc_tsw__Status__c = Label.CRM_Success_Message, tdc_tsw__Error_Message__c = ''));
                }
                else{
                    errorLists.add(new tdc_tsw__Message__c(Id = wrapper.smsId , tdc_tsw__Status__c = Label.CRM_Constant_Failed, tdc_tsw__Error_Message__c = responseDetails));
                    
                }
                updateLists.addAll(sucessLists);
                updateLists.addAll(errorLists);
            if (System.now() > sinchTokenMetadata.Last_Modified_Timestamp__c.addHours(9).addMinutes(30)) {
                CRM_CustomMetadataUtils.customMetadataWrapper data = new CRM_CustomMetadataUtils.customMetadataWrapper();
                data.metdataName = 'CRM_Interest_Certificate_Setting__mdt';
                data.recordDevName = 'CRM_Sinch_Api_Bearer_Token';
                data.fieldName = 'Value__c';
                data.timeStamp = 'Last_Modified_Timestamp__c';
                data.val = token;
                data.value = System.now();
                CRM_CustomMetadataUtils.updateCustomMetadataDate(data);
            }

        } catch (Exception ex) {
            String errMsg = ex.getMessage() + '::' + CRM_Constants.VAR_LINE_NO_BREAK + '::' + ex.getLineNumber();
            fieldsToInsertIntLog = new Map<String, Object>{
                            CRM_Constants.VAR_CRM_FLOW_NAME   => CRM_Constants.VAR_CORP_SINCH_API,
                            CRM_Constants.VAR_CRM_DESCRITPION   => errMsg,
                            CRM_Constants.VAR_CRM_CASE => wrapper.caseId
                                };
            CRM_CalloutUtil.logIntegrationError(fieldsToInsertIntLog);
        }
        return updateLists;
    }
    public class corpSinchAPIWrapper {
        @AuraEnabled public String mobileNumber { get; set; }
        @AuraEnabled public String documentUrl { get; set; }
        @AuraEnabled public String documentType { get; set; }
        @AuraEnabled public String lanNumber { get; set; }
        @AuraEnabled public Id smsId { get; set; }
        @AuraEnabled public Id caseId { get; set; }
    }

}
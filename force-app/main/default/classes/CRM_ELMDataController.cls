public with sharing class CRM_ELMDataController {

    //@AuraEnabled
    public static String getELMCrossSellData(String loanId) { return null;  }
        /*Map<String, Object> fieldsToInsertIntLog = new Map<String, Object>();
        Integer statusCode;
        String responseBody;
        
        Opportunity loan = [SELECT CRM_LMS_ApplicationId__c FROM Opportunity WHERE Id = :loanId LIMIT 1];
        String lmsApplicationId = loan.CRM_LMS_ApplicationId__c;
            String accessToken = getAccessToken();
            CRM_WebService__mdt serviceDetails = CRM_Utility.getWebServiceDetails('CRM_ELMDataAPI');
            Http http = new Http();
            HttpRequest request = new HttpRequest();
            request.setEndpoint(serviceDetails.CRM_ServiceEndPoint__c);
            request.setMethod(serviceDetails.CRM_RequestType__c);
            request.setHeader(CRM_Constants.VAR_HEADER_CONTENT_TYPE, serviceDetails.CRM_ContentType__c);
            request.setHeader('accept', 'application/json');
            request.setHeader('Authorization', 'Bearer ' + accessToken);
        Map<String,Object> requestBody = new Map<String,Object>{
            'product'      => 'TWL',
            'journeyId'    => Integer.valueOf(lmsApplicationId),
            'journeyStage' => 'PENDING_AT_CREDIT'
        };

        request.setBody(JSON.serialize(requestBody));
        try{
            HttpResponse response = http.send(request);
            statusCode = response.getStatusCode();
            responseBody = response != null ? response.getBody() : null;
            Map<String,Object> responseMap = String.isNotBlank(responseBody) ? (Map<String,Object>)JSON.deserializeUntyped(responseBody): null;
            List<Object> dataList = responseMap != null ? (List<Object>)responseMap.get('data'): null;
            if(statusCode != 200){
                String errMsg = responseBody;
            fieldsToInsertIntLog = new Map<String, Object>{
                            CRM_Constants.VAR_CRM_FLOW_NAME   => 'CRM_ELMCrossSellDataAPI',
                            CRM_Constants.VAR_CRM_DESCRITPION   => errMsg
                                };
            CRM_CalloutUtil.logIntegrationError(fieldsToInsertIntLog);
            }
            
            if(dataList == null || dataList.isEmpty()){
                return 'No CrossSell Data';
            }
            return response.getBody();
        }catch (Exception ex) {
            String errMsg = ex.getMessage() + '::' + CRM_Constants.VAR_LINE_NO_BREAK + '::' + ex.getLineNumber();
            fieldsToInsertIntLog = new Map<String, Object>{
                            CRM_Constants.VAR_CRM_FLOW_NAME   => 'CRM_ELMCrossSellDataAPI',
                            CRM_Constants.VAR_CRM_DESCRITPION   => errMsg
                                };
            CRM_CalloutUtil.logIntegrationError(fieldsToInsertIntLog);
        }*/
              
    

    public static String getAccessToken() { return null;}

       /*CRM_WebService__mdt serviceDetails = CRM_Utility.getWebServiceDetails('CRM_ELMDataToken');
        Map<String, Object> fieldsToInsertIntLog = new Map<String, Object>();
        Http http = new Http();
        HttpRequest request = new HttpRequest();
        request.setEndpoint(serviceDetails.CRM_ServiceEndPoint__c);
        request.setMethod(serviceDetails.CRM_RequestType__c);
        request.setHeader(CRM_Constants.VAR_HEADER_CONTENT_TYPE, serviceDetails.CRM_ContentType__c);
        request.setHeader(
            'Cookie',
            'XSRF-TOKEN=79714354-ae9a-4ea8-9185-8c3d8ab6198a; XSRF-TOKEN=53f207d5-20aa-48a3-8023-dc364d9c585d'
        );
      
        String requestBody ='client_id=' +EncodingUtil.urlEncode(serviceDetails.CRM_Client_Id__c,CRM_Constants.VAR_UTF) +
                            '&client_secret=' +EncodingUtil.urlEncode(serviceDetails.CRM_Client_Secret_Key__c,CRM_Constants.VAR_UTF) +      
                            '&grant_type=client_credentials' +
                            '&scope=' +EncodingUtil.urlEncode('com.herofincorp.oauth.b2b/stage_update',CRM_Constants.VAR_UTF);

        request.setBody(requestBody);
        try {
            HttpResponse response = http.send(request);
             if (response.getStatusCode() >= Integer.valueOf(CRM_Constants.VAR_200) && response.getStatusCode() <= Integer.valueOf(CRM_Constants.VAR_204)) {
                Map<String, Object> jsonResponse = (Map<String, Object>) JSON.deserializeUntyped(response.getBody());
                return (String) jsonResponse.get(CRM_Constants.VAR_ACESS_TOKEN);
            }
        } catch (Exception ex) {
            String errMsg = ex.getMessage() + '::' + CRM_Constants.VAR_LINE_NO_BREAK + '::' + ex.getLineNumber();
            fieldsToInsertIntLog = new Map<String, Object>{
                            CRM_Constants.VAR_CRM_FLOW_NAME   => 'CRM_ELMCrossSellToken',
                            CRM_Constants.VAR_CRM_DESCRITPION   => errMsg
                                };
            CRM_CalloutUtil.logIntegrationError(fieldsToInsertIntLog);
            
        }
        
        
    }*/
}
/*
Class Name          :   CRM_CalloutUtil
Created By          :   Birlasoft
Creation date       :   10/01/2023
Description         :   This Class used for rest Api call for the document generation
Change details      : 
*/
public without sharing class CRM_CalloutUtil { 
    public static string getRequestBody;  
    public static Map<String, Object> fieldsToInsertIntLog;
    
    @TestVisible 
    private class APIContext {
        private Map < String, String > apiParameters {get;set;}
        private CRM_WebService__mdt apiDetails {get;set;}
        
        APIContext(CRM_WebService__mdt apiDetails, Map < String, String > apiParameters) {
            this.apiParameters = apiParameters;
            this.apiDetails = apiDetails;
        }
    }
    
    /***************************************************** 
* Method Name: execute
* Author     :  Birlasoft
* Description:  Call Api and return HttpResponse for all
* Created Date: 10/01/2023
* Related Component : 
*****************************************************/
    private static HttpResponse execute(APIContext context) {
        HttpRequest request = null;
        HttpResponse response = null;
        if (null != context.apiDetails) {
            request = prepareRequest(context.apiDetails,  context.apiParameters);
            System.debug('request which sent=='+request);
            System.debug('After Prepare Request');
             System.debug('Request before=====>'+request.getBody());
            System.debug('=== LENGTH before=== ' + request.getBody().length());
           request.setBody(request.getBody().replaceAll('\\\\', '\\\\\\\\'));
            System.debug('Before SendRequest method');
             System.debug('Request after=====>'+request.getBody());
            System.debug('=== LENGTH after=== ' + request.getBody().length());
            response = sendRequest(request, isJwtEnabled(context.apiDetails));
            System.debug('response====>'+response);
            System.debug('Response Body====>'+response.getBody());
        }
        return response;
    }
    
    /*****************************************************
* Method Name:  PrepareRequest
* Author     :  Birlasoft
* Description:  Prepare HttpRequest and return HttpRequest for all
* Created Date: 10/01/2023
* Related Component : 
*****************************************************/
    private static HttpRequest prepareRequest(CRM_WebService__mdt apiDetails, Map < String, String > apiParameters) {
        System.debug('apiParameters==='+apiParameters);
        System.debug('apiDetails==='+apiDetails);
        HttpRequest request = new HttpRequest();
        String requestType = apiDetails.CRM_RequestType__c;
        String dateFormat = apiDetails.CRM_DateFormat__c;
        //LCPS 272 Start
        String purgingFlag;
        if(apiParameters.containsKey(CRM_Constants.VAR_IS_PURGED)){
            purgingFlag = apiParameters.get(CRM_Constants.VAR_IS_PURGED);
            apiParameters.remove(CRM_Constants.VAR_IS_PURGED);
        }
        //LCPS 272 End
        System.debug('apiDetails.CRM_JSONBody__c===='+apiDetails.CRM_JSONBody__c);
        System.debug('Start Date: ' + apiParameters.get(CRM_Constants.VAR_StartDate_SOA_OD_Product));
        System.debug('End Date: ' + apiParameters.get(CRM_Constants.VAR_EndDate_SOA_OD_Product));
        System.debug('Client Number: ' + apiParameters.get(CRM_Constants.VAR_SOA_CLIENT_NUMBER));
        String requestBody = '';
        //LCPS-923 Added by Jyothsna--Start
        if(apiDetails.Label == CRM_Constants.VAR_SOA_FOR_OD_Product_API){
            System.debug('apiParameters==='+apiParameters);
            String requestJSONBody = apiDetails.CRM_JSONBody__c;
            System.debug('requestBody======'+requestBody);
            requestBody = requestJSONBody
                        .replace(CRM_Constants.VAR_CLIENT_NUMBER, apiParameters.get(CRM_Constants.VAR_SOA_CLIENT_NUMBER))
                        .replace(CRM_Constants.VAR_START_DATE, apiParameters.get(CRM_Constants.VAR_StartDate_SOA_OD_Product))
                        .replace(CRM_Constants.VAR_END_DATE, apiParameters.get(CRM_Constants.VAR_EndDate_SOA_OD_Product));
        }//LCPS-923 Added by Jyothsna--end
        else{
            System.debug('apiParameters==='+apiParameters);
            requestBody = json.serialize(apiParameters);
            System.debug('requestBody======'+requestBody);
            requestBody = requestBody.replaceAll('\r\n', '');
            System.debug('requestBody22222======'+requestBody);
            getRequestBody = requestBody;
        }
        System.debug('requestBody===='+requestBody);
        System.debug('api details===='+apiDetails);
        System.debug('api Parameters===='+apiParameters);
        request.setEndpoint(apiDetails.CRM_ServiceEndPoint__c);
        request.setBody(requestBody);
        request.setMethod(requestType);
        
        if (apiDetails.CRM_TimeOutPeriod__c != null) {
            integer timeout = Integer.valueOf(apiDetails.CRM_TimeOutPeriod__c);
            request.setTimeout(timeout);
        }
        
        //LCPS 272 Start
        if( apiDetails.MasterLabel.EqualsIgnoreCase(CRM_Constants.VAR_SOA_ASYNC_API) || apiDetails.MasterLabel.EqualsIgnoreCase(CRM_Constants.VAR_WELCOME_LETTER) ){
            request.setHeader(CRM_Constants.VAR_IS_PURGED, purgingFlag == CRM_Constants.VAR_PurgingFlagYes ? CRM_Constants.VAR_Yes : CRM_Constants.VAR_No);
            
            System.debug('welcome letter'+ request.getBody());
        }
        //LCPS 272 End
        
        
        
        
        
        request.setHeader('Content-Type', 'application/json');  
        request.setHeader('accept', 'application/json');
       // if(apiDetails != null && apiDetails.MasterLabel != null && apiDetails.MasterLabel.EqualsIgnoreCase(CRM_Constants.VAR_NOC)){
           // System.debug('inside if loan closure');
           // LCPS-979 Start
           
          /*  if( apiDetails.MasterLabel.EqualsIgnoreCase(CRM_Constants.VAR_PENNYDROP) ){
                request.setHeader(CRM_Constants.VAR_HEADER_FOR_PENNYDROP,System.Label.CRM_PennyDrop_Header);
            System.debug('penny drop'+ request.getBody());
        }
        //LCPS 979 End
        else{
            request.setHeader(CRM_Constants.VAR_HEADER_VALUE,System.Label.Header_x_api_key);
        }
        blob credentials = Blob.valueOf(apiDetails.CRM_ClientUsername__c + ':' + apidetails.CRM_ClientPassword__c);
        String encodedCredentials = EncodingUtil.base64Encode(credentials);
        request.setHeader('Authorization', 'Basic ' + encodedCredentials);*/
        if (!isJwtEnabled(apiDetails)) {
    // legacy auth: remove once all records are migrated
    /*if (apiDetails.MasterLabel.EqualsIgnoreCase(CRM_Constants.VAR_PENNYDROP)) {
        request.setHeader(CRM_Constants.VAR_HEADER_FOR_PENNYDROP, System.Label.CRM_PennyDrop_Header);
    } else {*/
        request.setHeader(CRM_Constants.VAR_HEADER_VALUE, System.Label.Header_x_api_key);
   // }
    Blob credentials = Blob.valueOf(apiDetails.CRM_ClientUsername__c + ':' + apiDetails.CRM_ClientPassword__c);
    request.setHeader('Authorization', 'Basic ' + EncodingUtil.base64Encode(credentials));
}
        
        request.setHeader(CRM_Constants.VAR_HEADER_OPERAT_FLAG, 'R');
        System.debug('apidetails...'+ apiDetails);
        System.debug('request...'+ request.getBody());
        System.debug('get header==>'+request.getHeader(CRM_Constants.VAR_HEADER_VALUE));
        
       // System.debug('added header==>'+request.getHeader());
        return request;
    }
    
    /*****************************************************
* Method Name:  sendRequest
* Author     :  Birlasoft
* Description:  Call Api  and return response for all
* Created Date: 10/01/2023
* Related Component : 
*****************************************************/
   /* private static HttpResponse sendRequest(HttpRequest request) {
        try {
            Http http = new HTTP();
            System.debug('Request In SendRequest method Try'+request);
            System.debug('In SendRequest method Try'+ http.send(request));
            
            return http.send(request);
        } catch (Exception e) {
            HttpResponse response = new HttpResponse();
            response.setStatusCode(202);
            response.setBody(CRM_Constants.VAR_BODY_ERROR + e.getMessage() + '"}');
            System.debug('Response body'+ response.getBody());
            System.debug('Exception while sending request==='+e);
            return response;
        }
    }*/
   private static HttpResponse sendRequest(HttpRequest request) {
    return sendRequest(request, false);
}

public static HttpResponse sendRequest(HttpRequest request, Boolean useJwt) 
{
    try {
        return (useJwt == true)? sendWithJwtRetry(request): new Http().send(request);

    } catch (Exception e) {

        HttpResponse response = new HttpResponse();
        response.setStatusCode(202);
        response.setBody(
            CRM_Constants.VAR_BODY_ERROR +
            e.getMessage() + '"}'
        );

        System.debug('Exception while sending request===' + e);

        return response;
    }
}
        /*****************************************************
* Method Name:  getPennyDropResponse
* Author     :  Birlasoft
* Description:  Get WebService__mdt  and Send the Details for  call api for PennyDop
* Created Date: 17/12/2025
* Related Component : 
*****************************************************/
    public static HttpResponse getPennyDropResponse(CRM_WebService__mdt webServiceDetails,Map < String, String > apiParameters) {
         
        HttpResponse response;

    if (webServiceDetails.CRM_isMock__c) {
        response = new HttpResponse();
        response.setStatusCode(200);
        response.setBody(webServiceDetails.CRM_Mock_Response__c);

        System.debug('PennyDrop MOCK Response ===> ' + response.getBody());
    }
   
    else {
        Http http = new Http();
        HttpRequest request = prepareRequest(webServiceDetails, apiParameters);

        System.debug('PennyDrop Request ===> ' + request.getBody());

        response = sendRequest(request, isJwtEnabled(webServiceDetails));

        System.debug('PennyDrop Response ===> ' + response.getBody());
    }

    return response;
    }
       /*****************************************************
* Method Name:  getNetReceivalesFromSOAResponse
* Author     :  Keerthana
* Description:  Get WebService__mdt  and Send the Details for  call api for SOA
* Created Date: 28/01/2026
* Related Component : 
*****************************************************/
    public static HttpResponse getNetReceivalesFromSOAResponse(CRM_WebService__mdt webServiceDetails,Map < String, String > apiParameters) {
         
        HttpResponse response;

    if (webServiceDetails.CRM_isMock__c) {
        response = new HttpResponse();
        response.setStatusCode(200);
        response.setBody(webServiceDetails.CRM_Mock_Response__c);

        System.debug('PennyDrop MOCK Response ===> ' + response.getBody());
    }
   
    else {
        Http http = new Http();
        HttpRequest request = prepareRequest(webServiceDetails, apiParameters);

        System.debug('PennyDrop Request ===> ' + request.getBody());

        response = sendRequest(request, isJwtEnabled(webServiceDetails));

        System.debug('PennyDrop Response ===> ' + response.getBody());
    }

    return response;
    }
    /*****************************************************
* Method Name:  getFCResponse
* Author     :  Birlasoft
* Description:  Get WebService__mdt  and Send the Details for  call api for Fore-Closure Letter
* Created Date: 10/01/2023
* Related Component : 
*****************************************************/
    public static CRM_ResponseWrapper getFCResponse(Map < String, String > apiParameters) {
        system.debug('FCL apiParameters--> '+apiParameters);
        CRM_WebService__mdt apiDetails = CRM_WebService__mdt.getInstance(CRM_Constants.VAR_FC);//CRM_Utility.getWebServiceDetails(CRM_Constants.VAR_FC);
        CRM_ResponseWrapper docGenWrap;  
        if (apiDetails.CRM_isMock__c) {
            HttpResponse response = new HttpResponse();
            response.setStatusCode(200);
            response.setBody(apiDetails.CRM_Mock_Response__c);
            docGenWrap = new CRM_ResponseWrapper(response,getRequestBody,apiDetails);
        } else {
            HttpResponse response = execute(new APIContext(apiDetails, apiParameters)); 
            docGenWrap = new CRM_ResponseWrapper(response,getRequestBody,apiDetails);
            System.debug('docGenWrap in getFCResponse'+ docGenWrap);
        }
        return docGenWrap;
    }
    
    /*****************************************************
* Method Name:  getRSResponse
* Author     :  Birlasoft
* Description:  Get WebService__mdt  and Send the Details for  call api for Repayment Schedule
* Created Date: 10/01/2023
* Related Component : 
*****************************************************/
    public static CRM_ResponseWrapper getRSResponse(Map < String, String > apiParameters,String webServiceDetails) {
        CRM_WebService__mdt apiDetails =  CRM_WebService__mdt.getInstance(webServiceDetails); //CRM_Utility.getWebServiceDetails(CRM_Constants.VAR_RS);
        System.debug('api details=='+apiDetails);
        CRM_ResponseWrapper docGenWrap;
        if (apiDetails.CRM_isMock__c) {
            HttpResponse response = new HttpResponse();
            response.setStatusCode(200);
            response.setBody(apiDetails.CRM_Mock_Response__c);
            docGenWrap = new CRM_ResponseWrapper(response,getRequestBody,apiDetails);
            
        } else {
            HttpResponse response = execute(new APIContext(apiDetails, apiParameters));
            System.debug('Repayment Schedule Response in Callout==>'+response);
            System.debug('Repayment Schedule Response in Callout==>'+response.getBody());
            //System.debug('Repayment Schedule Response in Callout==>'+JSON.deserializeUntyped(response.getBody()));
            string rsResponse = response.getBody();
            if (rsResponse.Length() > 500) {
                rsResponse = rsResponse.substring(0, 500);
            }
            docGenWrap = new CRM_ResponseWrapper(response,getRequestBody,apiDetails);
        }
        System.debug('Doc gen wrap=='+docGenWrap);
        return docGenWrap;
    }
    
    /*****************************************************
* Method Name:  getWelcomeLetterResponse
* Author     :  Birlasoft
* Description:  Get WebService__mdt  and Send the Details for  call api for Welcome Letter
* Created Date: 10/01/2023
* Related Component : 
*****************************************************/
    public static CRM_ResponseWrapper getWelcomeLetterResponse(Map < String, String > apiParameters) {
        CRM_WebService__mdt apiDetails = CRM_WebService__mdt.getInstance(CRM_Constants.VAR_WELCOME_LETTER); //CRM_Utility.getWebServiceDetails(CRM_Constants.VAR_WELCOME_LETTER);
        CRM_ResponseWrapper docGenWrap;
        if (apiDetails.CRM_isMock__c) {
            HttpResponse response = new HttpResponse();
            response.setStatusCode(200);
            response.setBody(apiDetails.CRM_Mock_Response__c);
            docGenWrap = new CRM_ResponseWrapper(response,getRequestBody,apiDetails);
        } else {
            HttpResponse response = execute(new APIContext(apiDetails, apiParameters));
            string welcomeResponse = response.getBody();
            if (welcomeResponse.Length() > 500) {
                welcomeResponse = welcomeResponse.substring(0, 500);
            }
            docGenWrap = new CRM_ResponseWrapper(response,getRequestBody,apiDetails);
        } 
        return docGenWrap;
    }
    
    /*****************************************************
* Method Name:  getCancellationLetterResponse
* Author     :  Jilan
* Description:  Get WebService__mdt  and Send the Details for  call api for Cancellation Letter
* Created Date: Jan/10/2024
* Related Component : 
*****************************************************/
    public static CRM_ResponseWrapper getCancellationLetterResponse(Map < String, String > apiParameters,String webServiceDetails)  {
        CRM_WebService__mdt apiDetails = CRM_WebService__mdt.getInstance(webServiceDetails); //CRM_Utility.getWebServiceDetails(CRM_Constants.VAR_WELCOME_LETTER);
        CRM_ResponseWrapper docGenWrap;
        if (apiDetails.CRM_isMock__c) {
            HttpResponse response = new HttpResponse();
            response.setStatusCode(200);
            response.setBody(apiDetails.CRM_Mock_Response__c);
            docGenWrap = new CRM_ResponseWrapper(response,getRequestBody,apiDetails);
        } else {
            HttpResponse response = execute(new APIContext(apiDetails, apiParameters));
            string cancellationResponse = response.getBody();
            if (cancellationResponse.Length() > 500) {
                cancellationResponse = cancellationResponse.substring(0, 500);
            }
            docGenWrap = new CRM_ResponseWrapper(response,getRequestBody,apiDetails);
            System.debug('Cancellation req------->'+getRequestBody);
            System.debug('Cancellation req2------->'+docGenWrap);
        } 
        return docGenWrap;
    }     
    /*****************************************************
* Method Name:  getInterestCertificateResponse
* Author     :  Jilan
* Description:  Get WebService__mdt  and Send the Details for  call api for Interest Certificate Letters
* Created Date: July/10/2024
* Related Component : 
*****************************************************/
    public static CRM_ResponseWrapper getInterestCertificateResponse(Map < String, String > apiParameters, String interestCertificateName) {
        CRM_WebService__mdt apiDetails = CRM_WebService__mdt.getInstance(interestCertificateName);
        CRM_ResponseWrapper docGenWrap;
        if (apiDetails.CRM_isMock__c) {
            HttpResponse response = new HttpResponse();
            response.setStatusCode(Integer.Valueof(CRM_Constants.VAR_200));
            response.setBody(apiDetails.CRM_Mock_Response__c);
            System.debug('Response get body'+ response.getBody());
            docGenWrap = new CRM_ResponseWrapper(response,getRequestBody,apiDetails);
        } else {
            HttpResponse response = execute(new APIContext(apiDetails, apiParameters));
            System.debug('Response exec'+ response.getBody());
            docGenWrap = new CRM_ResponseWrapper(response,getRequestBody,apiDetails);
        } 
        
        return docGenWrap;
    }     
    
    /*****************************************************
* Method Name:  getNOCResponse
* Author     :  Birlasoft
* Description:  Get WebService__mdt  and Send the Details for  call api for Closure Letter
* Created Date: 10/01/2023
* Related Component : 
*****************************************************/
    public static CRM_ResponseWrapper getNOCResponse( Map < String, String > apiParameters) {
        CRM_WebService__mdt apiDetails =  CRM_WebService__mdt.getInstance(CRM_Constants.VAR_NOC);//CRM_Utility.getWebServiceDetails(CRM_Constants.VAR_NOC);
        CRM_ResponseWrapper docGenWrap;
        if (apiDetails.CRM_isMock__c) {
            HttpResponse response = new HttpResponse();
            response.setStatusCode(200);
            response.setBody(apiDetails.CRM_Mock_Response__c);
            docGenWrap = new CRM_ResponseWrapper(response,getRequestBody,apiDetails);
        } else {
            HttpResponse response = execute(new APIContext(apiDetails, apiParameters));
            string nocResponse = response.getBody();
            if (nocResponse.Length() > 500) {
                nocResponse = nocResponse.substring(0, 500);
            }
            docGenWrap = new CRM_ResponseWrapper(response,getRequestBody,apiDetails);
        }
        return docGenWrap;
    }
    
    /*****************************************************
* Method Name:  getAsyncSOAResponse
* Author     :  Birlasoft
* Description:  Get WebService__mdt  and Send the Details for  call api for SOA
* Created Date: 10/01/2023
* Related Component : 
*****************************************************/    
    public static CRM_ResponseWrapper getAsyncSOAResponse(Map < String, String > apiParameters,String webServiceDetails) {
        CRM_WebService__mdt apiDetails = CRM_WebService__mdt.getInstance(webServiceDetails); //CRM_Utility.getWebServiceDetails(CRM_Constants.VAR_SOA_ASYNC_API);
        System.debug('apiDetails======'+apiDetails);
        CRM_ResponseWrapper docGenWrap;
        if (apiDetails.CRM_isMock__c) {
            HttpResponse response = new HttpResponse();
            response.setStatusCode(200);
            response.setBody(apiDetails.CRM_Mock_Response__c);
            docGenWrap = new CRM_ResponseWrapper(response,getRequestBody,apiDetails);
            System.debug('docGenWrap MOCK==>'+docGenWrap);
        } else {
            if(!Test.isRunningTest()){
                System.debug('apiParameters==>'+apiParameters);
                HttpResponse response = execute(new APIContext(apiDetails, apiParameters));
                docGenWrap = new CRM_ResponseWrapper(response,getRequestBody,apiDetails);
                System.debug('docGenWrap==>'+docGenWrap);
            }
            else {
                HttpResponse response = new HttpResponse();
                response.setStatusCode(200);
                response.setBody(apiDetails.CRM_Mock_Response__c);
                docGenWrap = new CRM_ResponseWrapper(response,getRequestBody,apiDetails);
                System.debug('docGenWrap==>'+response.getBody());
                System.debug('docGenWrap==>'+docGenWrap);
            }
            
        }
        return docGenWrap;
    }  
    
    /*****************************************************
* Method Name:  getTinyURL
* Author     :  Birlasoft
* Description:  Get WebService__mdt  and Send the Details for  call api for SOA And getTinyUrl
* Created Date: 10/01/2023
* Related Component : 
*****************************************************/      
    public static CRM_ResponseWrapper getTinyURL(String bigURL){
        CRM_WebService__mdt apiDetails = CRM_WebService__mdt.getInstance(CRM_Constants.TINYURL);
        CRM_ResponseWrapper docGenWrap;
        HttpRequest request = new HttpRequest();
        request.setEndpoint(apiDetails.CRM_ServiceEndPoint__c+bigURL);
        request.setMethod(apiDetails.CRM_RequestType__c);
        request.setHeader(CRM_Constants.VAR_HEADER_VALUE,System.Label.Header_x_api_key);
        HttpResponse response = new HttpResponse();
        
        try{
            response = sendRequest(request);
            docGenWrap = new CRM_ResponseWrapper(response,getRequestBody,apiDetails);
        }catch(Exception error) {
            system.debug('--error--'+error);
        }
        System.debug('Tiny..'+response.getBody());
        return docGenWrap;
    }
    /*****************************************************
* Method Name: getWhatsAppRequestURL
* Author     : Jilan
* Description: This method is used to make callout with Whatsapp
* Created Date: 27/07/2023
* Related Component : 
*****************************************************/
    public static String getWhatsAppRequestURL(String msg, String customerNumber){
        String startUrl,midUrl,endUrl,finalURL;
        CRM_WebService__mdt serviceDetails =CRM_Utility.getWebServiceDetails('SendWhatsAppSMS');
        if (serviceDetails!=null) {
            String finalmsg=msg.replace(' ','%20');
            startUrl=serviceDetails.CRM_ServiceEndPoint__c;
            midUrl = serviceDetails.CRM_JSONBody__c;
            midUrl = midUrl.replace('{send_to}',customerNumber);
            midUrl = midUrl.replace('{userid}',serviceDetails.CRM_ClientUsername__c);
            midUrl = midUrl.replace('{password}',serviceDetails.CRM_ClientPassword__c);
            midUrl = midUrl.replace('{msg}',finalmsg);
            finalURL = startUrl+midUrl;
            finalURL=finalURL.replace('#','%23');
            System.debug('URL Request sending to Gupshup: '+finalURL);
            return finalURL;
            //  sendSMS(finalURL,smsHistoryRecord.Id); 
        }
        return finalURL;
    }
    
    /*****************************************************
* Method Name:  getTaxInvoice
* Author     :  Birlasoft
* Description:  Get WebService__mdt  and Send the Details for  request for TaxInvoice
* Created Date: 13/06/2023
* Related Component : 
*****************************************************/    
    public static CRM_ResponseWrapper getTaxInvoice(String body) {
        CRM_WebService__mdt apiDetails = CRM_WebService__mdt.getInstance('CRM_TaxInvoice');
        HttpRequest request = new HttpRequest();
        HttpResponse response = new HttpResponse(); 
        CRM_ResponseWrapper docGenWrap;
        if (apiDetails.CRM_isMock__c) {
            response.setStatusCode(200);
            response.setBody(apiDetails.CRM_Mock_Response__c);
            docGenWrap = new CRM_ResponseWrapper(response,getRequestBody,apiDetails);
        } else {
            request.setEndpoint(apiDetails.CRM_ServiceEndPoint__c);      
            request.setBody(body);    
            request.setMethod(apiDetails.CRM_RequestType__c);
            
            if(!String.isBlank(apiDetails.CRM_ClientUsername__c) && !String.isBlank(apiDetails.CRM_ClientPassword__c)){
                Blob headerValue = Blob.valueOf(apiDetails.CRM_ClientUsername__c + ':' + apidetails.CRM_ClientPassword__c);
                String authorizationHeader = 'Basic ' + EncodingUtil.base64Encode(headerValue);        
                request.setHeader('Authorization', authorizationHeader);
            }
            request.setHeader('Content-Type', 'application/json');  
            request.setHeader(CRM_Constants.VAR_HEADER_VALUE,System.Label.Header_x_api_key);
            response = sendRequest(request);
            docGenWrap = new CRM_ResponseWrapper(response,getRequestBody,apiDetails);
        }
        return docGenWrap;
    }  
    
    /*****************************************************
* Method Name: callFinOneAPI
* Author     : 
* Description: This method is used to make callout with finone
* Created Date: 14/02/2023
* Related Component : 
*****************************************************/
    public static void calloutFinOneAPI(String wOrderId, String requestBody, String actionName) {
        CRM_WebService__mdt loanDetail = CRM_WebService__mdt.getInstance(actionName);
        blob credentials = Blob.valueOf(loanDetail.CRM_ClientUsername__c + ':' + loanDetail.CRM_ClientPassword__c);
        HttpResponse response;
        try {
            Http http = new HTTP();
            HttpRequest request = new HttpRequest();
            request.setEndpoint(loanDetail.CRM_ServiceEndPoint__c);
            request.setBody(requestBody);
            request.setMethod(loanDetail.CRM_RequestType__c);
            String encodedCredentials = EncodingUtil.base64Encode(credentials);
            request.setHeader('Authorization', 'Basic ' + encodedCredentials);
            request.setHeader('Content-Type', 'application/json');
            request.setHeader('accept', 'application/json');
            request.setHeader('operation-flag', 'R');
            request.setHeader(CRM_Constants.VAR_HEADER_VALUE,System.Label.Header_x_api_key);
            CRM_WebService__mdt crm_Addressmdt = [select CRM_Mock_Response__c, CRM_isMock__c, Label, CRM_isLogEnabled__c, CRM_ServiceEndPoint__c, CRM_RequestType__c, CRM_ContentType__c, CRM_AuthorizationType__c, CRM_Client_Id__c, CRM_Client_Secret_Key__c from CRM_WebService__mdt where label =: actionName];
            if (crm_Addressmdt.CRM_isMock__c && Test.isRunningTest()) {
                HttpResponse responsemock = new HttpResponse();
                responsemock.setStatusCode(200);
                responseMock.setBody(crm_Addressmdt.CRM_Mock_Response__c);
                response = responsemock;
            } else {
                response = http.send(request);
                Integer statusCode = response.getStatusCode();
                system.debug('responce' + response.getBody());
                if (statusCode == 200) {
                    if (actionName == System.Label.CRM_Address) {
                        Map < String, String > responseMap = (Map < String, String > ) JSON.deserialize(response.getBody(), Map < String, String > .Class);
                        if (responseMap.containsKey(System.Label.CRM_Remarks) &&
                            responseMap.containsKey(System.Label.CRM_Error_Message) && responseMap.get(System.Label.CRM_Remarks) == System.Label.CRM_Data_Saved_Message &&
                            String.isEmpty(responseMap.get(System.Label.CRM_Error_Message))) {
                                CRM_Departmental_TaskTriggerExecution.updateDepartmentTask(System.Label.CRM_Success_Message, null, wOrderId, actionName);
                            } else {
                                CRM_Departmental_TaskTriggerExecution.updateDepartmentTask(System.Label.CRM_Constant_Error, responseMap.get(System.Label.CRM_Error_Message), wOrderId, actionName);
                            }
                    }
                    if (actionName == CRM_Constants.VAR_PDDUPDATE) {
                        CRM_Departmental_TaskTriggerExecution.getStatus(response, wOrderId, actionName);
                    }
                } else {
                    CRM_Departmental_TaskTriggerExecution.updateDepartmentTask(System.Label.CRM_Constant_Error, response.getBody(), wOrderId, actionName);
                }
            }
        } catch (exception e) {
            CRM_Departmental_TaskTriggerExecution.updateDepartmentTask(System.Label.CRM_Constant_Error, e.getMessage(), wOrderId, actionName);
        }
    }
    
  /*  public static HttpResponse apiCallout(CRM_WebService__mdt integrationDetail,String requestBody, HttpRequest request){
        HttpResponse response;        
        Http http = new HTTP();
        String purgingFlag; //LCPS 272
        String purgeRequest; //LCPS 272
        
        system.debug('requestBody---->'+requestBody);
        
        if(request == null && integrationDetail != null){
            request = new HttpRequest();               
            request.setEndpoint(integrationDetail.CRM_ServiceEndPoint__c);
            system.debug('endpoint-->'+request.getEndPoint());
            //LCPS 272 Start
            if( !String.isBlank(requestBody) && integrationDetail.MasterLabel.equalsIgnoreCase(Label.CRM_ContactUpdate)){
                String[] requestParams = requestBody.split(',');
                for(String requestParam : requestParams){
                    if(requestParam.contains(CRM_Constants.VAR_IS_PURGED)){   
                        purgeRequest = requestParam; // "isPurged":"Yes"} 
                        purgingFlag = requestParam.substringAfter(':').replaceAll('[":}]',' ').trim(); // Yes or No
                        break;
                    }
                }
                //remove isPurged Key Values from request body 
                requestBody = requestBody.remove(purgeRequest).removeEnd(',')+'}';
                request.setBody(requestBody);
                system.debug('endpoint-->digikyc'+request.getBody());
                //Pass the isPurged flag value in Header 
                request.setHeader(CRM_Constants.VAR_IS_PURGED, purgingFlag == CRM_Constants.VAR_PurgingFlagYes ? CRM_Constants.VAR_Yes : CRM_Constants.VAR_No);
                System.debug('request Header==='+request.getHeader(CRM_Constants.VAR_IS_PURGED));
                
            }else{ //LCPS 272 End
                // Set Request Body
                if(!String.isBlank(requestBody)){
                     system.debug('requestBody---->'+request.getBody());
                    request.setBody(requestBody);
                system.debug('requestBody1---->'+request.getBody());
                }
                   
            }
            
            // Set Authorization in Header
            if(!String.isBlank(integrationDetail.CRM_ClientUsername__c) && !String.isBlank(integrationDetail.CRM_ClientPassword__c)){
                Blob headerValue = Blob.valueOf(integrationDetail.CRM_ClientUsername__c + ':' + integrationDetail.CRM_ClientPassword__c);
                String authorizationHeader = 'Basic ' + EncodingUtil.base64Encode(headerValue);        
                request.setHeader('Authorization', authorizationHeader);
            }
            System.debug('integration details==='+integrationDetail);
            request.setHeader('Content-Type', 'application/json');
            request.setHeader('accept', 'application/json');
            request.setHeader('operation-flag', 'R');
           
            system.debug('before Closure letter');
           // if(integrationDetail.MasterLabel.equalsIgnoreCase(Label.CRM_ClosureLetter)){
                system.debug('Closure letter');
            request.setHeader(CRM_Constants.VAR_HEADER_VALUE,System.Label.Header_x_api_key);
            request.setMethod(integrationDetail.CRM_RequestType__c);
            System.debug('request Header==='+request.getHeader(CRM_Constants.VAR_IS_PURGED));
        }
        if (integrationDetail != null && integrationDetail.CRM_isMock__c) {
            HttpResponse responseMock = new HttpResponse();
            responseMock.setStatusCode(200);
            responseMock.setBody(integrationDetail.CRM_Mock_Response__c);
            response = responsemock;
            responseMock.setBody(integrationDetail.CRM_Mock_Response__c);
            
        } else {
            if(!Test.isRunningTest()){
                system.debug('requestfinal-->'+request.getBody());
                System.debug('request Header==='+request.getHeader(CRM_Constants.VAR_IS_PURGED));
                response = http.send(request);                
            }
            else {
                response = new HttpResponse();
                response.setBody(integrationDetail.CRM_Mock_Response__c);
                response.setStatusCode(200);
            }
        }               
        
        return response;
    }
    */
    public static HttpResponse apiCallout(CRM_WebService__mdt integrationDetail, String requestBody, HttpRequest request){
    HttpResponse response;
    Http http = new Http();
    String purgingFlag;
    String purgeRequest;

    Boolean useJwt = isJwtEnabled(integrationDetail);

    if(request == null && integrationDetail != null){
        request = new HttpRequest();
        request.setEndpoint(integrationDetail.CRM_ServiceEndPoint__c);

        if( !String.isBlank(requestBody) && integrationDetail.MasterLabel.equalsIgnoreCase(Label.CRM_ContactUpdate)){
            String[] requestParams = requestBody.split(',');
            for(String requestParam : requestParams){
                if(requestParam.contains(CRM_Constants.VAR_IS_PURGED)){
                    purgeRequest = requestParam;
                    purgingFlag = requestParam.substringAfter(':').replaceAll('[":}]',' ').trim();
                    break;
                }
            }
            requestBody = requestBody.remove(purgeRequest).removeEnd(',')+'}';
            request.setBody(requestBody);
            request.setHeader(CRM_Constants.VAR_IS_PURGED,
                purgingFlag == CRM_Constants.VAR_PurgingFlagYes ? CRM_Constants.VAR_Yes : CRM_Constants.VAR_No);
        } else {
            if(!String.isBlank(requestBody)){
                request.setBody(requestBody);
            }
        }

        // Legacy auth only when JWT is NOT enabled for this API.
        // With JWT, Authorization: Bearer <token> is added in sendWithJwtRetry.
        if(!useJwt){
            if(!String.isBlank(integrationDetail.CRM_ClientUsername__c) && !String.isBlank(integrationDetail.CRM_ClientPassword__c)){
                Blob headerValue = Blob.valueOf(integrationDetail.CRM_ClientUsername__c + ':' + integrationDetail.CRM_ClientPassword__c);
                request.setHeader('Authorization', 'Basic ' + EncodingUtil.base64Encode(headerValue));
            }
            request.setHeader(CRM_Constants.VAR_HEADER_VALUE, System.Label.Header_x_api_key);
        }

        request.setHeader('Content-Type', 'application/json');
        request.setHeader('accept', 'application/json');
        request.setHeader('operation-flag', 'R');
        request.setMethod(integrationDetail.CRM_RequestType__c);

        if(integrationDetail.CRM_TimeOutPeriod__c != null){
            request.setTimeout(Integer.valueOf(integrationDetail.CRM_TimeOutPeriod__c));
        }
    }

    if (integrationDetail != null && integrationDetail.CRM_isMock__c) {
        response = new HttpResponse();
        response.setStatusCode(200);
        response.setBody(integrationDetail.CRM_Mock_Response__c);
    } else {
        if(!Test.isRunningTest()){
            try {
                // JWT: use cached token, on 401 refresh token and retry (max 3)
                response = useJwt ? sendWithJwtRetry(request) : http.send(request);
            } catch (CalloutException e) {
                // e.g. token API failed - return a response so callers can log it
                response = new HttpResponse();
                response.setStatusCode(500);
                response.setStatus('Callout Failed');
                response.setBody(CRM_Constants.VAR_BODY_ERROR + e.getMessage() + '"}');
            }
        } else {
            response = new HttpResponse();
            response.setBody(integrationDetail.CRM_Mock_Response__c);
            response.setStatusCode(200);
        }
    }
    return response;
}
    /*****************************************************
* Method Name:  getAWSService
* Author     :  Birlasoft
* Description:  Prepare HttpRequest and return HttpResponse for AWSService
* Created Date: 10/01/2023
* Related Component : 
*****************************************************/
    public static HttpResponse getAWSService(CRM_WebService__mdt apiDetails) {
        HttpRequest request = new HttpRequest();
        HttpResponse response = new HttpResponse(); 
        if (apiDetails.CRM_isMock__c) {
            response.setStatusCode(200);
            response.setBody(apiDetails.CRM_Mock_Response__c);
        }else {
            request.setEndpoint(apiDetails.CRM_ServiceEndPoint__c);
            request.setMethod(apiDetails.CRM_RequestType__c);
            if (apiDetails.CRM_TimeOutPeriod__c != null) {
                integer timeout = Integer.valueOf(apiDetails.CRM_TimeOutPeriod__c);
                request.setTimeout(timeout);
            }
            request.setHeader(CRM_Constants.VAR_HEADER_CONTENT_TYPE,'application/xml');
            request.setHeader(CRM_Constants.VAR_HEADER_VALUE,System.Label.Header_x_api_key);
            if(!Test.isRunningTest()){  
                response = sendRequest(request);
                system.debug('response-->'+response.getBody());
            }
            else {
                system.debug('apiDetails.CRM_Mock_Response__c'+apiDetails.CRM_Mock_Response__c);    
                response.setStatusCode(200);
                response.setBody(apiDetails.CRM_Mock_Response__c);
            }
            
        }
        return response;
        
    }
    /*****************************************************
* Method Name:  GetEmailTranslateResponse
* Author     :  Pavan
* Description:  Prepare HttpRequest and return HttpResponse for EmailTranslateResponse
* Created Date: 24/12/2025
* Related Component : 
*****************************************************/
    public static HttpResponse getEmailTranslateResponse(String prompt, String language){
         HttpRequest request = new HttpRequest();
        HttpResponse response = new HttpResponse(); 
        CRM_WebService__mdt serviceDetails = [SELECT Id, CRM_ServiceEndPoint__c, CRM_Client_Secret_Key__c, 
                                                       CRM_RequestType__c, CRM_Header__c, CRM_TimeOutPeriod__c 
                                                FROM CRM_WebService__mdt 
                                                WHERE MasterLabel = :CRM_Constants.VAR_WEB_EMAIL_TRANS 
                                                LIMIT 1];
            String seachQueryEscaped = prompt.trim();
            
            String systemMessage = CRM_Constants.VAR_EMAIL_TRANS_MSG1 + language + CRM_Constants.VAR_EMAIL_TRANS_MSG2;
            
            String cleanSystem = systemMessage
                .replaceAll(CRM_Constants.VAR_WEB_EMAIL_TRANS_REP, '') 
                .replace('"','')                      
                .replace('\\','');                    
            String cleanUser = seachQueryEscaped
                .replaceAll(CRM_Constants.VAR_WEB_EMAIL_TRANS_REP, '')
                .replace('"','')
                .replace('\\','');

            
            String reqBody = CRM_Constants.VAR_EMAIL_TRANS_REQLINE1 + cleanSystem + CRM_Constants.VAR_EMAIL_TRANS_REQLINE2+ cleanUser + CRM_Constants.VAR_EMAIL_TRANS_REQLINE3;
           	if (!CRM_Email_Translator_Controller.isValidJson(reqBody)) {
        		throw new CalloutException('Invalid JSON payload generated.');
    		}
            
            request.setHeader(CRM_Constants.VAR_HEADER_AUTHORIZATION, CRM_Constants.VAR_BEARER + serviceDetails.CRM_Client_Secret_Key__c);
            request.setEndpoint(serviceDetails.CRM_ServiceEndPoint__c);
            request.setMethod(serviceDetails.CRM_RequestType__c);
            request.setHeader(CRM_Constants.VAR_HEADER_CONTENT_TYPE, CRM_Constants.VAR_HEADER_APP_JSON);
            request.setTimeout(Integer.valueOf(serviceDetails.CRM_TimeOutPeriod__c));
            request.setBody(reqBody);
            response = sendRequest(request);
        system.debug('calloutresponse___> '+response);
         system.debug('calloutresponsegetBody___> '+response.getBody());
        return response;
        
        
    }
    
    /* Added by Akash for LCPS-131 */
    public static HttpRequest getCrossSellData(CRM_CrossSellUtil.productwrapper data){
        String todayDate = String.valueOf(system.today());
        String lastUpdatedID = data.lastRecId;
        HttpRequest req = new HttpRequest();
        String dataLimit = CRM_Cross_Sell_Config__mdt.getInstance('DataLimit').Value__c;
        req.setHeader(CRM_Constants.VAR_HEADER_CONTENT_TYPE, CRM_Constants.VAR_HEADER_APP_JSON);
        req.setTimeOut(120000);
        //replaced > with %3E
        if(data.getAllActiveCrossSell.equalsIgnoreCase('TRUE')){
            String getDataSince = CRM_Cross_Sell_Config__mdt.getInstance('GetDataSinceCreatedDate').Value__c;
            req.setEndpoint('callout:CRM_Cross_Sell/services/data/v57.0/query/?q=SELECT+Name,MobileAppPriority__c,LoanID__c,Id,LoanID__r.LMSApplicationID__c,Expiration_Date__c,createddate,LoanID__r.LMSAppID__c,App_ID__c,Eligible_for_Cross_PL__c,Agency__c,Agreement_ID__c,Assigned_back_to_caller__c,Branch_Name__c,Calling_date__c,City_of_Purchase__c,Contact__c,Customer_Name__c,Dealer_Code__c,Dealer_Name__c,Disbursal_Date__c,Disposition__c,ExternalId__c,Extraction_Date__c,Lead_Status__c,Location__c,New_Oppprtunity__c,LPL_LoanStatus__c,LPL_Stage__c,LPL_MaturityDate__c,Minimum_Loan_Amount__c,Tenure__c,Tenure_12_Months__c,Tenure_24_Months__c,Tenure_30_Months__c,Tenure_36_Months__c,Tenure_48_Months__c+FROM+CRM_Cross_Sell_Data__c+WHERE+Createddate+=LAST_N_DAYS:' + getDataSince + '+AND+Id+%3E\''
                            + lastUpdatedID + '\'+ORDER+BY+ID+ASC+LIMIT+' + dataLimit);
        }
        else{
            String everyDaySyncDays = CRM_Cross_Sell_Config__mdt.getInstance('EveryDaySyncDays').Value__c;
            req.setEndpoint('callout:CRM_Cross_Sell/services/data/v57.0/query/?q=SELECT+Name,MobileAppPriority__c,LoanID__c,Id,LoanID__r.LMSApplicationID__c,Expiration_Date__c,createddate,LoanID__r.LMSAppID__c,App_ID__c,Eligible_for_Cross_PL__c,Agency__c,Agreement_ID__c,Assigned_back_to_caller__c,Branch_Name__c,Calling_date__c,City_of_Purchase__c,Contact__c,Customer_Name__c,Dealer_Code__c,Dealer_Name__c,Disbursal_Date__c,Disposition__c,ExternalId__c,Extraction_Date__c,Lead_Status__c,Location__c,New_Oppprtunity__c,LPL_LoanStatus__c,LPL_Stage__c,LPL_MaturityDate__c,Minimum_Loan_Amount__c,Tenure__c,Tenure_12_Months__c,Tenure_24_Months__c,Tenure_30_Months__c,Tenure_36_Months__c,Tenure_48_Months__c+FROM+CRM_Cross_Sell_Data__c+WHERE+Expiration_Date__c+%3E=TODAY+AND+Id+%3E\''
                            +lastUpdatedID + '\'+AND+LASTMODIFIEDDATE=LAST_N_DAYS:' + everyDaySyncDays + '+ORDER+BY+ID+ASC+LIMIT+' + dataLimit);
        }
        req.setMethod(data.crossSellDataConfig.CRM_RequestType__c);       
        return req;
    } 
    
    /* Added by Akash for LCPS-131 */
    public static HttpRequest patchCrossSellData(CRM_WebService__mdt dataSyncConfig, String endPointURL, String authorizationHeader){
        HttpRequest httpRequest =  new HttpRequest();
        httpRequest.setMethod(dataSyncConfig.CRM_RequestType__c);
        httpRequest.setEndpoint(endPointURL);
        httpRequest.setHeader(CRM_Constants.VAR_HEADER_CONTENT_TYPE, dataSyncConfig.CRM_ContentType__c);
        Return httpRequest;
    }
    /* Ended by Akash for LCPS-131 */
    
    /* Added by Akash for LCPS - 754 */
    public static HttpRequest postToELM(CRM_WebService__mdt dataSyncConfig, String endPointURL, String authorizationHeader){
        HttpRequest httpRequest =  new HttpRequest();
        httpRequest.setMethod(dataSyncConfig.CRM_RequestType__c);
        httpRequest.setEndpoint(endPointURL);
        system.debug('endPointURL===========>'+endPointURL);
        system.debug('requestType===========>'+dataSyncConfig.CRM_RequestType__c);
        httpRequest.setHeader(CRM_Constants.VAR_HEADER_CONTENT_TYPE, dataSyncConfig.CRM_ContentType__c);
        system.debug('header===========>'+httpRequest.getHeader(CRM_Constants.VAR_HEADER_CONTENT_TYPE));
        Return httpRequest;
    }
    /* Ended by Akash for LCPS - 754 */
    
    // Added by Sadanand LCPS-731
    public static Map<String, Object> startKycProcess(CRM_DigiKYCCompController.KycRequest request) {
        Map<String, Object> returningMap = new Map<String, Object>();
        try {
            List<CRM_WebService__mdt> apiData = [SELECT Id, CRM_ServiceEndPoint__c, CRM_JSONBody__c, CRM_ClientUsername__c, CRM_ClientPassword__c, CRM_RequestType__c,CRM_Use_JWT_c__c FROM CRM_WebService__mdt WHERE MasterLabel = :CRM_Constants.VAR_CRM_KYC];
            
            if (apiData != null && apiData.size() > 0) {
                HttpRequest req = new HttpRequest();
                req.setEndpoint(apiData[0].CRM_ServiceEndPoint__c);
                req.setMethod(apiData[0].CRM_RequestType__c);
                req.setHeader(CRM_Constants.VAR_HEADER_CONTENT_TYPE, CRM_Constants.VAR_HEADER_APP_JSON);
               /* LCPS 1117 Commented by Keerthana
                req.setHeader(CRM_Constants.VAR_HEADER_AUTHORIZATION, CRM_Constants.VAR_BASIC + ' ' + EncodingUtil.base64Encode(Blob.valueOf(apiData[0].CRM_ClientUsername__c + ':' + apiData[0].CRM_ClientPassword__c)));
                req.setHeader(CRM_Constants.VAR_HEADER_VALUE,System.Label.Header_x_api_key); */
                req.setTimeout(120000);
                Map<String, Object> requestBody = new Map<String, Object>();
                requestBody.put(CRM_Constants.VAR_Languages, new Map<String, String>{CRM_Constants.VAR_EN_Small => CRM_Constants.VAR_ENG});
                requestBody.put(CRM_Constants.VAR_Inputs, new Map<String, String>{
                    CRM_Constants.VAR_Selfiebase64format => String.isNotBlank(request.Selfiebase64format) ? request.Selfiebase64format : '', // Added by Sadanand LCPS-835
                        CRM_Constants.VAR_SelfiePresent => String.isNotBlank(request.SelfiePresent) ? request.SelfiePresent.toLowerCase() : '', // Added by Sadanand LCPS-835
                            CRM_Constants.VAR_MobileOTPRequired => request.MobileOTPRequired,
                            CRM_Constants.VAR_ApplicationId_Text => request.applicationId,
                            CRM_Constants.VAR_Mobile => request.mobile,
                            CRM_Constants.VAR_Name => request.name
                            });
                requestBody.put(CRM_Constants.VAR_WorkflowId, request.workflowId);
                requestBody.put(CRM_Constants.VAR_DefaultLanguage, CRM_Constants.VAR_EN_Small);
                requestBody.put(CRM_Constants.VAR_TransactionId, request.transactionId);
                
                String jsonBody = JSON.serialize(requestBody);
                req.setBody(jsonBody);
                system.debug('res_status_code---'+req.getBody());
                HttpResponse res;
               /* Http http = new Http();
                HttpResponse res = http.send(req);*/
                if (CRM_CalloutUtil.isJwtEnabled(apiData[0])) {
                // Bearer header, 401 refresh and retry are all handled inside
                res = CRM_CalloutUtil.sendWithJwtRetry(req);
            }
                system.debug('res_status_code---'+res.getStatusCode());
                
                if (res.getStatusCode() == Integer.valueOf(CRM_Constants.VAR_200)
                    || res.getStatusCode() == Integer.valueOf(CRM_Constants.VAR_201)
                    || res.getStatusCode() == Integer.valueOf(CRM_Constants.VAR_202)
                    || res.getStatusCode() == Integer.valueOf(CRM_Constants.VAR_203)
                    || res.getStatusCode() == Integer.valueOf(CRM_Constants.VAR_204)) {
                        returningMap.put(CRM_Constants.VAR_Status, CRM_Constants.VAR_SUCCESS);
                        returningMap.put(CRM_Constants.VAR_body, res.getBody());
                    } else {
                        String ErrorMessage = CRM_Constants.VAR_ERROR_DESCRIPTION + ': ' + res.getStatusCode() + ' - ' + res.getBody();
                        returningMap.put(CRM_Constants.VAR_Status, CRM_Constants.VAR_ERROR);
                        returningMap.put(System.Label.CRM_Message, ErrorMessage);
                        CRM_Integration_Log__c intLog = new CRM_Integration_Log__c(CRM_Flow_Name__c = CRM_Constants.VAR_CRM_DigiKyc_Flow, CRM_Description__c = ErrorMessage != null && ErrorMessage.length()> 32000 ? ErrorMessage.substring(0, 31999): ErrorMessage);
                        Insert intLog;
                    }
            }
        } catch (Exception ex) {
            returningMap.put(CRM_Constants.VAR_Status, CRM_Constants.VAR_ERROR);
            returningMap.put(System.Label.CRM_Message, ex.getMessage());
            CRM_Integration_Log__c intLog = new CRM_Integration_Log__c(CRM_Flow_Name__c = CRM_Constants.VAR_CRM_DigiKyc_Flow,CRM_Description__c = ex.getMessage());
            Insert intLog;
        }
        return returningMap;
    }
    
    /*
Method Name         :   startGenAIProcess
Created By          :   Khuldeep P
Creation date       :   18-02-2025
Description         :   This Mthod is used to perfom callOut to middlware with email details for GenAI.

public static Map<String, Object> startGenAIProcess(List<CRM_GenAIController.genAIRequest> requests) {
Map<String, Object> returnMap = new Map<String, Object>();
try {
CRM_WebService__mdt apiData = CRM_WebService__mdt.getInstance(CRM_Constants.VAR_CRM_GenAI); 
if (apiData != null) {
HttpRequest req = new HttpRequest();
req.setEndpoint(apiData.CRM_ServiceEndPoint__c);
req.setMethod(apiData.CRM_RequestType__c);
req.setHeader(CRM_Constants.VAR_HEADER_CONTENT_TYPE, CRM_Constants.VAR_HEADER_APP_JSON);
req.setHeader(CRM_Constants.VAR_HEADER_AUTHORIZATION, CRM_Constants.VAR_BASIC + ' ' + EncodingUtil.base64Encode(Blob.valueOf(apiData.CRM_ClientUsername__c + ':' + apiData.CRM_ClientPassword__c)));
req.setHeader(CRM_Constants.VAR_HEADER_VALUE,System.Label.Header_x_api_key);
List<Map<String, Object>> bulkRequestBody = new List<Map<String, Object>>();

for (CRM_GenAIController.genAIRequest request : requests) {
Map<String, Object> requestBody = new Map<String, Object>();
requestBody.put(CRM_Constants.VAR_CASE_NUMBER, request.caseNumber);

Map<String, Object> emailDetails = new Map<String, Object>{
CRM_Constants.VAR_FROM_ADDRESS => request.fromAddresss, 
CRM_Constants.VAR_TO_ADDRESS => request.to, 
CRM_Constants.VAR_CC_ADDRESS => String.isNotBlank(request.cc) ? request.cc : '',
CRM_Constants.VAR_EMAIL_SUBJECT => request.subject,
CRM_Constants.VAR_EMAIL_BODY => request.body.replaceAll('\n', ''),
CRM_Constants.VAR_HASATTACHMENTS => Boolean.valueOf(request.hasAttachments)
};

requestBody.put(CRM_Constants.VAR_EMAIL_DETAILS, emailDetails);
requestBody.put(CRM_Constants.VAR_CASESOURCEEMAIL, request.caseSourceEmail);
requestBody.put(CRM_Constants.VAR_GENAI_CASEID, request.caseId);

bulkRequestBody.add(requestBody);
}
System.debug('bulkRequestBody======>'+bulkRequestBody);
system.debug('requestBody-->'+bulkRequestBody);
String jsonBody = JSON.serialize(bulkRequestBody);

req.setBody(jsonBody);
system.debug('jsonBody-->'+jsonBody);

Http http = new Http();
HttpResponse res = http.send(req);
system.debug('resCode-->'+res.getStatusCode());  
system.debug('res-->'+res.getBody());  
if (res.getStatusCode() >= Integer.valueOf(CRM_Constants.VAR_200) && res.getStatusCode() <= Integer.valueOf(CRM_Constants.VAR_204)) {
returnMap.put(CRM_Constants.VAR_Status, CRM_Constants.VAR_SUCCESS);
returnMap.put(CRM_Constants.VAR_body, res.getBody());
}else {
String ErrorMessage = CRM_Constants.VAR_ERROR_DESCRIPTION + ': ' + res.getStatusCode() + ' - ' + res.getBody();
returnMap.put(CRM_Constants.VAR_Status, CRM_Constants.VAR_ERROR);
returnMap.put(System.Label.CRM_Message, ErrorMessage);
returnMap.put(CRM_Constants.VAR_body, res.getBody());
CRM_Integration_Log__c intLog = new CRM_Integration_Log__c(CRM_Flow_Name__c = CRM_Constants.VAR_GEN_AI_FLOW, CRM_Description__c = ErrorMessage != null && ErrorMessage.length()> 32000 ? ErrorMessage.substring(0, 31999): ErrorMessage);
Insert intLog;
}
}
}catch (Exception ex) {
returnMap.put(CRM_Constants.VAR_Status, CRM_Constants.VAR_ERROR);
returnMap.put(System.Label.CRM_Message, ex.getMessage());
System.debug('line number-->'+ex.getLineNumber());
CRM_Integration_Log__c intLog = new CRM_Integration_Log__c(CRM_Flow_Name__c = CRM_Constants.VAR_GEN_AI_FLOW,CRM_Description__c = ex.getMessage());
Insert intLog;
}
return returnMap;
}*/
    
    /*
Method Name         :   GenAIFeedBackMechanism
Created By          :   Khuldeep P
Creation date       :   18-02-2025
Description         :   This Mthod is used to perfom callOut to middlware with For GenAI FeedBack Mechanism.

public static Map<String, Object> GenAIFeedBackMechanism(Map<String, String> payload,String caseNumber) {
Map<String, Object> returnMap = new Map<String, Object>();
try {
CRM_WebService__mdt apiData = CRM_WebService__mdt.getInstance(CRM_Constants.VAR_GENAI_FEEDBACK_API);
if (apiData != null) {
HttpRequest req = new HttpRequest();
req.setEndpoint(apiData.CRM_ServiceEndPoint__c);
req.setMethod(apiData.CRM_RequestType__c);
req.setHeader(CRM_Constants.VAR_HEADER_CONTENT_TYPE, CRM_Constants.VAR_HEADER_APP_JSON);
req.setHeader(CRM_Constants.VAR_HEADER_AUTHORIZATION, CRM_Constants.VAR_BASIC + ' ' + EncodingUtil.base64Encode(Blob.valueOf(apiData.CRM_ClientUsername__c + ':' + apiData.CRM_ClientPassword__c)));
String jsonBody = JSON.serialize(payload);
req.setBody(jsonBody);

system.debug('jsonBody-->'+jsonBody);

Http http = new Http();
HttpResponse res = http.send(req);
system.debug('resCode-->'+res.getStatusCode());  
system.debug('res-->'+res.getBody());  

if (res.getStatusCode() >= Integer.valueOf(CRM_Constants.VAR_200) && res.getStatusCode() <= Integer.valueOf(CRM_Constants.VAR_204)) {
returnMap.put(CRM_Constants.VAR_Status, CRM_Constants.VAR_SUCCESS);
returnMap.put(CRM_Constants.VAR_body, res.getBody());
}else {
String ErrorMessage = CRM_Constants.VAR_ERROR_DESCRIPTION + ': ' + res.getStatusCode() + ' - ' + res.getBody() + ' - ' + caseNumber;
returnMap.put(CRM_Constants.VAR_Status, CRM_Constants.VAR_ERROR);
returnMap.put(System.Label.CRM_Message, ErrorMessage);
returnMap.put(CRM_Constants.VAR_body, res.getBody());
}

}
}catch (Exception ex) {
returnMap.put(CRM_Constants.VAR_Status, CRM_Constants.VAR_ERROR);
returnMap.put(System.Label.CRM_Message, ex.getMessage());
CRM_Integration_Log__c intLog = new CRM_Integration_Log__c(CRM_Flow_Name__c = CRM_Constants.VAR_GENAI_FEEDBACK_FLOW,CRM_Description__c = ex.getMessage() + '::' + caseNumber + '::' + ex.getLineNumber()) ;
Insert intLog;
}
return returnMap;
}*/
    
    public static Map<String, Object> startGenAIProcess(List<CRM_GenAIController.genAIRequest> requests) {
        Map<String, Object> returnMap = new Map<String, Object>();
        string lastCaseId; 
        try {
            List<Map<String, Object>> bulkRequestBody = new List<Map<String, Object>>();
            Map<String, Object> requestBody = new Map<String, Object>();
            Map<String, Object> emailDetails = new Map<String, Object>();
            
            if (requests != null) {
                for (CRM_GenAIController.genAIRequest request : requests) {
                    lastCaseId = request.caseId;
                    requestBody = new Map<String, Object>();
                    requestBody.put(CRM_Constants.VAR_CASE_NUMBER, request.caseNumber);
                    
                    emailDetails = new Map<String, Object>{
                        CRM_Constants.VAR_FROM_ADDRESS => request.fromAddresss,
                            CRM_Constants.VAR_TO_ADDRESS => request.to,
                            CRM_Constants.VAR_CC_ADDRESS => String.isNotBlank(request.cc) ? request.cc : '',
                                CRM_Constants.VAR_EMAIL_SUBJECT => request.subject,
                                CRM_Constants.VAR_EMAIL_BODY => request.body,//Added by Akash for removal of next line
                                CRM_Constants.VAR_HASATTACHMENTS => Boolean.valueOf(request.hasAttachments)
                                };
                                    
                                    requestBody.put(CRM_Constants.VAR_EMAIL_DETAILS, emailDetails);
                    requestBody.put(CRM_Constants.VAR_CASESOURCEEMAIL, request.caseSourceEmail);
                    requestBody.put(CRM_Constants.VAR_GENAI_CASEID, request.caseId);
                    requestBody.put(CRM_Constants.VAR_QUERYDESCRIPTION, String.isNotBlank(request.queryDescription) ? request.queryDescription : null);
                    requestBody.put(CRM_Constants.VAR_SUBQUERYDESCRIPTION, String.isNotBlank(request.subQuerydescription) ? request.subQuerydescription : null);
                    bulkRequestBody.add(requestBody);
                }
            }
            GenAIRequestParams params = new GenAIRequestParams(bulkRequestBody,CRM_Constants.VAR_CRM_GenAI,CRM_Constants.VAR_GEN_AI_FLOW,lastCaseId);
            
            returnMap = sendGenAIRequest(params);
            
        } catch (Exception ex) {
            String errorMsg = CRM_Constants.VAR_ERROR_DESCRIPTION + '::' + ex.getMessage() + '-' + CRM_Constants.VAR_LINE_NO_BREAK + '::' + ex.getLineNumber();
            fieldsToInsertIntLog = new Map<String, Object>{
                CRM_Constants.VAR_CRM_FLOW_NAME   => CRM_Constants.VAR_GEN_AI_FLOW,
                    CRM_Constants.VAR_CRM_DESCRITPION   => errorMsg
                    };
                        if (String.isNotBlank(lastCaseId)) {
                            fieldsToInsertIntLog.put(CRM_Constants.VAR_CRM_CASE,lastCaseId);
                        }
            logIntegrationError(fieldsToInsertIntLog);
            returnMap.put(CRM_Constants.VAR_Status, CRM_Constants.VAR_ERROR);
            returnMap.put(System.Label.CRM_Message, errorMsg);
        }
        
        return returnMap;
    }
    
    public static Map<String, Object> sendGenAIRequest(GenAIRequestParams params) {
        Map<String, Object> returnMap = new Map<String, Object>();
        try {
            CRM_WebService__mdt apiData = CRM_WebService__mdt.getInstance(params.metadataKey);
            if (apiData != null && params.payload != null) {
                HttpRequest req = new HttpRequest();
                req.setEndpoint(apiData.CRM_ServiceEndPoint__c);
                req.setMethod(apiData.CRM_RequestType__c);
                req.setHeader(CRM_Constants.VAR_HEADER_CONTENT_TYPE, CRM_Constants.VAR_HEADER_APP_JSON);
               /* LCPS 1117
                req.setHeader(CRM_Constants.VAR_HEADER_AUTHORIZATION, CRM_Constants.VAR_BASIC + ' ' +
                              EncodingUtil.base64Encode(Blob.valueOf(apiData.CRM_ClientUsername__c + ':' + apiData.CRM_ClientPassword__c))); */
                
                req.setTimeout(120000);
                
                if (System.Label.Header_x_api_key != null && params.metadataKey == CRM_Constants.VAR_CRM_GenAI) {
                    req.setHeader(CRM_Constants.VAR_HEADER_VALUE, System.Label.Header_x_api_key);
                }
                
                system.debug('requestpayload-->'+params.payload);
                
                String jsonBody = JSON.serialize(params.payload);
                req.setBody(jsonBody);
                system.debug('requestpayload-->'+jsonBody);
                
                Http http = new Http();
               //LCPS 1117 HttpResponse res = http.send(req);
               HttpResponse res;
if (isJwtEnabled(apiData)) {
    // Bearer token is added inside sendWithJwtRetry, which also retries on 401
    res = sendWithJwtRetry(req);
} else {
    req.setHeader(CRM_Constants.VAR_HEADER_AUTHORIZATION, CRM_Constants.VAR_BASIC + ' ' +
        EncodingUtil.base64Encode(Blob.valueOf(apiData.CRM_ClientUsername__c + ':' + apiData.CRM_ClientPassword__c)));
    res = new Http().send(req);
}
                system.debug('res-->'+res.getBody());
                
                if (res.getStatusCode() >= Integer.valueOf(CRM_Constants.VAR_200) && res.getStatusCode() <= Integer.valueOf(CRM_Constants.VAR_204)) {
                    returnMap.put(CRM_Constants.VAR_Status, CRM_Constants.VAR_SUCCESS);
                    returnMap.put(CRM_Constants.VAR_body, res.getBody());
                } else {
                    String errorMessage = CRM_Constants.VAR_ERROR_DESCRIPTION + ': ' + res.getStatusCode() + ' - ' + res.getBody();
                    if (String.isNotBlank(params.caseId)) {
                        errorMessage += ' - ' + params.caseId;
                    }
                    returnMap.put(CRM_Constants.VAR_Status, CRM_Constants.VAR_ERROR);
                    returnMap.put(System.Label.CRM_Message, errorMessage);
                    returnMap.put(CRM_Constants.VAR_body, res.getBody());
                    
                    if (params.metadataKey != CRM_Constants.VAR_GENAI_FEEDBACK_API) {
                        fieldsToInsertIntLog = new Map<String, Object>{
                            CRM_Constants.VAR_CRM_FLOW_NAME   => params.flowName,
                                CRM_Constants.VAR_CRM_DESCRITPION  => errorMessage
                                };
                                    if (String.isNotBlank(params.caseId)) {
                                        fieldsToInsertIntLog.put(CRM_Constants.VAR_CRM_CASE, params.caseId);
                                    }
                        logIntegrationError(fieldsToInsertIntLog);
                    }
                }
            }
        } catch (Exception ex) {
            returnMap.put(CRM_Constants.VAR_Status, CRM_Constants.VAR_ERROR);
            returnMap.put(System.Label.CRM_Message, ex.getMessage());
            String errorMsg = CRM_Constants.VAR_ERROR_DESCRIPTION + '::' + ex.getMessage() + '-' + CRM_Constants.VAR_LINE_NO_BREAK + '::' + ex.getLineNumber();
            fieldsToInsertIntLog = new Map<String, Object>{
                CRM_Constants.VAR_CRM_FLOW_NAME => params.flowName,
                    CRM_Constants.VAR_CRM_DESCRITPION  => errorMsg
                    };
                        if (String.isNotBlank(params.caseId)) {
                            fieldsToInsertIntLog.put(CRM_Constants.VAR_CRM_CASE, params.caseId);
                        }
            logIntegrationError(fieldsToInsertIntLog);
        }
        return returnMap;
    }
    
    /*public static void protectDocument(String password, Blob fileBlob, String fileName) {
String endpoint = 'https://document-intelligence-platform-uat.azurewebsites.net/api/protect?password=' + EncodingUtil.urlEncode(password, 'UTF-8');

HttpRequest req = new HttpRequest();
req.setEndpoint(endpoint);
req.setMethod('POST');
req.setHeader('X-API-Key', '<api_key>'); // Replace with actual API key
String boundary = '---------------------------1234567890';

req.setHeader('Content-Type', 'multipart/form-data; boundary=' + boundary);

// Build multipart/form-data body
String preamble = '--' + boundary + '\r\n' +
'Content-Disposition: form-data; name="document"; filename="' + fileName + '"\r\n' +
'Content-Type: application/pdf\r\n\r\n';

String closing = '\r\n--' + boundary + '--\r\n';

// Convert preamble and closing to Blob
Blob preambleBlob = Blob.valueOf(preamble);
Blob closingBlob = Blob.valueOf(closing);

// Combine all blobs into one body
Blob fullBody = EncodingUtil.base64Decode(
EncodingUtil.base64Encode(preambleBlob) +
EncodingUtil.base64Encode(fileBlob) +
EncodingUtil.base64Encode(closingBlob)
);

req.setBodyAsBlob(fullBody);

Http http = new Http();
try {
HTTPResponse res = http.send(req);
System.debug('Response Status: ' + res.getStatus());
System.debug('Response Body: ' + res.getBody());
} catch (Exception e) {
System.debug('Error during HTTP request: ' + e.getMessage());
}
}



public static void protectDocument(String password, String fileName, Blob fileBlob) {
String apiKey = 'IJE0DSKfsXFAjheIGm6T';
String endpoint = 'https://document-intelligence-platform-uat.azurewebsites.net/api/protect?password=' + EncodingUtil.urlEncode(password, 'UTF-8');
String fileNames = fileName + '.pdf';
HttpRequest req = new HttpRequest();
req.setEndpoint(endpoint);
req.setMethod('POST');
req.setHeader('X-API-Key', apiKey);

String boundary = '--------------------------' + String.valueOf(Crypto.getRandomLong()).replace('-', '');
req.setHeader('Content-Type', 'multipart/form-data; boundary=' + boundary);

String bodyStart = '--' + boundary + '\r\n' +
'Content-Disposition: form-data; name="document"; filename="' + fileNames + '"\r\n' +
'Content-Type: application/pdf\r\n\r\n';

String bodyEnd = '\r\n--' + boundary + '--';

// Convert preamble and closing to Blob
Blob preambleBlob = Blob.valueOf(bodyStart);
Blob closingBlob = Blob.valueOf(bodyEnd);

Blob fullBody = EncodingUtil.base64Decode(
EncodingUtil.base64Encode(preambleBlob) +
EncodingUtil.base64Encode(fileBlob) +
EncodingUtil.base64Encode(closingBlob)
);

req.setBodyAsBlob(fullBody);

Http http = new Http();
HttpResponse res = http.send(req);

System.debug('Response Status: ' + res.getStatus());
System.debug('Response Body: ' + res.getBody());
}

public static Void protectDocument(String password, Blob documentBlob, String documentName) {
HttpRequest req = new HttpRequest();
Http http = new Http();
String apiKey = 'IJE0DSKfsXFAjheIGm6T';
String endpoint = 'https://document-intelligence-platform-uat.azurewebsites.net/api/protect?password=' + EncodingUtil.urlEncode(password, 'UTF-8');
req.setEndpoint(endpoint);
req.setMethod('POST');
req.setHeader('X-API-Key', apiKey);
req.setHeader('Content-Type', 'multipart/form-data; boundary=--boundary_string'); // Define a boundary

String boundary = '--boundary_string';
String body = boundary + '\r\n' +
'Content-Disposition: form-data; name="document"; filename="' + documentName + '"\r\n' +
'Content-Type: application/pdf\r\n\r\n' +
EncodingUtil.base64Encode(documentBlob) + '\r\n' +
boundary + '--';

req.setBody(body);
system.debug('reqbody-->'+req.getBody());

try {
HttpResponse res = http.send(req);
System.debug('Response Status:-->' + res.getStatus());
System.debug('Response Body:-->' + res.getBody());
} catch (Exception e) {
System.debug('Error sending HTTP request: ' + e.getMessage());
}
}

public static void protectDocument(Blob documentBlob, String password, String apiKey) {

String endpoint = 'https://document-intelligence-platform-uat.azurewebsites.net/api/protect?password=' + EncodingUtil.urlEncode(password, 'UTF-8');

HttpRequest request = new HttpRequest();
request.setEndpoint(endpoint);
request.setMethod('POST');
request.setHeader('X-API-Key', apiKey);

String boundary = '----WebKitFormBoundary7MA4YWxkTrZu0gW'; // Can be any unique string
request.setHeader('Content-Type', 'multipart/form-data; boundary=' + boundary);
String body = '';
body += '--' + boundary + '\r\n';
body += 'Content-Disposition: form-data; name="document"; filename="protected_document.pdf"\r\n'; // You can set a dynamic filename if needed
body += 'Content-Type: application/pdf\r\n\r\n'; // Assuming PDF, adjust if other types are used

Blob bodyBlob = Blob.valueOf(body);

Blob finalBodyBlob = Blob.valueOf(bodyBlob.toString() + EncodingUtil.base64Encode(documentBlob) + '\r\n--' + boundary + '--');
String beforeFile = '--' + boundary + '\r\n' +
'Content-Disposition: form-data; name="document"; filename="e8994d2a-2284-4d68-a1bf-571e168fe985_compressed.pdf"\r\n' + // Using the filename from your example
'Content-Type: application/pdf\r\n\r\n';

String afterFile = '\r\n--' + boundary + '--';

Blob requestBodyBlob = Blob.valueOf(beforeFile);
requestBodyBlob.append(documentBlob); // Append the actual document blob
requestBodyBlob.append(Blob.valueOf(afterFile));

request.setBodyAsBlob(requestBodyBlob);
Http http = new Http();
try {
HttpResponse response = http.send(request);

// Process the response
if (response.getStatusCode() == 200) {
System.debug('Successfully protected document.');
System.debug('Response Body: ' + response.getBody());
// Handle the successful response (e.g., parse JSON, get new document)
} else {
System.debug('Error protecting document: ');
System.debug('Status Code: ' + response.getStatusCode());
System.debug('Status: ' + response.getStatus());
System.debug('Body: ' + response.getBody());
// Handle error
}
} catch (System.CalloutException e) {
System.debug('Callout error: ' + e.getMessage());
// Handle callout exception
}
}

public static Void uploadToDocumentIntelligence(Blob fileBlob, String fileName) {
if (fileBlob != null) {
String apiKey = 'IJE0DSKfsXFAjheIGm6T';
Blob encodedBlob = encodeMultipartFileContent(fileBlob, fileName);
String boundary = '----------------------------741e90d31eff';
String uploadEndpointURL = 'https://document-intelligence-platform-uat.azurewebsites.net/api/protect?password=11221122';

HttpRequest req = new HttpRequest();
req.setBodyAsBlob(encodedBlob);
req.setHeader('Content-Type', 'multipart/form-data; boundary=' + boundary);
req.setHeader('X-API-Key', apiKey);
req.setMethod('POST');
req.setEndpoint(uploadEndpointURL);
req.setTimeout(120000); // 2 minutes

Http http = new Http();
HttpResponse res = http.send(req);

System.debug('**Document Intelligence Upload Response:-->' + res.getBody());
Integer statusCode = res.getStatusCode();
System.debug('**Document Intelligence Upload statusCode:-->' +statusCode);

if (statusCode == 200) {

} else {
//throw newMessageException('Error encountered. Status Code: ' + statusCode);
}
} else {
//throw newMessageException('Please provide a file.');
}
}

public static Blob encodeMultipartFileContent(Blob fileBody, String fileName) {
String fileNames = fileName + '.pdf';
String boundary = '----------------------------741e90d31eff';
String header = '--' + boundary + '\n' +
'Content-Disposition: form-data; name="document"; filename="' + fileNames + '";\n' +
'Content-Type: application/pdf';

String footer = '--' + boundary + '--';
String headerEncoded = EncodingUtil.base64Encode(Blob.valueOf(header + '\r\n\r\n'));

// Padding logic to avoid malformed base64
while (headerEncoded.endsWith('=')) {
header += ' ';
headerEncoded = EncodingUtil.base64Encode(Blob.valueOf(header + '\r\n\r\n'));
}

String bodyEncoded = EncodingUtil.base64Encode(fileBody);
Blob finalBlob;
String last4 = bodyEncoded.substring(bodyEncoded.length() - 4);

if (last4.endsWith('==')) {
last4 = last4.substring(0, 2) + '0K';
bodyEncoded = bodyEncoded.substring(0, bodyEncoded.length() - 4) + last4;
String footerEncoded = EncodingUtil.base64Encode(Blob.valueOf(footer));
finalBlob = EncodingUtil.base64Decode(headerEncoded + bodyEncoded + footerEncoded);
} else if (last4.endsWith('=')) {
last4 = last4.substring(0, 3) + 'N';
bodyEncoded = bodyEncoded.substring(0, bodyEncoded.length() - 4) + last4;
footer = '\n' + footer;
String footerEncoded = EncodingUtil.base64Encode(Blob.valueOf(footer));
finalBlob = EncodingUtil.base64Decode(headerEncoded + bodyEncoded + footerEncoded);
} else {
footer = '\r\n' + footer;
String footerEncoded = EncodingUtil.base64Encode(Blob.valueOf(footer));
finalBlob = EncodingUtil.base64Decode(headerEncoded + bodyEncoded + footerEncoded);
}

return finalBlob;
}*/
    
    public static Map<String, Object> passwordProtectionRequest(Map<String, Object> paramMap) {
        Map<String, Object> result = new Map<String, Object>();
        try{
        Blob fileBlob = (Blob)paramMap.get(CRM_Constants.VAR_FILEBLOB);
        String fileName = (String)paramMap.get(CRM_Constants.VAR_DOC_FILENAME);
        String password = (String)paramMap.get(CRM_Constants.VAR_DOC_PASSWORD);
            
        CRM_WebService__mdt apiData = CRM_WebService__mdt.getInstance(CRM_Constants.VAR_CRM_PasswordProtection);
        if(fileBlob != null && apiData != null){
            
            String boundary = CRM_Constants.VAR_SPACE + String.valueOf(Math.abs(Crypto.getRandomInteger()));
            String fileNames = fileName + CRM_Constants.VAR_DOT_PDF;
            String apiKey = Label.CRM_X_API_KEY_PP; 
            
            String preamble = CRM_Constants.VAR_DOUBLE_DASH + boundary + CRM_Constants.VAR_CRLF +
    						  CRM_Constants.VAR_PREAMBLE_DISPOSITION + fileName + '"' + CRM_Constants.VAR_CRLF +
   							  CRM_Constants.VAR_PREAMBLE_CONTENT_TYPE + CRM_Constants.VAR_CRLF + CRM_Constants.VAR_CRLF;

			String epilogue = CRM_Constants.VAR_CRLF + CRM_Constants.VAR_DOUBLE_DASH + boundary + CRM_Constants.VAR_EPILOGUE_SUFFIX;       
            String preambleHex = EncodingUtil.convertToHex(Blob.valueOf(preamble));
            String fileHex = EncodingUtil.convertToHex(fileBlob);
            String epilogueHex = EncodingUtil.convertToHex(Blob.valueOf(epilogue));
            
            String fullHex = preambleHex + fileHex + epilogueHex;
            
            Blob fullBody = EncodingUtil.convertFromHex(fullHex);
            
            HttpRequest req = new HttpRequest();
            req.setEndpoint(apiData.CRM_ServiceEndPoint__c + EncodingUtil.urlEncode(password, CRM_Constants.VAR_UTF));
            req.setMethod(apiData.CRM_RequestType__c);
            req.setTimeout(integer.ValueOf(CRM_Constants.VAR_TIME_OUT));
            req.setHeader(CRM_Constants.VAR_CONTENT_TYPE, CRM_Constants.VAR_MULTIPART_FORMDATA + boundary);
            req.setHeader(CRM_Constants.VAR_X_API_KEY, apiKey);
            req.setBodyAsBlob(fullBody);
            
            system.debug('body--->'+req.getBody());
            system.debug('reqreq-->'+req);
            
            Http http = new Http();
            if(!Test.isRunningTest()){
                HttpResponse res = http.send(req);
                Integer statusCode = res.getStatusCode();
                Blob responseBodyBlob = res.getBodyAsBlob();
                	if (res.getStatusCode() >= Integer.valueOf(CRM_Constants.VAR_200) && res.getStatusCode() <= Integer.valueOf(CRM_Constants.VAR_204)) {
                    	result.put(CRM_Constants.VAR_Status, CRM_Constants.VAR_SUCCESS);
                    	result.put(CRM_Constants.VAR_BLOB, responseBodyBlob);
                	} else {
                    	String errorMessage = CRM_Constants.VAR_ERROR_DESCRIPTION + ': ' + res.getStatusCode() + ' - ' + res.getBody();
                    	result.put(CRM_Constants.VAR_Status, CRM_Constants.VAR_FAILURE);
                    	result.put(System.Label.CRM_Message, errorMessage);
                    	result.put(CRM_Constants.VAR_body, res.getBody());
                	}
                System.debug('Status Code:--->' + res.getStatusCode());
                System.debug('Response Body:-->' + res.getBody());
            }else{
                HttpResponse response = new HttpResponse();
                response.setStatusCode(Integer.valueOf(CRM_Constants.VAR_200));
                response.setBody(CRM_Constants.VAR_MOCK_TEXT); 
                Blob responseBodyBlob = Blob.valueOf(response.getBody());
            } 
        }
        }catch(Exception ex){
            String errorMsg = CRM_Constants.VAR_ERROR_DESCRIPTION + '::' + ex.getMessage() + '-' + CRM_Constants.VAR_LINE_NO_BREAK + '::' + ex.getLineNumber() + ':::' + ex.getStackTraceString();
            result.put(CRM_Constants.VAR_Status, CRM_Constants.VAR_FAILURE);
        	result.put(System.Label.CRM_Message, errorMsg);
        	fieldsToInsertIntLog = new Map<String, Object>{
                CRM_Constants.VAR_CRM_FLOW_NAME => CRM_Constants.VAR_CRM_PASS_PROTECT_CALLOUT_FAIL,
                    CRM_Constants.VAR_CRM_DESCRITPION  => errorMsg
                    };
            logIntegrationError(fieldsToInsertIntLog);
        }
        return result;
        
    }
    
    //Added by Akash for ELM Portal LCPS - 754
    public static String ELMPortalTokenRequest() {
    String elmToken = '';
    
    // Retrieve configuration
    CRM_WebService__mdt elmAPIConfig = CRM_WebService__mdt.getInstance(CRM_Constants.VAR_ELMAPI);
    if (elmAPIConfig == null) {
        System.debug('Missing WebService configuration: ' + CRM_Constants.VAR_ELMAPI);
        return elmToken;
    }

    // Prepare HTTP Request
    HttpRequest req = new HttpRequest();
    req.setEndpoint(elmAPIConfig.CRM_ServiceEndPoint__c);
    req.setMethod(elmAPIConfig.CRM_RequestType__c);
    req.setHeader(CRM_Constants.VAR_HEADER_CONTENT_TYPE, CRM_Constants.VAR_HEADER_APP_URLENCODED);

    // Build Request Body
    Map<String, String> requestParams = new Map<String, String>{
        CRM_Constants.VAR_CLIENTID     => elmAPIConfig.CRM_Client_Id__c,
        CRM_Constants.VAR_CLIENTSECRET => elmAPIConfig.CRM_Client_Secret_Key__c,
        CRM_Constants.VAR_GRANTTYPE    => elmAPIConfig.CRM_WebService_Grant_Type__c,
        CRM_Constants.VAR_SCOPE        => elmAPIConfig.CRM_AuthorizationType__c
    };

    // Convert Map → URL-Encoded String
    List<String> encodedPairs = new List<String>();
    for (String key : requestParams.keySet()) {
        encodedPairs.add(
            EncodingUtil.urlEncode(key, CRM_Constants.VAR_UTF) + '=' + 
            EncodingUtil.urlEncode(requestParams.get(key), CRM_Constants.VAR_UTF)
        );
    }
    String requestBody = String.join(encodedPairs, CRM_Constants.VAR_AMP);
    req.setBody(requestBody);

    System.debug('📤 Request Body: ' + requestBody);

    // Send HTTP Request
    Http http = new Http();
    HttpResponse res;
    try {
        res = http.send(req);
        System.debug('📥 Response Code: ' + res.getStatusCode());
        System.debug('📥 Response Body: ' + res.getBody());
    } catch (Exception e) {
        logIntegrationError('ELM API Connection Failed: ' + e.getMessage());
        return elmToken;
    }

    // Handle Success Responses
    if (res.getStatusCode() >= 200 && res.getStatusCode() <= 204) {
        Map<String, Object> responseMap = (Map<String, Object>) JSON.deserializeUntyped(res.getBody());
        elmToken = (String) responseMap.get(CRM_Constants.VAR_ACCESSTOKEN);
        System.debug('✅ Access Token: ' + elmToken);
    } else {
        String errorMsg = 'Error: ' + res.getStatusCode() + ' - ' + res.getBody();
        logIntegrationError(errorMsg);
    }

    return elmToken;
}

// Utility method for logging integration errors
private static void logIntegrationError(String errorMsg) {
    if (errorMsg == null) return;
    CRM_Integration_Log__c log = new CRM_Integration_Log__c(
        CRM_Flow_Name__c  = CRM_Constants.VAR_CRMELMAPI,
        CRM_Description__c = errorMsg.length() > 32000 ? errorMsg.substring(0, 31999) : errorMsg
    );
    insert log;
}

    public Static String ELMPortalPOSTRequest(String jsonBody, String endPointURL, CRM_WebService__mdt dataSyncConfig, String accessToken){
        // Create and configure HTTP request
        HttpRequest httpRequest = new HttpRequest();
        httpRequest.setMethod(dataSyncConfig.CRM_RequestType__c);
        httpRequest.setEndpoint(endPointURL);
        httpRequest.setHeader(CRM_Constants.VAR_HEADER_CONTENT_TYPE, dataSyncConfig.CRM_ContentType__c);
        httpRequest.setHeader(CRM_Constants.VAR_HEADER_AUTHORIZATION, CRM_Constants.VAR_BEARER + accessToken);
        httpRequest.setBody(jsonBody);

        // Debug request
        System.debug('POST JSON Body: ' + jsonBody);

        // Send HTTP request
        Http http = new Http();
        HttpResponse res = http.send(httpRequest);

        // Debug response
        Integer statusCode = res.getStatusCode();
        String responseBody = res.getBody();
        System.debug('Response Status Code: ' + statusCode);
        System.debug('Response Body: ' + responseBody);

        // Handle response
        Set<Integer> successStatusCodes = new Set<Integer>{
            Integer.valueOf(CRM_Constants.VAR_200),
            Integer.valueOf(CRM_Constants.VAR_201),
            Integer.valueOf(CRM_Constants.VAR_202),
            Integer.valueOf(CRM_Constants.VAR_203),
            Integer.valueOf(CRM_Constants.VAR_204)
        };

        String resBody;
        if (successStatusCodes.contains(statusCode)) {
            resBody = responseBody;
        } else {
            String errorMessage = CRM_Constants.VAR_ERROR_DESCRIPTION + ': ' + statusCode + ' - ' + (responseBody != null ? responseBody : 'No response body');
            if (errorMessage.length() > 32000) {
                errorMessage = errorMessage.substring(0, 31999);
            }

            CRM_Integration_Log__c intLog = new CRM_Integration_Log__c(
                CRM_Flow_Name__c = CRM_Constants.VAR_POSTELMDATA,
                CRM_Description__c = errorMessage
            );
            insert intLog;
        }

        return resBody;

    }
    //Ended by Akash for ELM Portal LCPS - 754
    // Added by Sadanand LCPS-731 till here
    //Added by Jyothsna LCPS-756 Balance Connfirmation
   /* public static HttpResponse balanceConfirmationLetterApi(CRM_WebService__mdt balanceConfirmationLetterMetadata,String requestBody, HttpRequest request){
        HttpRequest httpRequest =  new HttpRequest();
        HttpResponse response;        
        Http http = new HTTP();
        httpRequest.setEndpoint(balanceConfirmationLetterMetadata.CRM_ServiceEndPoint__c);
        httpRequest.setHeader(CRM_Constants.VAR_HEADER_CONTENT_TYPE, balanceConfirmationLetterMetadata.CRM_ContentType__c);
        String username = balanceConfirmationLetterMetadata.CRM_ClientUsername__c;
        String password = balanceConfirmationLetterMetadata.CRM_ClientPassword__c;
        httpRequest.setHeader(CRM_GenerateDoc_Constants.VAR_HEADER_USERNAME , balanceConfirmationLetterMetadata.CRM_ClientUsername__c);
        httpRequest.setHeader(CRM_GenerateDoc_Constants.VAR_HEADER_PASSWORD , balanceConfirmationLetterMetadata.CRM_ClientPassword__c);
        String authorization = balanceConfirmationLetterMetadata.CRM_AuthorizationType__c;
        Blob headerValue = Blob.valueOf(username + ':' + password);
        String authorizationHeader = authorization + ' ' + EncodingUtil.base64Encode(headerValue);
        httpRequest.setHeader(CRM_Constants.VAR_HEADER_AUTHORIZATION, authorizationHeader);
        httpRequest.setMethod(balanceConfirmationLetterMetadata.CRM_RequestType__c);
        httpRequest.setTimeout(20000);
        httpRequest.setHeader(CRM_Constants.VAR_HEADER_VALUE,System.Label.Header_x_api_key);
        HttpResponse res = http.send(httpRequest);
        String resBody;
        if (res.getStatusCode() == Integer.valueOf(CRM_Constants.VAR_200)
            || res.getStatusCode() == Integer.valueOf(CRM_Constants.VAR_201)){
                resBody = res.getBody();
            }else{
                String ErrorMessage = CRM_Constants.VAR_ERROR_DESCRIPTION + ': ' + res.getStatusCode() + ' - ' + resBody;
                CRM_Integration_Log__c intLog = new CRM_Integration_Log__c(CRM_Flow_Name__c = CRM_GenerateDoc_Constants.VAR_DOC_TYPE_BALANCECONFIRMATION, CRM_Description__c = ErrorMessage != null && ErrorMessage.length()> 32000 ? ErrorMessage.substring(0, 31999):ErrorMessage);
                INSERT intLog;
            }
        System.debug('res'+ res.getBody());
        Return res;
    }*/
    public static HttpResponse balanceConfirmationLetterApi(CRM_WebService__mdt balanceConfirmationLetterMetadata, String requestBody, HttpRequest request){
    HttpRequest httpRequest = new HttpRequest();
    httpRequest.setEndpoint(balanceConfirmationLetterMetadata.CRM_ServiceEndPoint__c);
    httpRequest.setMethod(balanceConfirmationLetterMetadata.CRM_RequestType__c);
    httpRequest.setHeader(CRM_Constants.VAR_HEADER_CONTENT_TYPE, balanceConfirmationLetterMetadata.CRM_ContentType__c);
    httpRequest.setHeader(CRM_Constants.VAR_HEADER_VALUE, System.Label.Header_x_api_key);
    httpRequest.setTimeout(20000);

    // Authorization: Bearer <JWT> is added inside sendRequest -> sendWithJwtRetry
    // (token cache, refresh on expiry, retry on 401)
    Boolean useJwt = isJwtEnabled(balanceConfirmationLetterMetadata);
    HttpResponse res = sendRequest(httpRequest, useJwt);

    if (res.getStatusCode() != Integer.valueOf(CRM_Constants.VAR_200)
        && res.getStatusCode() != Integer.valueOf(CRM_Constants.VAR_201)) {
        String errorMessage = CRM_Constants.VAR_ERROR_DESCRIPTION + ': ' + res.getStatusCode() + ' - ' + res.getBody();
        CRM_Integration_Log__c intLog = new CRM_Integration_Log__c(
            CRM_Flow_Name__c = CRM_GenerateDoc_Constants.VAR_DOC_TYPE_BALANCECONFIRMATION,
            CRM_Description__c = errorMessage.length() > 32000 ? errorMessage.substring(0, 31999) : errorMessage
        );
        INSERT intLog;
    }
    return res;
}
    // Added by Sadanand LCPS-835
    /*
Method Name         :   getDigiKYCSignedURL
Created By          :   Sadanand Sharma
Creation date       :   23/12/2024
Description         :   This Mthod is used to generate url to get exact data(document) wgich is there on Amazons3.
*/
    public static String getDigiKYCSignedURL(String recordId) {
        try{
            Map < String, Object > responseMap = getDigiKYCAwsFiles(recordId, false, null);
            system.debug('responseMap'+responseMap);
            if(responseMap == null){                
                return CRM_Constants.VAR_ErrorValInput;                
            }            
            if (responseMap != null && responseMap.containsKey(CRM_Constants.VAR_recordFound) && Boolean.valueOf(responseMap.get(CRM_Constants.VAR_recordFound)) == true) {
                CRM_DocumentData CRM_DocumentDataObj = responseMap.containsKey(CRM_Constants.VAR_file) ? (CRM_DocumentData) responseMap.get(CRM_Constants.VAR_file) : null;
                String fileKey = CRM_DocumentDataObj != null ? CRM_DocumentDataObj.docKey : '';
                String method = CRM_Constants.VAR_GET;  
                CRM_AWS_Credential__mdt aws = responseMap.containsKey(CRM_Constants.VAR_aws) ? (CRM_AWS_Credential__mdt) responseMap.get(CRM_Constants.VAR_aws) : null;
                if (aws != null) {
                    String accessKey = aws.CRM_Access_Key__c;
                    String secretKey = aws.CRM_Secret_Key__c;
                    String bucketName = aws.CRM_Bucket_Name__c;
                    String bucketRegion = aws.CRM_Bucket_Region__c;
                    Datetime currentDateTime = Datetime.now();
                    String dateOnly = currentDateTime.formatGmt(CRM_Constants.VAR_DTFORMT);
                    String req = dateOnly + '/' + bucketRegion + CRM_Constants.VAR_AWSREQ;
                    String xAmzCredentialStr = accessKey + '/' + req;
                    String xAmzDate = currentDateTime.formatGmt(CRM_Constants.VAR_YRMDHS);
                    String xAmzSignedHeaders = CRM_Constants.VAR_HOST;
                    String host = bucketName + CRM_Constants.VAR_S3DOT + bucketRegion + CRM_Constants.VAR_AMZCOM;
                    String location = CRM_Constants.VAR_HTTPS + host + '/' + fileKey;
                    system.debug('location--->'+location);
                    String XAmzAlgorithm = CRM_Constants.VAR_XAmzSecurityToken;
                    String canonicalRequest =
                        method + CRM_Constants.VAR_LINE_BREAK +
                        '/' + CRM_GetMaskedDocumentController.uriEncode(fileKey, false) + CRM_Constants.VAR_LINE_BREAK +
                        CRM_GetMaskedDocumentController.uriEncode(CRM_Constants.VAR_AMZALG, true) + CRM_Constants.VAR_EQUALS + CRM_GetMaskedDocumentController.uriEncode(CRM_Constants.VAR_AWSSHA, true) + '&' +
                        CRM_GetMaskedDocumentController.uriEncode(CRM_Constants.VAR_AMZCRED, true) + CRM_Constants.VAR_EQUALS + CRM_GetMaskedDocumentController.uriEncode(xAmzCredentialStr, true) + '&' +
                        CRM_GetMaskedDocumentController.uriEncode(CRM_Constants.VAR_AMZDT, true) + CRM_Constants.VAR_EQUALS + CRM_GetMaskedDocumentController.uriEncode(xAmzDate, true) + '&' +
                        CRM_GetMaskedDocumentController.uriEncode(CRM_Constants.VAR_AMZEXP, true) + CRM_Constants.VAR_EQUALS + CRM_GetMaskedDocumentController.uriEncode(System.Label.CRM_AWS_Sign_Exp_Time_In_Sec, true) + '&' +
                        CRM_GetMaskedDocumentController.uriEncode(CRM_Constants.VAR_AMZSING, true) + CRM_Constants.VAR_EQUALS + CRM_GetMaskedDocumentController.uriEncode(xAmzSignedHeaders, true) + CRM_Constants.VAR_LINE_BREAK +
                        CRM_Constants.VAR_HOSTSEMC + host + CRM_Constants.VAR_NN + CRM_Constants.VAR_HOSTN + CRM_Constants.VAR_UNPAY;
                    String stringToSign = CRM_Constants.VAR_AWSHMAC + xAmzDate + CRM_Constants.VAR_LINE_BREAK + req + CRM_Constants.VAR_LINE_BREAK +
                        EncodingUtil.convertToHex(
                            Crypto.generateDigest(CRM_Constants.VAR_SHA, Blob.valueOf(canonicalRequest))
                        );
                    Blob dateKey = Crypto.generateMac(CRM_Constants.VAR_MACKEY, Blob.valueOf(dateOnly), Blob.valueOf(CRM_Constants.VAR_AWS4 + secretKey));
                    Blob dateRegionKey = Crypto.generateMac(CRM_Constants.VAR_MACKEY, Blob.valueOf(bucketRegion), dateKey);
                    Blob dateRegionServiceKey = Crypto.generateMac(CRM_Constants.VAR_MACKEY, Blob.valueOf(CRM_Constants.VAR_S3), dateRegionKey);
                    Blob signingKey = Crypto.generateMac(CRM_Constants.VAR_MACKEY, Blob.valueOf(CRM_Constants.VAR_AWS4REQ), dateRegionServiceKey);
                    Blob signature = Crypto.generateMac(CRM_Constants.VAR_MACKEY, Blob.valueOf(stringToSign), signingKey);
                    String signatureStr = EncodingUtil.convertToHex(signature);
                    return location + CRM_Constants.VAR_Aws_Location_Prefix + EncodingUtil.urlEncode(xAmzCredentialStr, CRM_Constants.VAR_UTF) + CRM_Constants.VAR_AWS_Date_Prefix + xAmzDate + CRM_Constants.VAR_AWS_Date_Exp_Prefix + System.Label.CRM_AWS_Sign_Exp_Time_In_Sec + CRM_Constants.VAR_AWS_Signature_Prefix + signatureStr +  CRM_Constants.VAR_AWS_SignHed_Prefix;
                }
            }
            return null;
        }catch(Exception ex){
            CRM_Integration_Log__c intLog = new CRM_Integration_Log__c(CRM_Flow_Name__c = CRM_Constants.VAR_CRM_DigiKyc_Flow,CRM_Description__c = ex.getMessage());
            INSERT intLog;
            return CRM_Constants.VAR_ErrorValInput;           
        }
    }
    /*
Method Name         :   getDigiKYCAwsFiles
Created By          :   Sadanand Sharma
Creation date       :   23/12/2024
Description         :   This Mthod is used to get the Digi KYC file from AWS S3 bucket.
*/
    public static Map < String, Object > getDigiKYCAwsFiles(String recordId, Boolean isSecondCalloutRequired, List < Case > csListParam) {
        try{
            Map < String, Object > responseMap = new Map < String, Object > ();
            List < CRM_DocumentData > docList = new List < CRM_DocumentData > ();
            List < Case > csList;
            String prodId;
            String lanBucket = '';
            Set<String> validProducts = String.isNotBlank(Label.CRM_APPEND_001_PRODUCTS) ? new Set<String>(Label.CRM_APPEND_001_PRODUCTS.split(',')) : new Set<String>();
            if (csListParam != null && csListParam.size() > 0) {
                csList = csListParam;
            } else {
                csList = [SELECT Id, CaseNumber, CRM_App_Id__r.crm_product_external_id__C, CRM_App_Id__r.CRM_LMS_ApplicationId__c, CRM_App_Id__r.CRM_Product__c, CRM_Migration_Id__c, CRM_Old_Case_Number__c, Createddate FROM Case WHERE Id =: recordId];
            }
            if (!csList.isEmpty()) {
                lanBucket = csList[0].CRM_App_Id__r != null && validProducts !=null && validProducts.contains(csList[0].CRM_App_Id__r.CRM_Product__c) ? csList[0].CRM_App_Id__r.CRM_LMS_ApplicationId__c + Label.CRM_PRODUCT_APPEND_CODE : csList[0].CRM_App_Id__r != null ? csList[0].CRM_App_Id__r.CRM_LMS_ApplicationId__c : '';
                prodId = csList[0].CRM_App_Id__r != null ? csList[0].CRM_App_Id__r.CRM_Product__c : '';
            } else {
                return null;
            }
            
            CRM_ProductVsNamedCredAWS_S3Mapping__mdt configProduct = CRM_ProductVsNamedCredAWS_S3Mapping__mdt.getinstance(prodId);
            CRM_AWS_Credential__mdt aws = CRM_AWS_Credential__mdt.getInstance(configProduct.CRM_NamedCredential__c);
            if(aws != null){
                responseMap.put(CRM_Constants.VAR_aws, aws);
                CRM_WebService__mdt adharMskDtl = CRM_Utility.getWebServiceDetails(CRM_Constants.VAR_ADHARMASK);
                String path = (isSecondCalloutRequired && String.isNotBlank(configProduct.CRM_Path_Opportunity__c)) ? configProduct.CRM_Path_Opportunity__c : configProduct.CRM_Path_DigiKyc__c;
                String folder = (isSecondCalloutRequired && String.isNotBlank(configProduct.CRM_Path_Opportunity_Folder__c)) ? configProduct.CRM_Path_Opportunity_Folder__c : configProduct.CRM_Path_DigiKyc_Folder__c;
                adharMskDtl.CRM_ServiceEndPoint__c = CRM_Constants.VAR_CALLOUT + configProduct.CRM_NamedCredential__c+ path + lanBucket + folder;
                system.debug('adharMskDtl.CRM_ServiceEndPoint__c-->'+adharMskDtl.CRM_ServiceEndPoint__c);
                adharMskDtl.CRM_RequestType__c = CRM_Constants.VAR_GET;
                HTTPResponse res = CRM_CalloutUtil.apiCallout(adharMskDtl, '', null);
                Integer StatusCode = Integer.valueof(res.getStatusCode());
                String Status = String.valueof(res.getStatus());
                if (StatusCode == 200) {
                    String xmlResBody = res.getBody();
                    system.debug('resbody'+xmlResBody);
                    Dom.Document doc = new Dom.Document();
                    doc.load(xmlResBody);
                    Dom.XMLNode rootElement = doc.getRootElement();
                    for (Dom.XMLNode childElement: rootElement.getChildElements()) {
                        System.debug(childElement.getName() + '-' + childElement.getText());
                        if (childElement.getName() == CRM_Constants.VAR_CONTENTS) {
                            System.debug('childElement name==='+childElement.getName());
                            for (Dom.XMLNode detailElement: childElement.getChildElements()) {
                                System.debug(detailElement.getName() + '-' + detailElement.getText());
                                if (detailElement.getName() == CRM_Constants.VAR_KEY) {
                                   
                                    CRM_DocumentData docDetail = new CRM_DocumentData();
                                     System.debug('inside if detail Element==='+docDetail);
                                    docDetail.docKey = detailElement.getText();
                                    System.debug('Doc key==='+docDetail.docKey);
                                    List < String > keyStrList = docDetail.docKey.split('/');
                                    docDetail.docName = keyStrList.get(keyStrList.size() - 1);
                                    docList.add(docDetail);
                                    System.debug('doc List==='+docList);
                                }
                            }
                        } 
                    }
                    if (docList.size() == 0) {
                        if (!isSecondCalloutRequired && String.isNotBlank(configProduct.CRM_Path_Opportunity__c)) {
                            responseMap = getDigiKYCAwsFiles(recordId, true, csList);
                        }
                    } else if (docList.size() > 0) {
                        for(CRM_DocumentData obj: docList){
                            if(obj.docName != null && !obj.docName.contains(CRM_Constants.VAR_json)){
                                responseMap.put(CRM_Constants.VAR_recordFound, true);
                                responseMap.put(CRM_Constants.VAR_file, obj);
                                System.debug('responMap set true');
                                break;
                            }
                        }
                    } else {
                        responseMap.put(CRM_Constants.VAR_recordFound, false);
                        
                        responseMap.put(CRM_Constants.VAR_file, null);
                        System.debug('responMap set false');
                    }
                } else {
                    if (!isSecondCalloutRequired && String.isNotBlank(configProduct.CRM_Path_Opportunity__c)) {
                        responseMap = getDigiKYCAwsFiles(recordId, true, csList);
                    } else {
                        responseMap.put(CRM_Constants.VAR_recordFound, false);
                        responseMap.put(CRM_Constants.VAR_file, null);  
                    }
                } 
            }
            return responseMap;
        }catch(Exception ex){
            CRM_Integration_Log__c intLog = new CRM_Integration_Log__c(CRM_Flow_Name__c = CRM_Constants.VAR_CRM_DigiKyc_Flow,CRM_Description__c = ex.getMessage());
            INSERT intLog;
            return null;
        }
    }

  /*  public static Decimal sendAPRRequest(Opportunity opp) {
        
    Map<String, Object> requestBody = new Map<String, Object>();
    requestBody.put(CRM_Constants.VAR_DISBURSEDAMOUNT, opp.CRM_Disbursal_Amount__c);
    requestBody.put(CRM_Constants.VAR_EMISTRING, opp.CRM_EMI_Amount__c);
    requestBody.put(CRM_Constants.VAR_TENURE, Integer.valueOf(opp.CRM_Net_Tenure__c));
    CRM_WebService__mdt apiDetails = CRM_WebService__mdt.getInstance(CRM_Constants.VAR_APRCALCULATION);

    String endpoint = apiDetails.CRM_ServiceEndPoint__c;
    String username = apiDetails.CRM_ClientUsername__c ;
    String password = apiDetails.CRM_ClientPassword__c;
    String basicAuthHeader = CRM_Constants.VAR_BASIC+' ' + EncodingUtil.base64Encode(Blob.valueOf(username + ':' + password));

    HttpRequest req = new HttpRequest();
    req.setEndpoint(endpoint);
    req.setMethod(apiDetails.CRM_RequestType__c);
    req.setHeader(CRM_Constants.VAR_HEADER_CONTENT_TYPE, apiDetails.CRM_ContentType__c);
    req.setHeader(CRM_Constants.VAR_HEADER_VALUE,System.Label.Header_x_api_key);
    req.setHeader(CRM_Constants.VAR_HEADER_AUTHORIZATION, basicAuthHeader);
    req.setBody(JSON.serialize(requestBody));

    Http http = new Http();
    try {
        System.debug('res===>1 ');
        HttpResponse res = http.send(req);
        System.debug('res===> ' + res);
        String status;
        if (res.getStatusCode() >= Integer.valueOf(CRM_Constants.VAR_200) && res.getStatusCode() <= Integer.valueOf(CRM_Constants.VAR_204)) {

            Map<String, Object> responseMap = (Map<String, Object>) JSON.deserializeUntyped(res.getBody());
            status = (String) responseMap.get(CRM_CONSTANTS.VAR_Status);

            if (status == CRM_CONSTANTS.VAR_SUCCESS) {
                Decimal apr = (Decimal) responseMap.get(CRM_CONSTANTS.VAR_APRSTRING);
                
                   if (opp != null && opp.Id != null && res != null && String.isNotBlank(res.getBody())) {
                        Opportunity oppToUpdate = new Opportunity(
                            Id = opp.Id,
                            CRM_Response__c = 'apr Api flow Responce -- '  + res.getStatusCode() + ' - ' + res.getBody()
                        );
                        update oppToUpdate;
        			}
                
                 return apr;

            } else if (status == CRM_CONSTANTS.VAR_FAILURE){
                Map<String, Object> errorMap = (Map<String, Object>) responseMap.get(CRM_CONSTANTS.VAR_ERROR);
                String errorMsg = (String) errorMap.get(CRM_CONSTANTS.VAR_ErrorMessage);

                fieldsToInsertIntLog = new Map<String, Object>{CRM_Constants.VAR_CRM_FLOW_NAME   => CRM_CONSTANTS.VAR_APRCALCULATIONFLOW,CRM_CONSTANTS.VAR_CRM_DESCRITPION   => errorMsg,CRM_CONSTANTS.VAR_APRSTATUS => status};

                if (opp.ID != null){
                    fieldsToInsertIntLog.put(CRM_CONSTANTS.VAR_LOANAPP,opp.Id);
                }
                logIntegrationError(fieldsToInsertIntLog);
                return 0.0;
            } else {
                System.debug('⚠️ Unknown status: ' + status);
                return 0.0;
            }
        } else {
            fieldsToInsertIntLog = new Map<String, Object>{CRM_Constants.VAR_CRM_FLOW_NAME   => CRM_CONSTANTS.VAR_APRCALCULATIONFLOW,CRM_Constants.VAR_CRM_DESCRITPION   => CRM_Constants.VAR_ERROR_DESCRIPTION + ': ' + res.getStatusCode() + ' - ' + res.getBody(),CRM_CONSTANTS.VAR_APRSTATUS => status};
            if (opp.ID != null){
                fieldsToInsertIntLog.put(CRM_CONSTANTS.VAR_LOANAPP,opp.Id);
            }
            logIntegrationError(fieldsToInsertIntLog);
            return 0.0;
           
        }
    } 
    catch (Exception ex) {
        System.debug('Callout failed: ' + ex.getMessage());
        fieldsToInsertIntLog = new Map<String, Object>{CRM_Constants.VAR_CRM_FLOW_NAME   => CRM_CONSTANTS.VAR_APRCALCULATIONFLOW,CRM_Constants.VAR_CRM_DESCRITPION   => ex.getMessage()};
        if (opp.ID != null){
            fieldsToInsertIntLog.put(CRM_CONSTANTS.VAR_LOANAPP,opp.Id);
        }
            logIntegrationError(fieldsToInsertIntLog);
        return 0.0;
    }
}*/
    public static Decimal sendAPRRequest(Opportunity opp) {

    Map<String, Object> requestBody = new Map<String, Object>();
    requestBody.put(CRM_Constants.VAR_DISBURSEDAMOUNT, opp.CRM_Disbursal_Amount__c);
    requestBody.put(CRM_Constants.VAR_EMISTRING, opp.CRM_EMI_Amount__c);
    requestBody.put(CRM_Constants.VAR_TENURE, Integer.valueOf(opp.CRM_Net_Tenure__c));
    CRM_WebService__mdt apiDetails = CRM_WebService__mdt.getInstance(CRM_Constants.VAR_APRCALCULATION);

    HttpRequest req = new HttpRequest();
    req.setEndpoint(apiDetails.CRM_ServiceEndPoint__c);
    req.setMethod(apiDetails.CRM_RequestType__c);
    req.setHeader(CRM_Constants.VAR_HEADER_CONTENT_TYPE, apiDetails.CRM_ContentType__c);
    req.setHeader(CRM_Constants.VAR_HEADER_VALUE, System.Label.Header_x_api_key);
    if (apiDetails.CRM_TimeOutPeriod__c != null) {
        req.setTimeout(Integer.valueOf(apiDetails.CRM_TimeOutPeriod__c));
    }
    req.setBody(JSON.serialize(requestBody));

    try {
        HttpResponse res;
        if (isJwtEnabled(apiDetails)) {
            // Bearer token is added inside sendWithJwtRetry, which also retries on 401
            res = sendWithJwtRetry(req);
        } else {
            String basicAuthHeader = CRM_Constants.VAR_BASIC + ' ' + EncodingUtil.base64Encode(
                Blob.valueOf(apiDetails.CRM_ClientUsername__c + ':' + apiDetails.CRM_ClientPassword__c));
            req.setHeader(CRM_Constants.VAR_HEADER_AUTHORIZATION, basicAuthHeader);
            res = new Http().send(req);
        }
        System.debug('APR response status: ' + res.getStatusCode());

        String status;
        if (res.getStatusCode() >= Integer.valueOf(CRM_Constants.VAR_200)
            && res.getStatusCode() <= Integer.valueOf(CRM_Constants.VAR_204)) {

            Map<String, Object> responseMap = (Map<String, Object>) JSON.deserializeUntyped(res.getBody());
            status = (String) responseMap.get(CRM_CONSTANTS.VAR_Status);

            if (status == CRM_CONSTANTS.VAR_SUCCESS) {
                // deserializeUntyped returns Integer/Double/String, so a direct (Decimal) cast can throw
                Object rawApr = responseMap.get(CRM_CONSTANTS.VAR_APRSTRING);
                Decimal apr = (rawApr == null) ? null : Decimal.valueOf(String.valueOf(rawApr));

                if (opp != null && opp.Id != null && String.isNotBlank(res.getBody())) {
                    Opportunity oppToUpdate = new Opportunity(
                        Id = opp.Id,
                        CRM_Response__c = 'apr Api flow Responce -- ' + res.getStatusCode() + ' - ' + res.getBody()
                    );
                    update oppToUpdate;
                }
                return apr;

            } else if (status == CRM_CONSTANTS.VAR_FAILURE) {
                Map<String, Object> errorMap = (Map<String, Object>) responseMap.get(CRM_CONSTANTS.VAR_ERROR);
                String errorMsg = (String) errorMap.get(CRM_CONSTANTS.VAR_ErrorMessage);

                fieldsToInsertIntLog = new Map<String, Object>{CRM_Constants.VAR_CRM_FLOW_NAME => CRM_CONSTANTS.VAR_APRCALCULATIONFLOW, CRM_CONSTANTS.VAR_CRM_DESCRITPION => errorMsg, CRM_CONSTANTS.VAR_APRSTATUS => status};
                if (opp.ID != null) {
                    fieldsToInsertIntLog.put(CRM_CONSTANTS.VAR_LOANAPP, opp.Id);
                }
                logIntegrationError(fieldsToInsertIntLog);
                return null;
            } else {
                System.debug('Unknown status: ' + status);
                return null;
            }
        } else {
            fieldsToInsertIntLog = new Map<String, Object>{CRM_Constants.VAR_CRM_FLOW_NAME => CRM_CONSTANTS.VAR_APRCALCULATIONFLOW, CRM_Constants.VAR_CRM_DESCRITPION => CRM_Constants.VAR_ERROR_DESCRIPTION + ': ' + res.getStatusCode() + ' - ' + res.getBody(), CRM_CONSTANTS.VAR_APRSTATUS => status};
            if (opp.ID != null) {
                fieldsToInsertIntLog.put(CRM_CONSTANTS.VAR_LOANAPP, opp.Id);
            }
            logIntegrationError(fieldsToInsertIntLog);
            return null;
        }
    } catch (Exception ex) {
        System.debug('Callout failed: ' + ex.getMessage());
        fieldsToInsertIntLog = new Map<String, Object>{CRM_Constants.VAR_CRM_FLOW_NAME => CRM_CONSTANTS.VAR_APRCALCULATIONFLOW, CRM_Constants.VAR_CRM_DESCRITPION => ex.getMessage()};
        if (opp.ID != null) {
            fieldsToInsertIntLog.put(CRM_CONSTANTS.VAR_LOANAPP, opp.Id);
        }
        logIntegrationError(fieldsToInsertIntLog);
        return null;
    }
}
          /*****************************************************
* Method Name: getNetReceivable
* Author     : pavan
* Description: This method is used to get Duplicate allowed sources
* Created Date: 04/12/2025
* Related Component : 
*****************************************************/
@AuraEnabled(cacheable=false)
public static String getNetReceivable(Map<String, String> apiParams) {
    String webServiceDetails = CRM_Constants.VAR_SOA_ASYNC_API;
    system.debug('soaapiParams++ '+apiParams);
    system.debug('soawebServiceDetails++ '+webServiceDetails);
    CRM_ResponseWrapper resp = getAsyncSOAResponse(apiParams, webServiceDetails);
    system.debug('soaresp++ '+resp);
    // IMPORTANT: read response body from HttpResponse inside wrapper
    String body = resp.response != null ? resp.response.getBody() : null;
    if (String.isBlank(body)) {
        system.debug('soaresbody++ '+body);
        return null;
    }
    // Convert JSON to Map
    Map<String, Object> jsonMap = (Map<String, Object>) JSON.deserializeUntyped(body);
    if (jsonMap.containsKey('netReceivable')) {
        system.debug('soanetReceivable++ '+ String.valueOf(jsonMap.get('netReceivable')));
        return String.valueOf(jsonMap.get('netReceivable'));
    }
    return null;
}   
    

    

    /*****************************************************
    * Method Name:  getMiddlewareAccessToken
    * Author     :  Khuldeep
    * Description:  Generic method to get OAuth2 access token from middleware (AWS Cognito).
    *               Can be called from anywhere to obtain a Bearer token for middleware API calls.
    * Created Date: 31/07/2026
    * Related Component : 
    * Test class : CRM_CalloutUtil_Test.testGetMiddlewareAccessToken
    *****************************************************/
   /* public static String getMiddlewareAccessToken() {
        String Timestamp;
        String errorMessage;
        String accessToken = null;
        Map<String, Object> fieldsToInsertIntLog;
        try {
            CRM_WebService__mdt tokenConfig = CRM_WebService__mdt.getInstance('CRM_Middleware_Access_Token_API');
//CRM_WebService__mdt tokenConfig = CRM_WebService__mdt.getInstance('CRM_MW_Gateway_Token_API');
            
            HttpRequest request = new HttpRequest();
            request.setEndpoint(tokenConfig.CRM_ServiceEndPoint__c);
            request.setMethod(tokenConfig.CRM_RequestType__c);
            request.setHeader('Content-Type', 'application/x-www-form-urlencoded');
            request.setTimeout(120000);

            String requestBody = 'client_id=' + EncodingUtil.urlEncode(tokenConfig.CRM_Client_Id__c, 'UTF-8')
                + '&client_secret=' + EncodingUtil.urlEncode(tokenConfig.CRM_Client_Secret_Key__c, 'UTF-8')
                + '&grant_type=client_credentials'
                + '&scope=' + EncodingUtil.urlEncode(tokenConfig.CRM_Service_URL__c, 'UTF-8');

            request.setBody(requestBody);

            Http http = new Http();
            HttpResponse response = http.send(request);

            System.debug('Middleware Token Response Status: ' + response.getStatusCode());
            System.debug('Middleware Token Response Body: ' + response.getBody());

            if (response.getStatusCode() == 200) {
                Map<String, Object> responseMap = (Map<String, Object>) JSON.deserializeUntyped(response.getBody());
                accessToken = (String) responseMap.get('access_token');
            } else {
                Timestamp = Datetime.now().format('dd-MM-yyyy HH:mm:ss', 'Asia/Kolkata');
                errorMessage = CRM_Constants.VAR_ERROR_DESCRIPTION + ': Status Code: ' + response.getStatusCode() + ' - ' + response.getBody() + ' | Timestamp (IST): ' + Timestamp;
                fieldsToInsertIntLog = new Map<String, Object>{
                    CRM_Constants.VAR_CRM_FLOW_NAME   => 'Middleware Token API Failure',
                    CRM_Constants.VAR_CRM_DESCRITPION => errorMessage
                };
                logIntegrationError(fieldsToInsertIntLog);
            }
        } catch (Exception e) {
            Timestamp = Datetime.now().format('dd-MM-yyyy HH:mm:ss', 'Asia/Kolkata');
            errorMessage = e.getMessage() + '::' + CRM_Constants.VAR_LINE_NO_BREAK + '::' + e.getLineNumber() + ' | Timestamp (IST): ' + Timestamp;
            fieldsToInsertIntLog = new Map<String, Object>{
                CRM_Constants.VAR_CRM_FLOW_NAME   => 'Middleware Token API Failure',
                CRM_Constants.VAR_CRM_DESCRITPION => errorMessage
            };
            logIntegrationError(fieldsToInsertIntLog);
        }
        return accessToken;
    }*/
   
// ===== Middleware JWT =====

private static final String MW_TOKEN_CONFIG = 'CRM_MW_Gateway_Token_API';
private static final String MW_TOKEN_CACHE_KEY = 'local.MWJwt.tokenInfo';

// Cache format: <expiresAtMillis>|<accessToken>
private static String txnToken;
@TestVisible private static Long txnTokenExpiresAt;


/**
 * Clears the Salesforce-side cached token.
 * Called when a business API returns HTTP 401.
 */
@TestVisible
private static void resetMiddlewareTokenState() {
    txnToken = null;
    txnTokenExpiresAt = null;

    try {
        Cache.Org.remove(MW_TOKEN_CACHE_KEY);
    } catch (Exception e) {
        System.debug('Unable to remove cached middleware token: ' + e.getMessage());
    }
}


/**
 * Checks whether JWT authentication is enabled for an API.
 */
public static Boolean isJwtEnabled(CRM_WebService__mdt apiDetails) {
    return apiDetails != null && apiDetails.CRM_Use_JWT_c__c == true;
}


/**
 * Maximum retry count is 3.
 * CRM metadata can configure a lower value, but never more than 3.
 */
private static Integer getMiddlewareMaxRetries() {

    CRM_WebService__mdt cfg = CRM_WebService__mdt.getInstance(MW_TOKEN_CONFIG);
    Integer configuredRetries = 3;
    if (cfg != null && cfg.CRM_Max_Retry_c__c != null) {
        configuredRetries = Integer.valueOf(cfg.CRM_Max_Retry_c__c);
    }

    return Math.max(0, Math.min(configuredRetries, 3));
}


/**
 * Generates a one-way fingerprint for debugging.
 * Never log the actual access token.
 */
@TestVisible
private static String getTokenFingerprint(String token) {

    if (String.isBlank(token)) {
        return 'NULL';
    }

    Blob hashValue = Crypto.generateDigest(
        'SHA-256',
        Blob.valueOf(token)
    );

    return EncodingUtil.convertToHex(hashValue);
}


/**
 * Checks whether a valid token is available in transaction
 * memory or Salesforce Org Cache.
 *
 * Does not make a token API callout.
 */
public static Boolean isMiddlewareTokenValid() {
    return getValidStoredToken() != null;
}


private static String getValidStoredToken() {

    Long nowMs = Datetime.now().getTime();

    // First check transaction-level token
    if (String.isNotBlank(txnToken) && txnTokenExpiresAt != null && nowMs < txnTokenExpiresAt) {

        System.debug('TOKEN CHECK: Reusing transaction token');
        System.debug('TOKEN FINGERPRINT: ' + getTokenFingerprint(txnToken));
      return txnToken;
    }

    // Then check Salesforce Org Cache
    try {
        String raw = (String) Cache.Org.get(MW_TOKEN_CACHE_KEY);
        if (String.isNotBlank(raw) && raw.contains('|')) {
            Long expiresAt = Long.valueOf(raw.substringBefore('|'));
            String token = raw.substringAfter('|');
           if (String.isNotBlank(token) && nowMs < expiresAt) {
                txnToken = token;
                txnTokenExpiresAt = expiresAt;
                System.debug('TOKEN CHECK: Reusing cached token');
                System.debug('TOKEN FINGERPRINT: ' + getTokenFingerprint(token));
               return token;
            }
        }

    } catch (Exception e) {
        System.debug('Org Cache read failed: ' + e.getMessage());
    }

    return null;
}


/**
 * Stores the token using the dynamic expires_in returned
 * by Middleware.
 *
 * No hardcoded 3500-second or 3600-second expiry.
 * No proactive 60-second refresh buffer.
 */
private static void storeToken(String token, Integer expiresInSecs)
{

    if (String.isBlank(token) || expiresInSecs == null || expiresInSecs <= 0) {

        throw new CalloutException('Invalid middleware token or expiry value');
    }

    Long expiresAt = Datetime.now().getTime() + (expiresInSecs * 1000L);
    txnToken = token;
    txnTokenExpiresAt = expiresAt;

    try {

        // The stored expiresAt is checked separately,
        // so an Org Cache entry cannot be reused past JWT expiry.
        Integer cacheTTL = Math.min(Math.max(expiresInSecs, 300), 172800);
        Cache.Org.put(MW_TOKEN_CACHE_KEY, String.valueOf(expiresAt) + '|' + token, cacheTTL);

    } catch (Exception e) {
        System.debug('Org Cache write failed: ' + e.getMessage());
    }

    System.debug('TOKEN CHECK: NEW TOKEN GENERATED');
    System.debug('NEW TOKEN FINGERPRINT: ' + getTokenFingerprint(token));
    System.debug('TOKEN EXPIRY SECONDS: ' + expiresInSecs);
}


/**
 * Existing method signature retained for compatibility.
 */
public static String getMiddlewareAccessToken() {
    return getMiddlewareAccessToken(false);
}


/**
 * forceRefresh = true:
 * Clears Salesforce cache and requests a fresh token.
 *
 * forceRefresh = false:
 * Reuses a valid cached token or requests a new one.
 */
public static String getMiddlewareAccessToken(Boolean forceRefresh) {

    if (forceRefresh == true) {
		resetMiddlewareTokenState();
 } 
    else {
        String storedToken = getValidStoredToken();
		if (storedToken != null) {
            return storedToken;
        }
    }
    String accessToken = null;

    try {
        CRM_WebService__mdt tokenConfig = CRM_WebService__mdt.getInstance(MW_TOKEN_CONFIG);
		if (tokenConfig == null) {
            throw new CalloutException('Middleware token metadata not found');
        }

        HttpRequest request = new HttpRequest();
		request.setEndpoint(tokenConfig.CRM_ServiceEndPoint__c);
		request.setMethod(tokenConfig.CRM_RequestType__c);
		request.setHeader('Content-Type','application/x-www-form-urlencoded');
		request.setTimeout(120000);
		String requestBody = 'client_id=' + EncodingUtil.urlEncode(tokenConfig.CRM_Client_Id__c, 'UTF-8') +
            				  '&client_secret=' + EncodingUtil.urlEncode(tokenConfig.CRM_Client_Secret_Key__c, 'UTF-8') +
            					'&grant_type=client_credentials' +
            						'&scope=' + EncodingUtil.urlEncode(tokenConfig.CRM_Service_URL__c, 'UTF-8');

        request.setBody(requestBody);
		HttpResponse response = new Http().send(request);
		System.debug('Middleware Token API Status: ' + response.getStatusCode());

        if (response.getStatusCode() == 200) {

            Map<String, Object> responseMap = (Map<String, Object>)JSON.deserializeUntyped(response.getBody());
				accessToken = (String) responseMap.get('access_token');
				if (String.isBlank(accessToken)) {
                    
                    throw new CalloutException('Token response did not contain access_token');
            }

            if (responseMap.get('expires_in') == null) {

                throw new CalloutException('Token response did not contain expires_in');
            }

            Integer expiresIn = Integer.valueOf(String.valueOf(responseMap.get('expires_in')));
			storeToken(accessToken, expiresIn);

        }
        else {
            logTokenError('Middleware Token API failed. Status Code: ' + response.getStatusCode());
		 }

    } catch (Exception e) {

        logTokenError(e.getMessage() +' | Line: ' + e.getLineNumber());
 }
    return accessToken;
}


/**
 * Logs token-generation failures.
 * Never log the access token or client secret.
 */
private static void logTokenError(String message) {

    String ts = Datetime.now().format(
        'dd-MM-yyyy HH:mm:ss',
        'Asia/Kolkata'
    );

    logIntegrationError(
        new Map<String, Object>{
            CRM_Constants.VAR_CRM_FLOW_NAME =>
                'Middleware Token API Failure',

            CRM_Constants.VAR_CRM_DESCRITPION =>
                message + ' | Timestamp (IST): ' + ts
        }
    );
}


/**
 * Sends the original business API request.
 *
 * Initial request:
 * Uses cached token if available.
 *
 * On HTTP 401:
 * Clears Salesforce cache, gets a fresh token
 * from Middleware, and retries the same request.
 *
 * Maximum: 3 retries after the initial request.
 */
public static HttpResponse sendWithJwtRetry(HttpRequest request)
{

    Integer maxRetries = getMiddlewareMaxRetries();

    Http http = new Http();
    HttpResponse response;

    for (Integer attempt = 0;attempt <= maxRetries;attempt++) {

        // First attempt uses cached token.
        // Subsequent attempts force a fresh token.
        String token = getMiddlewareAccessToken(attempt > 0);

        if (String.isBlank(token)) {

            throw new CalloutException('Middleware access token could not be generated');
        }

        System.debug('BUSINESS API ATTEMPT: ' + (attempt + 1));

        System.debug('TOKEN USED FINGERPRINT: ' + getTokenFingerprint(token));

        request.setHeader('Authorization','Bearer ' + token);
		response = http.send(request);
		System.debug('BUSINESS API RESPONSE STATUS: ' + response.getStatusCode());

        // Retry only for HTTP 401.
        if (response.getStatusCode() != 401) {
            break;
        }
        System.debug('HTTP 401 RECEIVED. Refreshing Salesforce cached token.');
    }

    return response;
}

    
    public static void logIntegrationError(Map<String, Object> fieldValues) {
        if (!fieldValues.isEmpty()) {
            
            CRM_Integration_Log__c log = new CRM_Integration_Log__c();
            
            for (String fieldName : fieldValues.keySet()) {
                system.debug('fieldName--->'+fieldName);
                system.debug('fieldvalues-->'+fieldValues.get(fieldName));
                log.put(fieldName, fieldValues.get(fieldName));
            }
            system.debug('log-->'+log);
            
            insert log;
        }
    }
    
    
    public class CRM_DocumentData {
        @AuraEnabled
        public string docKey {
            get;
            set;
        } 
        @AuraEnabled
        public string docName {
            get;
            set;
        }
    }
    //Ended by Sadanand LCPS-835
    
    //Ended by Jyothsna LCPS-756 Balance Connfirmation
    public class CRM_ResponseWrapper { 
        public HttpResponse response;
        public String reqBody;
        public CRM_WebService__mdt apiDetails;
        public CRM_ResponseWrapper(HttpResponse response, String reqBody, CRM_WebService__mdt apiDetails){
            this.response = response;
            this.reqBody = reqBody;
            this.apiDetails = apiDetails;
        }
    }   
     
    public class GenAIRequestParams {
        public Object payload;
        public String metadataKey;
        public String flowName;
        public String caseId;
        
        public GenAIRequestParams(Object payload, String metadataKey, String flowName, String caseId) {
            this.payload = payload;
            this.metadataKey = metadataKey;
            this.flowName = flowName;
            this.caseId = caseId;
        }
    }
}
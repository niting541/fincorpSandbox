/*
Class Name          :   CRM_AsyncFutureHandler
Created By          :   Birlasoft(Manjeet)
Creation date       :   20/05/2023
Description         :   This Class is used to Handle Async Calls
Change details      : 
*/
public class CRM_AsyncFutureHandler {
    
    Public Static Boolean ApiFailed = False;
    Public Static String ErrorMessage = '';
    /*
Method Name         :   adhaarMaskIntegration
Created By          :   Birlasoft(Manjeet)
Creation date       :   24/03/2023
Description         :   This Method is used to Handle Aadhar Masking Functionality from Hyperverg.
Change details      : 
*/    
    @future(callout = true)
    public static void adhaarMaskIntegration(string listArg) {
        System.debug('Current User Id:1->' + UserInfo.getUserName());
        System.debug('madhaarMaskIntegration >>'+listArg);
        System.debug('****inside madhaarMaskIntegration >>'+listArg);
        Set<String> recordIdSet = new Set<String>();//Added by Akash for LCPS-926 flagging Unmasked Aadhar
        
        list<map<string,string>> listArgMap = (list<map<string,string>>)JSON.deserialize(listArg, list<map<string,string>>.class);
        System.debug('****listArgMap>>'+listArgMap);
        CRM_WebService__mdt serviceDetails = [select Id,CRM_Mock_Response__c,CRM_isMock__c,MasterLabel,CRM_RequestType__c,CRM_ServiceEndPoint__c,CRM_Header__c,CRM_TimeOutPeriod__c
                                              from CRM_WebService__mdt where MasterLabel =: CRM_Constants.VAR_ADHARCARDMASKING];
        
        Map<Id, ContentVersion> conVerMap = new Map<Id, ContentVersion>();
        for(map<string,string> argMap : listArgMap){
            if(argMap.get(CRM_Constants.VAR_ID) != null){
                id cVer = Id.valueOf(argMap.get(CRM_Constants.VAR_ID));
                conVerMap.put(cVer, null);
            }
        } 
        if(conVerMap.size() > 0){
            conVerMap = new Map<Id, ContentVersion>([Select id, VersionData , FileExtension,Title from ContentVersion where Id IN: conVerMap.keySet()]);
        }
        System.debug('conVerMap >>'+conVerMap);
        // Titles for which Aadhar masking/Hyperverge callout is not applicable.
        Set<String> bypassTitleSet = new Set<String>{
            CRM_Constants.VAR_NOC_REQUIRED.toLowerCase(), CRM_Constants.VAR_DOC_NAME_CLOSURE.toLowerCase(),
            CRM_Constants.VAR_DOC_TYPE_WELCOME.toLowerCase(), CRM_Constants.VAR_DOC_TYPE_REPAYMENT.toLowerCase(),
            CRM_Constants.VAR_DOC_TYPE_FORECLOSURE.toLowerCase(), CRM_Constants.VAR_DOC_TYPE_TAX_INVOICE.toLowerCase(),
            CRM_Constants.VAR_DOC_TYPE_CANCEL.toLowerCase(), CRM_GenerateDoc_Constants.VAR_DOC_TYPE_PROVISIONAL.toLowerCase(),
            CRM_GenerateDoc_Constants.VAR_DOC_TYPE_FINAL.toLowerCase(), CRM_GenerateDoc_Constants.VAR_DOC_TYPE_BALANCECONFIRMATION.toLowerCase(),
            CRM_Constants.VAR_SOA.toLowerCase(),CRM_Constants.VAR_C2_signature_screenshot.toLowerCase(),CRM_Constants.VAR_C2_signature_hero.toLowerCase(),
            CRM_Constants.VAR_C2_Outlook_cid.toLowerCase(),CRM_Constants.VAR_C2_Outlook_Screenshot.toLowerCase(),CRM_Constants.VAR_C2_Outlook_Hero.toLowerCase()
        };
        String bypassTitlePrefix = CRM_Constants.VAR_ASY_FILENAME.toLowerCase();
        Set<String> bypassExtensionSet = new Set<String>{CRM_Constants.VAR_EML, CRM_Constants.VAR_MP3, CRM_Constants.VAR_MP4 ,
            											CRM_Constants.VAR_MSG, CRM_Constants.VAR_MPEG, CRM_Constants.VAR_M4A, CRM_Constants.VAR_AAC,
            											CRM_Constants.VAR_MHT,CRM_Constants.VAR_AMR , CRM_Constants.VAR_OPUS,CRM_Constants.VAR_HTML};
        list<CRM_AadharMasking.CRM_MaskedAadharDocumentWrapper> docWrapperList = new list<CRM_AadharMasking.CRM_MaskedAadharDocumentWrapper>();
        List<Map<String, String>> failedLogList = new List<Map<String, String>>();
        for(map<string,string> argMap : listArgMap){
            Boolean apiFailed = false;
            Boolean adharMaskSuc = false;
            String errMsg = '';
            CRM_Constants.ISCONTENTVERTRIGGEREXECUTED = true;
            String fileType = argMap.get(CRM_Constants.VAR_FILETYPE);
            String fileName = argMap.get(CRM_Constants.VAR_FILENAME);
            id cVer = Id.valueOf(argMap.get(CRM_Constants.VAR_ID));
            String title = argMap.get(CRM_Constants.VAR_TITLE);
            String csId = argMap.get(CRM_Constants.VAR_VCASEID);
            String ConDoc = argMap.get(CRM_Constants.VAR_CONDOC);
            
            ContentVersion ConVer = conVerMap.get(argMap.get(CRM_Constants.VAR_ID));
            System.debug('Inside for loop >>'+csId);
            System.debug('Arg Map >>'+argMap);
            // Bypass Hyperverge callout for .eml files or non-Aadhar document titles (e.g. NOC, Closure Letter, SOA, Json_For_Asy* payloads).
            if(ConVer != null && ((String.isNotBlank(ConVer.FileExtension) && bypassExtensionSet.contains(ConVer.FileExtension.toLowerCase()))
                || (String.isNotBlank(ConVer.Title) && (bypassTitleSet.contains(ConVer.Title.toLowerCase()) || ConVer.Title.toLowerCase().startsWith(bypassTitlePrefix))))){
                continue;
            }
            if(ConVer != null && ConVer.VersionData != null){
                Blob fileContent = ConVer.VersionData;                
                List<ContentVersion> filesToInsert = new List<ContentVersion>();
                CRM_AadharMasking.CRM_MaskedAadharDocumentWrapper docWrapper = new CRM_AadharMasking.CRM_MaskedAadharDocumentWrapper();
                List<String> splitName = fileName.split('.');
                string contentType = CRM_AadharHttpFormBuilder.GetContentType();  
                Map<String,String> headerMap=new Map<String,String>();  
                string form64 = '';
                form64 += CRM_AadharHttpFormBuilder.WriteBoundary();
                String fileParameter = (fileType == CRM_Constants.VAR_PDF)?CRM_Constants.VAR_PDF:CRM_Constants.VAR_IMAGE;
                String fileNameParameter = (fileType == CRM_Constants.VAR_PDF)?CRM_Constants.VAR_PDFTESTPDF:CRM_Constants.VAR_TEST+fileType;
                CRM_AadharHttpFormBuilder.CRM_WriteFileResult result = CRM_AadharHttpFormBuilder.WriteFile(fileParameter,fileNameParameter,CRM_Constants.VAR_ATTACH_CONTENTTYPE,fileContent);
                form64 += result.Content;
                form64 += CRM_AadharHttpFormBuilder.WriteBoundary(result.EndingType);
                blob formBlob = EncodingUtil.base64Decode(form64);
                string contentLength = string.valueOf(formBlob.size());        
                try{
                    // Sending Attachemnt to Hyperverge for Masking.   
                    Http h = new Http();
                    HttpRequest req = new HttpRequest();
                    headerMap= (map< String, String >)json.deserialize(serviceDetails.CRM_Header__c,map<String, String>.class);
                    req.setEndpoint(serviceDetails.CRM_ServiceEndPoint__c);
                    req.setHeader(CRM_Constants.VAR_HEADER_CONTENT_TYPE, contentType);
                    if(headerMap!=null){
                        for(String key : headerMap.keySet()){
                            if(headerMap.containsKey(key)){
                                req.setHeader(key,headerMap.get(key));
                            }
                        }
                    }            
                    req.setMethod(serviceDetails.CRM_RequestType__c);
                    req.setBodyAsBlob(formBlob);
                    req.setHeader('Connection', 'keep-alive');
                    req.setHeader('Content-Length', contentLength);
                    req.setMethod(serviceDetails.CRM_RequestType__c);
                    req.setTimeout(Integer.valueOf(serviceDetails.CRM_TimeOutPeriod__c));


System.debug('==CURL_ENDPOINT== ' + serviceDetails.CRM_ServiceEndPoint__c);
System.debug('==CURL_METHOD== ' + serviceDetails.CRM_RequestType__c);
System.debug('==CURL_CONTENTTYPE== ' + contentType);
System.debug('==CURL_HEADER_JSON== ' + serviceDetails.CRM_Header__c);
System.debug('==CURL_CONTENTLENGTH== ' + contentLength);
if(headerMap!=null){
    for(String key : headerMap.keySet()){
        System.debug('==CURL_HEADER== ' + key + ': ' + headerMap.get(key));
    }
}


System.debug('==CURL_BODY_BASE64== ' + EncodingUtil.base64Encode(formBlob));

System.debug('==CURL_BODY_SIZE== ' + formBlob.size());





                    HttpResponse res;
                    res = CRM_CalloutUtil.apiCallout(serviceDetails,'',req);
                    Set<String> URLToDownload = new Set<String>();
                    list<String> MaskedDoneList = new list<String>();
                    CRM_AadharWrapper deSerializedResponse = (CRM_AadharWrapper)JSON.deserialize(res.getBody(),CRM_AadharWrapper.class);
                    CRM_AadharWrapper.CRM_Result ResultVar = new CRM_AadharWrapper.CRM_Result(); 
                    ResultVar = deSerializedResponse.result;
                    System.debug('Callout 2nd >>'+ResultVar);
                    if(res.getBody()!=null && (deSerializedResponse.status == CRM_Constants.VAR_SUCCESS && deSerializedResponse.statusCode == CRM_Constants.VAR_200)){
                        if(deSerializedResponse!=null && deSerializedResponse.result!=null) {                    
                            CRM_AadharWrapper.CRM_Result respResult = deSerializedResponse.result;
                            if(string.isNotBlank(respResult.docType))
                                docWrapper.documentType = respResult.docType;
                            if(respResult!=null && deSerializedResponse.status.equalsIgnoreCase(CRM_Constants.VAR_SUCCESS)) {
                                boolean isAdhaarMasked = (respResult.maskedFileUrl!=null && respResult.maskedFileUrl!='')  ? true : false;
                                if(isAdhaarMasked){
                                    String fileEndpoint = respResult.maskedFileUrl;
                                    if(fileEndpoint!=null && fileEndpoint.length()>0) {
                                        // Getting Masked Attachement From Hyperverge. 
                                        HttpRequest req1 = new HttpRequest();
                                        req1.setEndpoint(fileEndpoint);
                                        req1.setMethod(CRM_Constants.VAR_GET);
                                        HttpResponse res1;
                                        Blob maskedAadharBlob;
                                        if(!Test.IsRunningTest()){
                                            res1 = h.send(req1);
                                            maskedAadharBlob = res1.getBodyAsBlob();
                                        }
                                        else{
                                            maskedAadharBlob = blob.valueOf('This is a sample blob string to use in test class');
                                        }
                                        
                                        // Blob maskedAadharBlob = res1.getBodyAsBlob();
                                        ContentVersion cv = new contentVersion();
                                        cv.ContentLocation = CRM_Constants.VAR_S; //S-Document is in Salesforce. E-Document is outside of Salesforce. L-Document is on a Social Netork.
                                        cv.PathOnClient = title+CRM_Constants.VAR_MASKED+'.'+fileType;//File name with extention
                                        cv.Origin = CRM_Constants.VAR_C;//C-Content Origin. H-Chatter Origin.
                                        //cv.OwnerId = UserInfo.getUserId();//Owner of the file working khuldeep NEED TO COMMENT THIS FILE TO GET AADHAR MASKED FOR CIC
                                        cv.Title = String.isNotBlank(title) && title.toUpperCase().contains(Label.CRM_Aadhar) ? 
                                            title+CRM_Constants.VAR_MASKED : ResultVar.docType.EqualsIgnoreCase(CRM_Constants.VAR_NON_STANDARD_AADHAAR) || ResultVar.docType.EqualsIgnoreCase(CRM_Constants.VAR_NOT_AADHAAR) ? 
                                                title : CRM_Constants.VAR_AADHARKEYWORD+title+CRM_Constants.VAR_MASKED;
                                        
                                        cv.VersionData = maskedAadharBlob;
                                        cv.Is_Masked__c = true;//Added by Akash for LCPS-240
                                        cv.FirstPublishLocationId = csId; //working khuldeep NEED TO UNCOMMENT FOR CIC AADHAR MASKING
                                        filesToInsert.add(cv);   
                                    }      
                                    ErrorMessage = CRM_Constants.VAR_SUCCESS;
                                } else {
                                    ApiFailed= true;
                                }
                            }                               
                        }  
                        //Added by Akash for LCPS - flagging 400 cases.
                    } else if( (deSerializedResponse.status!= CRM_Constants.VAR_SUCCESS && deSerializedResponse.statusCode!= CRM_Constants.VAR_200) || (deSerializedResponse.statusCode >= CRM_Constants.VAR_400 && deSerializedResponse.statusCode < CRM_Constants.VAR_600 )) {
                        //CRM_LoanDetailController.savelog(res,csId,serviceDetails);
                        Map<String, String> failData = new Map<String, String>();
                        failData.put('csId', csId);
                        failData.put('statusCode', String.valueOf(deSerializedResponse.statusCode));
                        failData.put('body', res.getBody());
                        failedLogList.add(failData);
                        ApiFailed= true;
                        ErrorMessage = CRM_Constants.VAR_NONE;
                        docWrapper.filesToInsertList = filesToInsert;
                        recordIdSet.add(csId);//Added by Akash for flagging 400 cases.
                    }
                    docWrapper.filesToInsertList = filesToInsert;
                    // If Doc receiver from Hyperverge is Aadhar.Remove Original Content Document and Attach Masked One.
                    
                    if(docWrapper.documentType == CRM_Constants.VAR_STANDARD_AADHAAR || docWrapper.documentType == CRM_Constants.VAR_NON_STANDARD_AADHAAR){
                        System.debug('docWrapper >>'+docWrapper);
                        errMsg = '';
                        adharMaskSuc = true;
                        apiFailed = false;
                        if(!filesToInsert.isEmpty()){
                            docWrapper.filesToInsertList = filesToInsert;
                            docWrapper.caseId = csId;
                            docWrapper.docId = ConDoc;
                            docWrapper.Title = filesToInsert[0].Title;
                            docWrapperList.add(docWrapper);
                        } 
                        
                        //Added by Akash for LCPS-926 flagging Unmasked Aadhar
                        if(docWrapper.documentType == CRM_Constants.VAR_NON_STANDARD_AADHAAR){
                            recordIdSet.add(csId);
                        }
                    }
                }catch(Exception e){
                    ErrorMessage = e.getMessage();
                    system.debug('ErrorMessage >> '+ErrorMessage);
                    ApiFailed= true;
                    docWrapper.filesToInsertList = filesToInsert;
                } 
            }
        }
        
        if (!failedLogList.isEmpty()) {
            for (Map<String, String> failRec : failedLogList) {
                String errMsg = 'StatusCode: ' + failRec.get('statusCode') + ' :: Body: ' + failRec.get('body');
                Map<String, Object> fieldsToInsertIntLog = new Map<String, Object>{
                    CRM_Constants.VAR_CRM_FLOW_NAME => CRM_Constants.VAR_AADHAR_FAILED, 
                        CRM_Constants.VAR_CRM_DESCRITPION => errMsg
                        };
                            if (String.isNotBlank(failRec.get('csId')) && String.valueOf(failRec.get('csId')).startsWith(CRM_Constants.VAR_500)) {
                                fieldsToInsertIntLog.put(CRM_Constants.VAR_CRM_CASE, failRec.get('csId'));
                            }else if(String.isNotBlank(failRec.get('csId'))){
                                fieldsToInsertIntLog.put(CRM_Constants.VAR_API_PARAM, failRec.get('csId'));
                            }
                CRM_CalloutUtil.logIntegrationError(fieldsToInsertIntLog);
            }
        }
        
        //Added by Akash for LCPS-926 flagging Unmasked Aadhar 
        List<Case> updateFlaggedCase = new List<Case>();
        if(!recordIdSet.isEmpty()){
            updateFlaggedCase = flagUnmaskedAadhar(recordIdSet);
        }
        
        if(!updateFlaggedCase.isEmpty()){
            Update updateFlaggedCase;
        }
        
        if(!docWrapperList.isempty()){
            System.debug('docWrapperList >>'+docWrapperList);
            CRM_AadharMasking.linkNewContentDocLink(docWrapperList);                        
        }
        
        
        
        
    }
    
    //Added by Akash for LCPS-926 flagging Unmasked Aadhar
    public static List<Case> flagUnmaskedAadhar(Set<String> recordIds) {
        List<Case> casesToUpdate = new List<Case>();
        if (recordIds == null || recordIds.isEmpty()) return casesToUpdate;
        
        Set<Id> emailMessageIds = new Set<Id>();
        Set<Id> caseIds = new Set<Id>();
        
        // Separate EmailMessage and Case Ids
        for (String recId : recordIds) {
            
            if (recId.startsWith(CRM_Constants.emailMessageId)) {
                emailMessageIds.add((Id)recId);
            } else if (recId.startsWith(CRM_Constants.VAR_500)) {
                caseIds.add((Id)recId);
            }
            
        }
        if (!emailMessageIds.isEmpty()) {
            for (EmailMessage em : [SELECT Id, ParentId FROM EmailMessage WHERE Id IN :emailMessageIds OR CRM_Past_Message_Id__c IN:emailMessageIds]) {
                if (em.ParentId != null) {
                    caseIds.add(em.ParentId);
                }
            }
        }
        if (!caseIds.isEmpty()) {
            
            for (Id cid : caseIds) {
                casesToUpdate.add(new Case(
                    Id = cid,
                    CRM_Is_Aadhar_Masked__c = false
                ));
            }
            if (!casesToUpdate.isEmpty()) {
                return casesToUpdate;
            }
        }
        return casesToUpdate;
    }
    
    
    
    /*****************************************************
* Method Name: callFinOneAPI
* Author     : 
* Description: This method is used to make callout with finone
* Created Date: 14/02/2023
* Related Component : 
*****************************************************/
    
    @Future(callout=true)
    public static void callFinOneAPI(String wOrderId, String requestBody, String actionName){
        CRM_WebService__mdt loanDetail = CRM_Utility.getWebServiceDetails(actionName);
       // blob credentials = Blob.valueOf(loanDetail.CRM_ClientUsername__c+':'+loanDetail.CRM_ClientPassword__c); Commented for LCPS 1117
        HttpResponse response;
        String purgingFlag; //LCPS 272
        String purgeRequest; //LCPS 272
        try{
            Http http = new HTTP();
            HttpRequest request = new HttpRequest();
            request.setEndpoint(loanDetail.CRM_ServiceEndPoint__c);
          //  request.setHeader(CRM_Constants.VAR_HEADER_VALUE,System.Label.Header_x_api_key); Commented for LCPS 1117
            system.debug('endpoint---->'+loanDetail.CRM_ServiceEndPoint__c);
            //LCPS 272 If Condition
            if(loanDetail.MasterLabel.EqualsIgnoreCase(Label.CRM_Address) || loanDetail.MasterLabel.EqualsIgnoreCase(CRM_Constants.VAR_PDDUPDATE)){
                String[] requestParams  = requestBody.split(',');
                for(String requestParam : requestParams){
                    if(requestParam.contains(CRM_Constants.VAR_IS_PURGED)){   
                        purgeRequest = requestParam; // "isPurged":"Yes"
                        purgingFlag = requestParam.substringAfter(':').replaceAll('[":}]',' ').trim(); // Yes or No
                        break;
                    }
                }
                //remove isPurged Key Values from request body 
                requestBody = requestBody.remove(purgeRequest + ',');
                request.setBody(requestBody);
                //Pass the isPurged flag value in Header 
                request.setHeader(CRM_Constants.VAR_IS_PURGED, purgingFlag == CRM_Constants.VAR_PurgingFlagYes ? CRM_Constants.VAR_Yes : CRM_Constants.VAR_No);
            }else{ 
                request.setBody(requestBody);
            }
            
            request.setMethod(loanDetail.CRM_RequestType__c);
            request.setTimeout(120000);
           /* Commented for LCPS 1117
            String encodedCredentials = EncodingUtil.base64Encode(credentials);
            request.setHeader('Authorization','Basic '+encodedCredentials);*/
            request.setHeader('Content-Type','application/json');
            request.setHeader('accept','application/json');
            request.setHeader('operation-flag','R');
            CRM_WebService__mdt crm_Addressmdt = [select CRM_Mock_Response__c,CRM_isMock__c,Label,CRM_isLogEnabled__c ,CRM_ServiceEndPoint__c,CRM_RequestType__c,CRM_ContentType__c,CRM_AuthorizationType__c,CRM_Client_Id__c,CRM_Client_Secret_Key__c from CRM_WebService__mdt where label=:actionName]; 
            if(crm_Addressmdt.CRM_isMock__c && Test.isRunningTest()){
                HttpResponse responsemock = new HttpResponse();
                responsemock.setStatusCode(200);
                responseMock.setBody(crm_Addressmdt.CRM_Mock_Response__c);
                response=responsemock;
            }else{
               // response = http.send(request); Commented for LCPS 1117
                response = CRM_CalloutUtil.sendRequest(request, CRM_CalloutUtil.isJwtEnabled(loanDetail));
           
                system.debug('res--->'+response.getBody());
                 system.debug('res--->'+response.getstatuscode());
                if(actionName == CRM_Constants.VAR_PDDUPDATE){
                    JSONParser parser = JSON.createParser(response.getBody());
                    String status1 = '';
                    while (parser.nextToken() != null) {
                        if(parser.getCurrentName() == 'status') {
                            status1 = parser.getText();
                        }
                    }
                    if(status1 == 'F' || status1 == 'Failure'){
                        CRM_Departmental_TaskTriggerExecution.updateDepartmentTask(System.Label.CRM_Constant_Error, response.getBody(), wOrderId,CRM_Constants.VAR_PDDUPDATE); 
                    }
                    else{
                        CRM_Departmental_TaskTriggerExecution.updateDepartmentTask(System.Label.CRM_Success_Message, CRM_Constants.VAR_PDDSUCCESSMSG, wOrderId,CRM_Constants.VAR_PDDUPDATE);
                    }
                }
                else if(actionName == System.Label.CRM_Address){
                    Integer statusCode = response.getStatusCode();
                    if(statusCode == 200 || statusCode == 0){ 
                        Map<String, String> m = (Map<String, String>) JSON.deserialize(response.getBody(), Map<String, String>.class);
                        String remarks = m.get(CRM_Constants.VAR_REMARKS);
                        if(!String.isEmpty(remarks) && remarks.equalsIgnoreCase(CRM_Constants.VAR_ADRSSUCCESSMSG)){
                            Departmental_Task__c addrTask = new Departmental_Task__c(Id = wOrderId);
                            HttpResponse superAppAddrResponse = callSuperAppUpdateAPI(addrTask, CRM_Constants.VAR_SUPERAPP_ADDRESSUPDATE, requestBody);
                            if(superAppAddrResponse != null) {
                                Map<String, Object> superAppRespMap = (Map<String, Object>)JSON.deserializeUntyped(superAppAddrResponse.getBody());
                                String correlationId = superAppAddrResponse.getHeader('X-Correlation-ID');
                                Object errorVal = superAppRespMap.get('error');
                                if(errorVal == null || errorVal == 'NOT_FOUND') {
                                    String succRes = 'contactDetailApi Response: ' + response.getBody() + ' | SuperApp API Response: ' + superAppAddrResponse.getBody() + ' SuperApp- X-Correlation-ID - ' + correlationId;
                                    CRM_Departmental_TaskTriggerExecution.updateDepartmentTask(System.Label.CRM_Success_Message, succRes, wOrderId, System.Label.CRM_Address);
                                } else {
                                    String errMsg = 'SuperApp API call failed: ' + superAppAddrResponse.getBody() + 'SuperApp - X-Correlation-ID - ' + correlationId;
                                    CRM_Departmental_TaskTriggerExecution.updateDepartmentTask(System.Label.CRM_Constant_Error, errMsg, wOrderId, System.Label.CRM_Address);
                                }
                            } else {
                                CRM_Departmental_TaskTriggerExecution.updateDepartmentTask(System.Label.CRM_Constant_Error, 'contactDetailApi Response: ' + response.getBody() + ' | SuperApp API Response: call failed', wOrderId, System.Label.CRM_Address);
                            }
                        }
                        else{
                            CRM_Departmental_TaskTriggerExecution.updateDepartmentTask(System.Label.CRM_Constant_Error, response.getBody(), wOrderId,System.Label.CRM_Address); 
                        }
                    }
                    else{
                        CRM_Departmental_TaskTriggerExecution.updateDepartmentTask(System.Label.CRM_Constant_Error, response.getBody(), wOrderId,System.Label.CRM_Address); 
                    }
                }
            } 
        } catch(exception e){
            CRM_WorkOrder_Helper.updateWorkOrder(System.Label.CRM_Constant_Error, e.getMessage(), wOrderId);
        }
    } 
    /*****************************************************
* Method Name: updateSOAAsyncTask
* Author     : Rajesh
* Description: This method is used to geneate SOA document and called from the CRM_SaveAsySOA webservice class
*****************************************************/ 
    @future(callout=true)
    public static void updateSOAAsyncTask(String jsonPayload){
        try{
            Map<String, Object> data = (Map<String, Object>) JSON.deserializeUntyped(jsonPayload);
            //LCPS-923 Added by Jyothsna--Start
            String taskId = (String) data.get(CRM_Constants.VAR_Task_Id);
            String conVerId = (String) data.get(CRM_Constants.VAR_ConVerId);
            String blobBase64 = (String) data.get(CRM_Constants.VAR_BlobData);
            Blob fileBlob = EncodingUtil.base64Decode(blobBase64);
            //LCPS-923 Added by Jyothsna--End
            system.debug('****updateSOAAsyncTask called****');
            Boolean isRetail = false;
            //Added by khuldeep LCPS : 481 For corporate
            List<String> corporateProductList = String.isNotBlank(Label.CRM_Corp_Loan_Products_Enable_SOA) ? Label.CRM_Corp_Loan_Products_Enable_SOA.split(',') : null; 
            //Ended by khuldeep LCPS : 481 For corporate
            List<Departmental_Task__c > taskList = [SELECT Id, CRM_Mode_of_Delivery__c, CRM_Department_Activity__c, CRM_Description__c, 
                                                    CRM_CaseId__c ,CRM_Department_Action_on_Activity__c,CRM_Loan_Opportunity__r.CRM_Product__c,CRM_CaseId__r.CRM_App_Id__r.Account.RecordType.Name,CRM_CaseId__r.ContactPhone,CRM_AccountId__r.PersonBirthdate,CRM_AccountId__r.Name  from Departmental_Task__c  
                                                    WHERE Id =: taskId AND CRM_Department_Activity__c =: CRM_Constants.VAR_ACTIVITY_TYPE_GENERATE_DOCUMENT AND
                                                    CRM_Department_Action_on_Activity__c =: CRM_Constants.VAR_DOC_TYPE_STATEMENTOFACCOUNT AND (CRM_Status__c =: CRM_Constants.VAR_TASK_STATUS_OPEN OR CRM_Status__c =:CRM_Constants.VAR_TASK_STATUS_Retry) ];
            
            if(taskList.size()>0){
                Map<Id, ContentVersion> insConVerMap = new Map<Id, ContentVersion>();
                for(Departmental_Task__c taskRecord:taskList){
                    if(taskRecord.CRM_CaseId__r?.CRM_App_Id__r?.Account?.RecordType?.Name.equalsIgnoreCase(CRM_Constants.VAR_RETAIL_VALUE)){
                        isRetail = true;
                    }
                    Blob b;
                    List<String> soaODProductList = String.isNotBlank(Label.CRM_RPS_OD_Product) ? Label.CRM_RPS_OD_Product.split(',') : null;//LCPS-923 Added by Jyothsna
                    
                    if (String.isNotBlank(taskRecord.CRM_Loan_Opportunity__r?.CRM_Product__c ) && !soaODProductList.contains(taskRecord.CRM_Loan_Opportunity__r?.CRM_Product__c?.toUppercase()) ) {//LCPS-923 Added by Jyothsna
                        if (Test.IsRunningTest()){
                            b=Blob.valueOf(CRM_Constants.VAR_BLOB_TESTING);
                        } else{
                            // Added by khuldeep LCPS -481 For Corporate
                            if(String.isNotBlank(taskRecord.CRM_Loan_Opportunity__r?.CRM_Product__c ) && corporateProductList.contains(taskRecord.CRM_Loan_Opportunity__r?.CRM_Product__c?.toUppercase()))
                            {
                                PageReference pdfgenerationRef = Page.CRM_GenerateStatementofAccountAsyncCorp;
                                pdfgenerationRef.getParameters().put(CRM_Constants.VAR_CASEID, taskRecord.CRM_CaseId__c );
                                pdfgenerationRef.getParameters().put(CRM_Constants.VAR_CVID,conVerId);
                                b = pdfgenerationRef.getContentAsPDF();
                            }
                            //Ended by khuldeep LCPS : 481 For corporate
                            else{
                                PageReference pdfgenerationRef = Page.CRM_GenerateStatementofAccountAsync;
                                pdfgenerationRef.getParameters().put(CRM_Constants.VAR_CASEID, taskRecord.CRM_CaseId__c );
                                pdfgenerationRef.getParameters().put(CRM_Constants.VAR_CVID,conVerId);
                                b = pdfgenerationRef.getContentAsPDF();    
                            }    
                        }
                    }
                    else{
                        b = fileBlob;//LCPS-923 Added by Jyothsna
                    }
                    if(b.size()>1000){
                        String password;
                        CRM_DocGenCtrl.PasswordRequestWrapper request;
                        if((isRetail && taskRecord?.CRM_AccountId__r?.PersonBirthdate != null) || (!isRetail && taskRecord?.CRM_CaseId__r?.ContactPhone != null)){
                            Map<String, Object> inputMap = new Map<String, Object>{CRM_Constants.VAR_TASK_RECORD => taskRecord,CRM_Constants.VAR_FILEBLOB => b,CRM_Constants.VAR_IS_RETAIL => isRetail};
                                b = CRM_DocGenCtrl.passwordProtectCtrl(inputMap);
                            
                        }
                        ContentVersion contentVersionRecord = new ContentVersion();
                        contentVersionRecord.VersionData = b;
                        contentVersionRecord.Title=CRM_Constants.VAR_SOA;
                        contentVersionRecord.PathOnClient=CRM_Constants.VAR_DOC_NAME_GENERATION;
                        insConVerMap.put(taskRecord.Id,contentVersionRecord);
                        
                    }
                    
                }
                if(insConVerMap.size()>0)
                    saveRecords(taskList, insConVerMap);
                ID jobID = System.enqueueJob(new CRM_UpdateTinyUrlQueueable(taskList));
            }
        } 
        catch(Exception e){
            ErrorMessage = e.getMessage();
            CRM_Integration_Log__c intLog = new CRM_Integration_Log__c(CRM_Flow_Name__c = 'DocGen',CRM_Description__c = ErrorMessage != null && ErrorMessage.length()> 32000 ? ErrorMessage.substring(0, 31999):ErrorMessage);
            Insert intLog;
        }
    }
    
    /*
Method Name         :   saveRecords
Created By          :   Birlasoft(Rajesh)
Description         :   This Method is used to insert and update records 
Test class 			:   CRM_Calloututil
Change details      : 
*/
    public static void saveRecords(List<Departmental_Task__c> taskRecords, Map<Id, ContentVersion> insConVerMap){
        
        insert insConVerMap.values();
        
        Map<Id,ContentVersion> conVersMap =  new Map<Id,ContentVersion>([Select Id, ContentDocumentId from ContentVersion WHERE Id IN: insConVerMap.values()]);
        
        List<ContentDocumentLink> insLinkLst = new List<ContentDocumentLink>();
        List<ContentDistribution> insContentDistLst = new List<ContentDistribution>();
        
        for(Departmental_Task__c dep: taskRecords){
            if(insConVerMap.get(dep.Id) != null){
                ContentDocumentLink link = new ContentDocumentLink();
                link.LinkedEntityId = dep.Id;
                link.ContentDocumentId = conVersMap.get(insConVerMap.get(dep.Id).Id).ContentDocumentId;
                link.ShareType = CRM_Constants.VAR_CONTENTDOC_I_SHARETYPE;
                link.Visibility = CRM_Constants.VAR_CONTENTDOC_VISIBILITY;
                insLinkLst.add(link);
                
                ContentDistribution contentDist = new ContentDistribution();
                contentDist.ContentVersionId = insConVerMap.get(dep.Id).Id;
                contentDist.Name = CRM_Constants.VAR_Name_Delivery;
                contentDist.PreferencesNotifyOnVisit = false;//Added by Akash to turn off email notification.
                insContentDistLst.add(contentDist);
            }
        } 
        if(insLinkLst.size()>0)
            insert insLinkLst;
        
        if(insContentDistLst.size()>0)
            insert insContentDistLst;
        
        Map<Id, ContentDistribution> conDisLisMap = new Map<Id, ContentDistribution>();
        for(ContentDistribution conDis : [select Id,ContentVersionId,ContentDownloadUrl from ContentDistribution where id IN: insContentDistLst]){
            conDisLisMap.put(conDis.ContentVersionId, conDis);
        }
        
        List<Case> csUpdList = new List<Case>();
        for(Departmental_Task__c dep: taskRecords){
            if(insConVerMap.get(dep.Id) != null){
                String publicUrl = Label.CRM_Password_Protect_URL+dep.CRM_CaseId__c;
                case caseRec =new case(id=dep.CRM_CaseId__c,CRM_Document_Download_URL__c= conDisLisMap.get(insConVerMap.get(dep.Id).Id).ContentDownloadUrl,CRM_Document_Public_Url__c = publicUrl); 
                csUpdList.add(caseRec);
            }
        }
        if(csUpdList.size()>0)
            update csUpdList;
    }
    
    /*****************************************************
* Method Name: contactUpdateAPI
* Author     : 
* Description: This method is used to make callout with finone to update Contact Details(ContactNumber/Email)
* Created Date: 19/06/2023
* Related Component : 
*****************************************************/
    
    @Future(callout=true)
    public static void contactUpdateAPI(String depRecord, String requestBody, String actionName){
        CRM_WebService__mdt contactDetail = CRM_Utility.getWebServiceDetails(actionName);
        system.debug('depRecord'+depRecord);
        system.debug('requestBody'+requestBody);
        system.debug('actionName'+actionName);
        
        Departmental_Task__c dTask = (Departmental_Task__c)JSON.deserialize(depRecord,Departmental_Task__c.class);
        Departmental_Task__c depTask = [Select id,CRM_CaseId__r.CRM_New_Phone_Number_Of_Customer__c,CRM_CaseId__r.CRM_New_Email_Id__c,Name,CRM_AccountId__r.Name,CRM_AccountId__r.Phone,CRM_CaseId__r.CRM_Sub_Query_Descriptions__c,CRM_CaseId__r.CRM_Contact_Number__c,CreatedDate,CRM_CaseId__r.CRM_Email__c from Departmental_Task__c where id=:dTask.Id];
        HttpResponse response;
        String contactEmail = '';
        String emailToUpdate = '';
        String contactNumberToUpdate = '';
        String LandlineNumber = '';
        String applicationId = '';
        String reqBody = '';
        //LCPS 272
        String purgingFlag = dTask.CRM_CaseId__r.CRM_App_Id__r.CRM_Purgingflag__c != null ? dTask.CRM_CaseId__r.CRM_App_Id__r.CRM_Purgingflag__c : CRM_Constants.VAR_PurgingFlagNo;
        system.debug('purgingFlag'+purgingFlag);
        
        if(dTask.CRM_CaseId__r.CRM_App_Id__r.CRM_LMS_ApplicationId__c != null){
            applicationId =  dTask.CRM_CaseId__r.CRM_App_Id__r.CRM_LMS_ApplicationId__c;
        }
        reqBody = contactDetail.CRM_JSONBody__c.replace(CRM_Constants.VAR_APPLICATIONID, applicationId);
        
        // Creating unique Id of 10 char.
        Blob b = Crypto.GenerateAESKey(128);
        String h = EncodingUtil.ConvertTohex(b);
        String randomRequestId = h.SubString(0,10);
        system.debug('reqBody==>1'+reqBody);
        reqBody = reqBody.replace(CRM_Constants.VAR_REQID, randomRequestId);
        if(dTask.CRM_CaseId__r.CRM_Contact_Number__c != null){
            contactNumberToUpdate =  dTask.CRM_CaseId__r.CRM_Contact_Number__c;
        }
        if(depTask.CRM_CaseId__c != null && depTask.CRM_CaseId__r.CRM_New_Phone_Number_Of_Customer__c != null)
        {
            contactNumberToUpdate = depTask.CRM_CaseId__r.CRM_New_Phone_Number_Of_Customer__c;
        }        
        reqBody = reqBody.replace(CRM_Constants.VAR_MOBILENUMBER, contactNumberToUpdate);
        system.debug('reqBody after mobile number replace'+reqBody);
        if(dTask.CRM_CaseId__r.ContactEmail != null){
            contactEmail =  dTask.CRM_CaseId__r.ContactEmail;
        }
        reqBody = reqBody.replace(CRM_Constants.VAR_RAISEDBYEMAILID, contactEmail);
        system.debug('reqBody after contact email replace'+reqBody);
        if(dTask.CRM_CaseId__r.CRM_Email__c != null){
            emailToUpdate = dTask.CRM_CaseId__r.CRM_Email__c;
        }
        if(depTask.CRM_CaseId__c != null && depTask.CRM_CaseId__r.CRM_New_Email_Id__c != null)
        {
            emailToUpdate = depTask.CRM_CaseId__r.CRM_New_Email_Id__c;
        }
        reqBody = reqBody.replace(CRM_Constants.VAR_EMAILID, emailToUpdate);
        system.debug('reqBody after email replace'+reqBody);
        reqBody = reqBody.replace(CRM_Constants.VAR_LANDLINE, LandlineNumber);
        system.debug('reqBody after landline replace'+reqBody);
        
        //LCPS 272
        reqBody = reqBody.removeEnd('}') + (' ,"'+CRM_Constants.VAR_IS_PURGED+'" : "'+ purgingFlag  +'"}');
        system.debug('reqBody after removed purged'+reqBody);
        
        system.debug('reqBody >> '+reqBody);
        String apiType;        
        if(dTask?.CRM_CaseId__r?.CRM_Email__c != null || depTask?.CRM_CaseId__r?.CRM_New_Email_Id__c != null){
            apiType = CRM_Constants.VAR_SUPERAPP_EMAILUPDATE;
        }
        if(dTask?.CRM_CaseId__r?.CRM_Contact_Number__c != null || depTask?.CRM_CaseId__r?.CRM_New_Phone_Number_Of_Customer__c != null){
            apiType = CRM_Constants.VAR_SUPERAPP_CONTACTUPDATE;
        }
        
        if(!String.isBlank(contactNumberToUpdate) || !String.isBlank(emailToUpdate)){
            response = CRM_CalloutUtil.apiCallout(contactDetail,reqBody,null);
            system.debug('response >> '+response.getBody());
            if(response.getStatusCode() == 200) {
                Map< String, String > responseMap = (Map<String,String>)JSON.deserialize(response.getBody(), Map<String,String>.Class);
                system.debug('responseMap >> '+responseMap);          
                String remarks = responseMap.get(CRM_Constants.VAR_REMARKS);
                if(!String.isEmpty(remarks) && remarks.equalsIgnoreCase(CRM_Constants.VAR_CONSUCCESSMSG) ){
                    HttpResponse superAppResponse = callSuperAppUpdateAPI(depTask,apiType,null);
                    if(superAppResponse != null) {
                        Map<String, Object> superAppRespMap = (Map<String, Object>)JSON.deserializeUntyped(superAppResponse.getBody());
                        String correlationId = superAppResponse.getHeader('X-Correlation-ID');
                        Object errorVal = superAppRespMap.get('error');
                        if(errorVal == null || errorVal == 'NOT_FOUND') {
                            String succRes =  'contactDetailApi Response: ' + response.getBody() + ' | SuperApp API Response: ' + superAppResponse.getBody() +' - '+ 'SuperApp X-Correlation-ID - '+correlationId ;
                            CRM_Departmental_TaskTriggerExecution.updateDepartmentTask(System.Label.CRM_Success_Message, succRes , dTask.id,System.Label.CRM_ContactUpdate);
                        } else {
                            String erroMsg ='SuperApp API call failed :' + '- ' +superAppResponse.getBody()  +' - '+ 'SuperApp X-Correlation-ID - '+correlationId;
                            CRM_Departmental_TaskTriggerExecution.updateDepartmentTask(System.Label.CRM_Constant_Error, erroMsg, dTask.id,System.Label.CRM_ContactUpdate);
                        }
                    } else {
                        CRM_Departmental_TaskTriggerExecution.updateDepartmentTask(System.Label.CRM_Constant_Error, 'SuperApp API call failed', dTask.id,System.Label.CRM_ContactUpdate);
                    }
                }
                else{
                    CRM_Departmental_TaskTriggerExecution.updateDepartmentTask(System.Label.CRM_Constant_Error, response.getBody(), dTask.id,System.Label.CRM_ContactUpdate);
                }
            }
            else{
                CRM_Departmental_TaskTriggerExecution.updateDepartmentTask(System.Label.CRM_Constant_Error, response.getBody(), dTask.id,System.Label.CRM_ContactUpdate);
            }
        }
        else{
            CRM_Departmental_TaskTriggerExecution.updateDepartmentTask(System.Label.CRM_Constant_Error, CRM_Constants.VAR_BLANKCONTACT, dTask.id,System.Label.CRM_ContactUpdate);
        }
    }


  /*****************************************************
    * Method Name: callSuperAppUpdateAPI
    * Created By : Khuldeep P
    * Description: Calls SuperApp API after FinOne success For Address Update,Contact Update,Email Update.
    *              Returns the HttpResponse for the caller to inspect 'error' field.
    * Test class : crm_calloututil
    *****************************************************/
    public static HttpResponse callSuperAppUpdateAPI(Departmental_Task__c depTask,String apiType,String finOneRequestBody) {
        HttpResponse superAppResponse = null;
        Map<String, Object> fieldsToInsertIntLog;
        try {
            CRM_WebService__mdt superAppDetail = [SELECT CRM_ServiceEndPoint__c, CRM_RequestType__c, CRM_Client_Secret_Key__c
                                                  FROM CRM_WebService__mdt WHERE MasterLabel =: apiType  LIMIT 1];

            

            Map<String, String> reqBodyMap = new Map<String, String>();
            String reqBodyJson = null;
            String updatedDate ;
            if(apiType == CRM_Constants.VAR_SUPERAPP_CONTACTUPDATE) {
                updatedDate = depTask.CreatedDate != null ? depTask.CreatedDate.format('dd-MM-yyyy') : Datetime.now().format('dd-MM-yyyy');
				reqBodyMap.put('updatedSource', 'CRM');
            	reqBodyMap.put('updatedDate',   updatedDate);
                String fullName = depTask.CRM_AccountId__r?.Name != null ? depTask.CRM_AccountId__r.Name : '';
                reqBodyMap.put('fullName',      fullName);
                reqBodyMap.put('oldPhone', depTask.CRM_AccountId__r?.Phone != null ? depTask.CRM_AccountId__r.Phone : '');
                String newPhone = depTask.CRM_CaseId__r.CRM_Contact_Number__c != null ? depTask.CRM_CaseId__r.CRM_Contact_Number__c : (depTask.CRM_CaseId__r.CRM_New_Phone_Number_Of_Customer__c != null ? depTask.CRM_CaseId__r.CRM_New_Phone_Number_Of_Customer__c : '');
                reqBodyMap.put('newPhone', newPhone);
            }
             if(apiType == CRM_Constants.VAR_SUPERAPP_EMAILUPDATE) {
                updatedDate = depTask.CreatedDate != null ? depTask.CreatedDate.format('dd-MM-yyyy') : Datetime.now().format('dd-MM-yyyy');
				reqBodyMap.put('updatedSource', 'CRM');
            	reqBodyMap.put('updatedDate',   updatedDate);
                reqBodyMap.put('phone', depTask.CRM_AccountId__r?.Phone != null ? depTask.CRM_AccountId__r.Phone : '');
                String email = depTask.CRM_CaseId__r.CRM_Email__c != null ? depTask.CRM_CaseId__r.CRM_Email__c : (depTask.CRM_CaseId__r.CRM_New_Email_Id__c != null ? depTask.CRM_CaseId__r.CRM_New_Email_Id__c : '');
                reqBodyMap.put('email', email);
             }
            if(apiType == CRM_Constants.VAR_SUPERAPP_ADDRESSUPDATE && finOneRequestBody != null) {
                Map<String, Object> finOneBody = (Map<String, Object>)JSON.deserializeUntyped(finOneRequestBody);
                String phone    = finOneBody.containsKey('mobileNumber') ? String.valueOf(finOneBody.get('mobileNumber')) : '';
                String pincode  = finOneBody.containsKey('zipCode')      ? String.valueOf(finOneBody.get('zipCode'))      : '';
                String state    = finOneBody.containsKey('state')        ? String.valueOf(finOneBody.get('state'))        : '';
                String country  = finOneBody.containsKey('country')      ? String.valueOf(finOneBody.get('country'))      : '';
                String city     = finOneBody.containsKey('city')         ? String.valueOf(finOneBody.get('city'))         : '';
                String addr1    = finOneBody.containsKey('address1')     ? String.valueOf(finOneBody.get('address1'))     : '';
                String addr2    = finOneBody.containsKey('address2')     ? String.valueOf(finOneBody.get('address2'))     : '';
                String addr3    = finOneBody.containsKey('address3')     ? String.valueOf(finOneBody.get('address3'))     : '';
                String addr4    = finOneBody.containsKey('address4')     ? String.valueOf(finOneBody.get('address4'))     : '';
                String addr3Final = String.isNotBlank(addr4) ? addr3 + ' ' + addr4 : addr3;
                Map<String, Object> addressMap = new Map<String, Object>{
                    'pincode'        => pincode,'country'		=> country,'address_line_3' => addr3Final,
                    'state'          => state,'address_line_1' => addr1,'source'         => 'USER_PROVIDED',
                    'city'           => city,'address_line_2' => addr2,'type'           => 'MAILING',
                    'verifiedType'   => 'source'
                };
                Map<String, Object> addrBodyMap = new Map<String, Object>{
                    'phone'         => phone,'updatedSource' => 'CRM',
                    'addresses'     => new List<Object>{ addressMap }
                };
                reqBodyJson = JSON.serialize(addrBodyMap);
            }

            Http h = new Http();
            HttpRequest req = new HttpRequest();
            req.setEndpoint(superAppDetail.CRM_ServiceEndPoint__c);
            req.setMethod(superAppDetail.CRM_RequestType__c);
            req.setHeader(CRM_Constants.VAR_HEADER_CONTENT_TYPE, CRM_Constants.VAR_HEADER_APP_JSON);
            req.setHeader(CRM_Constants.VAR_X_API_KEY, superAppDetail.CRM_Client_Secret_Key__c);
            req.setBody(reqBodyJson != null ? reqBodyJson : JSON.serialize(reqBodyMap));
            req.setTimeout(120000);
            system.debug('callSuperAppUpdateAPI request body >> ' + req.getBody());

            superAppResponse = h.send(req);
            Map<String, Object> responceSuperApp = (Map<String, Object>)JSON.deserializeUntyped(superAppResponse.getBody());
            Object errorVal = responceSuperApp.get('error');
            if(errorVal != null && errorVal != 'NOT_FOUND') {
                String errorMessage = CRM_Constants.VAR_ERROR_DESCRIPTION + ': ' + 'Status Code :' + superAppResponse.getStatusCode() + ' - ' + superAppResponse.getBody();
                fieldsToInsertIntLog = new Map<String, Object>{
                               CRM_Constants.VAR_CRM_FLOW_NAME     => 'SuperApp API Call Failure',
                                   CRM_Constants.VAR_CRM_DESCRITPION   => errorMessage
                                   };
                                       if (depTask.id != null) {
                                                fieldsToInsertIntLog.put('CRM_Departmental_Task__c',depTask.id);
                                          }
                                       
                                       CRM_CalloutUtil.logIntegrationError(fieldsToInsertIntLog);
            }
            system.debug('callSuperAppUpdateAPI response >> ' + superAppResponse.getBody());
            return superAppResponse;
        } catch(Exception e) {
            system.debug('callSuperAppUpdateAPI Exception >> ' + e.getMessage());
            String errMsg = e.getMessage() + '::' + CRM_Constants.VAR_LINE_NO_BREAK + '::' + e.getLineNumber() + (superAppResponse != null ? ' | SuperApp Response: ' + superAppResponse.getBody() + 'Status Code :' + superAppResponse.getStatusCode() : '' );
            fieldsToInsertIntLog = new Map<String, Object>{
                CRM_Constants.VAR_CRM_FLOW_NAME   => 'SuperApp API Call Failure',
                    CRM_Constants.VAR_CRM_DESCRITPION   => errMsg
                    };
                        if (depTask.Id != null) {
                            fieldsToInsertIntLog.put('CRM_Departmental_Task__c',depTask.Id);
                        }
            CRM_CalloutUtil.logIntegrationError(fieldsToInsertIntLog);
            return null;
        }
    }
}
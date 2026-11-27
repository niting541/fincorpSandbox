/*
Class Name          :   CRM_DocGenCtrl
Created By          :   Birlasoft
Creation date       :   25/01/2023
Description         :   This class is Generate the Document  and attached  doc under the Task 
Change details      :
*/
public without sharing class CRM_DocGenCtrl {
    public Static  List<CRM_Integration_Log__c > logList= new  List<CRM_Integration_Log__c >();
    
    /*
Method Name         :   docGenCallAPI
Created By          :   Birlasoft(Rajesh)
Description         :   This Method is used to generate all document and call from the above getTaskIdWithFuture method
*/   
    public static void docGenCallAPI(Set<Id> taskIds, Integer totRecords, List<Departmental_Task__c> prcdRecords) {
         Boolean fcFlagNegative =false;
        List<Departmental_Task__c> taskRecords = [SELECT Id,Name,  CRM_Description__c, CRM_CaseId__c, CRM_Department_Action_on_Activity__c, CRM_Status__c,CRM_CaseId__r.CRM_App_Id__r.Account.CRM_Customer_Id_Formatted__c,
                                                  CRM_CaseId__r.CRM_App_Id__r.Account.CRM_Customer_ID__c, CRM_CaseId__r.CRM_Sub_Query_Descriptions__c, CRM_CaseId__r.CRM_App_Id__r.Amount, 
                                                  CRM_CaseId__r.CRM_App_Id__c,CRM_CaseId__r.CRM_App_Id__r.CRM_Product_External_ID__c, CRM_CaseId__r.CRM_App_Id__r.CRM_Disbursal_Date__c, 
                                                  CRM_CaseId__r.CRM_App_Id__r.CRM_LMS_ApplicationId__c, CRM_CaseId__r.contact.OtherPhone, CRM_CaseId__r.contact.MOBILEPHONE,  CRM_CaseId__r.CRM_App_Id__r.CRM_Cancellation_Date__c,
                                                  CRM_CaseId__r.CRM_Address_Line_1__c, CRM_CaseId__r.CRM_Address_Line_2__c,CRM_CaseId__r.CRM_Address_Line_3__c, CRM_CaseId__r.CRM_City__c, CRM_CaseId__r.CRM_App_Id__r.CRM_Purgingflag__c,
                                                  CRM_CaseId__r.CRM_Address_Line_4__c, CRM_CaseId__r.CRM_Country__c, CRM_CaseId__r.CRM_State__c,CRM_CaseId__r.CRM_PIN_Code__c, CRM_CaseId__r.CRM_App_Id__r.CRM_Asset_Make__c,
                                                  CRM_CaseId__r.CRM_Landmark__c,CRM_CaseId__r.CRM_App_Id__r.CRM_LAN_Loan_Account_No__c,CRM_CaseId__r.CRM_App_Id__r.name,CRM_CaseId__r.Contact.Name,CRM_AccountId__r.Name,
                                                  CRM_CaseId__r.CRM_App_Id__r.CRM_Chassis_No__c,CRM_CaseId__r.CRM_App_Id__r.CRM_Engine_No__c,CRM_CaseId__r.CRM_App_Id__r.CRM_Vehicle_Registration_No__c,
                                                  CRM_CaseId__r.CRM_App_Id__r.CRM_Product__c,CRM_Department_Activity__c, CRM_CaseId__r.CRM_Start_Date__c, CRM_CaseId__r.CRM_End_Date__c,CRM_CaseId__r.CRM_App_Id__r.CRM_State__c,
                                                  CRM_CaseId__r.CRM_App_Id__r.Account.CRM_Customer_Type__c,CRM_CaseId__r.CRM_App_Id__r.Account.Name,CRM_CaseId__r.CRM_App_Id__r.CRM_Asset_Model_Number__c,CRM_CaseId__r.CRM_App_Id__r.Account.Phone,
                                                  CRM_Loan_Opportunity__r.Account.BillingCity, CRM_Loan_Opportunity__r.Account.BillingState, CRM_Loan_Opportunity__r.Account.BillingPostalCode, CRM_Loan_Opportunity__r.Account.CRM_Is_Permanent_Address_Mailing__c, 
                                                  CRM_Loan_Opportunity__r.Account.CRM_Permanent_Address_Line_1__c, CRM_Loan_Opportunity__r.Account.CRM_Permanent_Address_Line_2__c, CRM_Loan_Opportunity__r.Account.CRM_Permanent_Address_Line_3__c,
                                                  CRM_Loan_Opportunity__r.Account.CRM_Permanent_Address_Line_4__c, CRM_Loan_Opportunity__r.Account.CRM_Permanent_Landmark__c, CRM_Loan_Opportunity__r.Account.CRM_Permanent_Phone__c,
                                                  CRM_Loan_Opportunity__r.Account.PersonMailingCity, CRM_Loan_Opportunity__r.Account.PersonMailingState, CRM_Loan_Opportunity__r.Account.PersonMailingPostalCode, CRM_Loan_Opportunity__r.Account.CRM_Is_Office_Address_Mailing__c,
                                                  CRM_Loan_Opportunity__r.Account.CRM_Office_Address_Line_1__c, CRM_Loan_Opportunity__r.Account.CRM_Office_Address_Line_2__c, CRM_Loan_Opportunity__r.Account.CRM_Office_Address_Line_3__c, CRM_Loan_Opportunity__r.Account.CRM_Office_Address_Line_4__c,
                                                  CRM_Loan_Opportunity__r.Account.CRM_Office_Landmark__c, CRM_Loan_Opportunity__r.Account.CRM_Office_Phone__c,CRM_Loan_Opportunity__r.Account.ShippingCity, CRM_Loan_Opportunity__r.Account.ShippingState, 
                                                  CRM_Loan_Opportunity__r.Account.ShippingPostalCode, CRM_Loan_Opportunity__r.Account.CRM_Is_Residential_Address_Mailing__c, CRM_Loan_Opportunity__r.Account.CRM_Residential_Address_Line_1__c, 
                                                  CRM_Loan_Opportunity__r.Account.CRM_Residential_Address_Line_2__c, CRM_Loan_Opportunity__r.Account.CRM_Residential_Address_Line_3__c, CRM_Loan_Opportunity__r.Account.CRM_Residential_Address_Line_4__c,
                                                  CRM_Loan_Opportunity__r.Account.CRM_Residential_Landmark__c, CRM_Loan_Opportunity__r.Account.CRM_Residential_Phone__c, CRM_CaseId__r.CRM_Case_Action__c,CRM_CaseId__r.CRM_App_Id__r.Account.RecordType.Name,CRM_CaseId__r.CRM_Email__c,CRM_CaseId__r.CRM_App_Id__r.CRM_Loan_Status__c,
                                                  CRM_Loan_Opportunity__r.Account.RecordType.Name,CRM_Loan_Opportunity__r.CRM_Loan_Closure_Date__c,CRM_CaseId__r.ContactPhone,CRM_AccountId__r.PersonBirthdate, CRM_CaseId__r.CRM_App_Id__r.CRM_Preferred_Language__c, CRM_Loan_Opportunity__r.CRM_Preferred_Language__c,CRM_CaseId__r.CRM_FC_Allow_Flag__c
                                                  FROM Departmental_Task__c 
                                                  WHERE Id IN: taskIds LIMIT 50];
        System.debug('taskRecords : '+taskRecords);
        System.debug('taskRecords[0]: ' + taskRecords[0].CRM_Loan_Opportunity__r.CRM_Preferred_Language__c);
        List<Departmental_Task__c> taskUpdateList = new List<Departmental_Task__c>();
        if(taskRecords.size()>0){
            prcdRecords.addAll(taskRecords);
            List<Departmental_Task__c> errorTaskList = new List<Departmental_Task__c>();
            Set<String> cityStr = new Set<String>();
            Set<String> zipStr = new Set<String>(); 
            Map<String,  List < CRM_Integration_Mapping__mdt >> JsonDynamicMap = new  Map<String,  List < CRM_Integration_Mapping__mdt >>();
            Boolean isClosure =false;
            Boolean isForeClosure =false;
            Boolean isWelcome =false;
            Boolean isTaxInvoice=false;
            Boolean isCancellation = false; //CNL
            Boolean isCancellation_Corp = false;
            Boolean isBalanceConfirmation = false; //lcps-756
            Boolean isRetail = false;
            
           
            Map<String, Boolean> mapDocNameVsFlag = new Map<String, Boolean>{
                CRM_GenerateDoc_Constants.VAR_DOC_TYPE_PROVISIONAL => false,
                    CRM_GenerateDoc_Constants.VAR_DOC_TYPE_FINAL => false};
                        
                        for(Departmental_Task__c dep: taskRecords){
                            if(dep.CRM_CaseId__r?.CRM_App_Id__r?.Account?.RecordType?.Name.equalsIgnoreCase(CRM_Constants.VAR_RETAIL_VALUE)){
                                isRetail = true;
                            }
                            if(dep.CRM_Department_Action_on_Activity__c== CRM_Constants.VAR_DOC_TYPE_CLOSURE || dep.CRM_Department_Activity__c == CRM_Constants.VAR_NOC_REQUIRED){
                                isClosure =true;
                                String MaillingAddressCity; 
                                String MaillingAddressZip;
                                if(dep.CRM_Loan_Opportunity__r.Account.CRM_Is_Permanent_Address_Mailing__c){
                                    JsonDynamicMap.put(CRM_Constants.CRM_Permanent_Address_Mailing,null);
                                    MaillingAddressCity = dep.CRM_Loan_Opportunity__r.Account.BillingCity; 
                                    MaillingAddressZip= String.valueOf(dep.CRM_Loan_Opportunity__r.Account.BillingPostalCode);
                                }else if(dep.CRM_Loan_Opportunity__r.Account.CRM_Is_Office_Address_Mailing__c){
                                    JsonDynamicMap.put(CRM_Constants.CRM_Office_Address_Mailing,null);
                                    MaillingAddressCity = dep.CRM_Loan_Opportunity__r.Account.PersonMailingCity; 
                                    MaillingAddressZip= String.valueOf(dep.CRM_Loan_Opportunity__r.Account.PersonMailingPostalCode);
                                }else if(dep.CRM_Loan_Opportunity__r.Account.CRM_Is_Residential_Address_Mailing__c){
                                    JsonDynamicMap.put(CRM_Constants.CRM_Residential_Address_Mailing,null);
                                    MaillingAddressCity = dep.CRM_Loan_Opportunity__r.Account.ShippingCity; 
                                    MaillingAddressZip= String.valueOf(dep.CRM_Loan_Opportunity__r.Account.ShippingPostalCode);
                                }
                                cityStr.add(MaillingAddressCity);
                                zipStr.add(MaillingAddressZip);
                            }else if(dep.CRM_Department_Action_on_Activity__c== CRM_Constants.VAR_DOC_TYPE_Foreclosure){
                                isForeClosure =true;
                            }else if(dep.CRM_Department_Action_on_Activity__c== CRM_Constants.VAR_DOC_TYPE_Welcome){
                                isWelcome =true;
                            }else if(dep.CRM_Department_Action_on_Activity__c== CRM_Constants.VAR_DOC_TYPE_Tax_Invoice){
                                isTaxInvoice =true;
                            }
                            //Added by Jilan for CNL
                            else if(dep.CRM_Department_Action_on_Activity__c== CRM_Constants.VAR_DOC_TYPE_CANCEL && dep.CRM_CaseId__r?.CRM_App_Id__r?.Account?.RecordType?.Name.equalsIgnoreCase(CRM_Constants.VAR_RETAIL_VALUE)){
                                isCancellation = true; 
                            }
                            //Added LCPS:752 for CNL_CORP
                            else if(dep.CRM_Department_Action_on_Activity__c== CRM_Constants.VAR_DOC_TYPE_CANCEL && dep.CRM_CaseId__r?.CRM_App_Id__r?.Account?.RecordType?.Name.equalsIgnoreCase(CRM_Constants.VAR_CORPORATE_VALUE)){
                                isCancellation_Corp = true; 
                            }
                            // LCPS 643 
                            else if(dep.CRM_Department_Action_on_Activity__c.equalsIgnoreCase(CRM_GenerateDoc_Constants.VAR_DOC_TYPE_PROVISIONAL)){
                                mapDocNameVsFlag.put(CRM_GenerateDoc_Constants.VAR_DOC_TYPE_PROVISIONAL, true);
                            }
                            // LCPS 643
                            else if(dep.CRM_Department_Action_on_Activity__c.equalsIgnoreCase(CRM_GenerateDoc_Constants.VAR_DOC_TYPE_FINAL)){
                                mapDocNameVsFlag.put(CRM_GenerateDoc_Constants.VAR_DOC_TYPE_FINAL, true);
                            }
                            // LCPS-756
                            else if(dep.CRM_Department_Action_on_Activity__c.equalsIgnoreCase(CRM_GenerateDoc_Constants.VAR_DOC_TYPE_BALANCECONFIRMATION)){
                                //mapDocNameVsFlag.put(CRM_GenerateDoc_Constants.VAR_DOC_TYPE_BALANCECONFIRMATION, true);
                                isBalanceConfirmation = false;
                            }
                        }
            
            
            Map<String, CRM_Pincode_Master__c> pinCodeMap = new Map<String, CRM_Pincode_Master__c>();
            if(isClosure){
                if(cityStr.size()>0||zipStr.size()>0){
                    for(CRM_Pincode_Master__c pinCd : [SELECT ID,Name,CRM_City__c,CRM_Digitally_Signed_NOC__c from CRM_Pincode_Master__c  
                                                       WHERE  Name IN: zipStr AND CRM_City__c IN: cityStr]){
                                                           pinCodeMap.put(pinCd.Name+':'+pinCd.CRM_City__c, pinCd);
                                                       }    
                }
                List < CRM_Integration_Mapping__mdt > JsonDynamic = CRM_Utility.getInteMappParmDetails(CRM_Constants.VAR_TEMPLATE_NAME_DOC_CLOSURE);
                JsonDynamicMap.Put(CRM_Constants.VAR_DOC_TYPE_CLOSURE,JsonDynamic);
                if(JsonDynamicMap.containskey(CRM_Constants.CRM_Permanent_Address_Mailing)){
                    JsonDynamicMap.put(CRM_Constants.CRM_Permanent_Address_Mailing,CRM_Utility.getInteMappParmDetails(CRM_Constants.CRM_Permanent_Address_Mailing));
                }
                if(JsonDynamicMap.containskey(CRM_Constants.CRM_Office_Address_Mailing)){
                    JsonDynamicMap.put(CRM_Constants.CRM_Office_Address_Mailing,CRM_Utility.getInteMappParmDetails(CRM_Constants.CRM_Office_Address_Mailing));
                }
                if(JsonDynamicMap.containskey(CRM_Constants.CRM_Residential_Address_Mailing)){
                    JsonDynamicMap.put(CRM_Constants.CRM_Residential_Address_Mailing,CRM_Utility.getInteMappParmDetails(CRM_Constants.CRM_Residential_Address_Mailing));
                }
            }
            if(isForeClosure){ 
                List < CRM_Integration_Mapping__mdt > JsonDynamic = CRM_Utility.getInteMappParmDetails(CRM_Constants.VAR_APIPAR_DOC_FORECLOSURE);
                JsonDynamicMap.Put(CRM_Constants.VAR_DOC_TYPE_Foreclosure,JsonDynamic);
                System.debug('JsondynamicMap==integrationmapping  metadat'+JsonDynamicMap);
            }
            if(isWelcome){
                List < CRM_Integration_Mapping__mdt > JsonDynamic = CRM_Utility.getInteMappParmDetails(CRM_Constants.VAR_APIPAR_DOC_WelcomeLetter);
                JsonDynamicMap.Put(CRM_Constants.VAR_DOC_TYPE_Welcome,JsonDynamic);
            }
            if(isTaxInvoice){
                List < CRM_Integration_Mapping__mdt > JsonDynamic = CRM_Utility.getInteMappParmDetails(CRM_Constants.VAR_APIPAR_DOC_TaxInvoice);
                JsonDynamicMap.Put(CRM_Constants.VAR_DOC_TYPE_Tax_Invoice,JsonDynamic);
            }
            //Added By JIlan CNL
            if(isCancellation){
                List < CRM_Integration_Mapping__mdt > JsonDynamic = CRM_Utility.getInteMappParmDetails(CRM_Constants.VAR_APIPAR_DOC_CANCELLETTER);
                JsonDynamicMap.Put(CRM_Constants.VAR_DOC_TYPE_CANCEL,JsonDynamic);
            }
            //Added LCPS:752 for CNL_CORP
            if(isCancellation_Corp){
                List < CRM_Integration_Mapping__mdt > JsonDynamic = CRM_Utility.getInteMappParmDetails(CRM_Constants.VAR_APIPAR_DOC_CANCELLETTER_Corp);
                JsonDynamicMap.Put(CRM_Constants.VAR_DOC_TYPE_CANCEL,JsonDynamic);
            }
            if(mapDocNameVsFlag.get(CRM_GenerateDoc_Constants.VAR_DOC_TYPE_PROVISIONAL)){
                List < CRM_Integration_Mapping__mdt > JsonDynamic = CRM_Utility.getInteMappParmDetails(CRM_GenerateDoc_Constants.VAR_APIPAR_DOC_PROVISIONLETTER);
                JsonDynamicMap.Put(CRM_GenerateDoc_Constants.VAR_DOC_TYPE_PROVISIONAL, JsonDynamic);
            }
            if(mapDocNameVsFlag.get(CRM_GenerateDoc_Constants.VAR_DOC_TYPE_FINAL)){
                List < CRM_Integration_Mapping__mdt > JsonDynamic = CRM_Utility.getInteMappParmDetails(CRM_GenerateDoc_Constants.VAR_APIPAR_DOC_FINALLETTER);
                JsonDynamicMap.Put(CRM_GenerateDoc_Constants.VAR_DOC_TYPE_FINAL, JsonDynamic);
            }
            Map<Id, ContentVersion> insConVerMap = new Map<Id, ContentVersion>();
            for(Departmental_Task__c taskRecord: taskRecords){
                Map < String, String > apiParameters = new Map < String, String >();
                HttpResponse response = new HttpResponse();
                
                CRM_WelcomeLetterModel parseWL = new CRM_WelcomeLetterModel();
                CRM_CancellationLetterModel parseCNL = new CRM_CancellationLetterModel();
                
                Blob b;
                
                String  taskActionActivity= taskRecord.CRM_Department_Action_on_Activity__c;
                if(taskActionActivity == CRM_Constants.VAR_DOC_TYPE_CLOSURE|| taskRecord.CRM_Department_Activity__c == CRM_Constants.VAR_NOC_REQUIRED){
                    apiParameters = prepareRequestMap(taskRecord, pinCodeMap,JsonDynamicMap);
                    // if (taskRecord.CRM_Is_Digital_NOC__c == true) {
                    //     apiParameters.put(CRM_Constants.VAR_IS_DIGITAL_NOC, 'true');   
                    // }
                    // LCPS-1001 Rohit -- Start
                    Boolean isNewDigitalNocTask = (taskRecord.Name == CRM_GenerateDoc_Constants.VAR_TASKNAME_DIGITAL_NOC);
                    
                    if (isNewDigitalNocTask) {
                        
                        apiParameters.put(CRM_Constants.VAR_GENERATENOC, CRM_Constants.VAR_D_NOC_REQUIRED);
                        apiParameters.put(CRM_Constants.VAR_GENERATEFORM35, CRM_Constants.VAR_D_NOC_REQUIRED);
                        apiParameters.put(CRM_Constants.VAR_GENERATENOCFORCUSTOMER, CRM_Constants.VAR_D_NOC_REQUIRED);
                        System.debug('### FINAL DIGITAL NOC API REQUEST => ' + JSON.serializePretty(apiParameters));
                    }
                    // LCPS-1001 Rohit - End
                    CRM_CalloutUtil.CRM_ResponseWrapper docWrap = CRM_CalloutUtil.getNOCResponse(apiParameters);                   
                    response = docWrap.response;
                    System.debug('response====='+response.getStatusCode());
                    if(response.getStatusCode()!=200 && response.getStatusCode()!=201){
                        CRM_LoggerUtil.CRM_ApiParameterModel loggerParamModel = new CRM_LoggerUtil.CRM_ApiParameterModel(docWrap.reqBody,CRM_Constants.VAR_DOC_TYPE_CLOSURE,apiParameters,docWrap.response,docWrap.apiDetails,taskRecord.CRM_CaseId__r.CRM_App_Id__c ,taskRecord.CRM_CaseId__c, taskRecord.Id);              
                        logList.add(CRM_LoggerUtil.apiIntegrationLog(loggerParamModel,false));
                        taskRecord.CRM_Description__c = CRM_Constants.VAR_ERROR_Description + response.getbody();
                        taskRecord.CRM_Status__c = CRM_Constants.VAR_TASK_STATUS_SYSFAILURE;
                        errorTaskList.add(taskRecord);
                    }
                    // LCPS-1001 Rohit -- Start
                    //   if (docWrap != null && docWrap.response != null 
                    //     && docWrap.response.getStatusCode() >= 200
                    //     && docWrap.response.getStatusCode() <= 204) {
                    
                    //     // after doc saved successfully:
                    //     Departmental_Task__c tUpdate = new Departmental_Task__c(
                    //         Id = taskRecord.Id,
                    //         CRM_Status__c = 'Closed'
                    //     );
                    //     update tUpdate;
                    // }
                    // LCPS-1001 Rohit - End
                }else if(taskActionActivity == CRM_Constants.VAR_DOC_TYPE_Welcome){
                    System.debug('taskRecord: '+ taskRecord);
                    apiParameters = prepareRequestMapforWelcome(taskRecord,JsonDynamicMap.get(CRM_Constants.VAR_DOC_TYPE_Welcome));
                    CRM_CalloutUtil.CRM_ResponseWrapper docWrap =  CRM_CalloutUtil.getWelcomeLetterResponse(apiParameters);
                    response = docWrap.response;
                    if(response.getStatusCode()!=200 && response.getStatusCode()!=201){
                        CRM_LoggerUtil.CRM_ApiParameterModel loggerParamModel = new CRM_LoggerUtil.CRM_ApiParameterModel(docWrap.reqBody,CRM_Constants.VAR_DOC_TYPE_WELCOME,apiParameters,docWrap.response,docWrap.apiDetails,taskRecord.CRM_CaseId__r.CRM_App_Id__c ,taskRecord.CRM_CaseId__c, taskRecord.Id);              
                        logList.add(CRM_LoggerUtil.apiIntegrationLog(loggerParamModel,false));
                        taskRecord.CRM_Description__c = CRM_Constants.VAR_ERROR_Description + response.getbody();
                        taskRecord.CRM_Status__c = CRM_Constants.VAR_TASK_STATUS_SYSFAILURE;
                        errorTaskList.add(taskRecord);
                    }
                }//Added by JIlan CNL
                else if(taskActionActivity == CRM_Constants.VAR_DOC_TYPE_CANCEL){
                    apiParameters = prepareRequestMapforCancellation(taskRecord,JsonDynamicMap.get(CRM_Constants.VAR_DOC_TYPE_CANCEL));
                    //LCPS 606 - Populate Mailing Address based on the mailing flag         
                    apiParameters.putAll(prepareAddressRequestMap(taskRecord.CRM_Loan_Opportunity__r));
                    String webServiceDetails = taskRecord?.CRM_CaseId__r?.CRM_App_Id__r?.Account?.RecordType.Name.equalsIgnoreCase(CRM_Constants.VAR_RETAIL_VALUE)?CRM_Constants.VAR_CANCELLATION_LETTER:CRM_Constants.VAR_CANCELLATION_LETTER_CORP;
                    CRM_CalloutUtil.CRM_ResponseWrapper docWrap =  CRM_CalloutUtil.getCancellationLetterResponse(apiParameters,webServiceDetails);
                    system.debug('docWrap-->'+docWrap);
                    response = docWrap.response;
                    if(response.getStatusCode()!=200 && response.getStatusCode()!=201){
                        CRM_LoggerUtil.CRM_ApiParameterModel loggerParamModel = new CRM_LoggerUtil.CRM_ApiParameterModel(docWrap.reqBody,CRM_Constants.VAR_DOC_TYPE_CANCEL,apiParameters,docWrap.response,docWrap.apiDetails,taskRecord.CRM_CaseId__r.CRM_App_Id__c ,taskRecord.CRM_CaseId__c, taskRecord.Id);              
                        logList.add(CRM_LoggerUtil.apiIntegrationLog(loggerParamModel,false));
                        taskRecord.CRM_Description__c = CRM_Constants.VAR_ERROR_Description + response.getbody();
                        taskRecord.CRM_Status__c = CRM_Constants.VAR_TASK_STATUS_SYSFAILURE;
                        errorTaskList.add(taskRecord);
                    }
                }
                //ended by JIlan CNL	
                
                else if(taskActionActivity == CRM_Constants.VAR_DOC_TYPE_Repayment){
                    System.debug('at line 250==');
                    PageReference pdfgenerationRef = Page.CRM_GenerateRepaymentSchedule;
                    pdfgenerationRef.getParameters().put(CRM_Constants.VAR_TASKID, taskRecord.Id); 
                    if(Test.isRunningTest()) { 
                        b = Blob.valueOf(CRM_Constants.VAR_BLOB_TESTING);
                    } else {
                        System.debug('at line 250==');
                        b = pdfgenerationRef.getContentAsPDF();
                    }
                }else if(taskActionActivity == CRM_Constants.VAR_DOC_TYPE_Foreclosure ) {
                   String fcAllowFlag = taskRecord.CRM_CaseId__r.CRM_FC_Allow_Flag__c;
                    
                    System.debug('Foreclosure FC Allow Flag ===> ' + fcAllowFlag);
                   // if (fcAllowFlag == 'Y') {
                        apiParameters = prepareRequestMapForeClosure(taskRecord,JsonDynamicMap.get(CRM_Constants.VAR_DOC_TYPE_Foreclosure));
                        System.debug('apiParameters for due date='+apiParameters);
                        String FCClosureDate = (apiParameters != null && apiParameters.get(CRM_Constants.VAR_CLOSURE_DATE) != null) 
                            ? String.valueOf(apiParameters.get(CRM_Constants.VAR_CLOSURE_DATE)) : '';//LCPS-895 By Pavan
                        CRM_CalloutUtil.CRM_ResponseWrapper docWrap = CRM_CalloutUtil.getFCResponse(apiParameters);
                        response = docWrap.response;
                        system.debug('FC Response===> '+response);
                        Integer  statusCode = response.getStatusCode();
                        boolean isError  =false;
                        if (statusCode == 200 || statusCode == 201) {               
                            String apiResponse = response.getBody();
                            CRM_ForeClosureModel loanDetailWrp = CRM_ForeClosureModel.parse(apiResponse);
                            if (loanDetailWrp.status != CRM_Constants.VAR_OK) {
                                isError=true;
                            } else {      
                                DateTime d = Date.Today() ;
                                String dateStr =  d.format(CRM_Constants.VAR_DATE_FORMAT2) ;
                                
                                PageReference pdfgenerationRef = Page.CRM_GenerateForeClosure;
                                if (pdfgenerationRef != null && pdfgenerationRef.getParameters() != null) {
                                    pdfgenerationRef.getParameters().put(CRM_Constants.VAR_CLOSURE_DATE, FCClosureDate);}//LCPS-895 By Pavan
                                pdfgenerationRef.getParameters().put(CRM_Constants.VAR_PROCESSRESPONSE, apiResponse);
                                pdfgenerationRef.getParameters().put(CRM_Constants.VAR_DATE_STR, dateStr);
                                pdfgenerationRef.getParameters().put(CRM_Constants.VAR_NAME_OF_CONACT, taskRecord.CRM_CaseId__r.CRM_App_Id__r.Account.Name);
                                // pdfgenerationRef.getParameters().put(CRM_Constants.VAR_CLOSURE_DATE, formattedClosureDate);
                                //apiParameters.put(CRM_Constants.VAR_CLOSURE_DATE, formattedClosureDate);
                                if(Test.isRunningTest()) { 
                                    b = Blob.valueOf(CRM_Constants.VAR_BLOB_TESTING);
                                } else {
                                    b = pdfgenerationRef.getContentAsPDF();
                                }
                                
                            }
                           }
                        else{
                            isError=true;
                        }
                        if(isError){
                            CRM_LoggerUtil.CRM_ApiParameterModel loggerParamModel = new CRM_LoggerUtil.CRM_ApiParameterModel(docWrap.reqBody,CRM_Constants.VAR_DOC_TYPE_FORECLOSURE,apiParameters,docWrap.response,docWrap.apiDetails,taskRecord.CRM_CaseId__r.CRM_App_Id__c ,taskRecord.CRM_CaseId__c, taskRecord.Id);              
                            logList.add(CRM_LoggerUtil.apiIntegrationLog(loggerParamModel,false));
                            taskRecord.CRM_Description__c = CRM_Constants.VAR_ERROR_Description + response.getBody();
                            taskRecord.CRM_Status__c = CRM_Constants.VAR_TASK_STATUS_SYSFAILURE;
                            errorTaskList.add(taskRecord);
                        }
                   /* }
                    else if(fcAllowFlag =='N' || fcAllowFlag == null){
                         fcFlagNegative =true;
                        
                        
                        System.debug(
                            'FC Allow Flag is N/Blank. Closing Foreclosure Task.'
                        );
                        
                       // taskRecord.CRM_Description__c = 'Foreclosure statement cannot be generated as FC is not allowed.';
                        
                        taskRecord.CRM_Status__c = 'Closed';
                        taskUpdateList.add(taskRecord);
                        
                        
                    }*/
                    
                    
                }
                
                else if(mapDocNameVsFlag.KeySet().contains(taskActionActivity) ){
                    
                    Map<String, String> mapDocVsName = new Map<String, String>{
                        CRM_GenerateDoc_Constants.VAR_DOC_TYPE_PROVISIONAL => CRM_GenerateDoc_Constants.VAR_CRM_Provisional_Interest_Certificate, 
                            CRM_GenerateDoc_Constants.VAR_DOC_TYPE_FINAL => CRM_GenerateDoc_Constants.VAR_CRM_Final_Interest_Certificate,
                            CRM_GenerateDoc_Constants.VAR_DOC_TYPE_PROVISIONAL + '_' + CRM_GenerateDoc_Constants.VAR_PAGE => System.Label.CRM_GenerateProvisionalIntrestCertficate_Page,
                            CRM_GenerateDoc_Constants.VAR_DOC_TYPE_FINAL + '_' + CRM_GenerateDoc_Constants.VAR_PAGE => System.Label.CRM_GenerateFinalInterestCertificate_Page};
                                
                                apiParameters = prepareInterestReq(taskRecord,JsonDynamicMap.get(taskActionActivity));
                    CRM_CalloutUtil.CRM_ResponseWrapper docWrap = CRM_CalloutUtil.getInterestCertificateResponse(apiParameters, mapDocVsName.get(taskActionActivity));
                    response = docWrap.response;
                    Integer statusCode = response.getStatusCode();
                    boolean isError = false;
                    if (statusCode == Integer.Valueof(CRM_Constants.VAR_200) || statusCode == Integer.Valueof(CRM_Constants.VAR_201)) {               
                        String apiResponse = response.getBody();
                        CRM_InterestCertificateModel interestCertificateResponseWrapper = CRM_InterestCertificateModel.parse(apiResponse);
                        if (String.isNotBlank(interestCertificateResponseWrapper.status) && interestCertificateResponseWrapper.status != CRM_Constants.VAR_OK) {
                            isError = true;
                        } else {      
                            if(Test.isRunningTest()) { 
                                b = Blob.valueOf(CRM_Constants.VAR_BLOB_TESTING);
                            } else {
                                b = CRM_Utility.generateDocument( mapDocVsName.get(taskActionActivity + '_' + CRM_GenerateDoc_Constants.VAR_PAGE), apiResponse, taskRecord.CRM_CaseId__r?.CRM_Start_Date__c, taskRecord.CRM_CaseId__r?.CRM_End_Date__c, taskRecord.CRM_CaseId__r?.CRM_App_Id__r?.Account.Name);
                            }
                        }
                    }else{
                        isError = true;
                    }
                    if(isError){
                        CRM_LoggerUtil.CRM_ApiParameterModel loggerParamModel = new CRM_LoggerUtil.CRM_ApiParameterModel(docWrap.reqBody,taskActionActivity,apiParameters,docWrap.response,docWrap.apiDetails,taskRecord.CRM_CaseId__r.CRM_App_Id__c ,taskRecord.CRM_CaseId__c, taskRecord.Id);              
                        logList.add(CRM_LoggerUtil.apiIntegrationLog(loggerParamModel,false));
                        taskRecord.CRM_Description__c = CRM_Constants.VAR_ERROR_Description + response.getBody();
                        taskRecord.CRM_Status__c = CRM_Constants.VAR_TASK_STATUS_SYSFAILURE;
                        errorTaskList.add(taskRecord);
                    }
                }
                // Added for LCPS-756
                else if(taskActionActivity.equalsIgnoreCase(CRM_GenerateDoc_Constants.VAR_DOC_TYPE_BALANCECONFIRMATION)){
                    CRM_WebService__mdt balanceConfirmationLetterMetadata = CRM_Utility.getWebServiceDetails(CRM_GenerateDoc_Constants.VAR_CRM_Balance_Confirmation_Letter);
                    String LoanIdRequest= taskRecord.CRM_CaseId__r.CRM_App_Id__r.CRM_LMS_ApplicationId__c;
                    Date endDate = taskRecord.CRM_CaseId__r.CRM_End_Date__c;
                    Datetime inputDateTimeEndDate = Datetime.newInstance(endDate.year() , endDate.month() , endDate.day() );
                    String endDateBCL = inputDateTimeEndDate.format(CRM_Constants.VAR_DATE_FORMAT3);
                    String dt = endDateBCL;
                    String responseEMIOverdue;
                    String responsePrincipalOutStanding;
                    String loanNumber;
                    boolean isgenerateDoc = false;
                    String ServiceEndPoint = balanceConfirmationLetterMetadata.CRM_ServiceEndPoint__c;
                    if(string.isNotBlank(ServiceEndPoint) && string.isNotBlank(LoanIdRequest) && string.isNotBlank(dt)){
                        balanceConfirmationLetterMetadata.CRM_ServiceEndPoint__c = ServiceEndPoint.replace(CRM_Constants.VAR_LOANIDREQUEST,LoanIdRequest).replace(CRM_Constants.VAR_ENDDATE,dt);
                    }
                    HttpRequest request = null;
                    String emptyString = '';
                    try{
                        response = CRM_CalloutUtil.balanceConfirmationLetterApi(balanceConfirmationLetterMetadata,emptyString,request);
                        
                    }
                    catch(Exception ex){
                        system.debug('exception' +ex.getMessage());
                        taskRecord.CRM_Description__c = CRM_GenerateDoc_Constants.VAR_ERROR + ex.getMessage();
                        
                        taskRecord.CRM_Status__c = CRM_Constants.VAR_TASK_STATUS_SYSFAILURE;
                        CRM_Integration_Log__c intLog = new CRM_Integration_Log__c(CRM_Flow_Name__c = CRM_GenerateDoc_Constants.VAR_DOC_TYPE_BALANCECONFIRMATION, CRM_Description__c = ex.getMessage(),
                                                                                   CRM_Case__c = taskRecord.CRM_CaseId__c, CRM_Departmental_Task__c = taskRecord.Id, CRM_Loan_App__c = taskRecord.CRM_CaseId__r.CRM_App_Id__c);
                        Insert intLog;
                    }
                    Integer statusCode = response.getStatusCode();
                    String apiResponseBody = response.getBody();
                    JSONParser parser = JSON.createParser(apiResponseBody);
                    while (parser.nextToken() != null) {
                        if (parser.getCurrentName() == CRM_GenerateDoc_Constants.VAR_CRM_loan_agreement_no) {
                            loanNumber = parser.getText();
                        }
                        if (parser.getCurrentName() == CRM_GenerateDoc_Constants.VAR_CRM_Response_EMI_Overdue) {
                            responseEMIOverdue = parser.getText();
                        }
                        if (parser.getCurrentName() == CRM_GenerateDoc_Constants.VAR_CRM_Response_Principal_OutStanding) {
                            responsePrincipalOutStanding = parser.getText();
                        }
                    }
                    if(String.isNotBlank(responseEMIOverdue)&& String.isNotBlank(responsePrincipalOutStanding)){
                        isgenerateDoc = true;
                    }
                    boolean isError = false;
                    if (statusCode == Integer.Valueof(CRM_Constants.VAR_200) || statusCode == Integer.Valueof(CRM_Constants.VAR_201)) {               
                        String apiResponse = response.getBody();
                        //added by pavan
                        CRM_Utility.generateBCLDocumentWrapper wrapper = new CRM_Utility.generateBCLDocumentWrapper();
                        wrapper.documentName = System.Label.CRM_GenerateBalanceConfirmationLetter_Page;
                        wrapper.apiResponse = apiResponse;
                        wrapper.endDate = taskRecord.CRM_CaseId__r?.CRM_End_Date__c;
                        wrapper.customerName = taskRecord.CRM_CaseId__r?.CRM_App_Id__r?.Account.Name;
                        wrapper.LoanId = taskRecord.CRM_CaseId__r?.CRM_App_Id__c;
                        b = CRM_Utility.generateBCLDocument(wrapper);
                        System.debug('b-----Docgen-->'+b);
                    }else{
                        isError = true;
                    }
                    if(isError){
                        CRM_Integration_Log__c intLog = new CRM_Integration_Log__c(CRM_Flow_Name__c = CRM_GenerateDoc_Constants.VAR_DOC_TYPE_BALANCECONFIRMATION, CRM_Description__c = response.getBody()!=null && response.getBody().length()> 32000 ? response.getBody().substring(0, 31999):response.getBody(),
                                                                                   CRM_Case__c = taskRecord.CRM_CaseId__c, CRM_Departmental_Task__c = taskRecord.Id, CRM_Loan_App__c = taskRecord.CRM_CaseId__r.CRM_App_Id__c);
                        Insert intLog;
                        taskRecord.CRM_Description__c = CRM_GenerateDoc_Constants.VAR_ERROR + response.getBody();
                        taskRecord.CRM_Status__c = CRM_Constants.VAR_TASK_STATUS_SYSFAILURE;
                        errorTaskList.add(taskRecord);
                    }
                } //Ended for LCPS-756
                else if(taskActionActivity == CRM_Constants.VAR_DOC_TYPE_Tax_Invoice) {
                    apiParameters = prepareRequestMapforTaxInvoice(taskRecord, JsonDynamicMap.get(CRM_Constants.VAR_DOC_TYPE_Tax_Invoice));
                    Map<String,Map<String,String>> tempMap =new Map<String,Map<String,String>>();
                    tempMap.put(CRM_Constants.VAR_TAXINVOICEGENERATION,apiParameters);
                    List<Map<String,Map<String,String>>> tempList = new List<Map<String,Map<String,String>>>{tempMap};
                        String requestbody =  JSON.serialize(tempList);
                    CRM_CalloutUtil.CRM_ResponseWrapper docWrap = CRM_CalloutUtil.getTaxInvoice(requestbody);
                    response = docWrap.response;
                    if(response.getStatusCode()!=200 && response.getStatusCode()!=201){
                        CRM_LoggerUtil.CRM_ApiParameterModel loggerParamModel = new CRM_LoggerUtil.CRM_ApiParameterModel(docWrap.reqBody,CRM_Constants.VAR_DOC_TYPE_Tax_Invoice,apiParameters,docWrap.response,docWrap.apiDetails,taskRecord.CRM_CaseId__r.CRM_App_Id__c ,taskRecord.CRM_CaseId__c, taskRecord.Id);              
                        logList.add(CRM_LoggerUtil.apiIntegrationLog(loggerParamModel,false));
                        taskRecord.CRM_Description__c = response.getBody();
                        taskRecord.CRM_Status__c = CRM_Constants.VAR_TASK_STATUS_SYSFAILURE;
                        errorTaskList.add(taskRecord);
                    }
                }
                
                if(taskActionActivity == CRM_Constants.VAR_DOC_TYPE_CLOSURE || taskActionActivity == CRM_Constants.VAR_DOC_TYPE_Welcome 
                   || taskRecord.CRM_Department_Activity__c == CRM_Constants.VAR_NOC_REQUIRED){
                       if (response.getStatusCode() == 200 || response.getStatusCode() == 201) {
                           String jsonWL = response.getBody();
                           parseWL = (CRM_WelcomeLetterModel) JSON.deserialize(jsonWL, CRM_WelcomeLetterModel.class);
                           if (parseWL.error_Code != CRM_Constants.VAR_0) {
                               taskRecord.CRM_Status__c = CRM_Constants.VAR_TASK_STATUS_SYSFAILURE;
                               taskRecord.CRM_Description__c = jsonWL;
                               errorTaskList.add(taskRecord);
                           } else {
                               b = EncodingUtil.base64Decode(parseWL.result);
                           }
                       }
                   }else if(taskActionActivity == CRM_Constants.VAR_DOC_TYPE_Tax_Invoice){
                       if (response.getStatusCode() == 200 || response.getStatusCode()==201) {
                           String jsonWL = response.getBody();
                           CRM_TaxInvoiceModel parseTx = (CRM_TaxInvoiceModel) JSON.deserialize(jsonWL, CRM_TaxInvoiceModel.class);
                           if (parseTx.statusCode == CRM_Constants.VAR_0) {
                               taskRecord.CRM_Status__c = CRM_Constants.VAR_TASK_STATUS_SYSFAILURE;
                               taskRecord.CRM_Description__c = jsonWL;
                               errorTaskList.add(taskRecord);
                           } else {
                               String str= String.valueof(parseTx.ResponseMessage);
                               String str2= CRM_Constants.VAR_ENCODED_64_PDF;
                               String s2 = str.remove(str2);
                               String s1 =s2.substring(0,s2.length()-1);
                               b =  EncodingUtil.base64Decode(s1);
                           }
                       }
                   }
                //Added by Jilan CNL
                else if(taskActionActivity == CRM_Constants.VAR_DOC_TYPE_CANCEL){
                    if (response.getStatusCode() == 200 || response.getStatusCode() == 201) {
                        String jsonCNL = response.getBody();
                        parseCNL = (CRM_CancellationLetterModel) JSON.deserialize(jsonCNL, CRM_CancellationLetterModel.class);
                        if (parseCNL.errorCode != '') {
                            taskRecord.CRM_Status__c = CRM_Constants.VAR_TASK_STATUS_SYSFAILURE;
                            taskRecord.CRM_Description__c = jsonCNL;
                            errorTaskList.add(taskRecord);
                        } else {
                            b = EncodingUtil.base64Decode(parseCNL.fileContent);
                        }
                    }
                }
                //Ended by JIlan CNL
                // Removed NOC Condition  /taskRecord.CRM_Department_Activity__c != CRM_Constants.VAR_NOC_REQUIRED\ For NOC Pass Protection by Rohit
                if (b != null  && b.size() > 100) {
                    system.debug('blobsize--->'+b.size());
                    system.debug('blobbbbbb--->'+b);
                    if(((isRetail && taskRecord?.CRM_AccountId__r?.PersonBirthdate != null) || (!isRetail && taskRecord?.CRM_CaseId__r?.ContactPhone != null))){
                        Map<String, Object> inputMap = new Map<String, Object>{
                            CRM_Constants.VAR_TASK_RECORD => taskRecord,
                                CRM_Constants.VAR_FILEBLOB => b,
                                CRM_Constants.VAR_IS_RETAIL => isRetail
                                };
                                    b = passwordProtectCtrl(inputMap);
                        
                        
                        /*
if(isRetail){
request = new PasswordRequestWrapper(taskRecord.CRM_AccountId__r.Name,taskRecord.CRM_AccountId__r.PersonBirthdate,null,true);
}
else{
request = new PasswordRequestWrapper(taskRecord.CRM_AccountId__r.Name,null,taskRecord.CRM_CaseId__r.ContactPhone,false);
}
password = generatePassword(request);
Map<String, Object> inputParams = new Map<String, Object>{CRM_Constants.VAR_FILEBLOB => b,CRM_Constants.VAR_DOC_FILENAME => taskRecord.CRM_Department_Activity__c,CRM_Constants.VAR_DOC_PASSWORD => password};
Map<String, Object> result = CRM_CalloutUtil.passwordProtectionRequest(inputParams);
if (result != null && (String)result.get(CRM_Constants.VAR_Status) == CRM_Constants.VAR_SUCCESS && result.get(CRM_Constants.VAR_BLOB) != null) {
b = (Blob)result.get(CRM_Constants.VAR_BLOB);
} else {
if(result != null && result.containsKey(CRM_Constants.VAR_Status) && (String) result.get(CRM_Constants.VAR_Status) == CRM_Constants.VAR_FAILURE){
String errorMessage = String.valueOf(result.get(System.Label.CRM_Message)); 
Map<String, Object> fieldsToInsertIntLog = new Map<String, Object>{CRM_Constants.VAR_CRM_FLOW_NAME => CRM_Constants.VAR_CRM_PASSWORD_PROTECTION_FAILURE,CRM_Constants.VAR_CRM_DESCRITPION => errorMessage,CRM_Constants.VAR_CRM_CASE => taskRecord.CRM_CaseId__c};
CRM_CalloutUtil.logIntegrationError(fieldsToInsertIntLog);
}
}    
system.debug('bccccc-->>>'+b);
*/
                    }
                    ContentVersion contentVersionRecord = new ContentVersion();
                    contentVersionRecord.VersionData = b;
                    if (taskRecord.CRM_Department_Activity__c == CRM_Constants.VAR_NOC_REQUIRED) {
                        contentVersionRecord.Title = CRM_Constants.VAR_NOC_REQUIRED;
                    }else if (taskActionActivity == CRM_Constants.VAR_DOC_TYPE_CLOSURE) {
                        contentVersionRecord.Title = CRM_Constants.VAR_DOC_NAME_CLOSURE;
                    }else if (taskActionActivity == CRM_Constants.VAR_DOC_TYPE_Welcome) {
                        contentVersionRecord.Title = CRM_Constants.VAR_DOC_TYPE_Welcome;
                    }else if (taskActionActivity == CRM_Constants.VAR_DOC_TYPE_Repayment) {
                        contentVersionRecord.Title = CRM_Constants.VAR_DOC_TYPE_Repayment;
                    }else if (taskActionActivity == CRM_Constants.VAR_DOC_TYPE_Foreclosure) {
                        contentVersionRecord.Title = CRM_Constants.VAR_DOC_TYPE_Foreclosure;
                    }else if (taskActionActivity == CRM_Constants.VAR_DOC_TYPE_Tax_Invoice) {
                        contentVersionRecord.Title = CRM_Constants.VAR_DOC_TYPE_Tax_Invoice;
                    }
                    //Added By Jilan CNL
                    else if (taskActionActivity == CRM_Constants.VAR_DOC_TYPE_CANCEL) {
                        contentVersionRecord.Title = CRM_Constants.VAR_DOC_TYPE_CANCEL;
                    }
                    //LCPS 643
                    else if (taskActionActivity.equalsIgnoreCase(CRM_GenerateDoc_Constants.VAR_DOC_TYPE_PROVISIONAL)) {
                        contentVersionRecord.Title = CRM_GenerateDoc_Constants.VAR_DOC_TYPE_PROVISIONAL;
                    }
                    //LCPS 643
                    else if (taskActionActivity.equalsIgnoreCase(CRM_GenerateDoc_Constants.VAR_DOC_TYPE_FINAL)) {
                        contentVersionRecord.Title = CRM_GenerateDoc_Constants.VAR_DOC_TYPE_FINAL;
                    }
                    //LCPS-756
                    else if (taskActionActivity.equalsIgnoreCase(CRM_GenerateDoc_Constants.VAR_DOC_TYPE_BALANCECONFIRMATION)) {
                        contentVersionRecord.Title = CRM_GenerateDoc_Constants.VAR_DOC_TYPE_BALANCECONFIRMATION;
                    }
                    
                    contentVersionRecord.PathOnClient = CRM_Constants.VAR_DOC_NAME_GENERATION;
                    insConVerMap.put(taskRecord.Id,contentVersionRecord);
                }
                
            }
            /*  if (!taskUpdateList.isEmpty()) {
Database.update(taskUpdateList);

}*/
            
            System.debug('errorTaskList===='+errorTaskList);
            if(errorTaskList.size()>0){
                Database.update(errorTaskList);
            }	
            System.debug('logList===='+logList);
            if(logList.size()>0){
                Database.upsert(logList);
            }
            if(insConVerMap.size()>0)
                System.debug('insConVerMap-->'+insConVerMap);
            saveRecords(taskRecords, insConVerMap);
        }
        
        List<Departmental_Task__c> taskRecordTemp = [SELECT Id FROM Departmental_Task__c 
                                                     WHERE Id IN: taskIds AND Id NOT IN: taskRecords];
        if(taskRecordTemp.size() > 0){
            Set<Id> docGenIds = new  Set<Id>();
            for(Departmental_Task__c depT : taskRecordTemp)
                docGenIds.add(depT.Id);
            System.debug('enqueujob===');
            System.enqueueJob(new CRM_DocGenCalloutQueueable(docGenIds, prcdRecords, totRecords));
        }
        
        if(prcdRecords.size() == totRecords && !Test.isRunningTest())
        {
            ID jobID = System.enqueueJob(new CRM_UpdateTinyUrlQueueable(prcdRecords));
        }
        
    }
    /*
Method Name         :   passwordProtectCtrl
Created By          :   Khuldeep P
Description         :   This Method is used To make pass value to callOut class to get password Protected Blob
*/
    public static Blob passwordProtectCtrl(Map<String, Object> inputMap) {
        // Boolean isRetail = taskRecord?.CRM_CaseId__r?.RecordType?.DeveloperName == 'Retail';
        Departmental_Task__c taskRecord =(inputMap != null && inputMap.containsKey(CRM_Constants.VAR_TASK_RECORD))? (Departmental_Task__c) inputMap.get(CRM_Constants.VAR_TASK_RECORD) : null;
        Opportunity oppRecord =(inputMap != null && inputMap.containsKey(CRM_GenerateDoC_Constants.VAR_OPPRECORD)) ? (Opportunity) inputMap.get(CRM_GenerateDoC_Constants.VAR_OPPRECORD) : null;
        system.debug('oppRecord--> '+oppRecord);
        Blob fileBlob = (Blob)inputMap.get(CRM_Constants.VAR_FILEBLOB);
        system.debug('inputMap--> '+inputMap);
        Boolean isRetail = (Boolean)inputMap.get(CRM_Constants.VAR_IS_RETAIL);
        String password;
        PasswordRequestWrapper request;
        
        if(taskRecord != null && ((isRetail && taskRecord?.CRM_AccountId__r?.PersonBirthdate != null) ||  (!isRetail && taskRecord?.CRM_CaseId__r?.ContactPhone != null))){
            if (isRetail) {
                request = new PasswordRequestWrapper(
                    taskRecord.CRM_AccountId__r.Name,
                    taskRecord.CRM_AccountId__r.PersonBirthdate,
                    null,
                    true
                );
            } else {
                request = new PasswordRequestWrapper(
                    taskRecord.CRM_AccountId__r.Name,
                    null,
                    taskRecord.CRM_CaseId__r.ContactPhone,
                    false
                );
            }
        }
        else{
            if(oppRecord != null && ((isRetail && oppRecord?.Account?.PersonBirthdate != null) ||  (!isRetail && oppRecord?.Account?.Phone != null))){
                if (isRetail) {
                    request = new PasswordRequestWrapper(
                        oppRecord.Account.Name,
                        oppRecord.Account.PersonBirthdate,
                        null,
                        true
                    );
                } else {
                    request = new PasswordRequestWrapper(
                        oppRecord.Account.Name,
                        null,
                        oppRecord.Account.Phone,
                        false
                    );
                    system.debug('oppRecordrequest--> '+request);
                }
            }
            
        }
        
        password = generatePassword(request);
        
        Map<String, Object> inputParams = new Map<String, Object>{
            CRM_Constants.VAR_FILEBLOB      => fileBlob,
                CRM_Constants.VAR_DOC_FILENAME  => (taskRecord != null && String.isNotBlank(taskRecord.CRM_Department_Activity__c)) ? taskRecord.CRM_Department_Activity__c : null,
                    CRM_Constants.VAR_DOC_PASSWORD  => password
                    };
                        system.debug('oppRecordinputParams--> '+inputParams);
        system.debug('inputParamsfilename--> '+inputParams.get(CRM_Constants.VAR_DOC_FILENAME));
        
        Map<String, Object> result = CRM_CalloutUtil.passwordProtectionRequest(inputParams);
        system.debug('oppRecordinputresult--> '+result);
        
        if (result != null 
            && (String)result.get(CRM_Constants.VAR_Status) == CRM_Constants.VAR_SUCCESS 
            && result.get(CRM_Constants.VAR_BLOB) != null) {
                system.debug('oppRecordenter--> ');
                fileBlob = (Blob)result.get(CRM_Constants.VAR_BLOB);
                system.debug('oppRecordfileBlob--> '+fileBlob);
            } else if (result != null 
                       && result.containsKey(CRM_Constants.VAR_Status) 
                       && (String) result.get(CRM_Constants.VAR_Status) == CRM_Constants.VAR_FAILURE) {
                           system.debug('oppRecordenter2--> ');
                           
                           String errorMessage = String.valueOf(result.get(System.Label.CRM_Message)); 
                           system.debug('oppRecorderrorMessage--> '+errorMessage);
                           Map<String, Object> fieldsToInsertIntLog = new Map<String, Object>{
                               CRM_Constants.VAR_CRM_FLOW_NAME     => CRM_Constants.VAR_CRM_PASSWORD_PROTECTION_FAILURE,
                                   CRM_Constants.VAR_CRM_DESCRITPION   => errorMessage /*,
CRM_Constants.VAR_CRM_CASE          => (taskRecord != null && taskRecord.CRM_CaseId__c != null)
? taskRecord.CRM_CaseId__c
: null
CRM_Constants.VAR_LOANAPP => oppRecord != null ? oppRecord.Id : null*/
                                   };
                                       if (taskRecord != null && taskRecord.CRM_CaseId__c != null) {
                                           fieldsToInsertIntLog.put(
                                               CRM_Constants.VAR_CRM_CASE,
                                               taskRecord.CRM_CaseId__c
                                           );
                                       }
                           else if (oppRecord != null) {
                               fieldsToInsertIntLog.put(
                                   'CRM_Loan_App__c',
                                   oppRecord.Id
                               );
                           }
                           system.debug('oppRecordefieldsToInsertIntLog--> '+fieldsToInsertIntLog);
                           
                           CRM_CalloutUtil.logIntegrationError(fieldsToInsertIntLog);
                       }
        
        
        return fileBlob;
    }
    /*
Method Name         :   generatePassword
Created By          :   Khuldeep P
Description         :   This Method is used to generate password for document generation pdf
*/  
    public static String generatePassword(PasswordRequestWrapper request) {
        String password = '';
        
        if (request != null && !String.isBlank(request.name)) {
            
            String processedName = request.name.toUpperCase();
            
            List<String> nameParts = processedName.split('\\s+');
            List<String> cleanedParts = new List<String>();
            for (String part : nameParts) {
                String cleanPart = part.replaceAll('[^A-Z]', '');
                cleanedParts.add(cleanPart); 
            }
            
            /*for (String part : nameParts) {
// If isRetail is false, allow alphanumeric (numbers and letters), otherwise clean normally
String cleanPart = request.isRetail ? part.replaceAll('[^A-Z]', '') : part.replaceAll('[^A-Za-z0-9]', '');
cleanedParts.add(cleanPart); 
}*/
            
            String combinedName = String.join(cleanedParts, '').replaceAll('[^A-Z]', '');
            String firstFour = combinedName.length() >= 4 ? combinedName.substring(0, 4) : combinedName;
            
            
            if (request.isRetail == true && request.dob != null) {
                String year = String.valueOf(request.dob.year());
                password = firstFour + year;
                
                
            } else if (request.isRetail == false && !String.isBlank(request.phone)) {
                String cleanedNumber = request.phone.replaceAll('[^0-9]', '');
                if (cleanedNumber.length() >= 10) {
                    cleanedNumber = cleanedNumber.substring(cleanedNumber.length() - 10);
                    password = firstFour + cleanedNumber;
                }
            }
        }
        
        return password;
    }
    
    /*
Method Name         :   prepareRequestMap
Created By          :   Birlasoft(Rajesh)
Description         :   This Method is used to request Parameter dynamicaly for Closure Letter
*/  
    private static Map < String, String > prepareRequestMap(Departmental_Task__c depRecord, Map<String,CRM_Pincode_Master__c> pinCdMap,Map<String,List < CRM_Integration_Mapping__mdt >> JsonDynamicMap){
        Map < String, String > apiParameters = new Map < String, String > ();
        String NOCIssuanceTime = '';
        String NOCNO = '';
        String GenerateNOCForCustomer;
        String ClosureLetterTemplateCode;
        String Generatenoc;
        String DigitalSignFlag;
        String GenerateForm35;
        String GenerateClosureLetter;
        String NOCTemplateCode;
        String Form35TemplateCode;
        String MaillingAddressCity; 
        String MaillingAddressZip;
        List < CRM_Integration_Mapping__mdt > JsonDynamic = JsonDynamicMap.get(CRM_Constants.VAR_DOC_TYPE_CLOSURE);
        System.debug('JsonDynamic===>'+JsonDynamic);
        Opportunity loanRecord = depRecord.CRM_Loan_Opportunity__r;
        System.debug('loanRecord===>'+loanRecord);
        if(JsonDynamic.size()>0){
            apiParameters = CRM_Utility.generateJSON(depRecord,JsonDynamic,apiParameters); 
            System.debug('apiParameters===>'+apiParameters);
            
        }
        if(System.label.CRM_Is_API_Available == CRM_Constants.VAR_TRUE){
            if(loanRecord.Account.CRM_Is_Permanent_Address_Mailing__c){
                MaillingAddressCity = loanRecord.Account.BillingCity; 
                MaillingAddressZip= String.valueOf(loanRecord.Account.BillingPostalCode);
                List < CRM_Integration_Mapping__mdt > addressJsonDynamic =JsonDynamicMap.get(CRM_Constants.CRM_Permanent_Address_Mailing);
                if(addressJsonDynamic.size()>0){
                    apiParameters = CRM_Utility.generateJSON(loanRecord,addressJsonDynamic,apiParameters); 
                }
            }else if(loanRecord.Account.CRM_Is_Office_Address_Mailing__c){
                MaillingAddressCity = loanRecord.Account.PersonMailingCity; 
                MaillingAddressZip= String.valueOf(loanRecord.Account.PersonMailingPostalCode);
                List < CRM_Integration_Mapping__mdt > addressJsonDynamic = JsonDynamicMap.get(CRM_Constants.CRM_Office_Address_Mailing);
                if(addressJsonDynamic.size()>0){
                    apiParameters = CRM_Utility.generateJSON(loanRecord,addressJsonDynamic,apiParameters); 
                }
            }else if(loanRecord.Account.CRM_Is_Residential_Address_Mailing__c){
                MaillingAddressCity = loanRecord.Account.ShippingCity; 
                MaillingAddressZip= String.valueOf(loanRecord.Account.ShippingPostalCode);
                List < CRM_Integration_Mapping__mdt > addressJsonDynamic = JsonDynamicMap.get(CRM_Constants.CRM_Residential_Address_Mailing);
                if(addressJsonDynamic.size()>0){ 
                    apiParameters = CRM_Utility.generateJSON(loanRecord,addressJsonDynamic,apiParameters);
                }
            }
        }   System.debug('apiParameters 773===>'+apiParameters);
        CRM_Pincode_Master__c pinCd = pinCdMap.get(MaillingAddressZip+':'+MaillingAddressCity);
        String sampleNOCNumber = String.valueOf(System.Today().year()) + CRM_Constants.VAR_HYPHEN + String.valueOf(System.Today().year() - 1999) + CRM_Constants.VAR_SLASH + depRecord.CRM_CaseId__r.CRM_App_Id__r.CRM_Product__c +CRM_Constants.VAR_SLASH+ depRecord.CRM_CaseId__r.CRM_App_Id__r.CRM_LMS_ApplicationId__c;
        String DuplicateNOCFlag = depRecord.CRM_CaseId__r.CRM_Sub_Query_Descriptions__c == CRM_Constants.VAR_Duplicate_NOC ? CRM_Constants.VAR_Yes : CRM_Constants.VAR_No;
        
        NOCNO += sampleNOCNumber + CRM_Constants.VAR_CL;
        
        if (DuplicateNOCFlag == CRM_Constants.VAR_Yes) {
            NOCNO += CRM_Constants.VAR_D;
        }
        
        String NOCIssuanceDate = String.valueOf(date.today().format());
        DateTime now = DateTime.now();
        Integer hours = now.hour();
        Integer min = now.minute();
        NOCIssuanceTime += String.valueOf(hours) + ':' + String.valueOf(min);
        
        if (depRecord.CRM_CaseId__r.CRM_Sub_Query_Descriptions__c == CRM_Constants.VAR_QUERY_DESCRIPTION_CLOSURELETTER || (depRecord?.CRM_CaseId__r?.CRM_Sub_Query_Descriptions__c != null && depRecord?.CRM_CaseId__r?.CRM_Case_Action__c != null &&
                                                                                                                           depRecord.CRM_CaseId__r.CRM_Sub_Query_Descriptions__c.equalsIgnoreCase(CRM_Constants.VAR_NOC_REQUIRED) && depRecord.CRM_CaseId__r.CRM_Case_Action__c.equalsIgnoreCase(CRM_Constants.VAR_CreateClosureletter))) {  // Updated by Sadanand LCPS-525
                                                                                                                               GenerateNOCForCustomer = CRM_Constants.VAR_No;
                                                                                                                               ClosureLetterTemplateCode = CRM_Constants.VAR_CLOSURE_LETTER_TEMPLATE;
                                                                                                                               Generatenoc = CRM_Constants.VAR_No;
                                                                                                                               DigitalSignFlag = CRM_Constants.VAR_Yes;
                                                                                                                               GenerateForm35 = CRM_Constants.VAR_No;
                                                                                                                               GenerateClosureLetter = CRM_Constants.VAR_Yes;
                                                                                                                           } else {
                                                                                                                               GenerateNOCForCustomer = CRM_Constants.VAR_Yes;
                                                                                                                               ClosureLetterTemplateCode=Null;
                                                                                                                               Generatenoc = CRM_Constants.VAR_Yes;
                                                                                                                               DigitalSignFlag = CRM_Constants.VAR_Yes;
                                                                                                                               GenerateForm35 = CRM_Constants.VAR_Yes;
                                                                                                                               GenerateClosureLetter = CRM_Constants.VAR_No;
                                                                                                                               NOCTemplateCode = CRM_Constants.VAR_NOC_STANDARD;
                                                                                                                               Form35TemplateCode = CRM_Constants.VAR_FORM35_ROI;
                                                                                                                           }
        apiParameters.put(CRM_Constants.VAR_CLOSURELETTERTEMPLATECODE, ClosureLetterTemplateCode);
        apiParameters.put(CRM_Constants.VAR_GENERATENOC, Generatenoc);
        apiParameters.put(CRM_Constants.VAR_DIGITALSIGNFLAG, DigitalSignFlag);
        apiParameters.put(CRM_Constants.VAR_GENERATEFORM35, GenerateForm35);
        apiParameters.put(CRM_Constants.VAR_GENERATECLOSURELETTER, GenerateClosureLetter);
        apiParameters.put(CRM_Constants.VAR_NOCTEMPLATECODE, NOCTemplateCode);
        apiParameters.put(CRM_Constants.VAR_FORM35TEMPLATECODE, Form35TemplateCode);
        System.debug('noc->>>'+apiParameters);
        apiParameters.put(CRM_Constants.VAR_DUPLICATENOCFLAG, DuplicateNOCFlag);
        apiParameters.put(CRM_Constants.VAR_NOCISSUANCEDATE, NOCIssuanceDate);
        apiParameters.put(CRM_Constants.VAR_NOCISSUANCETIME, NOCIssuanceTime);
        apiParameters.put(CRM_Constants.VAR_NOCNO, NOCNO);
        apiParameters.put(CRM_Constants.VAR_GENERATENOCFORCUSTOMER, GenerateNOCForCustomer);
        // add VAR_DISBURSALDATE due to remove time in Closure Letter
        apiParameters.put(CRM_Constants.VAR_DISBURSALDATE,String.valueof(depRecord.CRM_CaseId__r.CRM_App_Id__r.CRM_Disbursal_Date__c));
        if (pinCd != null && pinCd.CRM_Digitally_Signed_NOC__c) {
            apiParameters.put(CRM_Constants.VAR_DIGITALSIGNFLAG, CRM_Constants.VAR_No);
        }
        for (String key: apiParameters.keySet()) {
            if (apiParameters.get(key) == null) {
                apiParameters.put(key, '');
            }
        }
        System.debug('Loan Closure Date==>'+depRecord.CRM_Loan_Opportunity__r.CRM_Loan_Closure_Date__c);
        
        if(depRecord.CRM_Loan_Opportunity__r.CRM_Loan_Closure_Date__c != null){
            /*Date dateloanClosureDate = depRecord.CRM_Loan_Opportunity__r.CRM_Loan_Closure_Date__c;
String strloanClosureDate;
strloanClosureDate = dateloanClosureDate.format();
apiParameters.put('LoanClosureDate', strloanClosureDate);*/
            apiParameters.put(CRM_Constants.VAR_LOANCLOSUREDATE,String.valueof(depRecord.CRM_Loan_Opportunity__r.CRM_Loan_Closure_Date__c));
            System.debug('api Parameters===>'+apiParameters.get('LoanClosureDate'));
        }
        System.debug('noc->>>'+apiParameters);
        return apiParameters;
    }
    
    /*
Method Name         :   prepareRequestMapforWelcome
Created By          :   Birlasoft(Rajesh)
Description         :   This Method is used to generate dynamic request parameter for the WelcomeLetter document generation
*/
    private static Map < String, String > prepareRequestMapforWelcome(Departmental_Task__c depRecord, List < CRM_Integration_Mapping__mdt > JsonDynamic){
        Map < String, String > apiParameters = new Map < String, String > ();
        String templateCode='';
        String External_ID = depRecord.CRM_CaseId__r.CRM_App_Id__r.CRM_Product__c;
        if(String.isNotBlank(External_ID) && CRM_Template_Mapping__mdt.getInstance(External_ID)!=null){ 
            CRM_Template_Mapping__mdt template = CRM_Template_Mapping__mdt.getInstance(External_ID);
            templateCode= template.CRM_Template_Code__c;
        }
        if(JsonDynamic.size()>0){
            System.debug('depRecord: '+ depRecord);
            // Sobject record = (sObject) JSON.deserialize(JSON.serialize(depRecord), sObject.Class);
            apiParameters = CRM_Utility.generateJSON(depRecord,JsonDynamic,apiParameters); 
        }
        apiParameters.put(CRM_Constants.VAR_TEMP_CD, templateCode);
        //added by pavan
        String langCode = apiParameters.get(CRM_Constants.VAR_PREF_LANGUAGE);
        if (String.isNotBlank(langCode)) {
        List<CRM_Language_Mapping__mdt> langList = [SELECT MasterLabel, Language_Code__c FROM CRM_Language_Mapping__mdt WHERE MasterLabel = :langCode LIMIT 1];
        if (!langList.isEmpty()) {
            apiParameters.put(CRM_Constants.VAR_PREF_LANGUAGE,langList[0].Language_Code__c);
        } else {
            apiParameters.put(CRM_Constants.VAR_PREF_LANGUAGE,CRM_Constants.VAR_ENG);
        }
    }

    System.debug('Welcome API parameters: ' + apiParameters);

    return apiParameters;
}
    
    /*
Method Name         :   prepareRequestMapForeClosure
Created By          :   Birlasoft(Rajesh)
Description         :   This Method is used to generate dynamic request parameter for the Fore Closure document generation
*/
    private static Map < String, String > prepareRequestMapForeClosure(Departmental_Task__c depRecord,List < CRM_Integration_Mapping__mdt > JsonDynamic){
        Map < String, String > apiParameters = new Map < String, String > ();
        /*CRM_GenericC2DPhones__c mc = CRM_GenericC2DPhones__c.getInstance();
String dateofFC;
if (!CRM_Constants.VAR_TRUE.equalsignoreCase(mc.CRM_FCTodayDate__c)) {
Datetime inputDateTime = Datetime.newInstance(mc.CRM_DefaultForeClosureDate__c.year(), mc.CRM_DefaultForeClosureDate__c.month(), mc.CRM_DefaultForeClosureDate__c.day());
dateofFC = inputDateTime.format(CRM_Constants.VAR_DEFAULT_DATE_FORMAT).toUppercase();
} else {
dateofFC = system.now().format(CRM_Constants.VAR_DEFAULT_DATE_FORMAT).toUppercase();
}*/
        if (depRecord != null) {
            Departmental_Task__c depWithParents = [
                SELECT Id, CRM_CaseId__r.CRM_App_Id__r.Id,CRM_CaseId__r.CRM_App_Id__r.CRM_Due_Date__c,CRM_CaseId__r.CRM_App_Id__r.CRM_Loan_Closure_Date__c FROM Departmental_Task__c
                WHERE Id = :depRecord.Id
                LIMIT 1];
            
            Opportunity opp = depWithParents?.CRM_CaseId__r?.CRM_App_Id__r;
            //LCPS 895 started by pavan
            Date calculatedDate;
            if (opp != null) {
                Date currentDate = Date.today();
                if (opp.CRM_Due_Date__c != null) {
                    Date tenDaysLater = currentDate.addDays(Integer.valueOf(Label.CRM_Add10Days));
                    if (tenDaysLater >= opp.CRM_Due_Date__c) {
                        calculatedDate = opp.CRM_Due_Date__c.addDays(Integer.valueOf(Label.CRM_Remove1Day));
                    } else {
                        calculatedDate = tenDaysLater;
                    }
                } else {
                    calculatedDate = currentDate;
                }
            }             String formattedClosureDate = DateTime.newInstance(calculatedDate, Time.newInstance(0, 0, 0, 0)).format(CRM_Constants.VAR_DEFAULT_DATE_FORMAT).toUpperCase();
            //LCPS 895 Ended by pavan
            if(JsonDynamic.size()>0){
                apiParameters = CRM_Utility.generateJSON(depRecord,JsonDynamic,apiParameters); 
            }
            
            apiParameters.put(CRM_Constants.VAR_CLOSURE_DATE, formattedClosureDate);
        }
        system.debug('FC apiParameters123-->'+apiParameters);
        return apiParameters;
    }
    
    /*
Method Name    		:	prepareRequestMapforCancellation
Created By    		:	Jilan
Description   		: 	This Method is used to generate dynamic request parameter for the CancellationLetter document generation
*/
    private static Map < String, String > prepareRequestMapforCancellation(Departmental_Task__c depRecord, List < CRM_Integration_Mapping__mdt > JsonDynamic){
        Map < String, String > apiParameters = new Map < String, String > ();
        String templateCode='';
        String Ref_No = '';
        Datetime inputDateTimeEndDate = (depRecord.CRM_CaseId__r.CRM_App_Id__r.CRM_Cancellation_Date__c != null) ? Datetime.newInstance(depRecord.CRM_CaseId__r.CRM_App_Id__r.CRM_Cancellation_Date__c.year(), depRecord.CRM_CaseId__r.CRM_App_Id__r.CRM_Cancellation_Date__c.month(), depRecord.CRM_CaseId__r.CRM_App_Id__r.CRM_Cancellation_Date__c.day()) : null;
        String endDate = (inputDateTimeEndDate != null) ? inputDateTimeEndDate.format(CRM_Constants.VAR_DEFAULT_MONTH_FORMAT).toUpperCase() : null;
        String lanNo = depRecord.CRM_CaseId__r.CRM_App_Id__r.CRM_LAN_Loan_Account_No__c;
        String External_ID = depRecord.CRM_CaseId__r.CRM_App_Id__r.CRM_Product__c;
        if(String.isNotBlank(External_ID) && CRM_Template_Mapping__mdt.getInstance(External_ID)!=null){ 
            CRM_Template_Mapping__mdt template = CRM_Template_Mapping__mdt.getInstance(External_ID);
            templateCode= template.CRM_Template_Code__c;
        }
        if(JsonDynamic.size()>0){
            apiParameters = CRM_Utility.generateJSON(depRecord,JsonDynamic,apiParameters); 
        }
        //Added IF CONDITION --> LCPS:752 for CNL_CORP
        if(depRecord.CRM_CaseId__r.CRM_App_Id__r.Account.RecordType.Name != null && depRecord.CRM_CaseId__r.CRM_App_Id__r.Account.RecordType.Name.toLowerCase() != CRM_Constants.VAR_CORPORATE_VALUE.toLowerCase()){
            apiParameters.put(CRM_Constants.VAR_TEMP_CD, templateCode);
        }
        //Added IF CONDITION --> LCPS:752 for CNL_CORP
        if(String.isNotBlank(External_ID) && endDate != null && lanNo != null && depRecord?.CRM_CaseId__r?.CRM_App_Id__r?.Account?.RecordType.Name.equalsIgnoreCase(CRM_Constants.VAR_CORPORATE_VALUE)){
            Ref_No = CRM_Constants.VAR_CNL+'/'+External_ID+'/'+endDate+'/'+lanNo;
            apiParameters.put(CRM_Constants.VAR_REF_NO, Ref_No);
        }
        return apiParameters;
    }
    
    /*
Method Name    		:	prepareInterestReq
Created By    		:	Jilan
JIRA                :   LCPS 643
Description   		: 	This Method is used to generate dynamic request parameter for the both Interest Certificates
*/
    private static Map < String, String > prepareInterestReq(Departmental_Task__c depRecord, List < CRM_Integration_Mapping__mdt > JsonDynamic){
        Map < String, String > apiParameters = new Map < String, String > ();
        Date startDate = depRecord.CRM_CaseId__r?.CRM_Start_Date__c;
        Date endDate = depRecord.CRM_CaseId__r?.CRM_End_Date__c;
        Date businessDate = System.Today() - Integer.valueOf(System.Label.CRM_InterestCertificate_BusinessDate); 
        if(startDate == null){
            String str = String.valueOf(System.label.CRM_Doc_GEN_STARTDate);
            startDate = Date.valueOf(str);
        }
        if(endDate == null){
            String str =system.now().format(CRM_Constants.VAR_DATE_FORMAT3);
            endDate = Date.valueOf(str);
        }
        Datetime inputDateTimeStartDate = Datetime.newInstance(startDate.year() , startDate.month() , startDate.day() ); 
        String startDateITP = inputDateTimeStartDate.format(CRM_Constants.VAR_DEFAULT_DATE_FORMAT);
        Datetime inputDateTimeEndDate = Datetime.newInstance(endDate.year() , endDate.month() , endDate.day() ); 
        String endDateITP = inputDateTimeEndDate.format(CRM_Constants.VAR_DEFAULT_DATE_FORMAT);  
        Datetime inputDateTimeBusinessDate = Datetime.newInstance(businessDate.year() , businessDate.month() , businessDate.day() ); 
        String businessDateITP = inputDateTimeBusinessDate.format(CRM_Constants.VAR_DEFAULT_DATE_FORMAT);
        apiParameters.put(CRM_Constants.VAR_FROMDATE , startDateITP );
        apiParameters.put(CRM_Constants.VAR_TODATE , endDateITP);
        apiParameters.put(CRM_GenerateDoc_Constants.VAR_BusinessDate , businessDateITP);
        
        if(JsonDynamic.size()>0){
            apiParameters = CRM_Utility.generateJSON(depRecord,JsonDynamic,apiParameters); 
        }
        return apiParameters;
    }
    
    
    /*
Method Name         :   saveRecords
Created By          :   Birlasoft(Rajesh)
Description         :   This Method is used to insert and update records
Change details      : 
*/
    public static void saveRecords(List<Departmental_Task__c> taskRecords, Map<Id, ContentVersion> insConVerMap){
        System.debug('taskRecords===='+taskRecords);
        update taskRecords;
        insert insConVerMap.values();
        
        Map<Id,ContentVersion> conVersMap =  new Map<Id,ContentVersion>([Select Id, ContentDocumentId,versionData,Title from ContentVersion WHERE Id IN: insConVerMap.values()]);
        /*for(ContentVersion cv : conVersMap.values()){
CRM_CalloutUtil.uploadToDocumentIntelligence(cv.VersionData,cv.Title);
}*/
        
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
    /*
Method Name         :   prepareRequestMapforTaxInvoice
Created By          :   Birlasoft(Rajesh)
Description         :   This Method is used to generate dynamic request parameter for the Tax Invoice document generation
Change details      : 
*/
    private static Map < String, String > prepareRequestMapforTaxInvoice(Departmental_Task__c depRecord,List < CRM_Integration_Mapping__mdt > JsonDynamic){
        Map < String, String > apiParameters = new Map < String, String > ();
        if(JsonDynamic.size()>0){
            Opportunity loanObj = depRecord.CRM_CaseId__r.CRM_App_Id__r;
            apiParameters = CRM_Utility.generateJSON(loanObj,JsonDynamic,apiParameters); 
        }
        Date startDate = depRecord.CRM_CaseId__r.CRM_Start_Date__c;
        Date endDate = depRecord.CRM_CaseId__r.CRM_End_Date__c;
        if(startDate==null){
            String str = String.valueOf(System.label.CRM_Doc_GEN_STARTDate);
            startDate = Date.valueOf(str);
        }
        if(endDate==null){
            String str =system.now().format(CRM_Constants.VAR_DATE_FORMAT3);
            endDate = Date.valueOf(str);
        }
        Datetime inputDateTimeStartDate = Datetime.newInstance(startDate.year() , startDate.month() , startDate.day() ); 
        String startDateSOA=inputDateTimeStartDate.format(CRM_Constants.VAR_DEFAULT_DATE_FORMAT1);
        Datetime inputDateTimeEndDate = Datetime.newInstance(endDate.year() , endDate.month() , endDate.day() ); 
        String endDateSOA=inputDateTimeEndDate.format(CRM_Constants.VAR_DEFAULT_DATE_FORMAT1);
        apiParameters.put(CRM_Constants.VAR_DateFrom, startDateSOA); 
        apiParameters.put(CRM_Constants.VAR_DateTo, endDateSOA);
        return apiParameters;
    }
    /*
Method Name    		:	prepareAddressRequestMap
JIRA                :   LCPS 606
Description   		: 	This Method is used to generate dynamic request parameter for the CancellationLetter document generation
*/
    public static Map < String, String > prepareAddressRequestMap(Opportunity oppRecord){
        Map < String, String > apiParameters = new Map < String, String > ();
        Account accRecord = oppRecord.Account;
        Boolean corpCheck = accRecord.RecordType.Name.equals(Label.CRM_Corporate_RecType_Name) ? true : false;
        if(accRecord.CRM_Is_Residential_Address_Mailing__c){
            apiParameters.put((corpCheck?Label.CRM_Address1.toUpperCase() : Label.CRM_Address1),accRecord.CRM_Residential_Address_Line_1__c != null ?(corpCheck?accRecord.CRM_Residential_Address_Line_1__c.toUpperCase() : accRecord.CRM_Residential_Address_Line_1__c) : '');
            apiParameters.put((corpCheck?Label.CRM_Address2.toUpperCase() : Label.CRM_Address2),accRecord.CRM_Residential_Address_Line_2__c != null ?(corpCheck?accRecord.CRM_Residential_Address_Line_2__c.toUpperCase() : accRecord.CRM_Residential_Address_Line_2__c) : '');
            apiParameters.put((corpCheck?Label.CRM_Address3.toUpperCase() : Label.CRM_Address3),accRecord.CRM_Residential_Address_Line_3__c != null ?(corpCheck?accRecord.CRM_Residential_Address_Line_3__c.toUpperCase() : accRecord.CRM_Residential_Address_Line_3__c) : '');
            apiParameters.put((corpCheck?Label.CRM_City.toUpperCase() : Label.CRM_City),accRecord.ShippingCity != null ?(corpCheck?accRecord.ShippingCity.toUpperCase() : accRecord.ShippingCity) : '');
            apiParameters.put((corpCheck?Label.CRM_State.toUpperCase() : Label.CRM_State),accRecord.ShippingState != null ?(corpCheck?accRecord.ShippingState.toUpperCase() : accRecord.ShippingState) : '');
            apiParameters.put((corpCheck?Label.CRM_Pincode.toUpperCase() : Label.CRM_Pincode),accRecord.ShippingPostalCode != null ?(corpCheck?accRecord.ShippingPostalCode.toUpperCase() : accRecord.ShippingPostalCode) : '');
        }
        else if(accRecord.CRM_Is_Office_Address_Mailing__c){
            apiParameters.put((corpCheck?Label.CRM_Address1.toUpperCase() : Label.CRM_Address1),accRecord.CRM_Office_Address_Line_1__c != null ?(corpCheck?accRecord.CRM_Office_Address_Line_1__c.toUpperCase() : accRecord.CRM_Office_Address_Line_1__c) : '');
            apiParameters.put((corpCheck?Label.CRM_Address2.toUpperCase() : Label.CRM_Address2),accRecord.CRM_Office_Address_Line_2__c != null ?(corpCheck?accRecord.CRM_Office_Address_Line_2__c.toUpperCase() : accRecord.CRM_Office_Address_Line_2__c) : '');
            apiParameters.put((corpCheck?Label.CRM_Address3.toUpperCase() : Label.CRM_Address3),accRecord.CRM_Office_Address_Line_3__c != null ?(corpCheck?accRecord.CRM_Office_Address_Line_3__c.toUpperCase() : accRecord.CRM_Office_Address_Line_3__c) : '');
            apiParameters.put((corpCheck?Label.CRM_City.toUpperCase() : Label.CRM_City),accRecord.PersonMailingCity != null ?(corpCheck?accRecord.PersonMailingCity.toUpperCase() : accRecord.PersonMailingCity) : '');
            apiParameters.put((corpCheck?Label.CRM_State.toUpperCase() : Label.CRM_State),accRecord.PersonMailingState != null ?(corpCheck?accRecord.PersonMailingState.toUpperCase() : accRecord.PersonMailingState) : '');
            apiParameters.put((corpCheck?Label.CRM_Pincode.toUpperCase() : Label.CRM_Pincode),accRecord.PersonMailingPostalCode != null ?(corpCheck?accRecord.PersonMailingPostalCode.toUpperCase() : accRecord.PersonMailingPostalCode) : '');
        }
        else if(accRecord.CRM_Is_Permanent_Address_Mailing__c){
            apiParameters.put((corpCheck?Label.CRM_Address1.toUpperCase() : Label.CRM_Address1),accRecord.CRM_Permanent_Address_Line_1__c != null ?(corpCheck?accRecord.CRM_Permanent_Address_Line_1__c.toUpperCase() : accRecord.CRM_Permanent_Address_Line_1__c) : '');
            apiParameters.put((corpCheck?Label.CRM_Address2.toUpperCase() : Label.CRM_Address2),accRecord.CRM_Permanent_Address_Line_2__c != null ?(corpCheck?accRecord.CRM_Permanent_Address_Line_2__c.toUpperCase() : accRecord.CRM_Permanent_Address_Line_2__c) : '');
            apiParameters.put((corpCheck?Label.CRM_Address3.toUpperCase() : Label.CRM_Address3),accRecord.CRM_Permanent_Address_Line_3__c != null ?(corpCheck?accRecord.CRM_Permanent_Address_Line_3__c.toUpperCase() : accRecord.CRM_Permanent_Address_Line_3__c) : '');
            apiParameters.put((corpCheck?Label.CRM_City.toUpperCase() : Label.CRM_City),accRecord.BillingCity != null ?(corpCheck?accRecord.BillingCity.toUpperCase() : accRecord.BillingCity) : '');
            apiParameters.put((corpCheck?Label.CRM_State.toUpperCase() : Label.CRM_State),accRecord.BillingState != null ?(corpCheck?accRecord.BillingState.toUpperCase() : accRecord.BillingState) : '');
            apiParameters.put((corpCheck?Label.CRM_Pincode.toUpperCase() : Label.CRM_Pincode),accRecord.BillingPostalCode != null ?(corpCheck?accRecord.BillingPostalCode.toUpperCase() : accRecord.BillingPostalCode) : '');
        }
        return apiParameters;
    }
    
    public class PasswordRequestWrapper {
        public String name;
        public Date dob;
        public String phone;
        public Boolean isRetail;
        
        public PasswordRequestWrapper(String name, Date dob, String phone, Boolean isRetail) {
            this.name = name;
            this.dob = dob;
            this.phone = phone;
            this.isRetail = isRetail;
        }
    }
}
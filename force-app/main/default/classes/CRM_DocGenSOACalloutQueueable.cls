/*
Class Name    		:	CRM_DocGenSOACalloutQueueable
Created By    		:	Birlasoft
Creation date 		:	24/05/2023
Description   		:   This class is used to call the SOA Async api from when the departmental tase created 
Change details		:
*/
public class CRM_DocGenSOACalloutQueueable  implements Queueable, Database.AllowsCallouts{
    public Set<Id> taskSet; 
    
    //Constructor
    public CRM_DocGenSOACalloutQueueable(Set<Id> taskSet){
        this.taskSet = taskSet;
    }
    
    public void execute(QueueableContext context) {        
        generateSOAFromTaskId(taskSet);
    }
    
     /*
    Method Name    		:	generateSOAFromTaskId
    Created By    		:	Birlasoft(Rajesh)
    Description   		: 	 This method is used for api callout related to the Async SOA
    */ 
    public void generateSOAFromTaskId(Set<Id> taskIds){   
        List<CRM_Integration_Log__c > logList= new  List<CRM_Integration_Log__c >();
        List<Departmental_Task__c> taskList =[SELECT Id,CRM_CaseId__r.CRM_Start_Date__c,CRM_CaseId__r.CRM_End_Date__c ,CRM_CaseId__r.CRM_App_Id__r.CRM_Product_External_ID__c,CRM_CaseId__r.CRM_App_Id__r.CRM_Product__c,
                                              CRM_CaseId__r.CRM_App_Id__r.CRM_LMS_ApplicationId__c,CRM_CaseId__r.CRM_App_Id__r.CRM_LAN_Loan_Account_No__c, CRM_CaseId__r.CRM_App_Id__r.CRM_Purgingflag__c,CRM_AccountId__r.CRM_Customer_ID__c FROM Departmental_Task__c 
                                              WHERE id=:taskIds LIMIT 50]; 
        if(taskList.size()>0){ 
            List < CRM_Integration_Mapping__mdt > JsonDynamic = CRM_Utility.getInteMappParmDetails(CRM_Constants.VAR_SOA_ASYNC_API);
            Integer count = 0;
            List<String> soaODProductList = String.isNotBlank(Label.CRM_RPS_OD_Product) ? Label.CRM_RPS_OD_Product.split(',') : null;//LCPS-923 Added by Jyothsna
            for(Departmental_Task__c taskRecord : taskList){
                Date startDate = taskRecord.CRM_CaseId__r.CRM_Start_Date__c;
                Date endDate = taskRecord.CRM_CaseId__r.CRM_End_Date__c;
                /*if (String.isNotBlank(taskRecord.CRM_CaseId__r.CRM_App_Id__r?.CRM_Product__c ) && soaODProductList.contains(taskRecord.CRM_CaseId__r.CRM_App_Id__r?.CRM_Product__c?.toUppercase())){
                    //startDate = Date.newInstance(2051, 7, 3);
                    startDate = Date.valueOf(Label.CRM_SOA_OD_StartDate);
                    //endDate = Date.newInstance(2051, 7, 10);
                    endDate = startDate.addDays(7);
                }*/
                if(startDate==null){
                    String str = String.valueOf(System.label.CRM_Doc_GEN_STARTDate);
                    startDate = Date.valueOf(str);
                }
                if(endDate==null){
                    String str =system.now().format(CRM_Constants.VAR_DATE_FORMAT3);
                    endDate = Date.valueOf(str);
                }
                Datetime inputDateTimeStartDate = Datetime.newInstance(startDate.year() , startDate.month() , startDate.day() ); 
                Datetime inputDateTimeEndDate = Datetime.newInstance(endDate.year() , endDate.month() , endDate.day() );   
                String webServiceDetails;//LCPS-923 Added by Jyothsna
                Map<String,String> mapSOA= new Map<String,String>();
                //LCPS-923 Added by Jyothsna--Start
                if (String.isNotBlank(taskRecord.CRM_CaseId__r.CRM_App_Id__r?.CRM_Product__c ) && soaODProductList.contains(taskRecord.CRM_CaseId__r.CRM_App_Id__r?.CRM_Product__c?.toUppercase())){
                    String startDateODSOA =  inputDateTimeStartDate.format(CRM_Constants.VAR_DEFAULT_DATE_FORMAT1);//LCPS-923
                    String endDateODSOA =  inputDateTimeEndDate.format(CRM_Constants.VAR_DEFAULT_DATE_FORMAT1);//LCPS-923
                    System.debug('startDateODSOA==>'+startDateODSOA);
                    System.debug('endDateODSOA==>'+endDateODSOA);
                    String clientNumber = String.isNotBlank(taskRecord.CRM_AccountId__r.CRM_Customer_ID__c) ? taskRecord.CRM_AccountId__r.CRM_Customer_ID__c : '';
                    mapSOA.put(CRM_Constants.VAR_StartDate_SOA_OD_Product, startDateODSOA);
                    mapSOA.put(CRM_Constants.VAR_EndDate_SOA_OD_Product, endDateODSOA);
                    mapSOA.put(CRM_Constants.VAR_REQUESTID, taskRecord.Id);
                    mapSOA.put(CRM_Constants.VAR_SOA_CLIENT_NUMBER, clientNumber);
                    System.debug('mapSOA==>'+mapSOA);
                    webServiceDetails = CRM_Constants.VAR_SOA_FOR_OD_Product_API;
                }//LCPS-923 Added by Jyothsna--End 
                else{
                    String startDateSOA=inputDateTimeStartDate.format(CRM_Constants.VAR_DEFAULT_DATE_FORMAT);
                    String endDateSOA=inputDateTimeEndDate.format(CRM_Constants.VAR_DEFAULT_DATE_FORMAT);
                    if(JsonDynamic.size()>0){
                    Opportunity loanObj = taskRecord.CRM_CaseId__r.CRM_App_Id__r;
                    mapSOA = CRM_Utility.generateJSON(loanObj,JsonDynamic,mapSOA);
                    mapSOA.put(CRM_Constants.VAR_REQUESTID, taskRecord.Id);
                }
                mapSOA.put(CRM_Constants.VAR_FROMDATE, startDateSOA); 
                mapSOA.put(CRM_Constants.VAR_TODATE, endDateSOA);
                System.debug('@@@  '+ mapSOA);
                webServiceDetails = CRM_Constants.VAR_SOA_ASYNC_API;
                }
                if(mapSOA.size()>0){
                    //CRM_CalloutUtil.CRM_ResponseWrapper docWrap = CRM_CalloutUtil.getAsyncSOAResponse(mapSOA,webServiceDetails);
                   	//HttpResponse response = docWrap.response;
                   	CRM_CalloutUtil.CRM_ResponseWrapper docWrap;
                    HttpResponse response;
                if(!Test.isRunningTest()){
                    docWrap = CRM_CalloutUtil.getAsyncSOAResponse(mapSOA,webServiceDetails);
                	response = docWrap.response;
                	system.debug('responceee-->'+response.getBody());
                }
                else{
                    if (String.isNotBlank(taskRecord.CRM_CaseId__r.CRM_App_Id__r?.CRM_Product__c ) && soaODProductList.contains(taskRecord.CRM_CaseId__r.CRM_App_Id__r?.CRM_Product__c?.toUppercase()) ) {
                        CRM_WebService__mdt apiDetails = [select Id,Label, CRM_Mock_Response__c from CRM_WebService__mdt where label =: webServiceDetails];
                        HttpResponse responsemock = new HttpResponse();
                        responsemock.setStatusCode(200);
                        responsemock.setBody(apiDetails.CRM_Mock_Response__c);
                        system.debug('Mock response in test-->'+apiDetails.CRM_Mock_Response__c);
                        response = responsemock;
                        system.debug('responceee in test-->'+response.getBody());
                    }
                    else{
                        CRM_WebService__mdt apiDetails = CRM_WebService__mdt.getInstance(webServiceDetails);
                        HttpResponse responsemock = new HttpResponse();
                        responsemock.setStatusCode(200);
                        responsemock.setBody(apiDetails.CRM_Mock_Response__c);
                        system.debug('Mock response in test-->'+apiDetails.CRM_Mock_Response__c);
                        response = responsemock;
                        system.debug('responceee in test-->'+response.getBody());
                    }
                }
                    Map<String, Object> fieldsToInsertIntLog = new Map<String, Object>();
                    //LCPS-923 Added by Jyothsna--Start
                    if (String.isNotBlank(taskRecord.CRM_CaseId__r.CRM_App_Id__r?.CRM_Product__c ) && soaODProductList.contains(taskRecord.CRM_CaseId__r.CRM_App_Id__r?.CRM_Product__c?.toUppercase())){
                        String taskId = taskRecord.Id;
                        if (response.getStatusCode() >= Integer.valueOf(CRM_Constants.VAR_200) && response.getStatusCode() <= Integer.valueOf(CRM_Constants.VAR_204)) {
                            System.debug('response==>'+response);
                            Map<String, Object> root = (Map<String, Object>) JSON.deserializeUntyped(response.getBody());
                            Map<String, Object> details = (Map<String, Object>) root.get(CRM_Constants.VAR_SOA_Report_Details);
                            List<Object> responses = (List<Object>) details.get(CRM_Constants.VAR_RESPONSEMESSAGE);
                            String responseLine = (String) responses[0];
                            System.debug('responseLine------->'+responseLine);
                            String base64Str = responseLine.replace(CRM_Constants.VAR_SOAENCODED_64_PDF, '').trim();
                            Blob pdfBlob = EncodingUtil.base64Decode(base64Str);
                            Map<String, Object> soaInputMap = new Map<String, Object>{
                                CRM_Constants.VAR_Task_Id => taskId,
                                CRM_Constants.VAR_ConVerId => '',
                                CRM_Constants.VAR_BlobData => pdfBlob};
                                String jsonPayload = JSON.serialize(soaInputMap);
                            CRM_AsyncFutureHandler.updateSOAAsyncTask(jsonPayload);
                        } else {
                            CRM_LoggerUtil.CRM_ApiParameterModel loggerParamModel = new CRM_LoggerUtil.CRM_ApiParameterModel(docWrap.reqBody,CRM_Constants.VAR_DOC_TYPE_STATEMENTOFACCOUNT,mapSOA,docWrap.response,docWrap.apiDetails,taskRecord.CRM_CaseId__r.CRM_App_Id__c ,taskRecord.CRM_CaseId__c, taskRecord.Id);              
                            logList.add(CRM_LoggerUtil.apiIntegrationLog(loggerParamModel,false));
                            taskRecord.CRM_Description__c = CRM_Constants.VAR_ERROR_Description + response.getbody();
                            taskRecord.CRM_Status__c = CRM_Constants.VAR_TASK_STATUS_SYSFAILURE;
                        }
                    }//LCPS-923 Added by Jyothsna--End
                    else{
                        if(response.getStatusCode()!=200 && response.getStatusCode()!=201){
                            CRM_LoggerUtil.CRM_ApiParameterModel loggerParamModel = new CRM_LoggerUtil.CRM_ApiParameterModel(docWrap.reqBody,CRM_Constants.VAR_DOC_TYPE_STATEMENTOFACCOUNT,mapSOA,docWrap.response,docWrap.apiDetails,taskRecord.CRM_CaseId__r.CRM_App_Id__c ,taskRecord.CRM_CaseId__c, taskRecord.Id);              
                            logList.add(CRM_LoggerUtil.apiIntegrationLog(loggerParamModel,false));
                            taskRecord.CRM_Description__c = CRM_Constants.VAR_ERROR_Description + response.getbody();
                            taskRecord.CRM_Status__c = CRM_Constants.VAR_TASK_STATUS_SYSFAILURE;
                        }
                        taskRecord.CRM_Response__c=response.getBody();
                    }
                    
                }  
                
                taskSet.remove(taskRecord.Id);
                count = count+1;
            }
            if(logList.size()>0){
                Database.Insert(logList);
            }
             Database.update(taskList);
            if(taskSet.size() > 0)
                ID jobID = System.enqueueJob(new CRM_DocGenSOACalloutQueueable(taskSet));
        }
    }
}
/*
Class Name    		:	CRM_UpdateTinyUrlQueueable
Created By    		:	Birlasoft
Creation date 		:	26/04/2023
Description   		: 	This Class used for update tinyUrl in  CRM_Document_Public_Url__c field in case 
*/
public class CRM_UpdateTinyUrlQueueable implements Queueable,Database.AllowsCallouts{
    public List<CRM_Integration_Log__c > logList;
    public List<Departmental_Task__c> depTaskList ; 
    public List<Departmental_Task__c> totProceedList;
    public List<Case> updCaseList;
    public Integer totRecCount; 
    
    //This constructor call first time
    public CRM_UpdateTinyUrlQueueable(List<Departmental_Task__c> depTaskList){
        this.totProceedList = new List<Departmental_Task__c>();
        this.updCaseList = new List<Case>(); 
        this.logList = new List<CRM_Integration_Log__c >();
        this.depTaskList = [SELECT Id,CRM_CaseId__r.CRM_Document_Public_Url__c,CRM_CaseId__c,CRM_Status__c 
                            FROM Departmental_Task__c 
                            WHERE Id IN: depTaskList AND CRM_CaseId__r.CRM_Document_Public_Url__c !=null];
        this.totRecCount =  this.depTaskList.size();
    }
    
    //This constructor call again and again till the records not proceed
    public CRM_UpdateTinyUrlQueueable(List<Departmental_Task__c> depTaskList, List< Departmental_Task__c > totProceedList, Integer totRecCount, List< Case > updCaseList ,List<CRM_Integration_Log__c > logList){
    	this.depTaskList = depTaskList ;  
        this.totProceedList = totProceedList;
        this.totRecCount = totRecCount;
        this.updCaseList = updCaseList;
        this.logList = logList;
    }
    
    public void execute(QueueableContext context) {
        
        List<Departmental_Task__c> depTskListTemp = [SELECT Id,CRM_CaseId__r.CRM_App_Id__c,CRM_CaseId__r.CRM_Document_Public_Url__c,CRM_CaseId__c,CRM_Status__c,CRM_CaseId__r.CaseNumber,CRM_CaseId__r.Origin 
                                                 	FROM Departmental_Task__c 
                                                    WHERE Id IN: depTaskList LIMIT 50];
        List<CRM_Integration_Log__c>integrationErrLogs = new List<CRM_Integration_Log__c>();
        
        if(depTskListTemp.size() > 0){            
            for(Departmental_Task__c depTask: depTskListTemp){
                totProceedList.add(depTask);
                
                
                CRM_CalloutUtil.CRM_ResponseWrapper docWrap = CRM_CalloutUtil.getTinyURL(depTask.CRM_CaseId__r.CRM_Document_Public_Url__c);
                HttpResponse response = docWrap.response;
                Integer  statusCode = response.getStatusCode();                        
                if (statusCode == 200 || statusCode == 201)	{  
                    String tinyUrl = response.getBody();
                    case caseRecord =new case(id=depTask.CRM_CaseId__c,CRM_Document_Public_Url__c=tinyUrl);
                    updCaseList.add(caseRecord);
                    documentToGenAI(depTask.CRM_CaseId__c,tinyUrl);
                    if (depTask.CRM_Status__c != CRM_Constants.VAR_TASK_STATUS_SYSFAILURE && tinyUrl?.contains(Label.CRM_Static_TinyUrl)) {
                        depTask.CRM_Status__c = CRM_Constants.VAR_TASK_STATUS_COMPLETED;
                    }else{
                        depTask.CRM_Status__c = CRM_Constants.VAR_TASK_STATUS_SYSFAILURE;
                        integrationErrLogs.add(new CRM_Integration_Log__c(CRM_Flow_Name__c = 'TinyURL',CRM_Description__c = String.isNotBlank(tinyUrl) && tinyUrl.length()> 32000 ? tinyUrl.substring(0, 31999):tinyUrl));
                    }
                        
                }else{
					integrationErrLogs.add(new CRM_Integration_Log__c(CRM_Flow_Name__c = 'TinyURL',CRM_Status_Code__c = statusCode != null ? statusCode : 0 ,CRM_Description__c = String.isNotBlank(response.getBody()) && response.getBody().length()> 32000 ? response.getBody().substring(0, 31999):response.getBody()));
                }
            }
        }
        
        List<Departmental_Task__c> taskRecordTemp = [SELECT Id FROM Departmental_Task__c 
                                                    WHERE Id IN: depTaskList AND Id NOT IN: totProceedList];
        if(taskRecordTemp.size() > 0){
            System.enqueueJob(new CRM_UpdateTinyUrlQueueable(taskRecordTemp, totProceedList, totRecCount, updCaseList, logList));
        }
        
        if(totProceedList.size() == totRecCount){
            if(updCaseList.size() > 0)
                Database.update(updCaseList);
            
            if(totProceedList.size() > 0)
                Database.update(totProceedList);
        }
        if(integrationErrLogs.size()>0){
            Insert integrationErrLogs;
        }
    }
    public static void documentToGenAI(String caseId, String tinyUrl){
        System.debug('tinyUrl==>'+tinyUrl);
        System.debug('caseId==>'+caseId);
        List<CRM_Integration_Log__c>integrationErrLogs = new List<CRM_Integration_Log__c>();
        Case cas = [select Id,CaseNumber,Origin from Case where Id =: caseId LIMIT 1];
        CRM_WebService__mdt serviceDetails = [select Id,DeveloperName,CRM_RequestType__c,CRM_ServiceEndPoint__c,CRM_Header__c,CRM_TimeOutPeriod__c,CRM_JSONBody__c,CRM_isMock__c,CRM_Mock_Response__c
                                              from CRM_WebService__mdt where DeveloperName =: CRM_GenerateDoc_Constants.VAR_DOCUMENT_TO_GENAI_API];
        if(cas.Origin == CRM_GenerateDoc_Constants.VAR_ORIGIN_GENAI){
            HttpRequest req = new HttpRequest();
            req.setEndpoint(serviceDetails.CRM_ServiceEndPoint__c);
            req.setHeader(CRM_Constants.VAR_HEADER_CONTENT_TYPE, CRM_Constants.VAR_HEADER_APP_JSON);
            req.setHeader(CRM_GenerateDoc_Constants.VAR_X_BOT_NAME, CRM_GenerateDoc_Constants.VAR_HAIBOT);
            req.setMethod(serviceDetails.CRM_RequestType__c);
            req.setTimeout(Integer.valueOf(serviceDetails.CRM_TimeOutPeriod__c));
            String requestBody = serviceDetails.CRM_JSONBody__c;
            requestBody = requestBody.replace(CRM_GenerateDoc_Constants.VAR_TINYURL, tinyUrl)
                .replace(CRM_GenerateDoc_Constants.VAR_CASENUMBER, cas.CaseNumber);
            req.setBody(requestBody);
            System.debug('requestBody==>'+requestBody);
            HttpResponse res;
            if(!Test.isRunningTest()){
                res = CRM_CalloutUtil.apiCallout(serviceDetails,'',req);
                System.debug('Response==>'+res);
            }
            else{
                HttpResponse responsemock = new HttpResponse();
                responsemock.setStatusCode(200);
                responsemock.setBody(serviceDetails.CRM_Mock_Response__c);
                res = responsemock;
            }
            if(res.getStatusCode() < Integer.valueOf(CRM_Constants.VAR_200) && res.getStatusCode() > Integer.valueOf(CRM_Constants.VAR_204)){
                integrationErrLogs.add(new CRM_Integration_Log__c(CRM_Flow_Name__c = CRM_GenerateDoc_Constants.VAR_DOCUMENT_TO_GENAI_API ,CRM_Description__c = res.getBody(),CRM_Case__c = caseId));
            }
        }
    }
}
/*
Class Name    		:	CRM_LoggerUtil
Created By    		:	Birlasoft
Creation date 		:	1/11/2023
Description   		: 	
Change details		:
*/
public without sharing class CRM_LoggerUtil {
    
    public class CRM_ApiParameterModel{
        public String reqBody;
        public String flowName;
        public Map<String,String> apiParameters;
        public HttpResponse response;
        public CRM_WebService__mdt apiDetails;
        public String loanId;
        public String caseId;
        public String deptTaskId;
        
        public CRM_ApiParameterModel(){}
        public CRM_ApiParameterModel(String getRequestBody,String flowName,Map<String,String> apiParameters,HttpResponse response, CRM_WebService__mdt apiDetails) {
            this.reqBody = getRequestBody;
            this.flowName = flowName;
            this.apiParameters = apiParameters;
            this.apiDetails = apiDetails;
            this.response = response;
        }
        
        public CRM_ApiParameterModel(String getRequestBody,String flowName,Map<String,String> apiParameters,HttpResponse response, 
                                     CRM_WebService__mdt apiDetails, String loanId, String caseId, String deptTaskId) {
            this.reqBody = getRequestBody;
            this.flowName = flowName;
            this.apiParameters = apiParameters;
            this.apiDetails = apiDetails;
            this.response = response;
            this.loanId = loanId;
            this.caseId = caseId;
            this.deptTaskId = deptTaskId;
        }
    }
        
    public static CRM_Integration_Log__c apiIntegrationLog(CRM_ApiParameterModel apiParObj, Boolean isInsert) {
        CRM_Integration_Log__c  iLog = new CRM_Integration_Log__c();
        
        if(apiParObj.apiDetails != null) {
            iLog.CRM_Flow_Name__c = apiParObj.flowName;
             if (apiParObj.response.getBody().length() > 32000) {
                iLog.CRM_Description__c = apiParObj.response.getBody().substring(0, 31999);
            } else {
                iLog.CRM_Description__c = apiParObj.response.getBody();
            }
            iLog.CRM_Status__c = apiParObj.response.getStatus();
            iLog.CRM_Status_Code__c = apiParObj.response.getStatusCode();
            iLog.CRM_Loan_App__c = apiParObj.loanId;
            iLog.CRM_Case__c = apiParObj.caseId;
            iLog.CRM_Departmental_Task__c = apiParObj.deptTaskId;
            iLog.CRM_Request_Body__c = apiParObj.reqBody;          
            iLog.CRM_Method_Type__c = apiParObj.apiDetails?.CRM_RequestType__c;     
            iLog.CRM_Service_End_Point__c = apiParObj.apiDetails?.CRM_ServiceEndPoint__c;
        }
        if(isInsert){
            system.debug('inside insert part');
            insert iLog;
        }
        return iLog;  
    }
 
}
/*
Class Name    		:	CRM_LoanclosureTask_Controller
Created By    		:	Birlasoft
Creation date 		:	6/12/2023
Description   		: 	This Class is used to call api for loan closure task
*/
public class CRM_LoanclosureTask_Controller {
    public static boolean isTaskInProcess {get; set;}
    
    public static void callTaskQueueable( List<Departmental_Task__c> depNewList,Map<Id,Departmental_Task__c> depOldMap )
    {
        List<Departmental_Task__c> depList = new List<Departmental_Task__c>();
        Set<id> triggerIds = depOldMap.keyset();
        System.debug('depNewList====?'+depNewList);
        System.debug('depOldMap====?'+depOldMap);
        System.debug('triggerIds====?'+triggerIds);
        Map<Id,Departmental_Task__c> deptList = new Map<ID, Departmental_Task__c>([select id,CRM_Loan_Opportunity__r.CRM_Loan_Status__c from Departmental_Task__c where id in :triggerIds]);
        
        for(Departmental_Task__c depObj: depNewList){
            if(depObj.CRM_Status__c != depOldMap.get(depObj.Id).CRM_Status__c && depObj.CRM_Status__c== CRM_Constants.VAR_DEPT_STATUS_FINONE_CHECK && deptList.get(depObj.Id).CRM_Loan_Opportunity__r.CRM_Loan_Status__c != 'Closed')
            {
                depList.add(depObj);   
            }
        }
        
        if(depList.size() > 0)
            System.enqueueJob(new CRM_LoanclosureTask_Queueable(depList, new List<Departmental_Task__c>(),false));
        
    }
    
    public static void closeLoanClosureTasks(List<Departmental_Task__c> taskList,Boolean isSchedulable){
        system.debug('*****closure api trigger called3');
        List<Id> taskId = new List<Id>();
        if(isTaskInProcess == null){
            for(Departmental_Task__c task : taskList){
                if(task.CRM_Status__c == CRM_Constants.VAR_DEPT_STATUS_FINONE_CHECK && task.Name == CRM_Constants.VAR_DEPT_LOAN_CLOSURE_TASK && !isSchedulable){
                    taskId.add(task.Id);
                    system.debug('finone check task a0OC4000000FUYrMAO '+task.Id);
                }
                else 
                {
                    system.debug('schedulable tasks '+task.Id);
                    taskId.add(task.Id);
                }
                
            } 
        }
        
        Loanclosureapicall(taskId,isSchedulable); 
    }
    
    //  @Future(callout=true)
    public static void Loanclosureapicall(List<Id> taskId,Boolean isSchedulable){
        system.debug('*****closure api trigger called3');
        List<Map<String, Object>> mm = new List<Map<String, Object>>();
        Map<String,Departmental_Task__c> taskMap = new Map<String,Departmental_Task__c>();
        for (Departmental_Task__c tskRecord : [
            SELECT Id,CRM_Loan_Opportunity__r.CRM_LMS_ApplicationId__c,CRM_Status__c,CRM_CaseId__c FROM Departmental_Task__c WHERE Id in :taskId AND CRM_Loan_Opportunity__r.CRM_LMS_ApplicationId__c!=null LIMIT 200]) {
                Map<String, Object> m = new Map<String, Object>{
                    'agreementId' => tskRecord.CRM_Loan_Opportunity__r.CRM_LMS_ApplicationId__c  };
                        mm.add(m);
                taskMap.put(tskRecord.CRM_Loan_Opportunity__r.CRM_LMS_ApplicationId__c, tskRecord);
            }
        
        
        String jsonString = JSON.serialize(mm);
        system.debug('TAsk map'+taskMap);
        system.debug('jsonString'+jsonString);
        
        String requestBody;
        HttpResponse response;
        
        CRM_WebService__mdt loanDetail = CRM_Utility.getWebServiceDetails(CRM_Constants.VAR_CRM_LOAN_CLOSURE);
        if(loanDetail!=null){
            System.debug('loan detail======'+loanDetail);
            isTaskInProcess = true;
            String dynamicBody=loanDetail.CRM_JSONBody__c;
            System.debug('Dynamic Body====='+dynamicBody);
            requestBody =dynamicBody.replace('dynamicbody',jsonString);
            Http http = new HTTP();
            response = CRM_CalloutUtil.apiCallout(loanDetail,requestBody,null);                
            Integer statusCode = response.getStatusCode();
            System.debug('status code===='+ response.getStatusCode());
            String currentDateTime = DateTime.now().format('dd-MM-YYYY h:mm:ss a');
            
            List<Departmental_Task__c> lstTaskToUpdate = new List<Departmental_Task__c>();
            List<Case> lstCaseToUpdate = new List<Case>();//LCPS-938 added by pavan
            if(statusCode == 200) {
                
                CRM_LoanClosureResponseWrapper wrpLoanClosureRes = (CRM_LoanClosureResponseWrapper) System.JSON.deserialize(response.getBody(), CRM_LoanClosureResponseWrapper.class);
                system.debug('wrpLoanClosureRes.response '+wrpLoanClosureRes?.response);
                if (wrpLoanClosureRes != null  && wrpLoanClosureRes.response != null&& wrpLoanClosureRes.response.size() > 0 && TaskMap.size()>0) {
                    for (integer i=0;i<wrpLoanClosureRes.response.size();i++) {
                        Response res = wrpLoanClosureRes.response[i];  
                        System.debug('res====='+ res);
                        Departmental_Task__c objTaskToUpdate = TaskMap.get(res.agreementId);
                        if (objTaskToUpdate != null) {
                            if (res.loanStatus == 'C') {                                        
                                objTaskToUpdate.CRM_Status__c = CRM_Constants.VAR_CASE_COMPLETED;  
                                objTaskToUpdate.CRM_Department_Action_On_Activity__c = CRM_Constants.VAR_CLOSED; 
                                objTaskToUpdate.CRM_Description__c = System.Label.CRM_LoanStatus_Closed;
                                objTaskToUpdate.CRM_Is_FinOne_Check__c = true;
                                if (objTaskToUpdate.CRM_CaseId__c != null){//LCPS-938 added by pavan
                                    lstCaseToUpdate.add(new Case(
                                        Id = objTaskToUpdate.CRM_CaseId__c,
                                        CRM_Auto_Closure__c = true
                                    ));
                                }
                            }
                            else{                        
                                objTaskToUpdate.CRM_Status__c = CRM_Constants.VAR_TASK_STATUS_OPEN;    
                                objTaskToUpdate.CRM_Department_Action_On_Activity__c = CRM_Constants.VAR_NOTCLOSED; //Added by Akash for Finnone check 
                                objTaskToUpdate.CRM_Description__c = System.Label.CRM_LoanStatus_Not_Closed;
                                objTaskToUpdate.CRM_Is_FinOne_Check__c = true;
                                
                            }
                            lstTaskToUpdate.add(objTaskToUpdate);                               
                        }  
                        
                    }
                    
                    
                    
                }
                else{
                    if(TaskMap.size()>0 && !isSchedulable)
                    {
                        lstTaskToUpdate= RestoreTaskOpenStatus(TaskMap);
                    }
                    // No Need to Run this when calling from schedulable class    
                    
                }
                
            }
            else {
                if(TaskMap.size()>0) {
                    lstTaskToUpdate= RestoreTaskOpenStatus(TaskMap);       
                }
            }
            if(lstTaskToUpdate.size()>0){
                system.debug('*****update List Reached');
                update lstTaskToUpdate;
            }
            if (!lstCaseToUpdate.isEmpty()) {//LCPS-938 added by pavan
                update lstCaseToUpdate;
            }
            system.debug('response code-->'+response.getStatusCode());
            system.debug('response body-->'+response.getBody());
            string apiResponse = response.getBody();
            
            
        }
    }    
    
    public static  List<Departmental_Task__c> RestoreTaskOpenStatus(Map<String,Departmental_Task__c>TaskMap){
        List<Departmental_Task__c> lstTaskToUpdate = new List<Departmental_Task__c>();
        // No Need to Run this when calling from schedulable class    
        for(Departmental_Task__c objTaskToUpdate:TaskMap.values()){
            objTaskToUpdate.CRM_Status__c = CRM_Constants.VAR_TASK_STATUS_OPEN;    
            objTaskToUpdate.CRM_Department_Action_On_Activity__c='';    
            //objTaskToUpdate.CRM_Description__c = System.Label.CRM_LoanStatus_Not_Closed;//Commented by Akash for Finnone
            objTaskToUpdate.CRM_Description__c = CRM_Constants.VAR_TASKDESCRIPTION;//Added by Akash for Finnone
            objTaskToUpdate.CRM_Is_FinOne_Check__c = true;
            lstTaskToUpdate.add(objTaskToUpdate);  
        }
        return lstTaskToUpdate;
    }
    public class CRM_LoanClosureResponseWrapper {
        public String status;
        public List<Response> response;
    }
    public class Response {
        public String agreementId;
        public String loanStatus;
        public String maturityDate;
        public String netMaturityDate;
        public String closureDate;
        public String closureAuthDate;
        public String cancelAuthDate;
        public String legalFlag;
    }
}
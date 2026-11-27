/*
Class Name    		:	CRM_RetrySoaBatch 
Created By    		:	Birlasoft(Rajesh)
Creation date 		:	14/08/2023 
Description   		:   This batch class is used to retry the callout for the SOA document apis, which are failed.
					    Through this batch we are updaing the the status of the Departmental_Task__c object as a retry, 
					    then callout is handling through the trigger.
*/

global class CRM_RetrySoaBatch implements Database.Batchable<sObject>, Database.AllowsCallouts, Database.Stateful{
    
    global List<Departmental_Task__c > start(Database.BatchableContext BC) {
        Set<String> docTypeSet = new Set<String>{CRM_Constants.VAR_DOC_TYPE_STATEMENTOFACCOUNT};
        
        List<Departmental_Task__c > taskList = [SELECT Id,No_of_Callout__c, CRM_Department_Action_on_Activity__c,CRM_Department_Activity__c, CRM_Status__c,
                                                CRM_CaseId__c FROM Departmental_Task__c
                                                Where CRM_Department_Action_on_Activity__c IN:docTypeSet
                                                AND (CRM_Status__c =: CRM_Constants.VAR_TASK_STATUS_SYSFAILURE OR CRM_Status__c =: CRM_Constants.VAR_TASK_STATUS_OPEN) AND No_of_Callout__c<=:Integer.valueof(System.label.CRM_No_Of_Retry)];   
        return taskList; 
    }
    
    global void execute(Database.BatchableContext BC, List<Departmental_Task__c  > taskList){
        try{ 
            for(Departmental_Task__c  depTask :taskList){                
                depTask.CRM_Status__c = CRM_Constants.VAR_TASK_STATUS_Retry;//'Processing';
                depTask.No_of_Callout__c++;
                depTask.CRM_Description__c='';
            }
        
            if(taskList.size() > 0)
                update taskList;
                
        } catch(Exception e) {
            System.debug(e);
        }
    }   
    
    global void finish(Database.BatchableContext BC) {
    }

}
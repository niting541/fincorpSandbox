/*
Class Name    		:	CRM_RetryBatch  
Created By    		:	Birlasoft(Rajesh)
Creation date 		:	30/06/2023 
Description   		:   This batch class is used to retry the callout for the document apis, which are failed.
					    Through this batch we are updaing the the status of the Departmental_Task__c object as a retry, 
					    then callout is handling through the trigger.
*/

global class CRM_RetryBatch implements Database.Batchable<sObject>, Database.AllowsCallouts, Database.Stateful{
    
    global List<Departmental_Task__c > start(Database.BatchableContext BC) {
        Set<String> docTypeSet = new Set<String>{CRM_Constants.VAR_DOC_TYPE_CLOSURE,
            									 CRM_Constants.VAR_DOC_TYPE_REPAYMENT, CRM_Constants.VAR_DOC_TYPE_WELCOME,
            									 CRM_Constants.VAR_DOC_TYPE_FORECLOSURE, CRM_Constants.VAR_DOC_TYPE_NOC,CRM_Constants.VAR_DOC_TYPE_CANCEL,
            									 CRM_Constants.VAR_DOC_TYPE_Tax_Invoice, CRM_GenerateDoc_Constants.VAR_DOC_TYPE_PROVISIONAL, CRM_GenerateDoc_Constants.VAR_DOC_TYPE_FINAL, CRM_GenerateDoc_Constants.VAR_DOC_TYPE_BALANCECONFIRMATION};
        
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
        //Default batch size
        Integer batchSize = 50;
        database.executeBatch(new CRM_RetrySoaBatch(), Integer.valueOf(Label.CRM_RetryBatch_Size));
    }

}
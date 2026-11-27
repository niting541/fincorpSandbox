/*
Class Name    		:	CRM_LoanClosureHttpBatchApex
Created By    		:	Birlasoft
Creation date 		:	6/12/2023
Description   		: 	This Class is used to start the batch job
*/
global class CRM_LoanClosureHttpBatchApex implements Database.Batchable<sObject>,Database.AllowsCallouts{
    public Boolean isSchedulable = false;
    
     public CRM_LoanClosureHttpBatchApex(Boolean isSchedulable){
        this.isSchedulable = isSchedulable;
    }
    
    global Database.QueryLocator start(Database.BatchableContext BC) {
        string taskname = 'Loan Closure Task';
        String taskStatus = 'Open';
        String LoanStatus = 'Closed';
        
        String query = 'SELECT Id, Name, CRM_Department_Activity__c, CRM_Status__c,CRM_Department_Action_On_Activity__c,CRM_Loan_Opportunity__r.CRM_Loan_Status__c FROM Departmental_Task__c WHERE Name =: taskname AND CRM_Status__c =: taskStatus'; 
        return Database.getQueryLocator(query);
     }
 
     global void execute(Database.BatchableContext BC, List<Departmental_Task__c> scope) {          
              CRM_LoanclosureTask_Controller.closeLoanClosureTasks(scope,isSchedulable); 
   
       }   
 
    global void finish(Database.BatchableContext BC){
        
    }
}
/*
Class Name          :   CRM_DeleteLoanDealerBatch 
Created By          :   Birlasoft(Rajesh)
Creation date       :   27/07/2023 
Description         : 	This class is used for delete dealer Relationship Staging object records
Change details      :
*/
global class CRM_DeleteLoanDealerBatch implements Database.Batchable < sObject > {
	
     global Database.QueryLocator start(Database.BatchableContext BC) {
         Integer days = Integer.valueof(System.Label.CRM_StagingDeleteNoOfDays);
         Date dt = System.today().addDays(days);
         String query = 'SELECT Id FROM CRM_Staging_Dealer_Detail__c WHERE CRM_Is_Upsert__c = true AND CRM_Error_Status__c = null AND CreatedDate <=:dt '; 
        
         return Database.getQueryLocator(query);
    }
	
    /*****************************************************
    * Method Name: execute
    * Author     : Rajesh
    * Description: This Execute method is process the dealer staging data and delete dealer data.
    *****************************************************/
    global void execute(Database.BatchableContext BC,  List<CRM_Staging_Dealer_Detail__c> dealerStagingList) {
        delete dealerStagingList;
        
    }

    global void finish(Database.BatchableContext BC) {
        
    }

}
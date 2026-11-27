/*
Class Name    		:	CRM_DeleteCustomerLoanRelationBatch
Created By    		:	Birlasoft(Rajesh)
Description   		:   This class is used for delete Customer Loan Relationship Staging object records
Change details		:
*/
global class CRM_DeleteCustomerLoanRelationBatch implements Database.Batchable<sObject> {
    
    global Database.QueryLocator start(Database.BatchableContext BC) {
        Integer days = Integer.valueof(System.Label.CRM_StagingDeleteNoOfDays);
        Date dt = System.today().addDays(days);
        String query = 'SELECT Id FROM CRM_Customer_Loan_Relationship_Staging__c WHERE CRM_Is_Upsert__c = true AND CRM_Error_Status__c = null AND CreatedDate <=:dt  ';
        return Database.getQueryLocator(query);
    }
     
    global void execute(Database.BatchableContext BC, List<CRM_Customer_Loan_Relationship_Staging__c> CstmrloanStagingList) {
        delete CstmrloanStagingList;
       
    } 
    global void finish(Database.BatchableContext BC) {
         //Default batch size
        Integer batchSize = 200;
         
        if ( System.Label.Staging_Record_Batch_Size.isNumeric() ) {
            batchSize = Integer.ValueOf( System.Label.Staging_Record_Batch_Size);        
        }
        database.executeBatch(new CRM_DeleteLoanDealerBatch(), batchSize);
    }
    
}
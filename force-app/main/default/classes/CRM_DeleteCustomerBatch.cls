/*
Class Name          :   CRM_DeleteCustomerBatch 
Created By          :   Birlasoft(Rajesh)
Creation date       :   25/03/2023 
Description         : 	This class is used for delete Customer Staging object records
Change details      :
*/
global class CRM_DeleteCustomerBatch implements Database.Batchable < sObject > {
	
     global Database.QueryLocator start(Database.BatchableContext BC) {
         Integer days = Integer.valueof(System.Label.CRM_StagingDeleteNoOfDays);
       	 Date dt = System.today().addDays(days);
		 String query = 'SELECT Id FROM CRM_Customer_Staging__c WHERE CRM_Is_Upsert__c = true AND CRM_Error_Status__c = null AND CreatedDate <=:dt '; 
        
         return Database.getQueryLocator(query);
    }
	
    /*****************************************************
    * Method Name: execute
    * Author     : Rajesh
    * Description: This Execute method is process the customer staging data and delete customer data.
    *****************************************************/
    global void execute(Database.BatchableContext BC, List < CRM_Customer_Staging__c > cstmrStagingList) {
        delete cstmrStagingList;
        
    }

    global void finish(Database.BatchableContext BC) {
        //Default batch size
        Integer batchSize = 200;
         
        if ( System.Label.Staging_Record_Batch_Size.isNumeric() ) {
            batchSize = Integer.ValueOf( System.Label.Staging_Record_Batch_Size);        
        }
        database.executeBatch(new CRM_DeleteLoanBatch(), batchSize);
    }

}
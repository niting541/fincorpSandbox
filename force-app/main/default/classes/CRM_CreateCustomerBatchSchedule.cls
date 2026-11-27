/*
Class Name          :   CRM_CreateCustomerBatchSchedule
Created By          :   Birlasoft(Rajesh)
Creation date       :   25/04/2023
Description         : 	This class is used CRM_CreateLoanBatch
*/
global class CRM_CreateCustomerBatchSchedule implements Schedulable {
    global void execute(SchedulableContext sc) {
        //Default batch size
        Integer batchSize = 200; 
         
        if ( System.Label.Staging_Record_Batch_Size.isNumeric() ) {
            batchSize = Integer.ValueOf( System.Label.Staging_Record_Batch_Size);        
        }
        
    	database.executeBatch(new CRM_CreateCustomerBatch(), batchSize);
    }
}
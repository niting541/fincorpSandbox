/*
Class Name          :   CRM_DeleteCustomerBatchSchedule
Created By          :   Birlasoft(Rajesh)
Creation date       :   27/07/2023
Description         : 	This class is used CRM_DeleteCustomerBatch
*/
global class CRM_DeleteCustomerBatchSchedule implements Schedulable {
    global void execute(SchedulableContext sc) {
         //Default batch size
        Integer batchSize = 200;
         
        if ( System.Label.Staging_Record_Batch_Size.isNumeric() ) {
            batchSize = Integer.ValueOf( System.Label.Staging_Record_Batch_Size);        
        }
    	database.executeBatch(new CRM_DeleteCustomerBatch(), batchSize);
    }
}
/*
CRM_DeleteCustomerBatchSchedule m = new CRM_DeleteCustomerBatchSchedule();
String sch = '0 0 0,2,4,6,8,10,12,14,16,18,20,22 * * ?';
String jobID = System.schedule('CRM_DeleteCustomerBatchSchedule', sch, m);
 */
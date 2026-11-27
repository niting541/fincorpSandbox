/*
Class Name          :   CRM_RetryBatchSchedule
Created By          :   Birlasoft(Rajesh)
Creation date       :   03/07/2023
Description         : 	Scheduler class for the CRM_RetryBatch
*/
global class CRM_RetryBatchSchedule implements Schedulable {
    global void execute(SchedulableContext sc) {
    	database.executeBatch(new CRM_RetryBatch(), Integer.valueOf(Label.CRM_RetryBatch_Size));
    }
}
/*
CRM_RetryBatchSchedule m = new CRM_RetryBatchSchedule();
String sch = '0 0 0,6,12,18 * * ?';
String jobID = System.schedule('CRM_RetryBatchSchedule', sch, m);
 */
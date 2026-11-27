/*
Class Name          :   CRM_GenAIRetrySchedule
Created By          :   Khuldeep P
Creation date       :   26-02-2025
Description         : 	Scheduler class for the CRM_GenAIRetryBatch
*/
global class CRM_GenAIRetrySchedule implements Schedulable{
    global void execute(SchedulableContext sc) {
    	database.executeBatch(new CRM_GenAIRetryBatch(), Integer.valueOf(Label.CRM_GenAIRetry_BatchSize));
    }
}
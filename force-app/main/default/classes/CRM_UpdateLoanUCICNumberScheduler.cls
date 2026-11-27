/*
Author : Jilan
Created On : May-22-2024
JIRA : LCPS-202
* @description  Scheduler Apex to run the CRM_UpdateLoanUCICNumberBatch.
*/
global class CRM_UpdateLoanUCICNumberScheduler implements Schedulable {
    global void execute(SchedulableContext SC) {   
        List<AsyncApexJob> jobs = new List<AsyncApexJob>();
        jobs = [select id from AsyncApexJob where status IN ( :CRM_Constants.VAR_PROCESSING, :CRM_Constants.VAR_HOLDING, :CRM_Constants.VAR_QUEUED, :CRM_Constants.VAR_PREPARING ) AND ApexClass.Name =: Label.CRM_UpdateLoanUCICNumberBatch AND JobType =: Label.CRM_BatchApex];
        CRM_UpdateLoanUCICNumberBatch  ucicNumberBatch = new CRM_UpdateLoanUCICNumberBatch(Label.CRM_UCIC_Start_Date, Label.CRM_UCIC_End_Date);
        if(jobs == null  || jobs.size() == 0){
            ID batchprocessid = Database.executeBatch(ucicNumberBatch, Integer.valueOf(label.CRM_Loan_UCIC_Update_Batch_Size));
        }
    }
}
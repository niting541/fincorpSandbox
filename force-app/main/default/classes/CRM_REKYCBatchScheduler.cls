/*
* @description :  CRM_REKYCBatchScheduler - This schedulable apex class is used to schedule to Re-KYC batch to send the Email and SMS & fetch the values in Rekyc consent date.
*/
global class CRM_REKYCBatchScheduler implements Schedulable{
	global void execute(SchedulableContext ctx){
        Integer batchSize = Integer.ValueOf(label.CRM_Rekyc_Batch_Size);
        String lastRecordId = '';
        List<AsyncApexJob> batchJob = new List<AsyncApexJob> ();
        
        List<String> statuses = new List<String>{
            CRM_Constants.VAR_HOLDING,
            CRM_Constants.VAR_QUEUED,
            CRM_Constants.VAR_PREPARING,
            CRM_Constants.VAR_PROCESSING
        };

        batchJob= [SELECT Id FROM AsyncApexJob 
                   WHERE Status IN :statuses
                   AND ApexClass.Name = :CRM_Constants.VAR_CRM_REKYC_BATCH AND JobType = :CRM_Constants.VAR_BATCHAPEX];

        if(batchJob.size() == 0)
            Database.executeBatch(new CRM_REKYCBatch(), batchSize);
    }   
}
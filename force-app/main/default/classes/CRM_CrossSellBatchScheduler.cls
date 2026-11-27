/*
* @description :  CRM_CrossSellBatchScheduler - This schedulable apex class is used to schedule to cross batch to sync the LPL org cross sell records into the CRM org.
*/
global class CRM_CrossSellBatchScheduler implements Schedulable{
    global void execute(SchedulableContext ctx){
        Integer batchSize = Integer.ValueOf(CRM_Cross_Sell_Config__mdt.getInstance('BatchSize').Value__c);
        String getAllActiveCrossSell = CRM_Cross_Sell_Config__mdt.getInstance('GetAllActiveCrossSell').Value__c;
        String lastRecordId = '';
        List<AsyncApexJob> batchJob = new List<AsyncApexJob> ();
        batchJob= [SELECT Id FROM AsyncApexJob 
                   WHERE Status IN ( 'Holding', 'Queued', 'Preparing', 'Processing')
                   AND ApexClass.Name = 'CRM_CrossSellBatch' AND JobType = 'BatchApex'];

        if(batchJob.size() == 0)
            Database.executeBatch(new CRM_CrossSellBatch(lastRecordId, getAllActiveCrossSell), batchSize);
    }   
}
global class CRM_DeleteOldIntegrationLogsBatch implements Database.Batchable<SObject> {
    
    global Database.QueryLocator start(Database.BatchableContext bc) {
        
        Integer months = Integer.valueOf(System.Label.CRM_LastSixMonths);
        Date monthsAgo = Date.today().addMonths(-months);
        String logsWhichAreNotDeleted = System.Label.CRM_Logs_Not_Deleted;
        List<String> restrictLogDeletionList = new List<String>();
        
        if (String.isNotBlank(logsWhichAreNotDeleted)) {
            for (String s : logsWhichAreNotDeleted.split(',')) {
                restrictLogDeletionList.add(s.trim());
            }
        }
        try{
            String query = 'SELECT Id,CRM_Flow_Name__c  FROM CRM_Integration_Log__c WHERE CRM_Flow_Name__c NOT IN :restrictLogDeletionList AND CreatedDate <: monthsAgo';
            System.debug('query list'+ query);
            return Database.getQueryLocator(query);
        }
        catch(Exception ex)
        {
            CRM_Integration_Log__c intLog = new CRM_Integration_Log__c(CRM_Flow_Name__c = CRM_GenerateDoc_Constants.VAR_START_METHOD_QUERY,CRM_Description__c = ex.getMessage());
            INSERT intLog;
            System.debug(LoggingLevel.ERROR, 'Query execution failed: ' + ex.getMessage());
             return Database.getQueryLocator([SELECT Id FROM CRM_Integration_Log__c WHERE Id = null]);
            
        }
    }
    
    global void execute(Database.BatchableContext bc, List<SObject> logsToDelete) {
	List<CRM_Integration_Log__c> intLogList = new List<CRM_Integration_Log__c>();    
    try {
        if (!logsToDelete.isEmpty()) {
            
            List<Database.DeleteResult> deleteResults = Database.delete(logsToDelete, false);
             for (Database.DeleteResult result : deleteResults) {
                if (!result.isSuccess()){
                    for(Database.Error err : result.getErrors()) {
                        intLogList.add(new CRM_Integration_Log__c(CRM_Description__c = err.getMessage()+' '+err.getFields(), CRM_Flow_Name__c = CRM_GenerateDoc_Constants.VAR_INTEGRATION_LOG_DELETION));
                    }
                }
                
            }
            if(intLogList.size()>0){
                Database.Insert(intLogList, false);
            }	
            
        }
    } 
    
    catch(Exception ex) {
        
        System.debug('Exception occurred in batch execute: ' + ex.getMessage());

        CRM_Integration_Log__c intLog = new CRM_Integration_Log__c(
            CRM_Flow_Name__c = CRM_GenerateDoc_Constants.VAR_INTEGRATION_LOG_DELETION,
            CRM_Description__c = ex.getMessage());
        
        insert intLog;
    }
}
    
    global void finish(Database.BatchableContext bc) {
        System.debug('Old Integration Logs deleted successfully');
    }
    
}
/*
Author : Jilan
Created On : May-22-2024
JIRA : LCPS-202
* @description  Batch Apex to update the UCIC Number on Loan object.
*/
global class CRM_UpdateLoanUCICNumberBatch implements Database.Batchable<sObject> {
    String ucicLastStartDate;
    String ucicLastEndDate;
    List<Opportunity> opportunitiesToUpdate = new List<Opportunity>();
    List<CRM_Integration_Log__c> intLogList = new List<CRM_Integration_Log__c>();
    
    global CRM_UpdateLoanUCICNumberBatch(String ucicStartDate, String ucicEndDate){
        this.ucicLastStartDate = ucicStartDate;
        this.ucicLastEndDate = ucicEndDate;
    }
    
    global Database.QueryLocator start(Database.BatchableContext bc) {
        String retailRecordType = CRM_Constants.VAR_RETAIL_VALUE;
        
        if( ucicLastStartDate != CRM_Constants.VAR_NULL_VALUE && ucicLastEndDate != CRM_Constants.VAR_NULL_VALUE ){
            Datetime lastModifiedStartDate = datetime.valueOf(ucicLastStartDate);
            Datetime lastModifiedEndDate = datetime.valueOf(ucicLastEndDate);
          
            return Database.getQueryLocator([ SELECT Id, Name, AccountId, Account.CRM_UCIC_Number__c,Account.RecordType.DeveloperName, CRM_UCIC_Number__c, Account.LastModifiedDate, StageName FROM Opportunity
                                             WHERE Account.RecordType.DeveloperName =: retailRecordType and Account.LastModifiedDate >= : lastModifiedStartDate and Account.LastModifiedDate <: lastModifiedEndDate  ] );
        }else{
            String query = 'SELECT Id, Name, AccountId, Account.CRM_UCIC_Number__c,Account.RecordType.DeveloperName, CRM_UCIC_Number__c, StageName FROM Opportunity '+
                'WHERE Account.RecordType.DeveloperName =' +'\''+ retailRecordType +'\'' +
                ' and Account.LastModifiedDate = Last_N_Days:' + Integer.valueof(System.label.CRM_UCIC_Number_Retry); 
            
            return Database.getQueryLocator(query);
        }
        
    }
    global void execute(Database.BatchableContext bc, List<Opportunity> opportunities) {
        // Bulkified processing logic
        try{
            for (Opportunity opp : opportunities) {
                system.debug('opp.id'+opp.id);
                system.debug('opp.ucic'+opp.CRM_UCIC_Number__c);
                system.debug('opp.Account.CRM_UCIC_Number__c'+opp.Account.CRM_UCIC_Number__c);
                // check UCIC is matching or not
                if( String.isNotBlank(opp.Account.CRM_UCIC_Number__c) && (opp.CRM_UCIC_Number__c != opp.Account.CRM_UCIC_Number__c) ){
                    opp.CRM_UCIC_Number__c = opp.Account.CRM_UCIC_Number__c;
                    system.debug('opp.ucic+update'+opp.CRM_UCIC_Number__c);
                    opportunitiesToUpdate.add(opp);
                }
            }
            // Update the opportunities in bulk
            List<Database.SaveResult> srList = new List<Database.SaveResult>();
            if( opportunitiesToUpdate.size()>0 ){
                srList = Database.update(opportunitiesToUpdate, false);
            }
            for (Database.SaveResult sr : srList) {
                if (!sr.isSuccess()){
                    for(Database.Error err : sr.getErrors()) {
                        intLogList.add(new CRM_Integration_Log__c(CRM_Description__c = err.getMessage()+' '+err.getFields(), CRM_Flow_Name__c = CRM_Constants.VAR_CRM_LOAN_UCIC_BATCH));
                    }
                }
            }
        }catch(Exception e){
            intLogList.add(new CRM_Integration_Log__c(CRM_Description__c = e.getMessage(), CRM_Flow_Name__c = CRM_Constants.VAR_CRM_LOAN_UCIC_BATCH));
        }
        if(intLogList.size()>0){
            Database.Insert(intLogList, false);
        }
    }
    
    global void finish(Database.BatchableContext bc) {
    }
    
}
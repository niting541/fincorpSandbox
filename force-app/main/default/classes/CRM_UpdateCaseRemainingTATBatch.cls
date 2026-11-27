global class CRM_UpdateCaseRemainingTATBatch implements Database.Batchable<sObject> ,Database.Stateful{
    List<Case> caseRecordsToUpdate = new List<Case>();
    List<CRM_Integration_Log__c> intLogList = new List<CRM_Integration_Log__c>();

global Database.QueryLocator start(Database.BatchableContext bc) {
   // string caseReID='500C4000008ADr5IAG';
  //  String query = 'SELECT Id, CRM_Remaining_TAT_in_Days__c, Status , CRM_TAT__c, CRM_Query_Descriptions__c, CRM_Sub_Query_Descriptions__c FROM Case '+
  //  'WHERE CreatedDate = Today and Status !=' +'\''+CRM_Constants.VAR_CLOSED +'\'';
    //'WHERE ID = ' +'\''+ caseReID +'\'';

    String query='Select id, TimeSinceTargetInDays,TimeSinceTargetInHrs,TimeSinceTargetInMins,'+
   'BusinessHoursId,StartDate,TargetDate, IsViolated, IsCompleted,'+
   'MilestoneTypeId, MilestoneType.Name, CaseId, Case.CRM_Remaining_TAT_in_Days__c, Case.Status, Case.CRM_Query_Descriptions__c, Case.CRM_Sub_Query_Descriptions__c, Case.CRM_TAT__c '+
   'FROM CaseMilestone WHERE IsViolated = true and IsCompleted = false and Case.CRM_Sub_Query_Descriptions__c =' +'\''+'Loan amount change'+'\'';

    System.debug('query-->' + query);
    return Database.getQueryLocator(query);

}

global void execute(Database.BatchableContext bc, List<CaseMilestone> milestoneRecs) {
        // Bulkified processing logic
    try{
       /* Set<Id> caseIds=new Set<Id>();
        if(!caseRecords.isEmpty()){
            for(Case cse : caseRecords){
                if( String.isNotBlank(cse.CRM_Query_Descriptions__c) && String.isNotBlank(cse.CRM_Sub_Query_Descriptions__c) && String.isNotBlank(cse.CRM_TAT__c)){
                    caseIds.add(cse.Id);
                }
            }
        }

        if(!caseIds.isEmpty()){
            List<CaseMilestone> milestoneRecs=[Select id, TimeSinceTargetInDays,TimeSinceTargetInHrs,TimeSinceTargetInMins, 
                                                BusinessHoursId,StartDate,TargetDate, IsViolated, IsCompleted, 
                                                MilestoneTypeId, MilestoneType.Name, CaseId, 
                                                Case.CRM_Remaining_TAT_in_Days__c, Case.Status 
                                                FROM CaseMilestone 
                                                WHERE CaseId IN:caseIds and IsViolated = true and IsCompleted = false];
           System.debug('milestoneRecs.size() --> ' + milestoneRecs.size()); */
            if(milestoneRecs.size() > 0){
            for(CaseMilestone milestoneRec :milestoneRecs ){
                if( String.isNotBlank(milestoneRec.CaseId) && milestoneRec.Case.Status !='Closed' && String.isNotBlank(milestoneRec.Case.CRM_Query_Descriptions__c) && String.isNotBlank(milestoneRec.Case.CRM_Sub_Query_Descriptions__c) && String.isNotBlank(milestoneRec.Case.CRM_TAT__c)){
                    Decimal remaining_TAT_In_Days = (milestoneRec.TimeSinceTargetInDays).setScale(0) * -1;
                    if(remaining_TAT_In_Days != milestoneRec.Case.CRM_Remaining_TAT_in_Days__c){
                        Case caseRecord=new Case(Id=milestoneRec.CaseId, CRM_Remaining_TAT_in_Days__c=remaining_TAT_In_Days);
                        caseRecordsToUpdate.add(caseRecord); 
                    }
                }
                      
            }
            }
        //}
         // Update the caseRecords in bulk
        List<Database.SaveResult> srList = new List<Database.SaveResult>();
        if(caseRecordsToUpdate.size()>0){
            srList = Database.update(caseRecordsToUpdate, false);
        }
        for (Database.SaveResult sr : srList) {
            if (!sr.isSuccess()){
                for(Database.Error err : sr.getErrors()) {
                    intLogList.add(new CRM_Integration_Log__c(CRM_Description__c = err.getMessage()+' '+err.getFields(), CRM_Flow_Name__c = 'CRM_CASE_TAT_SCHEDULER'));
                }
            }
        }
        
        }catch(Exception e){
            intLogList.add(new CRM_Integration_Log__c(CRM_Description__c = e.getMessage(), CRM_Flow_Name__c = 'CRM_CASE_TAT_SCHEDULER'));
        }
        if(intLogList.size()>0){
            Database.Insert(intLogList, false);
        }
}

global void finish(Database.BatchableContext bc) {
   

}

}
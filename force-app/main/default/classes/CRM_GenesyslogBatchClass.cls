global class CRM_GenesyslogBatchClass implements Database.Batchable<sObject> {
    
    global Database.QueryLocator start(Database.BatchableContext BC) {
        String genesysLogsList = '';
        if (!Test.isRunningTest()){
            genesysLogsList = 'SELECT Id, CRM_Start_Time__c , CRM_App_Id__c , CRM_Agent_Email__c, CRM_Self_Help__c, CRM_End_Time__c, CRM_Agent_Name__c, CreatedDate FROM CRM_Genesys_Log__c WHERE CreatedDate != TODAY AND CreatedDate = LAST_N_DAYS:' + Integer.ValueOf(Label.CRM_Last_N_Days)+'ORDER BY CRM_Start_Time__c ';
        }
        else{
            genesysLogsList = 'SELECT Id, CRM_Start_Time__c, CRM_App_Id__c, CRM_Self_Help__c, CRM_Agent_Email__c, CRM_End_Time__c, CRM_Agent_Name__c, CreatedDate FROM CRM_Genesys_Log__c WHERE CreatedDate = LAST_N_DAYS:' + Integer.ValueOf(Label.CRM_Last_N_Days)+'ORDER BY CRM_Start_Time__c ';
        }
        return Database.getQueryLocator(genesysLogsList);
    }
    global void execute(Database.BatchableContext BC, List<CRM_Genesys_Log__c> genesysLogsList) {
        Set < String > agentEmails = new Set < String >();
        for(CRM_Genesys_Log__c genesysLog : genesysLogsList){
            if(genesysLog.CRM_Agent_Email__c != NULL){
                agentEmails.add(genesysLog.CRM_Agent_Email__c);
            }
        }
        DateTime genesysLogsStartTime;
        if(genesysLogsList?.size() > 0){
            genesysLogsStartTime = genesysLogsList[0].CRM_Start_Time__c;
        }
        List < Case > matchingCasesRecords = new List < Case >();
        Map < String,List < Case >> agentCaseMap = new Map < String,List < Case >>(); 
        List < Case > listCases = [ SELECT Id, Origin, CRM_Genesys_Log__c, CRM_App_Id__c , CRM_App_Id__r.CRM_LMS_ApplicationId__c , CreatedDate, CreatedBy.Name, CreatedBy.Email FROM Case WHERE (Origin =: String.ValueOf(Label.CRM_Origin_Inbound) OR Origin =: String.ValueOf(Label.CRM_Origin_IVR)) AND CRM_Genesys_Log__c = NULL AND CreatedBy.Email IN :agentEmails AND CreatedDate >=: genesysLogsStartTime ];
        for(Case newCase : listCases) {
            if(agentCaseMap.containsKey(newCase.CreatedBy.Email)){
                agentCaseMap.get(newCase.CreatedBy.Email).add(newCase);
            }
            else{
                agentCaseMap.Put(newCase.CreatedBy.Email,new List<Case>{newCase});
            }    
        } 
        for (CRM_Genesys_Log__c genesysRecord : genesysLogsList){                                                    
            if(genesysRecord.CRM_Agent_Email__c != NULL && agentCaseMap.containsKey(genesysRecord.CRM_Agent_Email__c)){
                for(Case caseRec:agentCaseMap.get(genesysRecord.CRM_Agent_Email__c)){                                                                
                    if (caseRec.CRM_Genesys_Log__c == NULL && 
                        caseRec.CreatedDate >= genesysRecord.CRM_Start_Time__c &&
                        caseRec.CreatedDate <= genesysRecord.CRM_End_Time__c.addSeconds(Integer.ValueOf(Label.CRM_Buffer_Time))){
                            if((caseRec.CRM_App_Id__r.CRM_LMS_ApplicationId__c == String.valueOf(genesysRecord.CRM_App_Id__c) && 
                                String.isNotBlank(genesysRecord.CRM_Self_Help__c) && 
                                ((genesysRecord.CRM_Self_Help__c.equalsIgnoreCase(String.ValueOf(Label.CRM_Self_Help_Inbound)) && caseRec.Origin.equalsIgnoreCase(String.ValueOf(Label.CRM_Origin_Inbound))) || 
                                 (genesysRecord.CRM_Self_Help__c.equalsIgnoreCase(String.ValueOf(Label.CRM_Self_Help_IVR)) && caseRec.Origin.equalsIgnoreCase(String.ValueOf(Label.CRM_Origin_IVR))))) 
                               || genesysRecord.CRM_App_Id__c == 0){
                            caseRec.CRM_Genesys_Log__c = genesysRecord.Id;
                            matchingCasesRecords.add(caseRec);
                        }   
                }        
            }  
        }
        }
        if(matchingCasesRecords?.size()>0){
            List < Database.SaveResult > matchingGenesysRecordList = Database.update(matchingCasesRecords, false);
            List < CRM_Integration_Log__c > genesysLogsErrorsList = new List < CRM_Integration_Log__c >();
            for(Integer Index =0; Index < matchingGenesysRecordList.size(); Index++){
                if(!matchingGenesysRecordList.get(Index).isSuccess()){
                    Database.Error error = matchingGenesysRecordList.get(Index).getErrors().get(0);
                    genesysLogsErrorsList.add(new CRM_Integration_Log__c(CRM_Description__c = error.getMessage(),
                                                                         CRM_Flow_Name__c = CRM_Constants.VAR_Genesys_Log,
                                                                         CRM_API_Parameters__c = String.ValueOf(error.getFields()),
                                                                         CRM_Case__c = (String) matchingCasesRecords[Index].get(Case.Id)));
                }
            }
            if(genesysLogsErrorsList?.size() > 0){
                insert genesysLogsErrorsList;
            }
        }
    }   
    
    global void finish(Database.BatchableContext BC) {
    }
}
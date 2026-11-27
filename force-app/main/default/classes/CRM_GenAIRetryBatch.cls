/*
Class Name    		:	CRM_GenAIRetryBatch  
Created By    		:	Khuldeep P
Creation date 		:	26/02/2025
Description   		:   This class is used to retry the GenAI failed cases and Awaiting from two hours cases
*/

global class CRM_GenAIRetryBatch implements Database.Batchable<SObject>, Database.AllowsCallouts, Database.Stateful {
    
    global Database.QueryLocator start(Database.BatchableContext BC) {
        Integer createdHours = Integer.valueof(Label.CRM_GenAI_CreatedDate_Capping);
        return Database.getQueryLocator([
            SELECT Id, CaseNumber,CRM_Case_Source_Email__c,CRM_No_Of_CallOuts__c,CRM_Response__c,CRM_GenAI_Status__c,CreatedDate, (SELECT TextBody FROM EmailMessages)
            FROM Case
            WHERE (CRM_GenAI_Status__c  =: CRM_Constants.VAR_GENAI_FAILURE OR (CRM_GenAI_Status__c =: CRM_Constants.VAR_GENAI_AWAITING AND CreatedDate <= :System.now().addHours(createdHours))) AND Status != :CRM_Constants.VAR_CLOSED AND (CRM_No_Of_CallOuts__c <=: Integer.valueof(system.label.CRM_GenAI_NoRetryCap) OR CRM_No_Of_CallOuts__c = null)
        ]);
    }
    global void execute(Database.BatchableContext BC, List<Case> caseList) {
        try{
            system.debug('caseList-->'+caseList);
           // List<Case> caseIds = [select id from case where id IN:caseList];
            Map<Id, case> historyMap = new Map<Id, case>(caseList);
            system.debug('ids--->'+historyMap.keySet());
            Map<Id, EmailMessage> latestEmailMessageMap = new Map<Id, EmailMessage>();
            Map<Id, String> caseEmailMap = new Map<Id, String>();
            
            for (EmailMessage em : [
                SELECT Id, ParentId, FromAddress, ToAddress, CcAddress, Subject, TextBody, HasAttachment, CreatedDate 
                FROM EmailMessage 
                WHERE ParentId IN :historyMap.keySet() AND Incoming = TRUE
                ORDER BY CreatedDate DESC
            ]) {
                if (!latestEmailMessageMap.containsKey(em.ParentId)) {
                    latestEmailMessageMap.put(em.ParentId, em);  
                }
                system.debug('latestEmailMessageMap-->'+latestEmailMessageMap);
                if (caseEmailMap.containsKey(em.ParentId)) {
                    String emailBody = caseEmailMap.get(em.ParentId);
                    system.debug('emailBody===>'+Json.serialize(emailBody));
                    emailBody+= CRM_Constants.VAR_NN + CRM_Constants.VAR_EQUALTOSEPERATE + CRM_Constants.VAR_NN + em.TextBody + CRM_Constants.VAR_NN + CRM_Constants.VAR_EQUALTOSEPERATE;
                    system.debug('emailBody===>'+Json.serialize(emailBody));
                    caseEmailMap.put(em.ParentId, emailBody);
                }else{
                    caseEmailMap.put(em.ParentId, em.TextBody);
                }
            }
            system.debug('caseEmailMap-->'+caseEmailMap);
            
            
            List<CRM_GenAIController.genAIRequest> requestList = new List<CRM_GenAIController.genAIRequest>();
            
            list<case> gencases = new list<case>();
            Set<Id> caseIdList = new Set<Id>();
            integer count = 0;
            CRM_GenAIController.genAIRequest request = new CRM_GenAIController.genAIRequest();
            for (Case c : caseList) {
                System.debug('count-->'+count++);
                String combinedBody = caseEmailMap.containsKey(c.Id) ? caseEmailMap.get(c.id) : '';
                system.debug('combinedBody-->'+combinedBody);
                
                EmailMessage latestEmail = latestEmailMessageMap.containsKey(c.Id) ? latestEmailMessageMap.get(c.Id) : new EmailMessage();
                
                request = new CRM_GenAIController.genAIRequest();
                request.caseId = String.valueOf(c.Id);                
                request.caseNumber = c.CaseNumber;                    
                request.body = combinedBody != null ? combinedBody : '';                          
                request.fromAddresss = latestEmail.FromAddress != null ? latestEmail.FromAddress : '';                   
                request.to = latestEmail.ToAddress != null ? latestEmail.ToAddress : '';                               
                request.cc = latestEmail.CcAddress != null ? latestEmail.CcAddress : '';                               
                request.subject = latestEmail.Subject != null ? latestEmail.Subject : '';                           
                request.hasAttachments = string.ValueOf(latestEmail.HasAttachment);               
                request.caseSourceEmail = c.CRM_Case_Source_Email__c;            
                
                requestList.add(request);
                caseIdList.add(c.id);            
            }
            if (!requestList.isEmpty()) {
                Map<String, Object> result = CRM_CalloutUtil.startGenAIProcess(requestList);
                String responceBody = result != null ? (String) result.get(CRM_Constants.VAR_body) : '';
                Map<String, Object> bodyMap = (Map<String, Object>) JSON.deserializeUntyped(responceBody);
                System.debug('results----->'+result);
                for(Case record : caseList){
                    if (bodyMap.containsKey(CRM_Constants.VAR_Status) && (String) bodyMap.get(CRM_Constants.VAR_Status) == CRM_Constants.VAR_SUCCESS) {
                        record.CRM_GenAI_Status__c = CRM_Constants.VAR_GENAI_AWAITING;
                        record.CRM_Response__c = responceBody;
                    }else{
                        record.CRM_GenAI_Status__c = CRM_Constants.VAR_GENAI_FAILURE;  
                        record.CRM_Response__c = String.valueOf(result.get(System.Label.CRM_Message));
                    }
                    gencases.add(record);
                }
                
                if(gencases.size() > 0 && gencases != null){
                    Database.SaveResult[] results = Database.update(gencases, false);
                    Map<String, Object> fieldsToInsert = new Map<String, Object>();
                    for(Integer index = 0; index < results.size(); index++){
                        if (!results.get(index).isSuccess()){
                            Database.Error err = results.get(index).getErrors().get(0);
                            String errMsg = err.getMessage();
                            fieldsToInsert = new Map<String, Object>{
                                CRM_Constants.VAR_CRM_FLOW_NAME   => CRM_Constants.VAR_GEN_AI_FLOW,
                                    CRM_Constants.VAR_CRM_DESCRITPION      => errMsg,
                                    CRM_Constants.VAR_CRM_CASE => gencases[index].Id
                                    };
                                        CRM_CalloutUtil.logIntegrationError(fieldsToInsert);
                        }
                    }
                    
                }
            }
        }
        catch(Exception ex){
            Id fallbackCaseId = (caseList != null && !caseList.isEmpty()) ? caseList[0].Id : null;
            String errMsg = ex.getMessage() + '::' + CRM_Constants.VAR_LINE_NO_BREAK + '::' + ex.getLineNumber();
            Map<String, Object> fieldsToInsertIntLog = new Map<String, Object>{
                CRM_Constants.VAR_CRM_FLOW_NAME   => CRM_Constants.VAR_GEN_AI_FLOW,
                    CRM_Constants.VAR_CRM_DESCRITPION => errMsg
                    };
                        if (fallbackCaseId != null) {
                            fieldsToInsertIntLog.put(CRM_Constants.VAR_CRM_CASE, fallbackCaseId);
                        }
            CRM_CalloutUtil.logIntegrationError(fieldsToInsertIntLog);
        }
    }
    
    
    global void finish(Database.BatchableContext BC) {
    }
    
}
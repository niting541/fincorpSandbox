public class CRM_GenAIFeedBack_Ctrl {
    
    @InvocableMethod(label='Start GenAIFeedBack Mechanism')
    public static Void genAIFeedBack(List<genAIFeedBackWrapper> recordId) {
        Id recordIds;
        String caseId;
        String errorMessage;
        CRM_Integration_Log__c intLog;
        Map<String, Object> fieldsToInsertIntLog = new Map<String, Object>();
        try{
            if(!recordId.isEmpty()){
                for(genAIFeedBackWrapper record : recordId){
                    recordIds = record.recordId;
                }
                Case currentRec = [
                    SELECT Id, CRM_Query_Descriptions__c, CRM_Problem_Description__c , CaseNumber , CRM_Sub_Query_Descriptions__c,
                    CRM_Query_Type__c, CRM_App_Id__c
                    FROM Case WHERE Id = :recordIds
                ];
                
                List<String> fieldsToCheck = new List<String>{Label.CRM_Query_Descriptions,Label.CRM_Sub_Query_Descriptions,Label.CRM_Query_Type,Label.CRM_App_Id};
                    
                    List<CaseHistory> histories = [
                        SELECT Field, OldValue
                        FROM CaseHistory
                        WHERE CaseId = :recordIds AND Field IN :fieldsToCheck
                        ORDER BY CreatedDate DESC
                    ];
                
                Map<String, String> previousValues = new Map<String, String>();
                for (CaseHistory ch : histories) {
                    if (!previousValues.containsKey(ch.Field)) {
                        previousValues.put(ch.Field, ch.OldValue != null ? String.valueOf(ch.OldValue) : null);
                    }
                }
                
                Map<String, String> requestPayload = new Map<String, String>(); 
                if(currentRec.id != null){
                    requestPayload.put(CRM_Constants.VAR_CASEID, currentRec.id);
                    requestPayload.put(CRM_Constants.VAR_GENAI_FEEDBACK_DESCRIPTION, currentRec.CRM_Problem_Description__c);
                    caseId = currentRec.id;   
                }
                
                if (previousValues.get(Label.CRM_Query_Descriptions) != null && previousValues.get(Label.CRM_Query_Descriptions) != String.valueOf(currentRec.CRM_Query_Descriptions__c)) {
                    requestPayload.put(Label.CRM_Query_Descriptions, currentRec.CRM_Query_Descriptions__c);
                }
                
                if (previousValues.get(Label.CRM_Sub_Query_Descriptions) != null && previousValues.get(Label.CRM_Sub_Query_Descriptions) != String.valueOf(currentRec.CRM_Sub_Query_Descriptions__c)) {
                    requestPayload.put(Label.CRM_Sub_Query_Descriptions, currentRec.CRM_Sub_Query_Descriptions__c);
                }
                
                if (previousValues.get(Label.CRM_Query_Type) != null && previousValues.get(Label.CRM_Query_Type) != String.valueOf(currentRec.CRM_Query_Type__c)) {
                    requestPayload.put(Label.CRM_Query_Type, currentRec.CRM_Query_Type__c);
                }
                
                if (previousValues.get(Label.CRM_App_Id) != null && previousValues.get(Label.CRM_App_Id) != String.valueOf(currentRec.CRM_App_Id__c)) {
                    requestPayload.put(Label.CRM_App_Id, currentRec.CRM_App_Id__c); 
                }
                
                if (!requestPayload.isEmpty()) {
                    CRM_CalloutUtil.GenAIRequestParams params = new CRM_CalloutUtil.GenAIRequestParams(requestPayload,CRM_Constants.VAR_GENAI_FEEDBACK_API,CRM_Constants.VAR_GENAI_FEEDBACK_FLOW,caseId);
                    Map<String, Object> result = CRM_CalloutUtil.sendGenAIRequest(params);
                    system.debug('result==>'+result);
                    String responceBody = result != null ? (String) result.get(CRM_Constants.VAR_body) : '';
                    system.debug('responceBody==>'+responceBody);
                    Map<String, Object> bodyMap = (Map<String, Object>) JSON.deserializeUntyped(responceBody);
                    system.debug('bodyMap==>'+bodyMap);
                    if (bodyMap.containsKey(CRM_Constants.VAR_Status) && (String) bodyMap.get(CRM_Constants.VAR_Status) == CRM_Constants.VAR_FAILURE) {
                        errorMessage = String.valueOf(result.get(System.Label.CRM_Message)); 
                        fieldsToInsertIntLog = new Map<String, Object>{
                            CRM_Constants.VAR_CRM_FLOW_NAME   => CRM_Constants.VAR_GENAI_FEEDBACK_API,
                            CRM_Constants.VAR_CRM_DESCRITPION   => errorMessage,
                            CRM_Constants.VAR_CRM_CASE => caseId
                                };
                                    CRM_CalloutUtil.logIntegrationError(fieldsToInsertIntLog);
                    }
                }
            }
        }catch (Exception ex) {
            String errMsg = ex.getMessage() + '::' + CRM_Constants.VAR_LINE_NO_BREAK + '::' + ex.getLineNumber();
            fieldsToInsertIntLog = new Map<String, Object>{
                CRM_Constants.VAR_CRM_FLOW_NAME   => CRM_Constants.VAR_GENAI_FEEDBACK_API,
                    CRM_Constants.VAR_CRM_DESCRITPION    => errMsg
                    };
                        if (recordIds != null) {
                            fieldsToInsertIntLog.put(CRM_Constants.VAR_CRM_CASE, recordIds);
                        }
            CRM_CalloutUtil.logIntegrationError(fieldsToInsertIntLog);
        }
    }
    
    public class genAIFeedBackWrapper {
        @InvocableVariable(label = 'case Id')
        public id recordId;
        
    }
    
}
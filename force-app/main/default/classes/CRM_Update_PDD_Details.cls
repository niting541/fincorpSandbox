public without sharing class CRM_Update_PDD_Details {
    @AuraEnabled
    public static UpdateResponse updateCase(String jsonInputParms) {
        UpdateResponse response = new UpdateResponse();
        if (String.isNotBlank(jsonInputParms)) {
            Map < String, Object > jsonInputMap = (Map < String, Object > ) JSON.deserializeUntyped(jsonInputParms);
            try {
                if (!jsonInputMap.isEmpty()) {
                    String caseId = jsonInputMap.containsKey(CRM_Constants.VAR_caseid_VALUE) ? String.valueOf(jsonInputMap.get(CRM_Constants.VAR_caseid_VALUE)) : null;
                    Case caseToUpdate = [SELECT Id, CreatedDate, CRM_Case_Action__c, CRM_PDD_Link_Updated__c FROM Case WHERE Id =: caseId LIMIT 1];
                    if (caseToUpdate != null) {
                        DateTime now = DateTime.now();
                        DateTime recordCreationTime = caseToUpdate.CreatedDate;
                        Integer millisecondsInMinute = Integer.valueOf(System.Label.CRM_Milliseconds_In_Minute);
                        Integer thresholdMinutes = Integer.valueOf(System.Label.CRM_Threshold_Minutes);
                        Integer minutesDifference = (Integer) (now.getTime() - recordCreationTime.getTime()) / millisecondsInMinute;
                        if (minutesDifference > thresholdMinutes) {
                            response.message = System.Label.CRM_PDD_Link_has_been_Expired;
                            response.isSuccess = false;
                        } else if (minutesDifference < thresholdMinutes && caseToUpdate.CRM_PDD_Link_Updated__c == false) {
                            Case caseObj = new Case ();
                            caseObj.Id = caseID;
                            caseObj.CRM_Vehicle_Registration_No__c = jsonInputMap.containsKey(CRM_Constants.VAR_RegNo_VALUE) ? String.valueOf(jsonInputMap.get(CRM_Constants.VAR_RegNo_VALUE)) : '';
                            caseObj.CRM_Chassis_No__c = jsonInputMap.containsKey(CRM_Constants.VAR_ChesNo_VALUE) ? String.valueOf(jsonInputMap.get(CRM_Constants.VAR_ChesNo_VALUE)) : '';
                            caseObj.CRM_Engine_No__c = jsonInputMap.containsKey(CRM_Constants.VAR_EngNO_VALUE) ? String.valueOf(jsonInputMap.get(CRM_Constants.VAR_EngNO_VALUE)) : '';
                            caseObj.CRM_PDD_Link_Updated__c = true;
                            caseObj.Status = CRM_Constants.VAR_CASE_STATUS_WORKING;
                            caseObj.CRM_Case_Action__c = CRM_Constants.VAR_CASE_ACTION_CREATE_TASK_PDD;
                            update caseObj;
                            if (jsonInputMap.containsKey(CRM_Constants.VAR_FileName_VALUE) && jsonInputMap.containsKey(CRM_Constants.VAR_Base64Data_VALUE) && String.IsNotBlank(String.valueOf(jsonInputMap.get(CRM_Constants.VAR_FileName_VALUE))) && String.IsNotBlank(String.valueOf(jsonInputMap.get(CRM_Constants.VAR_Base64Data_VALUE)))) {
                                INSERT new ContentVersion(
                                    Title = String.valueOf(jsonInputMap.get(CRM_Constants.VAR_FileName_VALUE)),
                                    PathOnClient = CRM_Constants.VAR_Forward_Slash + String.valueOf(jsonInputMap.get(CRM_Constants.VAR_FileName_VALUE)),
                                    VersionData = EncodingUtil.base64Decode(String.valueOf(jsonInputMap.get(CRM_Constants.VAR_Base64Data_VALUE))),
                                    FirstPublishLocationId = caseId
                                );
                            }
                            response.message = System.Label.CRM_PDD_Details_has_been_Updated_Successfully;
                            response.isSuccess = true;
                        } else if (minutesDifference < thresholdMinutes && caseToUpdate.CRM_PDD_Link_Updated__c == true) {
                            response.message = System.Label.CRM_PDD_Details_has_already_sent_for_verification;
                            response.isSuccess = false;
                        }
                    } else {
                        response.message = System.Label.CRM_Error_Message_for_Verification;
                        response.isSuccess = false;
                    }
                }
            } catch (Exception e) {
                response.message = CRM_Constants.VAR_Error_Prefix + e.getMessage();
                response.isSuccess = false;
            }
        }
        return response;
    }
    
    public class UpdateResponse {
        @AuraEnabled public String message;
        @AuraEnabled public Boolean isSuccess;
    }
    
}
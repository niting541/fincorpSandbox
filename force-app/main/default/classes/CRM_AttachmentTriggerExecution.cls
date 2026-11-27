public without sharing class CRM_AttachmentTriggerExecution{
    public static void deletePreventionValidation(Map<Id,Attachment> oldAttachmentMap){
        Boolean invalidUser = TRUE;
        List<User> userRec = [SELECT Id, name 
                              FROM User 
                              WHERE Id =:UserInfo.getUserId() LIMIT 1];
        if(userRec != null && userRec.size() > 0 && userRec[0].name.equalsIgnoreCase(Label.CRM_Deployment_User)){
            invalidUser = false;    
        }

        if(invalidUser){                          
            for(Attachment attachmentList : oldAttachmentMap.Values()){
                attachmentList.adderror(Label.CRM_Document_Prev_Validation);
            }
        }
    } 
}
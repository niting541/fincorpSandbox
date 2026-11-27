public class Update_Attachment_On_Case_Execution {
    public static void updateParentOnEmailMessage(List<Attachment> attachmentList) {
        if(attachmentList != null && attachmentList.size() > 0){
            Set<String> emailMessageId = new Set<String>();
            List<EmailMessage> emailMessageList = new List<EmailMessage>();
            Map<String,String> caseIdvsCaseIdMap = new Map<String,String>();
            List<EmailMessage> emailMessageDelList = new List<EmailMessage>();
            for(Attachment attachmentObj : attachmentList){
                if(attachmentObj.ParentId != null && String.valueOf(attachmentObj.ParentId).substring(0, 3) == CRM_Constants.emailMessageId){
                    emailMessageId.add(attachmentObj.ParentId);
                }
            }
            if(emailMessageId.size() > 0){
                emailMessageList = [SELECT Id,CRM_Past_Message_Id__c FROM EmailMessage WHERE CRM_Past_Message_Id__c IN:emailMessageId];
                for(EmailMessage emailMsg : emailMessageList){
                    caseIdvsCaseIdMap.put(emailMsg.CRM_Past_Message_Id__c,emailMsg.Id);
                    EmailMessage emailMessageObj  = new EmailMessage();
                    emailMessageObj.Id = emailMsg.CRM_Past_Message_Id__c;
                    emailMessageDelList.add(emailMessageObj);
                    emailMsg.CRM_Past_Message_Id__c = null;
                }
            }
            for(Attachment attachmentObj : attachmentList){
                if(caseIdvsCaseIdMap.containsKey(attachmentObj.ParentId)){
                    attachmentObj.ParentId = caseIdvsCaseIdMap.get(attachmentObj.ParentId);
                }
            }
            if(emailMessageDelList.size() > 0){
                DELETE emailMessageDelList;
            }
            if(emailMessageList.size() > 0){
                UPDATE emailMessageList;
            }
        }
    }
}
public class CRM_File_Update_On_Case_Execution {
    public static void updateParentOnEmailMessage(List<ContentVersion> contentVersionList) {
        try{
            if(contentVersionList != null && contentVersionList.size() > 0){
                System.debug('insideFILEUPDATEONCASEEXECUTION');
                Set<String> emailMessageIdSet = new Set<String>();
                Set<String> contentdocIdSet = new Set<String>();
                List<EmailMessage> emailMessageList = new List<EmailMessage>();
                List<ContentDocumentLink> contentDocumentLinkList = new List<ContentDocumentLink>();
                List<ContentDocumentLink> contentDocumentLinkInsList = new List<ContentDocumentLink>();
                List<EmailMessage> emailMessageDelList = new List<EmailMessage>();
                Map<String, List<String>> oldEmailIdvsNewEmailIdListMap = new  Map<String, List<String>>();  // Added by Sadanand LCPS-794
                
                for(ContentVersion contentVersionObj : contentVersionList){
                    contentdocIdSet.add(contentVersionObj.ContentDocumentId);
                }
                list<ContentDocumentLink> contentDocumentLinks = [SELECT Id,LinkedEntityId ,contentDocumentId FROM contentdocumentlink WHERE contentDocumentId  IN :contentdocIdSet];
                for(ContentDocumentLink contentDocumentLinkObj : contentDocumentLinks){
                    if(contentDocumentLinkObj.LinkedEntityId != null && String.valueOf(contentDocumentLinkObj.LinkedEntityId).substring(0, 3) == CRM_Constants.emailMessageId){
                        emailMessageIdSet.add(contentDocumentLinkObj.LinkedEntityId);
                        contentDocumentLinkList.add(contentDocumentLinkObj);
                    }
                }
                System.debug('--emailMessageIdSet--'+emailMessageIdSet);
                if(emailMessageIdSet.size() > 0){
                    System.debug('insideFILEUPDATEONCASEEXECUTION2');
                    emailMessageList = [SELECT Id,CRM_Past_Message_Id__c FROM EmailMessage WHERE CRM_Past_Message_Id__c IN:emailMessageIdSet];
                    System.debug('--emailMessageList--'+emailMessageList);
                    if(emailMessageList.size() > 0){
                        System.debug('insideFILEUPDATEONCASEEXECUTION3');
                        for (EmailMessage emailMsg : emailMessageList) {
                            // Added by Sadanand LCPS-794
                            if (!oldEmailIdvsNewEmailIdListMap.containsKey(emailMsg.CRM_Past_Message_Id__c)) {
                                oldEmailIdvsNewEmailIdListMap.put(emailMsg.CRM_Past_Message_Id__c, new List<String> ());
                            }
                            oldEmailIdvsNewEmailIdListMap.get(emailMsg.CRM_Past_Message_Id__c).add(emailMsg.Id);
                            // Added by Sadanand LCPS-794 till here
                            EmailMessage emailMessageObj  = new EmailMessage();
                            emailMessageObj.Id = emailMsg.CRM_Past_Message_Id__c;
                            emailMessageDelList.add(emailMessageObj);
                            emailMsg.CRM_Past_Message_Id__c = null;
                        }
                        for (ContentDocumentLink contentDocumentLinkObj : contentDocumentLinkList) {
                            // Added by Sadanand LCPS-794
                            if (oldEmailIdvsNewEmailIdListMap.containsKey(contentDocumentLinkObj.LinkedEntityId)) {
                                System.debug('insideFILEUPDATEONCASEEXECUTION5');
                                for (String emailMessageId : oldEmailIdvsNewEmailIdListMap.get(contentDocumentLinkObj.LinkedEntityId)) {
                                    ContentDocumentLink contentDocumentLinkObjRef = New ContentDocumentLink();
                                    contentDocumentLinkObjRef.LinkedEntityId = emailMessageId;
                                    contentDocumentLinkObjRef.ContentDocumentId = contentDocumentLinkObj.ContentDocumentId;
                                    contentDocumentLinkObjRef.shareType = CRM_Constants.VAR_CONTENTDOC_V_SHARETYPE;
                                    contentDocumentLinkObjRef.Visibility = CRM_Constants.VAR_INTERNALUSERS;
                                    contentDocumentLinkInsList.add(contentDocumentLinkObjRef);
                                }
                            }
                            // Added by Sadanand LCPS-794 till here
                        }       
                    }
                }
                if(emailMessageList.size() > 0){
                    UPDATE emailMessageList;
                }
                if(contentDocumentLinkInsList.size() > 0){
                    INSERT contentDocumentLinkInsList;
                }
                if(emailMessageDelList.size() > 0){
                    DELETE emailMessageDelList;
                }
            }
        }catch(exception ex){
            System.debug('--exception message--'+ex.getMessage()+'---line number---'+ex.getLineNumber());
        }
    }
}
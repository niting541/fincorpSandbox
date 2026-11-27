public without sharing class CRM_EmailMessageController {

    @AuraEnabled(cacheable=true)
    public static List<EmailMessage> getEmailsForCase(Id caseId) {
        return [
            SELECT Id,
                   Subject,
                   FromAddress,
                   ToAddress,
                   MessageDate,
                   CRM_GEN_AI_Email_Status__c
            FROM EmailMessage
            WHERE ParentId = :caseId
            ORDER BY MessageDate DESC
        ];
    }
}
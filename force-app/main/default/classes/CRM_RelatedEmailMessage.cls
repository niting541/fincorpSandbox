public with sharing class CRM_RelatedEmailMessage {

    @AuraEnabled(cacheable=true)
    public static List<EmailMessageWrapper> getEmailsByOpportunity(Id opportunityId) {
        if (opportunityId == null) {
            return new List<EmailMessageWrapper>();
        }

        List<EmailMessage> emails = [
            SELECT Id, Subject, FromAddress, ToAddress, MessageDate, Status
            FROM EmailMessage
            WHERE RelatedToId = :opportunityId
            ORDER BY MessageDate DESC
        ];

        // Map of possible Status values to readable labels
        Map<String, String> statusLabelMap = new Map<String, String>{
            '0' => 'New',
            '1' => 'Draft',
            '2' => 'Sending',
            '3' => 'Sent',
            '4' => 'Received',
            '5' => 'Recalled',
            '6' => 'Failed',
            '7' => 'Archived',

            // handle direct label storage too
            'New' => 'New',
            'Draft' => 'Draft',
            'Sending' => 'Sending',
            'Sent' => 'Sent',
            'Received' => 'Received',
            'Recalled' => 'Recalled',
            'Failed' => 'Failed',
            'Archived' => 'Archived'
        };

        List<EmailMessageWrapper> wrapped = new List<EmailMessageWrapper>();
        for (EmailMessage e : emails) {
            String label = statusLabelMap.containsKey(e.Status)
                ? statusLabelMap.get(e.Status)
                : e.Status; // fallback if label already readable

            wrapped.add(new EmailMessageWrapper(
                e.Id,
                e.Subject,
                e.MessageDate,
                label
            ));
        }
        return wrapped;
    }

    public class EmailMessageWrapper {
        @AuraEnabled public Id Id { get; set; }
        @AuraEnabled public String Subject { get; set; }
        @AuraEnabled public Datetime MessageDate { get; set; }
        @AuraEnabled public String StatusLabel { get; set; }

        public EmailMessageWrapper(Id Id, String Subject, Datetime MessageDate, String StatusLabel) {
            this.Id = Id;
            this.Subject = Subject;
            this.MessageDate = MessageDate;
            this.StatusLabel = StatusLabel;
        }
    }
}
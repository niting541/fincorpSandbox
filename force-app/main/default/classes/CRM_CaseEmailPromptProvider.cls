public with sharing class CRM_CaseEmailPromptProvider {

    // Case Number leke uske saare related EmailMessages combined text return karta hai.

    public class Request {
        @InvocableVariable(required=true label='Case Number')
        public String caseNumber;
    }

    public class Response {
        @InvocableVariable(label='Combined Email Text')
        public String emailText;
    }

    @InvocableMethod(
        label='Get Case Emails For Summary'
        description='Case Number leke uske saare related EmailMessages combined text return karta hai.'
    )
    public static List<Response> getEmails(List<Request> requests) {
        List<Response> responses = new List<Response>();
        for (Request req : requests) {
            Response res = new Response();
            res.emailText = buildEmailText(req.caseNumber);
            responses.add(res);
        }
        return responses;
    }

    private static String buildEmailText(String caseNumber) {
        if (String.isBlank(caseNumber)) {
            return 'No Case Number provided.';
        }
        List<Case> cases = [
            SELECT Id, CaseNumber FROM Case
            WHERE CaseNumber = :caseNumber LIMIT 1
        ];
        if (cases.isEmpty()) {
            return 'No Case found for Case Number: ' + caseNumber;
        }
        List<EmailMessage> emails = [
            SELECT Subject, TextBody, Incoming, CreatedDate
            FROM EmailMessage
            WHERE ParentId = :cases[0].Id
            ORDER BY CreatedDate ASC
        ];
        if (emails.isEmpty()) {
            return 'No emails found on Case ' + caseNumber;
        }
        String combined = '';
        for (EmailMessage em : emails) {
            String subj = em.Subject != null ? em.Subject : '(no subject)';
            String body = em.TextBody != null ? em.TextBody : '';
            String dir  = em.Incoming ? 'Incoming' : 'Outgoing';
            combined += '--- ' + dir + ' | ' + em.CreatedDate.format() + ' ---\n';
            combined += 'Subject: ' + subj + '\n' + body + '\n\n';
        }
        return combined;
    }
}
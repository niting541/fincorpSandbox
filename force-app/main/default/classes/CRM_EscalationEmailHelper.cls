public class CRM_EscalationEmailHelper {

    public static void processEscalationEmails() {

        Map<String, Object> fieldsToInsertIntLog ;
        Date today = Date.today();

        Map<Integer, CRM_Escalation_Email_Config__mdt> dayToConfig =
            new Map<Integer, CRM_Escalation_Email_Config__mdt>();

        for (CRM_Escalation_Email_Config__mdt cfg : [
            SELECT Escalation_Day__c,
                   Email_Subject__c,
                   Email_Body__c,
                   To_Email__c
            FROM CRM_Escalation_Email_Config__mdt
        ]) {
            dayToConfig.put(
                Integer.valueOf(cfg.Escalation_Day__c),
                cfg
            );
        }

        if (dayToConfig.isEmpty()) return;

        // Get Active Escalated Cases
        Map<Id, Case> casesById = new Map<Id, Case>([
            SELECT Id, CaseNumber, CRM_Escalation_TAT_Start_Date__c
            FROM Case
            WHERE CRM_Is_Escalation_Raised__c = TRUE
              AND CRM_Is_Escalation_Completed__c = FALSE
              AND CRM_Escalation_TAT_Start_Date__c != NULL
        ]);


        if (casesById.isEmpty()) return;

        // Find Cases with OPEN Escalation Tasks
        Set<Id> casesWithOpenTasks = new Set<Id>();

        String likeVal = CRM_Constants.VAR_Escalation_task + '%';
        for (AggregateResult ar : [
            SELECT CRM_CaseId__c, COUNT(Id) cnt
            FROM Departmental_Task__c
            WHERE Name like :likeVal
            AND CRM_Status__c != : CRM_Constants.VAR_CLOSED
            AND CRM_CaseId__c IN :casesById.keySet()
            GROUP BY CRM_CaseId__c
        ]) {
            casesWithOpenTasks.add((Id) ar.get(CRM_Constants.VAR_CRM_CaseId));
        }

        if (casesWithOpenTasks.isEmpty()) return;

        // Prepare Emails
        List<Messaging.SingleEmailMessage> emails =
            new List<Messaging.SingleEmailMessage>();

        List<Id> emailToCaseIds = new List<Id>();

        for (Case c : casesById.values() ) {

            // At least one escalation task must be open
            if (!casesWithOpenTasks.contains(c.Id)) {
                continue;
            }

            Integer daysSinceT =
                c.CRM_Escalation_TAT_Start_Date__c.daysBetween(today);
			
            // Trigger only on configured days
            if (!dayToConfig.containsKey(daysSinceT)) {
                continue;
            }

            CRM_Escalation_Email_Config__mdt cfg =
                dayToConfig.get(daysSinceT);

            Messaging.SingleEmailMessage mail =
                new Messaging.SingleEmailMessage();

            mail.setToAddresses(
                new String[] { cfg.To_Email__c }
            );

            mail.setSubject(
                cfg.Email_Subject__c +
                ' | ' + CRM_Constants.VAR_CAPCASE + ' ' + c.CaseNumber
            );

            mail.setPlainTextBody(
                cfg.Email_Body__c +
                '\n\n' + CRM_Constants.VAR_CASE_NUMBER_STRING + c.CaseNumber +
                '\n' + CRM_Constants.VAR_ESCALATION_DAY +'T+' + daysSinceT
            );
            
            mail.setWhatId(c.Id);

            emails.add(mail);
            emailToCaseIds.add(c.Id);
        }

        // Send Emails
        if (!emails.isEmpty() && !Test.isRunningTest()) {
            
            Messaging.SendEmailResult[] results = Messaging.sendEmail(emails);
            Integer i=0;
            for (Messaging.SendEmailResult r : results) {
                if (!r.isSuccess()){
                    for (Messaging.SendEmailError err : r.getErrors()) {
                        CRM_CalloutUtil.logIntegrationError(new Map<String, Object>{
                            CRM_Constants.VAR_CRM_FLOW_NAME   => CRM_Constants.VAR_ESCALATION_EMAIL_ERROR_NAME,
                            CRM_Constants.VAR_CRM_DESCRITPION => CRM_Constants.VAR_ESCALATION_EMAIL_ERROR_DESC + err.getMessage(),
                            CRM_Constants.VAR_CRM_CASE         => (emailToCaseIds[i] != null ? emailToCaseIds[i] : null)
                        });
                    }
                }
                i++;
            }
        }
    }
}
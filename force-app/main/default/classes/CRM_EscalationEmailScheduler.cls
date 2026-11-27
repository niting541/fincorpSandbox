global class CRM_EscalationEmailScheduler implements Schedulable {

    global void execute(SchedulableContext sc) {
        CRM_EscalationEmailHelper.processEscalationEmails();
    }
}
/**
 * On Call Log insert or when Opportunity + Call Tag are populated later (after update),
 * creates related document-generation Cases per matched tag and stamps Case lookups on the Call Log.
 * After update, template or Opportunity changes can insert a new Case; FY-only changes refresh dates on the linked Case.
 * Dispatches to {@code CRM_CallLogTriggerHandler} via {@code TriggerDispatcher} (same pattern as other CRM triggers).
 */
trigger CRM_CallLogTrigger on tdc_360CTI__Call_Log__c(after insert, after update) {
    TriggerDispatcher.run(new CRM_CallLogTriggerHandler(), Trigger.operationType);
}
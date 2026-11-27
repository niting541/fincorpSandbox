trigger CRM_ContentDocumentLink on ContentDocumentLink (before Insert, before Update, after Insert, after update){
    //TriggerDispatcher.Run(new CRM_ContentDocumentLinkTriggerHandler(), Trigger.operationType);
    //Disabling the above framework since this trigger is not bulkified as per salesforce article :https://help.salesforce.com/s/articleView?id=000384323&type=1
    
    if(trigger.isBefore && (trigger.isInsert || trigger.isUpdate)){
        CRM_ContentDocumentLinkTriggerExecution.filePermission(Trigger.new);
        //CRM_ContentDocumentLinkTriggerExecution.shareCheck(Trigger.new);
    }
    
    /*
     * Invoke Prompt Template on file attachment to record.
     * Modified Date : 2026-08-11
     */
    if (Trigger.isAfter && Trigger.isInsert) {

        /*
         * Legacy CRM_FileExtract pipeline - disabled pending review of the DocGenAI
         * framework below. The CRM_FileExtract_AI__c object and its classes remain in
         * place, simply unreferenced, so this can be re-enabled by uncommenting.
         */
        // CRM_ContentDocumentLinkTriggerExecution.processNewFiles(
        //     Trigger.new
        // );
        system.debug('Trigger called: ' + Trigger.new.size());
        system.debug('Trigger value: ' + Trigger.new);

        /*
         * Disabled - the AI extraction producer now runs from
         * CRM_ContentVersionTriggerHandler.AfterInsert instead.
         *
         * Email-to-Case inserts one ContentDocumentLink per attachment, so this fired 15 times
         * for a 15-file email at 3 SOQL each. Combined with the 43-55 queries the org's own email
         * automation spends first, that hit "Too many SOQL queries: 101" and rolled back the whole
         * transaction - losing the inbound email. ContentVersion is inserted in one bulk DML, so
         * the producer runs once regardless of attachment count.
         *
         * Re-enable this single line to revive the per-link path if needed.
         */
        //CRM_DocGenAIContentDocLinkHandler.onAfterInsert(Trigger.new);
    }
    
}
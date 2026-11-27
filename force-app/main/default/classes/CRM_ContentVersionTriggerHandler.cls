/*
Author : Birlasoft(Manjeet Srivastwa)    
Created On :29/03/2023
JIRA US : 
* @description  Trigger handler for the ContentVersion object.
*/
public class CRM_ContentVersionTriggerHandler implements ITriggerHandler {


    public static Boolean TriggerDisabled = false;
    /*****************************************************
     * Method Name: IsDisabled
     * Author     : 
     * Description: This method is used to disable trigger as per custom setting
     * Created Date: 25/04/2023
     * Related Component : 
     *****************************************************/
    public Boolean IsDisabled() {
        //String profileId = userinfo.getProfileId();
        //CRM_Trigger_Execution_Handler__c isDisabled = CRM_Trigger_Execution_Handler__c.getInstance(profileId);
        return false;
    }

    public void BeforeInsert(List < SObject > newItems) {

    }

    public void BeforeUpdate(Map < Id, SObject > newItems, Map < Id, SObject > oldItems) {

    }

    public void BeforeDelete(Map < Id, SObject > oldItems) {

    }

    public void AfterInsert(Map < Id, SObject > newItems) {
        CRM_File_Update_On_Case_Execution.updateParentOnEmailMessage(Trigger.New);//Added by Akash for LCPS 926
        if (!CRM_Constants.ISCONTENTVERTRIGGEREXECUTED) {
            CRM_ContentVersionTriggerExecution.handleContentVersionInsertion(Trigger.new);}
        CRM_ContentVersionTriggerExecution.handleContentVersionAfterInsertion(Trigger.new);
        //CRM_ContentVersionTriggerExecution.handleContentVersionInsertion(Trigger.new);

        /*
         * AI document extraction. Driven from here rather than from CRM_ContentDocumentLink
         * because ContentVersion is inserted in ONE bulk DML, whereas Email-to-Case inserts
         * ContentDocumentLinks one per attachment - which fired the producer 15 times for a
         * 15-file email and breached the 100-SOQL limit, rolling back the inbound email.
         */
        //CRM_DocGenAIContentDocLinkHandler.onContentVersionAfterInsert(Trigger.new);

        // DocGenAI batch path: creates Pending rows drained by CRM_DocGenAIBatchProcessor.
        // Savepoint taken after the files are inserted, so a rollback can only undo the run rows.
        // Guards the inbound email against a catchable failure here; a LimitException still kills
        // the transaction, which is why this is driven from ContentVersion and not from the link.
        Savepoint beforeDocGenAI = Database.setSavepoint();
        try {
            CRM_DocGenAIBatchProducer.onContentVersionAfterInsert(Trigger.new);
        } catch (Exception docGenAIError) {
            Database.rollback(beforeDocGenAI);
            // Logged after the rollback, or the rollback would discard the log row as well.
            CRM_DocGenAIBatchSupport.BatchLogger logger =
                new CRM_DocGenAIBatchSupport.BatchLogger();
            /*logger.addFailure(CRM_Constants.VAR_DOCGENAI_MSG_PRODUCER_SUPPRESSED
                + docGenAIError.getMessage());*/
            logger.flush();
        }
    }

    public void AfterUpdate(Map < Id, SObject > newItems, Map < Id, SObject > oldItems) {}

    public void AfterDelete(Map < Id, SObject > oldItems) {

    }

    public void AfterUndelete(Map < Id, SObject > oldItems) {

    }
}
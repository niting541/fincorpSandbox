/*
Class Name          :   CRM_EmailMessage_TriggerHandler
Created By          :   Birlasoft
Creation date       :   1/10/2023
Description         :    
Change details      :
*/
public class CRM_EmailMessage_TriggerHandler implements ITriggerHandler {
    public static Boolean TriggerDisabled = false;
    /*****************************************************
* Method Name: IsDisabled
* Author     : 
* Description: This method is used to disable trigger as per custom setting
* Created Date: 19/04/2023
* Related Component : 
*****************************************************/
    public Boolean IsDisabled() {
       String profileId = userinfo.getProfileId();
       CRM_Trigger_Execution_Handler__c isDisabled = CRM_Trigger_Execution_Handler__c.getInstance(profileId);
       return isDisabled.Value__c;
       }
    /*****************************************************
* Method Name: BeforeInsert
* Author     : 
* Description: This method is used to run on before insert trigger context
* Created Date: 19/04/2023
* Related Component : 
*****************************************************/
    public void BeforeInsert(List < SObject > newItems) {
        
        /*CRM_EmailMessageExecution.updateCaseToCompaintQueue(newItems);*/
        
        List<SObject> allowedEmails = new List<SObject>();

        for (EmailMessage em : (List<EmailMessage>) newItems) {
            if (em.DataArchiva_Read_Only_Data__c == null) {
                allowedEmails.add(em);
            }
        }

        newItems = allowedEmails;
        if (!newItems.isEmpty()) {
            CRM_EmailMessageExecution.updateCaseToCompaintQueue((List<EmailMessage>) newItems);
        }
        
    }
    /*****************************************************
* Method Name: BeforeUpdate
* Author     : 
* Description: This method is used to run on before update trigger context
* Created Date: 19/04/2023
* Related Component : 
*****************************************************/
    public void BeforeUpdate(Map < Id, SObject > newItems, Map < Id, SObject > oldItems) {
        
    }
    /*****************************************************
* Method Name: BeforeDelete
* Author     : 
* Description: This method is used to run on before delete trigger context
* Created Date: 19/04/2023
* Related Component : 
*****************************************************/
    public void BeforeDelete(Map < Id, SObject > oldItems) {
        CRM_EmailMessageExecution.emailMessageDeleteAllow(trigger.old); //Add by Sadanand for LCPS-309
    }    
    /*****************************************************
* Method Name: AfterInsert
* Author     : 
* Description: This method is used to run on after insert trigger context
* Created Date: 19/04/2023
* Related Component : 
*****************************************************/
    public void AfterInsert(Map < Id, SObject > newItems) {
        /*//CRM_EmailMessageExecution.updateCaseToCompaintQueue(trigger.new);
        CRM_EmailMessageExecution.assignDefaultFileOwner(Trigger.new);
       // CRM_EmailCaseRoutingHandler.handleEmailCaseRouting((List<EmailMessage>) newItems.values());
        // Consolidate mixed insurance + other-department Email-to-Case onto the Insurance case.
        CRM_InsuranceEmailConsolidation.consolidate((List<EmailMessage>) newItems.values());*/
        
        Map<Id, EmailMessage> allowedEmails = new Map<Id, EmailMessage>();
        for (EmailMessage em : (List<EmailMessage>) newItems.values()) {
            if (em.DataArchiva_Read_Only_Data__c == null) {
                allowedEmails.put(em.Id, em);
            }
        }

        newItems = allowedEmails;
        if (!newItems.isEmpty()) {
            CRM_EmailMessageExecution.assignDefaultFileOwner((List<EmailMessage>) newItems.values());
           // CRM_EmailCaseRoutingHandler.handleEmailCaseRouting((List<EmailMessage>) newItems.values());
            // Consolidate mixed insurance + other-department Email-to-Case onto the Insurance case.
            //CRM_InsuranceEmailConsolidation.consolidate((List<EmailMessage>) newItems.values());
            // Runs AFTER consolidate (same after-insert context) so any insurance-mixed duplicate cases are
        	// already deleted; flags only the surviving cases so their acknowledgment email can fire.
            CRM_EmailMessageExecution.markCasesAckReady((List<EmailMessage>) newItems.values());
        }
    }
    /*****************************************************
* Method Name: AfterUpdate
* Author     : 
* Description: This method is used to run on after update trigger context
* Created Date: 19/04/2023
* Related Component : 
*****************************************************/
    public void AfterUpdate(Map < Id, SObject > newItems, Map < Id, SObject > oldItems) {
    }
    /*****************************************************
* Method Name: AfterDelete
* Author     : 
* Description: This method is used to run on after delete trigger context
* Created Date: 19/04/2023
* Related Component : 
*****************************************************/
    public void AfterDelete(Map < Id, SObject > oldItems) {
        
    }
    /*****************************************************
* Method Name: AfterUndelete
* Author     : 
* Description: This method is used to run on after undelete trigger context
* Created Date: 19/04/2023
* Related Component : 
*****************************************************/
    public void AfterUndelete(Map < Id, SObject > oldItems) {
        
    }
    
    /*****************************************************
    * Method Name: emailMessageDeleteAllow
    * Author     :  Sadanand Sharma
    * Description: This method is used delete the email message record for certine critera 
    * Created Date: 09/011/2023
    * Related Component : for LCPS-259
    *****************************************************/
    //Commented by Sadanand for LCPS-309
   /* public static void emailMessageDeleteAllow(list <EmailMessage> newEmailMessageList) {
        CRM_EmailMessageExecution.emailMessageDeleteAllow(trigger.old);
    }*/
}
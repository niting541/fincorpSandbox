/*
Class Name    		:	CRM_Departmental_Task_TriggerHandler
Created By    		:	Birlasoft
Creation date 		:	1/10/2023
Description   		: 	 
Change details		:
*/
public class CRM_Departmental_Task_TriggerHandler implements ITriggerHandler {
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
        
         /*CRM_Departmental_TaskTriggerExecution.setApproversOnTask(Trigger.new);
        CRM_Utility.populateFirstDataArchivaValue(newItems);*/
        
        List<SObject> allowedTasks = new List<SObject>();

        for (Departmental_Task__c t : (List<Departmental_Task__c>) newItems) {
            if (t.DataArchiva_Read_Only_Data__c == null) {
                allowedTasks.add(t);
            }
        }

        newItems = allowedTasks;
        if (!newItems.isEmpty()) {
            CRM_Departmental_TaskTriggerExecution.setApproversOnTask((List<Departmental_Task__c>) newItems);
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
        CRM_Departmental_TaskTriggerExecution.validateUsedCarRecord(Trigger.new);
        CRM_Departmental_TaskTriggerExecution.updateTaskClosedDate((List<Departmental_Task__c>) Trigger.new,(Map<Id, Departmental_Task__c>) Trigger.oldMap);
        
    }
    /*****************************************************
* Method Name: BeforeDelete
* Author     : 
* Description: This method is used to run on before delete trigger context
* Created Date: 19/04/2023
* Related Component : 
*****************************************************/
    public void BeforeDelete(Map < Id, SObject > oldItems) {
        //CRM_Departmental_TaskTriggerExecution.setApproversOnTask(Trigger.new);
    }
    /*****************************************************
* Method Name: AfterInsert
* Author     : 
* Description: This method is used to run on after insert trigger context
* Created Date: 19/04/2023
* Related Component : 
*****************************************************/
    public void AfterInsert(Map < Id, SObject > newItems) {
       /*CRM_Departmental_TaskTriggerExecution.docGen(Trigger.new, Null,trigger.isInsert);
		CRM_Departmental_TaskTriggerExecution.handleRetailContactUpdate(Trigger.new);                        
        CRM_Departmental_TaskTriggerExecution.handleAddressUpdate((Departmental_Task__c[]) newItems.values(), null);*/
        
        Map<Id, Departmental_Task__c> allowedTasks = new Map<Id, Departmental_Task__c>();
        for (Departmental_Task__c t : (List<Departmental_Task__c>) newItems.values()) {
            if (t.DataArchiva_Read_Only_Data__c == null) {
                allowedTasks.put(t.Id, t);
            }
        }

        newItems = allowedTasks;
        if (!newItems.isEmpty()) {
           // CRM_Departmental_TaskTriggerExecution.taskpendingafterinsert((List<Departmental_Task__c>) newItems.values());//Added by pavan LCPS-1113
            CRM_Departmental_TaskTriggerExecution.docGen((List<Departmental_Task__c>) newItems.values(), Null, trigger.isInsert);
            CRM_Departmental_TaskTriggerExecution.taskpendingafterinsert((List<Departmental_Task__c>) newItems.values());//Added by pavan LCPS-1113
            CRM_Departmental_TaskTriggerExecution.handleRetailContactUpdate((List<Departmental_Task__c>) newItems.values());                        
            CRM_Departmental_TaskTriggerExecution.handleAddressUpdate((Departmental_Task__c[]) newItems.values(), null);       // Added by Sadanand LCPS-731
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
        CRM_Departmental_TaskTriggerExecution.taskpendingafterupdate((List<Departmental_Task__c>) newItems.values(),(Map<Id, Departmental_Task__c>) oldItems);//Added by pavan LCPS-1113
        CRM_Departmental_TaskTriggerExecution.handleAddressUpdate((Departmental_Task__c[]) newItems.values(), (Map < Id, Departmental_Task__c > ) oldItems);
        CRM_Departmental_TaskTriggerExecution.emailSmsSend((Departmental_Task__c[]) newItems.values(), (Map < Id, Departmental_Task__c > ) oldItems);
        CRM_Departmental_TaskTriggerExecution.handlePddApproval((Departmental_Task__c[]) newItems.values(), (Map < Id, Departmental_Task__c > ) oldItems);
        CRM_LoanclosureTask_Controller.callTaskQueueable((Departmental_Task__c[])newItems.values(),(Map < Id, Departmental_Task__c > ) oldItems);               
    	CRM_Departmental_TaskTriggerExecution.docGen(Trigger.new, (Map < Id, Departmental_Task__c > ) oldItems,trigger.isInsert);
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
}
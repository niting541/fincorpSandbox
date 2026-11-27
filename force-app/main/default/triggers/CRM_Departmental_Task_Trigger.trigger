/*****************************************************
 * Class Name: CRM_Departmental_Task_Trigger
 * Author     : 
 * Description: This trigger is used for department task
 * Created Date: 14/02/2023  
 * Related Component : 
 *****************************************************/
trigger CRM_Departmental_Task_Trigger on Departmental_Task__c(after update, after insert, before Insert,before update) {
    // Call the trigger dispatcher and pass it an instance of the CaseTriggerHandler and Trigger.opperationType
    TriggerDispatcher.Run(new CRM_Departmental_Task_TriggerHandler(), Trigger.operationType);
}
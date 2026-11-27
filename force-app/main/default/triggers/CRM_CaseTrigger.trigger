/*
Author : Hritik Bhardwaj /Ritesh Jaiswal    
Created On :25/01/2023
JIRA US : EC20-174 & EC20-149
Dependent Test Class : CRM_CaseTrigger_Helper_Test
@description  Example trigger for the Account object.
Note that the trigger implements all events, and just contains a single line of code to call the TriggerDispatcher.
*/
trigger CRM_CaseTrigger on Case(before insert, before update, after update,after insert,after delete, before delete) {
    // Call the trigger dispatcher and pass it an instance of the CaseTriggerHandler and Trigger.opperationType
    TriggerDispatcher.Run(new CRM_CaseTriggerHandler(), Trigger.operationType);
    system.debug('trigger.new--->'+trigger.new);
}
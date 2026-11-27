/*
    Author : Birlasoft(Manjeet Srivastwa)   
    Created On : 29/03/2023
    JIRA US : 
    Dependent Test Class : 
    @description   Trigger for the ContentVersion object.
    Note that the trigger implements all events, and just contains a single line of code to call the TriggerDispatcher.
    */

trigger CRM_ContentVersionTrigger on ContentVersion (before insert, after insert,before update, after update) {
    TriggerDispatcher.bypassUserSOQL = true;
    TriggerDispatcher.Run(new CRM_ContentVersionTriggerHandler(), Trigger.operationType);    
}
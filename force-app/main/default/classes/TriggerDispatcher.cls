/**
Author : Hritik Bhardwaj /Ritesh Jaiswal    
Created On :25/01/2023
JIRA US : EC20-174 & EC20-149
@description  This class runs the appropriate methods on the trigger 
handler based on the current trigger context.
*/
public class TriggerDispatcher {
    public static Boolean bypassUserSOQL = false;//This variable added to bypass user SOQL for contentVersion since salesforce doesnt run this in bulkfied manner
    
    public static void Run(ITriggerHandler handler, System.TriggerOperation triggerEvent) {
        Boolean disableTrigger = false;
        system.debug('bypassUserSOQL'+bypassUserSOQL);
        //Passign boolean flag from ContentVersion Trigger to bypass SOQL.
        if(bypassUserSOQL){
        	disableTrigger = false;	    
        }else{
        	disableTrigger = [Select CRM_Disable_Trigger__c From User Where Id = :UserInfo.getUserId()][0].CRM_Disable_Trigger__c;    
        }
        system.debug('disableTrigger'+disableTrigger);
        
        // Check to see if the trigger has been disabled. If it has, return
        if (handler.IsDisabled() || disableTrigger)
            return;

        // Detect the current trigger context and fire the relevant methods on the trigger handler:
        switch on triggerEvent {
            when BEFORE_INSERT {
                handler.BeforeInsert(trigger.new);
            }
            when BEFORE_UPDATE {
                handler.BeforeUpdate(trigger.newMap, trigger.oldMap);
            }
            when BEFORE_DELETE {
                handler.BeforeDelete(trigger.oldMap);
            }
            when AFTER_INSERT {
                handler.AfterInsert(Trigger.newMap);
            }
            when AFTER_UPDATE {
                handler.AfterUpdate(trigger.newMap, trigger.oldMap);
            }
            when AFTER_DELETE {
                handler.AfterDelete(trigger.oldMap);
            }
            when AFTER_UNDELETE {
                handler.AfterUndelete(trigger.oldMap);
            }
        }
    }
}
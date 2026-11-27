/*
Class Name    		:	CRM_CalloutQueueable
Created By    		:	Birlasoft
Creation date 		:	24/05/2023
Description   		:   This class is used to call PDD update api
Change details		:
*/
public class CRM_CalloutQueueable implements Queueable, Database.AllowsCallouts{
    public Set<Id> taskSet ; 
    public String actionName;
   
    public CRM_CalloutQueueable(Set<Id> taskSet, String actionName){
        this.taskSet = taskSet;
        this.actionName = actionName;
    }
    public CRM_CalloutQueueable(Set<Id> taskSet){
        this.taskSet = taskSet;
    }
    public void execute(QueueableContext context) {
        //Pdd update callout queuable, Added by Gagan
        if(!String.isEmpty(actionName) && actionName == CRM_Constants.VAR_PDDUPDATE){
            CRM_Departmental_TaskTriggerExecution.generateJSON(taskSet, actionName);
            actionName = '';
        }
    }
}
/*
Class Name    		:	CRM_DocGenCalloutQueueable
Created By    		:	Birlasoft(Rajesh)
Creation date 		:	22/05/2023
Description   		:   This Queueable class is used for queue the enqueueJob for the document generation process
Change details		:
*/
public class CRM_DocGenCalloutQueueable implements Queueable, Database.AllowsCallouts{
	public Set<Id> taskSet; 
    public Integer totRecCount; 
    public List<Departmental_Task__c> totProceedList; 
   
    //Constructor
    public CRM_DocGenCalloutQueueable(Set<Id> taskSet, List<Departmental_Task__c> totProceedList, Integer totRecCount){
        this.taskSet = taskSet;
        this.totProceedList = totProceedList;
        this.totRecCount = totRecCount;
    }
    public void execute(QueueableContext context) {        
 	   //CRM_DocGenCtrl.docGenCallAPI(taskSet, totRecCount, totProceedList);
 	    System.debug('DocGen queueable started. Job Id: ' + context.getJobId()
        + ' | taskSet size: ' + taskSet?.size()
        + ' | totRecCount: ' + totRecCount);
    try {
        CRM_DocGenCtrl.docGenCallAPI(taskSet, totRecCount, totProceedList);
    } catch (Exception e) {
        System.debug(LoggingLevel.ERROR, 'DocGen queueable failed: ' + e.getMessage()
            + ' | line: ' + e.getLineNumber()
            + ' | stack: ' + e.getStackTraceString());
    }
}
}
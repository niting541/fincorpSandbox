/*
Class Name    		:	CRM_ContactAPIQueueable
Created By    		:	Birlasoft
Creation date 		:	23/08/2023
Description   		:   This class is used to call ContactUpdate API 
Change details		:
*/
public class CRM_ContactAPIQueueable implements Queueable, Database.AllowsCallouts{
    public string depRecord ; 
    public string requestBody;
    public String actionName;
   
    public CRM_ContactAPIQueueable(String depRecord, String requestBody, String actionName){
        this.depRecord = depRecord;
        this.requestBody = requestBody;
        this.actionName = actionName;
    }
    public void execute(QueueableContext context) {
        //ContactAPI update callout queuable, Added by Manjeet
        if(!String.isEmpty(actionName) && actionName == System.Label.CRM_ContactUpdate){
            system.debug('Calling Contact Update API');
            CRM_AsyncFutureHandler.contactUpdateAPI(depRecord,requestBody,actionName);
        }
    }
}
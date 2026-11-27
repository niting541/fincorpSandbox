public class CRM_LoanclosureTask_Queueable implements Queueable, Database.AllowsCallouts{
	public List<Departmental_Task__c> depTaskList ; 
    public List<Departmental_Task__c> totProceedList;
    public Boolean isSchedulable = false;
   
    //Constructor
    public CRM_LoanclosureTask_Queueable(List<Departmental_Task__c> depTaskList,  List<Departmental_Task__c> totProceedList,Boolean isSchedulable){
        this.depTaskList = depTaskList;
        this.totProceedList = totProceedList;
        this.isSchedulable = isSchedulable;
    }
    public void execute(QueueableContext context) {        
 		List<Departmental_Task__c> depTskListTemp =[SELECT Id,Name,CRM_Status__c FROM Departmental_Task__c WHERE Id IN:depTaskList AND Name =: CRM_Constants.VAR_DEPT_LOAN_CLOSURE_TASK AND (CRM_Status__c !=: CRM_Constants.VAR_CLOSED OR CRM_Status__c !=: CRM_Constants.VAR_CASE_COMPLETED)  LIMIT 50]; 
        if(depTskListTemp.size()>0){
        List<Id> depTskIds = new List<Id>();
        for(Departmental_Task__c depTask: depTskListTemp){
            totProceedList.add(depTask);
        }
        CRM_LoanclosureTask_Controller.closeLoanClosureTasks(depTskListTemp,isSchedulable);
        
        List<Departmental_Task__c> taskRecordTemp = [SELECT Id FROM Departmental_Task__c 
                                                    WHERE Id IN: depTaskList AND Id NOT IN: totProceedList];
        if(taskRecordTemp.size() > 0){
            System.enqueueJob(new CRM_LoanclosureTask_Queueable(taskRecordTemp, totProceedList,isSchedulable));
        }
    }
    }
}
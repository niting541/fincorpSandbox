public class CRM_ForeclosureTaskQueueable implements Queueable, Database.AllowsCallouts {

    private Set<Id> caseIds;

    public CRM_ForeclosureTaskQueueable(Set<Id> caseIds) {
        this.caseIds = caseIds;
    }

    public void execute(QueueableContext context) {

        List<Case> cases = [
            SELECT Id, CRM_App_Id__c, CRM_Sub_Query_Descriptions__c, CRM_Query_Descriptions__c,CRM_App_Id__r.CRM_Product__c, CRM_App_Id__r.CRM_Disbursal_Date__c, Status, CRM_Query_Type__c,CRM_Mode_Of_Delivery__c, Origin,CRM_App_Id__r.CRM_LMS_ApplicationId__c,AccountId,CRM_App_Id__r.CRM_LAN_Loan_Account_No__c,CRM_Case_Action__c,CRM_Solution_Details__c,CRM_Auto_Closure__c FROM Case
            WHERE Id IN :caseIds
        ];

        CRM_FCTaskCreationCtrl.processCases(cases);
    }
}
public without sharing class CRM_PendingWithController {

    // Used by Case Before Insert / Before Update.
    // No Case DML is required here.
    public static void setPendingWith(List<Case> caseList) {

        Set<Id> workingCaseIds = new Set<Id>();

        for (Case cs : caseList) {
            if (cs.Id != null &&
                cs.Status == CRM_Constants.VAR_CASE_STATUS_WORKING && cs.Account.RecordType.name == CRM_Constants.VAR_RETAIL_VALUE) {
                workingCaseIds.add(cs.Id);
            }
        }

        // Get the latest open task for each Working Case.
        Map<Id, Departmental_Task__c> latestTaskByCase = new Map<Id, Departmental_Task__c>();

        if (!workingCaseIds.isEmpty()) {
            for (Departmental_Task__c task : [SELECT Id, Name, CRM_CaseId__c,CRM_CaseId__r.Account.RecordType.Name FROM Departmental_Task__c WHERE CRM_CaseId__c IN :workingCaseIds AND CRM_Status__c = :CRM_Constants.VAR_TASK_STATUS_OPEN ORDER BY CreatedDate DESC, Id DESC]) {
                if (!latestTaskByCase.containsKey(task.CRM_CaseId__c)) {
                    latestTaskByCase.put(task.CRM_CaseId__c, task);
                }
            }
        }

        // Get Custom Metadata mapping for the latest task names.
        Set<String> taskNames = new Set<String>();

        for (Departmental_Task__c task : latestTaskByCase.values()) {
            taskNames.add(task.Name);
        }

        Map<String, String> pendingWithByTaskName = new Map<String, String>();

        if (!taskNames.isEmpty()) {
            for (Departmental_Task_Pending_With__mdt config : [SELECT Task_Name__c, Pending_With__c
                FROM Departmental_Task_Pending_With__mdt WHERE Task_Name__c IN :taskNames]) {
                pendingWithByTaskName.put(config.Task_Name__c,config.Pending_With__c);
            }
        }

        // Assign the field directly. No update statement here.
        for (Case cs : caseList) {

            if (cs.Status == CRM_Constants.VAR_Customer_Pending) {
                cs.CRM_Pending_With__c = CRM_GenerateDoc_Constants.PENDING_CUSTOMER;

            } else if (
                cs.Status == CRM_Constants.VAR_CASE_STATUS_WORKING
            ) {
                if (latestTaskByCase.containsKey(cs.Id)) {
                    String pendingValue = pendingWithByTaskName.get(latestTaskByCase.get(cs.Id).Name);

                    cs.CRM_Pending_With__c = String.isBlank(pendingValue) ? CRM_GenerateDoc_Constants.PENDING_DTASK: pendingValue;

                } else {
                    cs.CRM_Pending_With__c = CRM_GenerateDoc_Constants.PENDING_CSTEAM;
                }

            } else {
                cs.CRM_Pending_With__c = null;
            }
        }
    }

    // Used when a Departmental Task changes.
    // This is cross-object DML: Task -> Case.
    public static void updatePendingWithFromTask(Set<Id> caseIds) {

        if (caseIds == null || caseIds.isEmpty()) {
            return;
        }

        List<Case> caseList = [SELECT Id, Status, CRM_Pending_With__c,Account.RecordType.name FROM Case WHERE Id IN :caseIds AND Account.RecordType.name =:CRM_Constants.VAR_RETAIL_VALUE];

        if (caseList.isEmpty()) {
            return;
        }

        Map<Id, String> oldValues = new Map<Id, String>();

        for (Case cs : caseList) {
            oldValues.put(cs.Id, cs.CRM_Pending_With__c);
        }

        setPendingWith(caseList);

        List<Case> casesToUpdate = new List<Case>();

        for (Case cs : caseList) {
            if (oldValues.get(cs.Id) != cs.CRM_Pending_With__c) {
                casesToUpdate.add(cs);
            }
        }

        if (!casesToUpdate.isEmpty()) {
            Database.update(casesToUpdate, true, AccessLevel.SYSTEM_MODE);
        }
    }
}
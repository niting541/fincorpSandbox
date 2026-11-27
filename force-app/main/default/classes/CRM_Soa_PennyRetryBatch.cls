global class CRM_Soa_PennyRetryBatch
    implements Database.Batchable<SObject>, Database.AllowsCallouts {

    global Database.QueryLocator start(Database.BatchableContext bc) {

        return Database.getQueryLocator([
            SELECT Id,CRM_App_Id__r.CRM_LMS_ApplicationId__c,CRM_App_Id__r.CRM_Disbursal_Date__c FROM Case
            WHERE CRM_Sub_Query_Descriptions__c =:CRM_Constants.VAR_PRC_REFUND and Status =:CRM_Constants.VAR_CASE_STATUS_WORKING and CRM_Digi_KYC_URL__c=null
            ORDER BY CreatedDate DESC limit 50000
        ]);
    }

    global void execute(Database.BatchableContext bc, List<Case> scope) {
      map<id,Opportunity> oppToUpdate = new Map<Id,Opportunity>();
        for (Case c : scope) {
            system.debug('batchcase '+c);
            if (c.CRM_App_Id__r == null || String.isBlank(c.CRM_App_Id__r.CRM_LMS_ApplicationId__c) || c.CRM_App_Id__r.CRM_Disbursal_Date__c == null) {
                continue;
            }

            String loanId  = c.CRM_App_Id__c;
            String startDt = formatDate(c.CRM_App_Id__r.CRM_Disbursal_Date__c);
            String endDt   = formatDate(Date.today());

            try {
                Opportunity opp = CRM_SoaPreivewForLoanCtrl.generateSOAFromLoanIdBulk(loanId,startDt,endDt);
                if (opp != null && opp.Id != null) {
                    oppToUpdate.put(opp.Id, opp);
                }
                system.debug('soabatchcase ');
            } catch (Exception e) {
                // Intentionally ignored
                // Next batch run will retry
            }
        }
        if(!oppToUpdate.isEmpty() && oppToUpdate.size()>0){
            Update oppToUpdate.values();
        }
    }

    global void finish(Database.BatchableContext bc) {
        // Nothing required
    }

    private static String formatDate(Date d) {
    Datetime dt = Datetime.newInstance(d, Time.newInstance(0, 0, 0, 0));
    return dt.format('yyyy-MM-dd');
}
}
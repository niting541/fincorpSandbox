public with sharing class CRM_REKYCSendSmsQueueable implements Queueable, Database.AllowsCallouts {
    private set<Id> accountIds;

    public CRM_REKYCSendSmsQueueable(set<Id> accountIds) {
        this.accountIds = accountIds;
    }

    public void execute(QueueableContext ctx) {
        if (accountIds == null || accountIds.isEmpty()) return;

        String loanIdToStore = '';
        try {
            List<Account> accounts = [
                SELECT Id, Phone, PersonContactId
                FROM Account
                WHERE Id IN :accountIds
            ];

            List<Opportunity> opps = [
                SELECT Id, AccountId, CRM_LAN_Loan_Account_No__c
                FROM Opportunity
                WHERE AccountId IN :accountIds
                  AND CRM_Loan_Status__c = :CRM_Constants.VAR_LOAN_STATUS_ACTIVE
            ];
            Map<Id, Opportunity> accToLoan = new Map<Id, Opportunity>();
            for (Opportunity o : opps) {
                if (!accToLoan.containsKey(o.AccountId)) accToLoan.put(o.AccountId, o);
            }

            tdc_tsw__Message_Template__c smsTsw = [
                SELECT Id FROM tdc_tsw__Message_Template__c WHERE Name = 'Send SMS for Re-KYC Update' LIMIT 1
            ];

            List<tdc_tsw__Scheduled_Sms__c> smsList = new List<tdc_tsw__Scheduled_Sms__c>();
            for (Account acc : accounts) {
                Opportunity opp = accToLoan.get(acc.Id);
                if (opp == null || acc.Phone == null) continue;
                loanIdToStore = opp.Id;

                tdc_tsw__Scheduled_Sms__c sms = new tdc_tsw__Scheduled_Sms__c();
                sms.Name = opp.Id;
                sms.tdc_tsw__Channel__c = CRM_Constants.VAR_SMS;
                sms.tdc_tsw__Phone_Api__c = acc.Phone;
                sms.tdc_tsw__Related_Object_Id__c = opp.Id;
                sms.tdc_tsw__SMS_Template__c = smsTsw.Id;
                sms.tdc_tsw__Sender_Number__c = CRM_Constants.VAR_SMS_SENDER_NUMBER;
                sms.tdc_tsw__Scheduled_Time__c = System.now();
                smsList.add(sms);
            }
            if (!smsList.isEmpty()) insert smsList;
        } catch (Exception ex) {
            Map<String, Object> fieldsToInsertIntLog = new Map<String, Object>{
                CRM_Constants.VAR_CRM_FLOW_NAME   => CRM_Constants.VAR_REKYC_BATCH_SMS,
                CRM_Constants.VAR_CRM_DESCRITPION => CRM_Constants.VAR_ERROR_DESCRIPTION + '::' + ex.getMessage()
            };
            if (String.isNotBlank(loanIdToStore)) {
                fieldsToInsertIntLog.put(CRM_Constants.VAR_LOANAPP, loanIdToStore);
            }
            CRM_CalloutUtil.logIntegrationError(fieldsToInsertIntLog);
        }
    }
}
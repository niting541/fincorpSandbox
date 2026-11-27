global class CRM_REKYCBatch implements Schedulable, Database.Batchable<sObject>, Database.Stateful, Database.AllowsCallouts {

    private Set<Date> targetDates;
    private Id retailRecordTypeId;

    private Integer totalBulkEmailsSent = 0;
    private static final Integer MAX_BULK_EMAILS = Integer.valueOf(label.CRM_Mass_Email_Max);

    public CRM_REKYCBatch() {
        retailRecordTypeId = Schema.SObjectType.Account.getRecordTypeInfosByName()
                                .get('Retail').getRecordTypeId();

        List<Integer> offsets = new List<Integer>();
        for (String s : System.Label.CRM_Rekyc_Offset.split(',')) {
            if (!String.isBlank(s)) offsets.add(Integer.valueOf(s.trim()));
        }

        targetDates = new Set<Date>();
        for (Integer off : offsets) {
            targetDates.add(Date.today().addMonths(off));
        }
    }

    // Returns the last day of the month that the given date falls in
    private static Date lastDayOfMonth(Date d) {
        return Date.newInstance(d.year(), d.month(), 1).addMonths(1).addDays(-1);
    }

    private static Date effectiveTriggerDate(Date dueDate, Date anchorDate) {
        Integer dueDayOfMonth   = dueDate.day();
        Date    lastOfAnchor    = lastDayOfMonth(anchorDate);
        Integer effectiveDay    = Math.min(dueDayOfMonth, lastOfAnchor.day());
        return Date.newInstance(anchorDate.year(), anchorDate.month(), effectiveDay);
    }

    global Database.QueryLocator start(Database.BatchableContext BC) {
        Date minDate = null;
        Date maxDate = null;
        for (Date d : targetDates) {
            Date monthStart = Date.newInstance(d.year(), d.month(), 1);
            Date monthEnd   = lastDayOfMonth(d);
            if (minDate == null || monthStart < minDate) minDate = monthStart;
            if (maxDate == null || monthEnd   > maxDate) maxDate = monthEnd;
        }

        // Read comma-separated Opportunity Names from Custom Label
        /*Set<String> excludedOpportunityNames = new Set<String>();
        if (!String.isBlank(System.Label.CRM_Excluded_Opportunity_Names_Rekyc)) {
            for (String name : System.Label.CRM_Excluded_Opportunity_Names_Rekyc.split(',')) {
                excludedOpportunityNames.add(name.trim());
            }
        }*/
        return Database.getQueryLocator([
            SELECT Id,
                AccountId,
                CRM_Disbursal_Date__c,
                CRM_LAN_Loan_Account_No__c,
                Account.Id,
                Account.OwnerId,
                Account.Name,
                Account.PersonEmail,
                Account.Phone,
                Account.PersonContactId,
                Account.PersonEmailBouncedReason,
                Account.CRM_ReKYC_Disbursal_Date__c,
                Account.CRM_ReKYC_Due_Date__c,
                Account.CRM_Residential_Address_Line_1__c,
                Account.CRM_Residential_Address_Line_2__c,
                Account.CRM_Residential_Address_Line_3__c,
                Account.CRM_Residential_Address_Line_4__c,
                Account.CRM_Is_Office_Address_Mailing__c,
                Account.CRM_Is_Permanent_Address_Mailing__c,
                Account.CRM_Is_Residential_Address_Mailing__c
            FROM Opportunity
            WHERE CRM_Disbursal_Date__c != NULL
              AND CRM_Loan_Status__c = :CRM_Constants.VAR_LOAN_STATUS_ACTIVE
              AND Account.RecordTypeId = :retailRecordTypeId
              AND (
                    Account.CRM_ReKYC_Disbursal_Date__c = NULL
                    OR (
                        Account.CRM_ReKYC_Due_Date__c != NULL
                        AND Account.CRM_ReKYC_Due_Date__c >= :minDate
                        AND Account.CRM_ReKYC_Due_Date__c <= :maxDate
                    )
              )
              AND CRM_Product__c != :CRM_Constants.VAR_MBL
				AND CRM_Exclude_For_Rekyc__c = false
            AND Id = '006C400000BbyWtIAJ'
              //AND Name NOT IN :excludedOpportunityNames
        ]);
    }

    private Boolean isTriggerToday(Date dueDate) {
        Date today = Date.today();
        for (Date anchor : targetDates) {
            Date effective = effectiveTriggerDate(dueDate, anchor);
            if (effective == today) return true;
        }
        return false;
    }

    global void execute(Database.BatchableContext BC, List<Opportunity> scope) {
        if (scope.isEmpty()) return;

        Set<Id>          accIdsWithoutRekyc = new Set<Id>();
        Map<Id, Account> mapOfIdToAccount   = new Map<Id, Account>();

        for (Opportunity opp : scope) {
            Account acc = opp.Account;
            if (acc == null) continue;

            Integer trueCount = 0;
            if (acc.CRM_Is_Office_Address_Mailing__c)      trueCount++;
            if (acc.CRM_Is_Permanent_Address_Mailing__c)   trueCount++;
            if (acc.CRM_Is_Residential_Address_Mailing__c) trueCount++;
            if (trueCount != 1) continue;

            if (acc.CRM_ReKYC_Disbursal_Date__c == null) {
                accIdsWithoutRekyc.add(acc.Id);
            } else {
                if (acc.CRM_ReKYC_Due_Date__c != null
                        && isTriggerToday(acc.CRM_ReKYC_Due_Date__c)) {
                    mapOfIdToAccount.put(acc.Id, acc);
                }
            }
        }

        if (!accIdsWithoutRekyc.isEmpty()) {
            List<Opportunity> opps = [
                SELECT Id, CRM_Disbursal_Date__c, AccountId
                FROM Opportunity
                WHERE CRM_Disbursal_Date__c != null
                  AND AccountId != null
                  AND AccountId IN :accIdsWithoutRekyc
                  AND CRM_Loan_Status__c = :CRM_Constants.VAR_LOAN_STATUS_ACTIVE
                  AND CRM_Product__c != :CRM_Constants.VAR_MBL
                ORDER BY AccountId, CRM_Disbursal_Date__c DESC
            ];

            Map<Id, Account> mapOfAccountToUpdate = new Map<Id, Account>();
            for (Opportunity opp : opps) {
                if (!mapOfAccountToUpdate.containsKey(opp.AccountId)) {
                    Account acc = new Account(Id = opp.AccountId);
                    acc.CRM_ReKYC_Disbursal_Date__c = opp.CRM_Disbursal_Date__c;
                    mapOfAccountToUpdate.put(opp.AccountId, acc);
                }
            }

            if (!mapOfAccountToUpdate.values().isEmpty()) {
                update mapOfAccountToUpdate.values();
            }

            // Re-query updated accounts and apply the same isTriggerToday check
            List<Account> accountsWithTargetDates = [
                SELECT Id, OwnerId, Name, PersonEmail, Phone,
                       CRM_ReKYC_Disbursal_Date__c, CRM_ReKYC_Due_Date__c,
                       CRM_Residential_Address_Line_1__c,
                       CRM_Residential_Address_Line_2__c,
                       CRM_Residential_Address_Line_3__c,
                       CRM_Residential_Address_Line_4__c,
                       CRM_Is_Office_Address_Mailing__c,
                       CRM_Is_Permanent_Address_Mailing__c,
                       CRM_Is_Residential_Address_Mailing__c,
                       PersonContactId,
                       PersonEmailBouncedReason
                FROM Account
                WHERE Id IN :mapOfAccountToUpdate.keySet()
                  AND CRM_ReKYC_Due_Date__c != NULL
            ];

            for (Account a : accountsWithTargetDates) {
                // Same effective-date rule applied to newly stamped accounts
                if (!mapOfIdToAccount.containsKey(a.Id)
                        && isTriggerToday(a.CRM_ReKYC_Due_Date__c)) {
                    mapOfIdToAccount.put(a.Id, a);
                }
            }
        }

        if (!mapOfIdToAccount.isEmpty()) {
            List<Opportunity> opps = [
                SELECT Id, AccountId,
                       Account.CRM_Rekyc_Change_Type__c,
                       Account.CRM_Rekyc_Change_Type_Date__c,
                       CRM_LAN_Loan_Account_No__c
                FROM Opportunity
                WHERE AccountId IN :mapOfIdToAccount.keySet()
                  AND CRM_Loan_Status__c = :CRM_Constants.VAR_LOAN_STATUS_ACTIVE
                  AND CRM_Product__c != :CRM_Constants.VAR_MBL
            ];

            Map<Id, Opportunity> accToLoan             = new Map<Id, Opportunity>();
            List<Account>        accsToEmptyChangeFields = new List<Account>();

            for (Opportunity opp : opps) {
                accToLoan.put(opp.AccountId, opp);
                if (opp.Account.CRM_Rekyc_Change_Type__c != null
                        || opp.Account.CRM_Rekyc_Change_Type_Date__c != null) {
                    Account acc = new Account(Id = opp.AccountId);
                    acc.CRM_Rekyc_Change_Type__c      = null;
                    acc.CRM_Rekyc_Change_Type_Date__c = null;
                    accsToEmptyChangeFields.add(acc);
                }
            }

            if (!accsToEmptyChangeFields.isEmpty()) {
                update accsToEmptyChangeFields;
            }

            Integer remainingBulk = MAX_BULK_EMAILS - totalBulkEmailsSent;
            if (remainingBulk > 0) {
                CRM_REKYCBatchHandler.EmailCountResult res =
                    CRM_REKYCBatchHandler.sendEmailsForReKYC(
                        mapOfIdToAccount.values(),
                        accToLoan,
                        remainingBulk
                    );
                totalBulkEmailsSent += res.bulkEmailsSent;
            }

            CRM_REKYCBatchHandler.sendSMS(mapOfIdToAccount.values(), accToLoan);
        }
    }

    global void finish(Database.BatchableContext BC) {}

    global void execute(SchedulableContext ctx) {
        CRM_REKYCBatch batch = new CRM_REKYCBatch();
        Database.executeBatch(batch, 10);
    }
}
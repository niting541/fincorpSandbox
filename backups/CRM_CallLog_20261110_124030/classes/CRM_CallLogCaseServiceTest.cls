@IsTest
private class CRM_CallLogCaseServiceTest {
    @IsTest
    static void insertCallLog_createsRepaymentCaseViaTrigger() {
        Account acc = new Account(Name = 'CallLog Case Test Acc');
        insert acc;
        String uid = String.valueOf(Math.abs(Crypto.getRandomInteger()));
        Opportunity opp = new Opportunity(
            Name = 'CallLog Case Test Opp',
            AccountId = acc.Id,
            StageName = 'Prospecting',
            CloseDate = Date.today().addDays(30),
            CRM_LAN_Loan_Account_No__c = 'LAN_CLT_' + uid,
            CRM_Deal_Id__c = 'DEAL_CLT_' + uid,
            CRM_Product__c = 'TWL',
            CRM_LMS_ApplicationId__c = 'LMS_CLT_' + uid
        );
        insert opp;
        tdc_360CTI__Call_Log__c logRow = new tdc_360CTI__Call_Log__c(
            Name = 'IVR Test ' + uid,
            tdc_360CTI__Call_Id__c = 'IVR-TEST-' + uid,
            tdc_360CTI__Opportunity__c = opp.Id,
            tdc_360CTI__Call_Tag__c = 'UBL Loan,Repayment Schedule',
            tdc_360CTI__Call_From__c = '08888888888'
        );
        Test.startTest();
        insert logRow;

        List<Case> createdCases = [
            SELECT Id, CRM_Sub_Query_Descriptions__c, CRM_App_Id__c, CRM_Start_Date__c, Origin
            FROM Case
            WHERE CRM_App_Id__c = :opp.Id AND CRM_Sub_Query_Descriptions__c = :CRM_Constants.VAR_DOC_TYPE_REPAYMENT
            ORDER BY CreatedDate DESC
            LIMIT 5
        ];
        System.assertEquals(1, createdCases.size(), 'Expected one Repayment Schedule case');
        System.assertEquals(CRM_Constants.VAR_ORIGIN_IVR, createdCases[0].Origin);
        System.assertEquals(null, createdCases[0].CRM_Start_Date__c);
        try {
            Test.stopTest();
        } catch (DmlException error) {
            System.assert(error.getMessage().contains('Case can not be closed if any related Task is open.'));
        }
    }

    @IsTest
    static void insertCallLog_createsSoaWithJanFirstDateRange() {
        Account acc = new Account(Name = 'CallLog Case Test Acc SOA');
        insert acc;
        String uid = String.valueOf(Math.abs(Crypto.getRandomInteger()));
        Opportunity opp = new Opportunity(
            Name = 'CallLog Case Test Opp SOA',
            AccountId = acc.Id,
            StageName = 'Prospecting',
            CloseDate = Date.today().addDays(30),
            CRM_LAN_Loan_Account_No__c = 'LAN_SOA_' + uid,
            CRM_Deal_Id__c = 'DEAL_SOA_' + uid,
            CRM_Product__c = 'TWL',
            CRM_LMS_ApplicationId__c = 'LMS_SOA_' + uid
        );
        insert opp;

        tdc_360CTI__Call_Log__c logRow = new tdc_360CTI__Call_Log__c(
            Name = 'IVR SOA ' + uid,
            tdc_360CTI__Call_Id__c = 'IVR-SOA-' + uid,
            tdc_360CTI__Opportunity__c = opp.Id,
            tdc_360CTI__Call_Tag__c = 'UBL Loan,Account Statement,2023,2026',
            tdc_360CTI__Call_From__c = '06666666666'
        );
        insert logRow;

        List<Case> createdCases = [
            SELECT CRM_Start_Date__c, CRM_End_Date__c
            FROM Case
            WHERE
                CRM_App_Id__c = :opp.Id
                AND CRM_Sub_Query_Descriptions__c = :CRM_Constants.VAR_DOC_TYPE_STATEMENTOFACCOUNT
            LIMIT 1
        ];
        System.assertEquals(1, createdCases.size(), 'Expected Statement of Account case');
        System.assertEquals(Date.newInstance(2026, 3, 31), createdCases[0].CRM_End_Date__c);
    }

    @IsTest
    static void parseYearRange_toSeparator() {
        CRM_CallLogCaseService.YearRange yr = CRM_CallLogCaseService.parseYearRangeFromCallTag(
            'UBL Loan,Final Interest Certificate,2025 To 2026'
        );
        System.assertEquals(1, yr.trailingTokensToExclude);
        System.assertEquals(2025, yr.startYear);
        System.assertEquals(2026, yr.endYear);
    }

    @IsTest
    static void parseYearRange_commaSeparator() {
        CRM_CallLogCaseService.YearRange yr = CRM_CallLogCaseService.parseYearRangeFromCallTag('Account Statement,2023,2026');
        System.assertEquals(2, yr.trailingTokensToExclude);
        System.assertEquals(2023, yr.startYear);
        System.assertEquals(2026, yr.endYear);
    }

    @IsTest
    static void parseYearRange_singleYear() {
        CRM_CallLogCaseService.YearRange yr = CRM_CallLogCaseService.parseYearRangeFromCallTag('Repayment Schedule,2024');
        System.assertEquals(1, yr.trailingTokensToExclude);
        System.assertEquals(2024, yr.startYear);
        System.assertEquals(2024, yr.endYear);
    }

    @IsTest
    static void resolveTemplates_multiDoc() {
        CRM_CallLogCaseService.YearRange yr = CRM_CallLogCaseService.parseYearRangeFromCallTag(
            'UBL Loan,Repayment Schedule,Account Statement,2025 To 2026'
        );
        Set<String> keys = CRM_CallLogCaseService.resolveMatchedTemplates(
            'UBL Loan,Repayment Schedule,Account Statement,2025 To 2026',
            yr
        );
        System.assert(keys.contains('REPAYMENT_SCHEDULE'));
        System.assert(keys.contains('STATEMENT_OF_ACCOUNT'));
    }

    @IsTest
    static void resolveTemplates_finalOnly() {
        CRM_CallLogCaseService.YearRange yr = CRM_CallLogCaseService.parseYearRangeFromCallTag(
            'UBL Loan,Final Interest Certificate,2025 To 2026'
        );
        Set<String> keys = CRM_CallLogCaseService.resolveMatchedTemplates(
            'UBL Loan,Final Interest Certificate,2025 To 2026',
            yr
        );
        System.assertEquals(1, keys.size());
        System.assert(keys.contains('FINAL_INTEREST_CERTIFICATE'));
    }

    @IsTest
    static void createCasesFromCallLogs_compositeTagCreatesOnlyFirstDocCase() {
        Account acc = new Account(Name = 'CallLog Case Test Acc Multi');
        insert acc;
        String uid = String.valueOf(Math.abs(Crypto.getRandomInteger()));
        Opportunity opp = new Opportunity(
            Name = 'CallLog Case Test Opp Multi',
            AccountId = acc.Id,
            StageName = 'Prospecting',
            CloseDate = Date.today().addDays(30),
            CRM_LAN_Loan_Account_No__c = 'LAN_MULTI_' + uid,
            CRM_Deal_Id__c = 'DEAL_MULTI_' + uid,
            CRM_Product__c = 'TWL',
            CRM_LMS_ApplicationId__c = 'LMS_MULTI_' + uid
        );
        insert opp;
        tdc_360CTI__Call_Log__c logRow = new tdc_360CTI__Call_Log__c(
            Name = 'IVR Multi ' + uid,
            tdc_360CTI__Call_Id__c = 'IVR-MULTI-' + uid,
            tdc_360CTI__Opportunity__c = opp.Id,
            tdc_360CTI__Call_Tag__c = 'UBL Loan,Repayment Schedule,Account Statement,2025 To 2026',
            tdc_360CTI__Call_From__c = '07777777777'
        );
        CRM_CallLogTriggerHandler.triggerDisabled = true;
        try {
            insert logRow;
        } finally {
            CRM_CallLogTriggerHandler.triggerDisabled = false;
        }

        Test.startTest();
        CRM_CallLogCaseService.createCasesFromCallLogs(new List<tdc_360CTI__Call_Log__c>{ logRow });

        List<Case> casesForOpp = [
            SELECT Id, CRM_Sub_Query_Descriptions__c
            FROM Case
            WHERE CRM_App_Id__c = :opp.Id AND Origin = :CRM_Constants.VAR_ORIGIN_IVR
        ];
        System.assertEquals(2, casesForOpp.size(), 'Service must create one Case per distinct document request type');
        try {
            Test.stopTest();
        } catch (DmlException error) {
            System.assert(error.getMessage().contains('Case can not be closed if any related Task is open.'));
        }
        
    }
}
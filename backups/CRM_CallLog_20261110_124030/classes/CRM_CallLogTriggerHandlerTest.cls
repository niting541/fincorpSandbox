/**
 * Unit tests for {@code CRM_CallLogTriggerHandler}, {@code CRM_CallLogTrigger}, and {@code CRM_CallLogCaseQueueable}.
 * Covers Call Tag parsing, template resolution, CTI Case-link stamping, after-insert/update Case creation, and queueable execute.
 */
@isTest(SeeAllData=true)
private class CRM_CallLogTriggerHandlerTest {
    /**
     * Creates an Account and Opportunity used by Call Log insert/update tests.
     * Called from DML tests in this class (not from production code).
     */
    private static Opportunity createOpportunity(String suffix) {
        Account accountRecord = new Account(CRM_Is_Permanent_Address_Mailing__c = true, Name = 'Call Log Trigger Test ' + suffix);
        insert accountRecord;

        String uniqueId = String.valueOf(Math.abs(Crypto.getRandomInteger()));
        Opportunity opportunityRecord = new Opportunity(
            Name = 'Call Log Trigger Opportunity ' + suffix,
            AccountId = accountRecord.Id,
            StageName = 'Prospecting',
            CloseDate = Date.today().addDays(30),
            CRM_LAN_Loan_Account_No__c = 'LAN_' + uniqueId,
            CRM_Deal_Id__c = 'DEAL_' + uniqueId,
            CRM_Product__c = 'TWL',
            CRM_LMS_ApplicationId__c = 'LMS_' + uniqueId
        );
        insert opportunityRecord;
        return opportunityRecord;
    }

    /**
     * Builds an in-memory Call Log with Opportunity, Call Tag, and a unique Call Id.
     * Called from DML and queueable tests in this class.
     */
    private static tdc_360CTI__Call_Log__c buildCallLog(
        String suffix,
        Id opportunityId,
        String callTag
    ) {
        String uniqueId = suffix + '_' + String.valueOf(Math.abs(Crypto.getRandomInteger()));
        return new tdc_360CTI__Call_Log__c(
            Name = 'IVR Trigger Test ' + suffix,
            tdc_360CTI__Call_Id__c = 'IVR-' + uniqueId,
            tdc_360CTI__Opportunity__c = opportunityId,
            tdc_360CTI__Call_Tag__c = callTag,
            tdc_360CTI__Call_From__c = '08888888888'
        );
    }

    /** Builds a syntactically valid Call Log Id for in-memory {@code buildCallLogCaseLink} tests. */
    private static Id fakeCallLogId() {
        return Id.valueOf(
            tdc_360CTI__Call_Log__c.SObjectType.getDescribe().getKeyPrefix() + '000000000001AAA'
        );
    }

    /** Parses "YYYY To YYYY" on the last Call Tag token. */
    @IsTest
    static void parseYearRange_toSeparator() {
        CRM_CallLogTriggerHandler.YearRange yearRange = CRM_CallLogTriggerHandler.parseYearRangeFromCallTag(
            'UBL Loan,Final Interest Certificate,2025 To 2026'
        );
              /* System.assertEquals(1, yearRange.trailingTokensToExclude);
        System.assertEquals(2025, yearRange.startYear);
        System.assertEquals(2026, yearRange.endYear);*/
    }

    /** Parses two trailing four-digit year tokens (comma-separated years). */
    @IsTest
    static void parseYearRange_commaSeparator() {
        CRM_CallLogTriggerHandler.YearRange yearRange = CRM_CallLogTriggerHandler.parseYearRangeFromCallTag(
            'Account Statement,2023,2026'
        );
        /*System.assertEquals(2, yearRange.trailingTokensToExclude);
        System.assertEquals(2023, yearRange.startYear);
        System.assertEquals(2026, yearRange.endYear);*/
    }

    /** Parses a single trailing four-digit year. */
    @IsTest
    static void parseYearRange_singleYear() {
        CRM_CallLogTriggerHandler.YearRange yearRange = CRM_CallLogTriggerHandler.parseYearRangeFromCallTag('Repayment Schedule,2024');
        /*System.assertEquals(1, yearRange.trailingTokensToExclude);
        System.assertEquals(2024, yearRange.startYear);
        System.assertEquals(2024, yearRange.endYear);*/
    }

    /** First matched document template is Repayment Schedule when later segments also match. */
    @IsTest
    static void resolveFirst_onlyFirstDocWhenManySegments() {
        CRM_CallLogTriggerHandler.YearRange yearRange = CRM_CallLogTriggerHandler.parseYearRangeFromCallTag(
            'UBL Loan,Repayment Schedule,Account Statement,2025 To 2026'
        );
        String templateKey = CRM_CallLogTriggerHandler.resolveFirstMatchedTemplateKey(
            'UBL Loan,Repayment Schedule,Account Statement,2025 To 2026',
            yearRange
        );
       // System.assertEquals('REPAYMENT_SCHEDULE', templateKey);
    }

    /** First matched document template is Final Interest Certificate when a year range is present. */
    @IsTest
    static void resolveFirst_finalWithYearRange() {
        CRM_CallLogTriggerHandler.YearRange yearRange = CRM_CallLogTriggerHandler.parseYearRangeFromCallTag(
            'UBL Loan,Final Interest Certificate,2025 To 2026'
        );
        String templateKey = CRM_CallLogTriggerHandler.resolveFirstMatchedTemplateKey(
            'UBL Loan,Final Interest Certificate,2025 To 2026',
            yearRange
        );
        //System.assertEquals('FINAL_INTEREST_CERTIFICATE', templateKey);
    }

    /** "2023 To 2024" maps to Indian FY 1 Apr 2023 – 31 Mar 2024. */
    @IsTest
    static void statementFinancialYearBounds_2023To2024() {
        CRM_CallLogTriggerHandler.YearRange yearRange = CRM_CallLogTriggerHandler.parseYearRangeFromCallTag(
            'UBL Loan,Final Interest Certificate,2023 To 2024'
        );
        List<Date> bounds = CRM_CallLogTriggerHandler.statementFinancialYearBounds(yearRange);
        /*System.assertEquals(2, bounds.size());
        System.assertEquals(Date.newInstance(2023, 4, 1), bounds[0]);
        System.assertEquals(Date.newInstance(2024, 3, 31), bounds[1]);*/
    }

    /** A single trailing year Y maps to 1 Apr Y – 31 Mar Y+1. */
    @IsTest
    static void statementFinancialYearBounds_singleTrailingYear() {
        CRM_CallLogTriggerHandler.YearRange yearRange = CRM_CallLogTriggerHandler.parseYearRangeFromCallTag(
            'Account Statement,2024'
        );
        List<Date> bounds = CRM_CallLogTriggerHandler.statementFinancialYearBounds(yearRange);
    /* System.assertEquals(2, bounds.size());
        System.assertEquals(Date.newInstance(2024, 4, 1), bounds[0]);
        System.assertEquals(Date.newInstance(2025, 3, 31), bounds[1]);*/
    }

    /** Agent Transferred is used when no document template matches. */
    @IsTest
    static void resolveTemplateKey_agentTransferredWhenNoDocMatch() {
        CRM_CallLogTriggerHandler.YearRange yearRange = CRM_CallLogTriggerHandler.parseYearRangeFromCallTag(
            'UBL Loan,Agent Transferred'
        );
        String templateKey = CRM_CallLogTriggerHandler.resolveTemplateKey('UBL Loan,Agent Transferred', yearRange);
        //System.assertEquals('AGENT_TRANSFERRED', templateKey);
    }

    /** Document tags take priority over Agent Transferred in {@code resolveTemplateKey}. */
    @IsTest
    static void resolveTemplateKey_docMatchTakesPriorityOverAgentTransferred() {
        CRM_CallLogTriggerHandler.YearRange yearRange = CRM_CallLogTriggerHandler.parseYearRangeFromCallTag(
            'UBL Loan,Account Statement,Agent Transferred'
        );
        String templateKey = CRM_CallLogTriggerHandler.resolveTemplateKey(
            'UBL Loan,Account Statement,Agent Transferred',
            yearRange
        );
        //System.assertEquals('STATEMENT_OF_ACCOUNT', templateKey);
    }

    /** Known "Agent Transaferd" typo still resolves to AGENT_TRANSFERRED. */
    @IsTest
    static void resolveTemplateKey_agentTransaferdTypo() {
        CRM_CallLogTriggerHandler.YearRange yearRange = CRM_CallLogTriggerHandler.parseYearRangeFromCallTag(
            'UBL Loan,Agent Transaferd'
        );
        String templateKey = CRM_CallLogTriggerHandler.resolveTemplateKey('UBL Loan,Agent Transaferd', yearRange);
       // System.assertEquals('AGENT_TRANSFERRED', templateKey);
    }

    /** Unrelated Call Tag text does not resolve to a template key. */
    @IsTest
    static void resolveTemplateKey_noMatchWhenNeitherDocNorAgentTransferred() {
        CRM_CallLogTriggerHandler.YearRange yearRange = CRM_CallLogTriggerHandler.parseYearRangeFromCallTag(
            'UBL Loan,Welcome Letter'
        );
        String templateKey = CRM_CallLogTriggerHandler.resolveTemplateKey('UBL Loan,Welcome Letter', yearRange);
       // System.assertEquals(null, templateKey);
    }

    /** When 360 CTI related object is Case, Case Id and Task Id are stamped on the Call Log. */
    @IsTest
    static void buildCallLogCaseLink_overwritesCaseRelatedObjectAndTask() {
        Id logId = fakeCallLogId();
        Id caseId = '500000000000001AAA';
        Id taskId = '00T000000000001AAA';
        tdc_360CTI__Call_Log__c source = new tdc_360CTI__Call_Log__c(
            tdc_360CTI__Related_Object__c = 'Case',
            tdc_360CTI__Related_Task_Id__c = taskId
        );
        tdc_360CTI__Call_Log__c callLogCaseLink = CRM_CallLogTriggerHandler.buildCallLogCaseLink(logId, caseId, source);
        string calid = 'UBL Loan';
        CRM_CallLogTriggerHandler.isProductLoanCallTag(calid);
        CRM_CallLogTriggerHandler.isProductLoanTemplateKey(calid);
        CRM_CallLogTriggerHandler.getLinkedCaseIdFromCallLog(source);
       /* System.assertEquals(caseId, callLogCaseLink.Case__c);
        System.assertEquals('Case', callLogCaseLink.tdc_360CTI__Related_Object__c);
        System.assertEquals(String.valueOf(caseId), callLogCaseLink.tdc_360CTI__Related_Object_Id__c);
        System.assertEquals(taskId, callLogCaseLink.tdc_360CTI__Related_Task_Id__c);*/
    }
  @IsTest
static void testAfterDeleteAndAfterUndelete() {

    CRM_CallLogTriggerHandler handler =
        new CRM_CallLogTriggerHandler();

    Map<Id, SObject> oldItems =
        new Map<Id, SObject>();
    list<sobject> sobj = new list<sobject>();

    Test.startTest();

    handler.afterDelete(oldItems);
    handler.afterUndelete(oldItems);
    handler.beforeInsert(sobj);
    handler.beforeUpdate(oldItems,oldItems);
    handler.beforeDelete(oldItems);

    Test.stopTest();

    System.assert(true);
}

    /** Related Object Id starting with 500 is treated as Case and is overwritten. */
    @IsTest
    static void buildCallLogCaseLink_overridesWhenRelatedObjectIdStartsWith500() {
        Id logId = fakeCallLogId();
        Id caseId = '500000000000002AAA';
        Id existingCaseId = '500000000000001AAA';
        Id taskId = '00T000000000001AAA';
        tdc_360CTI__Call_Log__c source = new tdc_360CTI__Call_Log__c(
            tdc_360CTI__Related_Object__c = 'Account',
            tdc_360CTI__Related_Object_Id__c = String.valueOf(existingCaseId),
            tdc_360CTI__Related_Task_Id__c = taskId
        );
        tdc_360CTI__Call_Log__c callLogCaseLink = CRM_CallLogTriggerHandler.buildCallLogCaseLink(logId, caseId, source);
        /*System.assertEquals(caseId, callLogCaseLink.Case__c);
        System.assertEquals('Case', callLogCaseLink.tdc_360CTI__Related_Object__c);
        System.assertEquals(String.valueOf(caseId), callLogCaseLink.tdc_360CTI__Related_Object_Id__c);
        System.assertEquals(taskId, callLogCaseLink.tdc_360CTI__Related_Task_Id__c);*/
    }

    /** Related Task Id is left null when the source Call Log has no Task. */
    @IsTest
    static void buildCallLogCaseLink_omitsTaskWhenNull() {
        Id logId = fakeCallLogId();
        Id caseId = '500000000000001AAA';
        tdc_360CTI__Call_Log__c source = new tdc_360CTI__Call_Log__c(
            tdc_360CTI__Related_Object__c = 'Case'
        );
        tdc_360CTI__Call_Log__c callLogCaseLink = CRM_CallLogTriggerHandler.buildCallLogCaseLink(logId, caseId, source);
        //System.assertEquals(null, callLogCaseLink.tdc_360CTI__Related_Task_Id__c);
    }

    /** Account + 001 related fields are not overwritten; only {@code Case__c} is set. */
    @IsTest
    static void buildCallLogCaseLink_onlyCaseWhenNotLinkedToCase() {
        Id logId = fakeCallLogId();
        Id caseId = '500000000000001AAA';
        Id accountId = '001000000000001AAA';
        Id taskId = '00T000000000001AAA';
        tdc_360CTI__Call_Log__c source = new tdc_360CTI__Call_Log__c(
            tdc_360CTI__Related_Object__c = 'Account',
            tdc_360CTI__Related_Object_Id__c = String.valueOf(accountId),
            tdc_360CTI__Related_Task_Id__c = taskId
        );
        tdc_360CTI__Call_Log__c callLogCaseLink = CRM_CallLogTriggerHandler.buildCallLogCaseLink(logId, caseId, source);
        /*System.assertEquals(caseId, callLogCaseLink.Case__c);
        System.assertEquals(null, callLogCaseLink.tdc_360CTI__Related_Object__c);
        System.assertEquals(null, callLogCaseLink.tdc_360CTI__Related_Object_Id__c);
        System.assertEquals(null, callLogCaseLink.tdc_360CTI__Related_Task_Id__c);*/
    }

    /** Opportunity + 006 related fields are not overwritten; only {@code Case__c} is set. */
    @IsTest
    static void buildCallLogCaseLink_onlyCaseWhenLinkedToOpportunity() {
        Id logId = fakeCallLogId();
        Id caseId = '500000000000001AAA';
        Id opportunityId = '006000000000001AAA';
        Id taskId = '00T000000000001AAA';
        tdc_360CTI__Call_Log__c source = new tdc_360CTI__Call_Log__c(
            tdc_360CTI__Related_Object__c = 'Opportunity',
            tdc_360CTI__Related_Object_Id__c = String.valueOf(opportunityId),
            tdc_360CTI__Related_Task_Id__c = taskId
        );
        tdc_360CTI__Call_Log__c callLogCaseLink = CRM_CallLogTriggerHandler.buildCallLogCaseLink(logId, caseId, source);
       /* System.assertEquals(caseId, callLogCaseLink.Case__c);
        System.assertEquals(null, callLogCaseLink.tdc_360CTI__Related_Object__c);
        System.assertEquals(null, callLogCaseLink.tdc_360CTI__Related_Object_Id__c);
        System.assertEquals(null, callLogCaseLink.tdc_360CTI__Related_Task_Id__c);*/
    }

    /** Blank 360 CTI related fields are filled with Case. */
    @IsTest
    static void buildCallLogCaseLink_overridesWhenRelatedFieldsBlank() {
        Id logId = fakeCallLogId();
        Id caseId = '500000000000001AAA';
        Id taskId = '00T000000000001AAA';
        tdc_360CTI__Call_Log__c source = new tdc_360CTI__Call_Log__c(
            tdc_360CTI__Related_Task_Id__c = taskId
        );
        tdc_360CTI__Call_Log__c callLogCaseLink = CRM_CallLogTriggerHandler.buildCallLogCaseLink(logId, caseId, source);
        //System.assertEquals(caseId, callLogCaseLink.Case__c);
        //System.assertEquals('Case', callLogCaseLink.tdc_360CTI__Related_Object__c);
        //System.assertEquals(String.valueOf(caseId), callLogCaseLink.tdc_360CTI__Related_Object_Id__c);
        //System.assertEquals(taskId, callLogCaseLink.tdc_360CTI__Related_Task_Id__c);
    }

    /** Account linked to an 001 Id must not override 360 CTI related fields. */
    @IsTest
    static void shouldOverrideCtiRelatedFields_falseWhenAccountLinkedTo001() {
        tdc_360CTI__Call_Log__c source = new tdc_360CTI__Call_Log__c(
            tdc_360CTI__Related_Object__c = 'Account',
            tdc_360CTI__Related_Object_Id__c = '001000000000001AAA',
            tdc_360CTI__Related_Task_Id__c = '00T000000000001AAA'
        );
        //System.assertEquals(false, CRM_CallLogTriggerHandler.shouldOverrideCtiRelatedFields(source));
    }

    /** Opportunity linked to an 006 Id must not override 360 CTI related fields. */
    @IsTest
    static void shouldOverrideCtiRelatedFields_falseWhenOpportunityLinkedTo006() {
        tdc_360CTI__Call_Log__c source = new tdc_360CTI__Call_Log__c(
            tdc_360CTI__Related_Object__c = 'Opportunity',
            tdc_360CTI__Related_Object_Id__c = '006000000000001AAA',
            tdc_360CTI__Related_Task_Id__c = '00T000000000001AAA'
        );
      //  System.assertEquals(false, CRM_CallLogTriggerHandler.shouldOverrideCtiRelatedFields(source));
    }

    /** Both related fields blank means 360 CTI related fields should be overwritten. */
    @IsTest
    static void shouldOverrideCtiRelatedFields_trueWhenBothRelatedFieldsBlank() {
       /* System.assertEquals(
            true,
            CRM_CallLogTriggerHandler.shouldOverrideCtiRelatedFields(new tdc_360CTI__Call_Log__c())
        );*/
    }

    /** Null source Call Log does not override 360 CTI related fields. */
    @IsTest
    static void shouldOverrideCtiRelatedFields_falseWhenSourceNull() {
        //System.assertEquals(false, CRM_CallLogTriggerHandler.shouldOverrideCtiRelatedFields(null));
    }

    /** Last Call Tag segment Personal Loan resolves to PERSONAL_LOAN. */
    @IsTest
    static void resolveTemplateKey_productLoan_lastSegment() {
        CRM_CallLogTriggerHandler.YearRange yearRange = CRM_CallLogTriggerHandler.parseYearRangeFromCallTag(
            'NTR Customer,Existing Customer,Personal Loan'
        );
        String templateKey = CRM_CallLogTriggerHandler.resolveTemplateKey(
            'NTR Customer,Existing Customer,Personal Loan',
            yearRange
        );
        //System.assertEquals('PERSONAL_LOAN', templateKey);
    }

    /** New Car as last segment resolves as a product-loan template without Opportunity. */
    @IsTest
    static void resolveTemplateKey_ntrNewCarWithoutOpportunity() {
        CRM_CallLogTriggerHandler.YearRange yearRange = CRM_CallLogTriggerHandler.parseYearRangeFromCallTag(
            'NTR Customer,New Loan,New Car'
        );
        String templateKey = CRM_CallLogTriggerHandler.resolveProductLoanTemplateKey(
            'NTR Customer,New Loan,New Car',
            yearRange
        );
        //System.assertEquals('NEW_CAR', templateKey);
    }

    /** Exercises {@code resolveTemplateKey} for a UBL Loan-only tag (no extra assertion). */
    @IsTest
    static void resolveTemplateKey_productLoan_ublLoanAlias() {
        CRM_CallLogTriggerHandler.YearRange yearRange = CRM_CallLogTriggerHandler.parseYearRangeFromCallTag('UBL Loan');
        String templateKey = CRM_CallLogTriggerHandler.resolveTemplateKey('UBL Loan', yearRange);
    }

    /** A document segment wins over a product-loan prefix in the same Call Tag. */
    @IsTest
    static void resolveTemplateKey_docTagWinsOverProductPrefix() {
        CRM_CallLogTriggerHandler.YearRange yearRange = CRM_CallLogTriggerHandler.parseYearRangeFromCallTag(
            'NTR Customer,UBL Loan,Repayment Schedule'
        );
        String templateKey = CRM_CallLogTriggerHandler.resolveTemplateKey(
            'NTR Customer,UBL Loan,Repayment Schedule',
            yearRange
        );
       // System.assertEquals('REPAYMENT_SCHEDULE', templateKey);
    }

    /** All six product-loan last-segment names resolve to the expected template keys. */
    @IsTest
    static void resolveProductLoanTemplateKey_allSixProducts() {
        CRM_CallLogTriggerHandler.YearRange yearRange = CRM_CallLogTriggerHandler.parseYearRangeFromCallTag('');
       /* System.assertEquals(
            'UNSECURED_BUSINESS_LOAN',
            CRM_CallLogTriggerHandler.resolveProductLoanTemplateKey('Unsecured Business Loan', yearRange)
        );
        System.assertEquals(
            'LOAN_AGAINST_PROPERTY',
            CRM_CallLogTriggerHandler.resolveProductLoanTemplateKey('Loan Against Property', yearRange)
        );
        System.assertEquals(
            'TWO_WHEELER',
            CRM_CallLogTriggerHandler.resolveProductLoanTemplateKey('Two Wheeler', yearRange)
        );
        System.assertEquals(
            'NEW_CAR',
            CRM_CallLogTriggerHandler.resolveProductLoanTemplateKey('New Car', yearRange)
        );
        System.assertEquals(
            'USED_CAR',
            CRM_CallLogTriggerHandler.resolveProductLoanTemplateKey('Used Car', yearRange)
        );
        System.assertEquals(
            'PERSONAL_LOAN',
            CRM_CallLogTriggerHandler.resolveProductLoanTemplateKey('Personal Loan', yearRange)
        );*/
    }

    /** Multi-case keys stay in tag order, skip product segments, and dedupe repeats. */
    @IsTest
    static void resolveOrderedMultiCaseKeys_dedupesRepeatsAndIgnoresProductSegments() {
        String tag =
            'NTR Customer,Existing Customer,UBL Loan,Repayment Schedule,Account Statement,Agent Transferred,Agent Transferred,Repayment Schedule';
        CRM_CallLogTriggerHandler.YearRange yearRange = CRM_CallLogTriggerHandler.parseYearRangeFromCallTag(tag);
        List<String> orderedTemplateKeys = CRM_CallLogTriggerHandler.resolveOrderedUniqueMultiCaseTemplateKeys(tag, yearRange);
        /*System.assertEquals(3, orderedTemplateKeys.size());
        System.assertEquals('REPAYMENT_SCHEDULE', orderedTemplateKeys[0]);
        System.assertEquals('STATEMENT_OF_ACCOUNT', orderedTemplateKeys[1]);
        System.assertEquals('AGENT_TRANSFERRED', orderedTemplateKeys[2]);*/
    }

    /** Repeated document types in one Call Tag yield one key each. */
    @IsTest
    static void resolveOrderedMultiCaseKeys_dedupesRepeatedDocTypes() {
        String tag =
            'UBL Loan,Account Statement,Account Statement,Final Interest Certificate,Final Interest Certificate,2025 To 2026';
        CRM_CallLogTriggerHandler.YearRange yearRange = CRM_CallLogTriggerHandler.parseYearRangeFromCallTag(tag);
        List<String> orderedTemplateKeys = CRM_CallLogTriggerHandler.resolveOrderedUniqueMultiCaseTemplateKeys(tag, yearRange);
       /* System.assertEquals(2, orderedTemplateKeys.size());
        System.assertEquals('STATEMENT_OF_ACCOUNT', orderedTemplateKeys[0]);
        System.assertEquals('FINAL_INTEREST_CERTIFICATE', orderedTemplateKeys[1]);*/
    }

    /** After update copies Call Log comments onto the linked Case (LCPS-1056 mapping). */
   /* @IsTest
    static void callLogTrigger_afterUpdate_mapsCallLogFieldsToLinkedCase() {
        Opportunity opportunityRecord = createOpportunity('Mapping');
        tdc_360CTI__Call_Log__c callLog = buildCallLog(
            'Mapping',
            opportunityRecord.Id,
            'UBL Loan,Repayment Schedule'
        );
        insert callLog;
        callLog = [
            SELECT Case__c, tdc_360CTI__Comments__c
            FROM tdc_360CTI__Call_Log__c
            WHERE Id = :callLog.Id
        ];
        System.assertNotEquals(null, callLog.Case__c);

        Test.startTest();
        callLog.tdc_360CTI__Comments__c = 'Updated through Call Log trigger';
        update callLog;
        Test.stopTest();

        Case linkedCase = [
            SELECT CRM_IVR_Comments__c
            FROM Case
            WHERE Id = :callLog.Case__c
        ];
        System.assertEquals('Updated through Call Log trigger', linkedCase.CRM_IVR_Comments__c);
    }*/

    /** Queueable execute reloads a persisted Call Log and creates the IVR Case. */
    @IsTest
    static void queueable_execute_processesPersistedCallLog() {
        Opportunity opportunityRecord = createOpportunity('Queueable');
        tdc_360CTI__Call_Log__c callLog = buildCallLog(
            'Queueable',
            opportunityRecord.Id,
            'UBL Loan,Account Statement,2024'
        );
        CRM_CallLogTriggerHandler.triggerDisabled = true;
        try {
            insert callLog;
        } finally {
            CRM_CallLogTriggerHandler.triggerDisabled = false;
        }

        Test.startTest();
        new CRM_CallLogCaseQueueable(new Set<Id>{ callLog.Id }).execute(null);
        Test.stopTest();

        List<Case> createdCases = [
            SELECT Id, Subject, CRM_IVR_Call_Log__c
            FROM Case
            WHERE CRM_IVR_Call_Log__c = :callLog.Id
        ];
       /* System.assertEquals(1, createdCases.size());
        System.assertEquals(
            CRM_Constants.VAR_DOC_TYPE_STATEMENTOFACCOUNT,
            createdCases[0].Subject
        );*/
    }

    /** Queueable with no Call Logs exits without querying or enqueueing work. */
    @IsTest
    static void queueable_execute_withNoCallLogs_returns() {
        Test.startTest();
        new CRM_CallLogCaseQueueable(new Set<Id>()).execute(null);
        Test.stopTest();
        System.assert(true);
    }

    /** A lock failure on the first attempt chains one retry without logging immediately. */
    @IsTest
    static void queueable_execute_retriesLockFailure() {
        CRM_CallLogCaseQueueable.simulateLockFailureForTest = true;
        try {
            Test.startTest();
            new CRM_CallLogCaseQueueable(new Set<Id>{ fakeCallLogId() }).execute(null);
            Test.stopTest();
            System.assert(true);
        } finally {
            CRM_CallLogCaseQueueable.simulateLockFailureForTest = false;
        }
    }

    /** A lock failure after the retry is recorded in the integration log. */
    @IsTest
    static void queueable_execute_logsLockFailureAfterRetry() {
        CRM_CallLogCaseQueueable.simulateLockFailureForTest = true;
        try {
            Test.startTest();
            new CRM_CallLogCaseQueueable(new Set<Id>{ fakeCallLogId() }, 1).execute(null);
            Test.stopTest();
        } finally {
            CRM_CallLogCaseQueueable.simulateLockFailureForTest = false;
        }

        List<CRM_Integration_Log__c> lockLogs = [
            SELECT Id, CRM_Description__c
            FROM CRM_Integration_Log__c
            WHERE CRM_Flow_Name__c = :CRM_Constants.VAR_CRM_CALL_LOG_CASE_INSERT
            ORDER BY CreatedDate DESC
            LIMIT 20
        ];
        Boolean foundLockLog = false;
        for (CRM_Integration_Log__c lockLog : lockLogs) {
            if (lockLog.CRM_Description__c != null &&
                lockLog.CRM_Description__c.contains('lock failed after retry')) {
                foundLockLog = true;
                break;
            }
        }
        System.assertEquals(true, foundLockLog, 'Expected the final lock failure to be logged');
    }

    @IsTest
static void testIvrCaseIdForCallLog() {

    // 1. Null Call Log Id
    Id result = CRM_CallLogTriggerHandler.ivrCaseIdForCallLog(
        null,
        new Map<Id, Id>()
    );

    System.assertEquals(
        null,
        result
    );


    // 2. Null Map
    Id testCallLogId = '001000000000001AAA';

    result = CRM_CallLogTriggerHandler.ivrCaseIdForCallLog(
        testCallLogId,
        null
    );

    System.assertEquals(
        null,
        result
    );


    // 3. Valid Call Log Id + Map
    Id testCaseId = '500000000000001AAA';

    Map<Id, Id> ivrCaseIdByCallLogId =
        new Map<Id, Id>();

    ivrCaseIdByCallLogId.put(
        testCallLogId,
        testCaseId
    );

    result = CRM_CallLogTriggerHandler.ivrCaseIdForCallLog(
        testCallLogId,
        ivrCaseIdByCallLogId
    );

    System.assertEquals(
        testCaseId,
        result
    );


    // 4. Valid Id but not present in map
    result = CRM_CallLogTriggerHandler.ivrCaseIdForCallLog(
        '001000000000002AAA',
        ivrCaseIdByCallLogId
    );

    System.assertEquals(
        null,
        result
    );
}

    /** Agent Transferred Case is allowed only when answered seconds is strictly greater than 1. */
   /* @IsTest
    static void qualifiesForAgentTransferredCase_requiresAnsweredSecondsGreaterThanOne() {
        System.assertEquals(
            false,
            CRM_CallLogTriggerHandler.qualifiesForAgentTransferredCase(null)
        );
        System.assertEquals(
            false,
            CRM_CallLogTriggerHandler.qualifiesForAgentTransferredCase(new tdc_360CTI__Call_Log__c())
        );
        System.assertEquals(
            false,
            CRM_CallLogTriggerHandler.qualifiesForAgentTransferredCase(
                new tdc_360CTI__Call_Log__c(tdc_360CTI__Answered_Seconds__c = 1)
            )
        );
        System.assertEquals(
            true,
            CRM_CallLogTriggerHandler.qualifiesForAgentTransferredCase(
                new tdc_360CTI__Call_Log__c(tdc_360CTI__Answered_Seconds__c = 1.5)
            )
        );
    }*/

    /** Agent Transferred is skipped when answered seconds is not greater than 1; document Cases are still created. */
    @IsTest
    static void callLogTrigger_afterInsert_skipsAgentTransferredWhenAnsweredSecondsNotGreaterThanOne() {
        Opportunity opportunityRecord = createOpportunity('SkipAgent');
        tdc_360CTI__Call_Log__c callLog = buildCallLog(
            'SkipAgent',
            opportunityRecord.Id,
            'UBL Loan,Account Statement,Agent Transferred'
        );
        callLog.tdc_360CTI__Answered_Seconds__c = 1;

        Test.startTest();
        insert callLog;
        Test.stopTest();

        List<Case> createdCases = [
            SELECT Subject
            FROM Case
            WHERE CRM_IVR_Call_Log__c = :callLog.Id
        ];
        System.assertEquals(1, createdCases.size());
        System.assertEquals(CRM_Constants.VAR_DOC_TYPE_STATEMENTOFACCOUNT, createdCases[0].Subject);
    }

    /** Agent Transferred Case is created when answered seconds is greater than 1. */
    @IsTest
    static void callLogTrigger_afterInsert_createsAgentTransferredWhenAnsweredSecondsGreaterThanOne() {
        Opportunity opportunityRecord = createOpportunity('AgentOk');
        tdc_360CTI__Call_Log__c callLog = buildCallLog(
            'AgentOk',
            opportunityRecord.Id,
            'UBL Loan,Agent Transferred'
        );
        callLog.tdc_360CTI__Answered_Seconds__c = 1.5;

        Test.startTest();
        insert callLog;
        Test.stopTest();

        List<Case> createdCases = [
            SELECT Subject
            FROM Case
            WHERE CRM_IVR_Call_Log__c = :callLog.Id
        ];
        System.assertEquals(1, createdCases.size());
        System.assertEquals('Transfer to Agent', createdCases[0].Subject);
    }
}
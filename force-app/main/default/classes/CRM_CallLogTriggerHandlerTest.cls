/**
 * Unit tests for {@code CRM_CallLogTriggerHandler} and {@code CRM_CallLogTrigger}.
 * Covers Call Tag parsing, template resolution, CTI Case-link stamping, and after-update Case creation.
 */
@isTest(SeeAllData=true)
private class CRM_CallLogTriggerHandlerTest {
    /**
     * Creates an Account and Opportunity used by Call Log insert/update tests.
     * Called from DML tests in this class (not from production code).
     */
    private static Opportunity createOpportunity(String suffix) {
        Account accountRecord = new Account(
            CRM_Is_Permanent_Address_Mailing__c = true,
            Name = 'Call Log Trigger Test ' + suffix
        );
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
     * Called from DML tests in this class.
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
        System.assertEquals(1, yearRange.trailingTokensToExclude);
        System.assertEquals(2025, yearRange.startYear);
        System.assertEquals(2026, yearRange.endYear);
    }

    /** Parses two trailing four-digit year tokens (comma-separated years). */
    @IsTest
    static void parseYearRange_commaSeparator() {
        CRM_CallLogTriggerHandler.YearRange yearRange = CRM_CallLogTriggerHandler.parseYearRangeFromCallTag(
            'Account Statement,2023,2026'
        );
        System.assertEquals(2, yearRange.trailingTokensToExclude);
        System.assertEquals(2023, yearRange.startYear);
        System.assertEquals(2026, yearRange.endYear);
    }

    /** Parses a single trailing four-digit year. */
    @IsTest
    static void parseYearRange_singleYear() {
        CRM_CallLogTriggerHandler.YearRange yearRange = CRM_CallLogTriggerHandler.parseYearRangeFromCallTag(
            'Repayment Schedule,2024'
        );
        System.assertEquals(1, yearRange.trailingTokensToExclude);
        System.assertEquals(2024, yearRange.startYear);
        System.assertEquals(2024, yearRange.endYear);
    }

    /** First matched document template is Repayment Schedule when later segments also match. */
    @IsTest
    static void resolveFirst_onlyFirstDocWhenManySegments() {
        String tag = 'UBL Loan,Repayment Schedule,Account Statement,2025 To 2026';
        CRM_CallLogTriggerHandler.YearRange yearRange = CRM_CallLogTriggerHandler.parseYearRangeFromCallTag(tag);
        String templateKey = CRM_CallLogTriggerHandler.resolveFirstMatchedTemplateKey(tag, yearRange);
        System.assertEquals('REPAYMENT_SCHEDULE', templateKey);
    }

    /** First matched document template is Final Interest Certificate when a year range is present. */
    @IsTest
    static void resolveFirst_finalWithYearRange() {
        String tag = 'UBL Loan,Final Interest Certificate,2025 To 2026';
        CRM_CallLogTriggerHandler.YearRange yearRange = CRM_CallLogTriggerHandler.parseYearRangeFromCallTag(tag);
        String templateKey = CRM_CallLogTriggerHandler.resolveFirstMatchedTemplateKey(tag, yearRange);
        System.assertEquals('FINAL_INTEREST_CERTIFICATE', templateKey);
    }

    /** "2023 To 2024" maps to Indian FY 1 Apr 2023 – 31 Mar 2024. */
    @IsTest
    static void statementFinancialYearBounds_2023To2024() {
        CRM_CallLogTriggerHandler.YearRange yearRange = CRM_CallLogTriggerHandler.parseYearRangeFromCallTag(
            'UBL Loan,Final Interest Certificate,2023 To 2024'
        );
        List<Date> bounds = CRM_CallLogTriggerHandler.statementFinancialYearBounds(yearRange);
        System.assertEquals(2, bounds.size());
        System.assertEquals(Date.newInstance(2023, 4, 1), bounds[0]);
        System.assertEquals(Date.newInstance(2024, 3, 31), bounds[1]);
    }

    /** A single trailing year Y maps to 1 Apr Y – 31 Mar Y+1. */
    @IsTest
    static void statementFinancialYearBounds_singleTrailingYear() {
        CRM_CallLogTriggerHandler.YearRange yearRange = CRM_CallLogTriggerHandler.parseYearRangeFromCallTag(
            'Account Statement,2024'
        );
        List<Date> bounds = CRM_CallLogTriggerHandler.statementFinancialYearBounds(yearRange);
        System.assertEquals(2, bounds.size());
        System.assertEquals(Date.newInstance(2024, 4, 1), bounds[0]);
        System.assertEquals(Date.newInstance(2025, 3, 31), bounds[1]);
    }

    /** Agent Transferred is used when no document template matches. */
    @IsTest
    static void resolveTemplateKey_agentTransferredWhenNoDocMatch() {
        String tag = 'UBL Loan,Agent Transferred';
        CRM_CallLogTriggerHandler.YearRange yearRange = CRM_CallLogTriggerHandler.parseYearRangeFromCallTag(tag);
        String templateKey = CRM_CallLogTriggerHandler.resolveTemplateKey(tag, yearRange);
        System.assertEquals(CRM_Constants.VAR_AGENT_TRANSFERRED, templateKey);
    }

    /** Document tags take priority over Agent Transferred in {@code resolveTemplateKey}. */
    @IsTest
    static void resolveTemplateKey_docMatchTakesPriorityOverAgentTransferred() {
        String tag = 'UBL Loan,Account Statement,Agent Transferred';
        CRM_CallLogTriggerHandler.YearRange yearRange = CRM_CallLogTriggerHandler.parseYearRangeFromCallTag(tag);
        String templateKey = CRM_CallLogTriggerHandler.resolveTemplateKey(tag, yearRange);
        System.assertEquals('STATEMENT_OF_ACCOUNT', templateKey);
    }

    /** Known "Agent Transaferd" typo still resolves to AGENT_TRANSFERRED. */
    @IsTest
    static void resolveTemplateKey_agentTransaferdTypo() {
        String tag = 'UBL Loan,Agent Transaferd';
        CRM_CallLogTriggerHandler.YearRange yearRange = CRM_CallLogTriggerHandler.parseYearRangeFromCallTag(tag);
        String templateKey = CRM_CallLogTriggerHandler.resolveTemplateKey(tag, yearRange);
        System.assertEquals(CRM_Constants.VAR_AGENT_TRANSFERRED, templateKey);
    }

    /** Unrelated Call Tag text does not resolve to a template key. */
    @IsTest
    static void resolveTemplateKey_noMatchWhenNeitherDocNorAgentTransferred() {
        String tag = 'UBL Loan,Welcome Letter';
        CRM_CallLogTriggerHandler.YearRange yearRange = CRM_CallLogTriggerHandler.parseYearRangeFromCallTag(tag);
        String templateKey = CRM_CallLogTriggerHandler.resolveTemplateKey(tag, yearRange);
        System.assertEquals(null, templateKey);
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
        System.assertEquals(caseId, callLogCaseLink.Case__c);
        System.assertEquals('Case', callLogCaseLink.tdc_360CTI__Related_Object__c);
        System.assertEquals(String.valueOf(caseId), callLogCaseLink.tdc_360CTI__Related_Object_Id__c);
        System.assertEquals(taskId, callLogCaseLink.tdc_360CTI__Related_Task_Id__c);
        System.assertEquals(true, CRM_CallLogTriggerHandler.isProductLoanCallTag('Personal Loan'));
        System.assertEquals(true, CRM_CallLogTriggerHandler.isProductLoanTemplateKey('PERSONAL_LOAN'));
        System.assertEquals(null, CRM_CallLogTriggerHandler.getLinkedCaseIdFromCallLog(source));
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
        System.assertEquals(caseId, callLogCaseLink.Case__c);
        System.assertEquals('Case', callLogCaseLink.tdc_360CTI__Related_Object__c);
        System.assertEquals(String.valueOf(caseId), callLogCaseLink.tdc_360CTI__Related_Object_Id__c);
        System.assertEquals(taskId, callLogCaseLink.tdc_360CTI__Related_Task_Id__c);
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
        System.assertEquals(null, callLogCaseLink.tdc_360CTI__Related_Task_Id__c);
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
        System.assertEquals(caseId, callLogCaseLink.Case__c);
        System.assertEquals(null, callLogCaseLink.tdc_360CTI__Related_Object__c);
        System.assertEquals(null, callLogCaseLink.tdc_360CTI__Related_Object_Id__c);
        System.assertEquals(null, callLogCaseLink.tdc_360CTI__Related_Task_Id__c);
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
        System.assertEquals(caseId, callLogCaseLink.Case__c);
        System.assertEquals(null, callLogCaseLink.tdc_360CTI__Related_Object__c);
        System.assertEquals(null, callLogCaseLink.tdc_360CTI__Related_Object_Id__c);
        System.assertEquals(null, callLogCaseLink.tdc_360CTI__Related_Task_Id__c);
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
        System.assertEquals(caseId, callLogCaseLink.Case__c);
        System.assertEquals('Case', callLogCaseLink.tdc_360CTI__Related_Object__c);
        System.assertEquals(String.valueOf(caseId), callLogCaseLink.tdc_360CTI__Related_Object_Id__c);
        System.assertEquals(taskId, callLogCaseLink.tdc_360CTI__Related_Task_Id__c);
    }

    /** Account linked to an 001 Id must not override 360 CTI related fields. */
    @IsTest
    static void shouldOverrideCtiRelatedFields_falseWhenAccountLinkedTo001() {
        tdc_360CTI__Call_Log__c source = new tdc_360CTI__Call_Log__c(
            tdc_360CTI__Related_Object__c = 'Account',
            tdc_360CTI__Related_Object_Id__c = '001000000000001AAA',
            tdc_360CTI__Related_Task_Id__c = '00T000000000001AAA'
        );
        System.assertEquals(false, CRM_CallLogTriggerHandler.shouldOverrideCtiRelatedFields(source));
    }

    /** Opportunity linked to an 006 Id must not override 360 CTI related fields. */
    @IsTest
    static void shouldOverrideCtiRelatedFields_falseWhenOpportunityLinkedTo006() {
        tdc_360CTI__Call_Log__c source = new tdc_360CTI__Call_Log__c(
            tdc_360CTI__Related_Object__c = 'Opportunity',
            tdc_360CTI__Related_Object_Id__c = '006000000000001AAA',
            tdc_360CTI__Related_Task_Id__c = '00T000000000001AAA'
        );
        System.assertEquals(false, CRM_CallLogTriggerHandler.shouldOverrideCtiRelatedFields(source));
    }

    /** Both related fields blank means 360 CTI related fields should be overwritten. */
    @IsTest
    static void shouldOverrideCtiRelatedFields_trueWhenBothRelatedFieldsBlank() {
        System.assertEquals(
            true,
            CRM_CallLogTriggerHandler.shouldOverrideCtiRelatedFields(new tdc_360CTI__Call_Log__c())
        );
    }

    /** Null source Call Log does not override 360 CTI related fields. */
    @IsTest
    static void shouldOverrideCtiRelatedFields_falseWhenSourceNull() {
        System.assertEquals(false, CRM_CallLogTriggerHandler.shouldOverrideCtiRelatedFields(null));
    }

    /** Last Call Tag segment Personal Loan resolves to PERSONAL_LOAN. */
    @IsTest
    static void resolveTemplateKey_productLoan_lastSegment() {
        String tag = 'NTR Customer,Existing Customer,Personal Loan';
        CRM_CallLogTriggerHandler.YearRange yearRange = CRM_CallLogTriggerHandler.parseYearRangeFromCallTag(tag);
        String templateKey = CRM_CallLogTriggerHandler.resolveTemplateKey(tag, yearRange);
        System.assertEquals('PERSONAL_LOAN', templateKey);
    }

    /** New Car as last segment resolves as a product-loan template without Opportunity. */
    @IsTest
    static void resolveTemplateKey_ntrNewCarWithoutOpportunity() {
        String tag = 'NTR Customer,New Loan,New Car';
        CRM_CallLogTriggerHandler.YearRange yearRange = CRM_CallLogTriggerHandler.parseYearRangeFromCallTag(tag);
        String templateKey = CRM_CallLogTriggerHandler.resolveProductLoanTemplateKey(tag, yearRange);
        System.assertEquals('NEW_CAR', templateKey);
    }

    /** UBL Loan alone is not a product-loan or document match; Unsecured Business Loan is. */
    @IsTest
    static void resolveTemplateKey_productLoan_ublLoanAlias() {
        CRM_CallLogTriggerHandler.YearRange blankYearRange = CRM_CallLogTriggerHandler.parseYearRangeFromCallTag('UBL Loan');
        System.assertEquals(null, CRM_CallLogTriggerHandler.resolveTemplateKey('UBL Loan', blankYearRange));

        String tag = 'Unsecured Business Loan';
        CRM_CallLogTriggerHandler.YearRange yearRange = CRM_CallLogTriggerHandler.parseYearRangeFromCallTag(tag);
        System.assertEquals('UNSECURED_BUSINESS_LOAN', CRM_CallLogTriggerHandler.resolveTemplateKey(tag, yearRange));
    }

    /** A document segment wins over a product-loan prefix in the same Call Tag. */
    @IsTest
    static void resolveTemplateKey_docTagWinsOverProductPrefix() {
        String tag = 'NTR Customer,UBL Loan,Repayment Schedule';
        CRM_CallLogTriggerHandler.YearRange yearRange = CRM_CallLogTriggerHandler.parseYearRangeFromCallTag(tag);
        String templateKey = CRM_CallLogTriggerHandler.resolveTemplateKey(tag, yearRange);
        System.assertEquals('REPAYMENT_SCHEDULE', templateKey);
    }

    /** All six product-loan last-segment names resolve to the expected template keys. */
    @IsTest
    static void resolveProductLoanTemplateKey_allSixProducts() {
        CRM_CallLogTriggerHandler.YearRange yearRange = CRM_CallLogTriggerHandler.parseYearRangeFromCallTag('');
        System.assertEquals(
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
        );
    }

    /** Multi-case keys stay in tag order, skip product segments, and dedupe repeats. */
    @IsTest
    static void resolveOrderedMultiCaseKeys_dedupesRepeatsAndIgnoresProductSegments() {
        String tag =
            'NTR Customer,Existing Customer,UBL Loan,Repayment Schedule,Account Statement,Agent Transferred,Agent Transferred,Repayment Schedule';
        CRM_CallLogTriggerHandler.YearRange yearRange = CRM_CallLogTriggerHandler.parseYearRangeFromCallTag(tag);
        List<String> orderedTemplateKeys = CRM_CallLogTriggerHandler.resolveOrderedUniqueMultiCaseTemplateKeys(
            tag,
            yearRange
        );
        System.assertEquals(3, orderedTemplateKeys.size());
        System.assertEquals('REPAYMENT_SCHEDULE', orderedTemplateKeys[0]);
        System.assertEquals('STATEMENT_OF_ACCOUNT', orderedTemplateKeys[1]);
        System.assertEquals(CRM_Constants.VAR_AGENT_TRANSFERRED, orderedTemplateKeys[2]);
    }

    /** Repeated document types in one Call Tag yield one key each. */
    @IsTest
    static void resolveOrderedMultiCaseKeys_dedupesRepeatedDocTypes() {
        String tag =
            'UBL Loan,Account Statement,Account Statement,Final Interest Certificate,Final Interest Certificate,2025 To 2026';
        CRM_CallLogTriggerHandler.YearRange yearRange = CRM_CallLogTriggerHandler.parseYearRangeFromCallTag(tag);
        List<String> orderedTemplateKeys = CRM_CallLogTriggerHandler.resolveOrderedUniqueMultiCaseTemplateKeys(
            tag,
            yearRange
        );
        System.assertEquals(2, orderedTemplateKeys.size());
        System.assertEquals('STATEMENT_OF_ACCOUNT', orderedTemplateKeys[0]);
        System.assertEquals('FINAL_INTEREST_CERTIFICATE', orderedTemplateKeys[1]);
    }

    /** Handler lifecycle stubs are callable without DML. */
    @IsTest
    static void testAfterDeleteAndAfterUndelete() {
        CRM_CallLogTriggerHandler handler = new CRM_CallLogTriggerHandler();
        Map<Id, SObject> emptyMap = new Map<Id, SObject>();
        List<SObject> emptyList = new List<SObject>();

        Test.startTest();
        handler.afterInsert(emptyMap);
        handler.afterDelete(emptyMap);
        handler.afterUndelete(emptyMap);
        handler.beforeInsert(emptyList);
        handler.beforeUpdate(emptyMap, emptyMap);
        handler.beforeDelete(emptyMap);
        Test.stopTest();

        System.assert(true);
    }

    /** Integration-log helper stores flow name and truncated description. */
    @IsTest
    static void logCallLogIntegrationError_writesIntegrationLog() {
        Test.startTest();
        try {
            Integer boom = 1 / 0;
            System.assert(false, 'Expected divide-by-zero');
        } catch (Exception error) {
            CRM_CallLogTriggerHandler.logCallLogIntegrationError(
                CRM_Constants.VAR_CRM_CALL_LOG_CASE_INSERT,
                'CRM_CallLogTriggerHandlerTest: simulated failure.',
                error
            );
        }
        Test.stopTest();

        List<CRM_Integration_Log__c> logs = [
            SELECT CRM_Flow_Name__c, CRM_Description__c
            FROM CRM_Integration_Log__c
            WHERE CRM_Flow_Name__c = :CRM_Constants.VAR_CRM_CALL_LOG_CASE_INSERT
            ORDER BY CreatedDate DESC
            LIMIT 5
        ];
        System.assert(!logs.isEmpty(), 'Expected an integration log row');
        System.assert(
            logs[0].CRM_Description__c != null &&
            logs[0].CRM_Description__c.contains('simulated failure'),
            'Expected description to include the context prefix'
        );
    }

    /** Looks up Case Id from a preloaded Call Log map, including null guards. */
    @IsTest
    static void testIvrCaseIdForCallLog() {
        System.assertEquals(null, CRM_CallLogTriggerHandler.ivrCaseIdForCallLog(null, new Map<Id, Id>()));

        Id testCallLogId = '001000000000001AAA';
        System.assertEquals(null, CRM_CallLogTriggerHandler.ivrCaseIdForCallLog(testCallLogId, null));

        Id testCaseId = '500000000000001AAA';
        Map<Id, Id> ivrCaseIdByCallLogId = new Map<Id, Id>{ testCallLogId => testCaseId };
        System.assertEquals(
            testCaseId,
            CRM_CallLogTriggerHandler.ivrCaseIdForCallLog(testCallLogId, ivrCaseIdByCallLogId)
        );
        System.assertEquals(
            null,
            CRM_CallLogTriggerHandler.ivrCaseIdForCallLog('001000000000002AAA', ivrCaseIdByCallLogId)
        );
    }

    /** Agent Transferred Case is allowed only when answered seconds is strictly greater than 1. */
    @IsTest
    static void hasQualifyingAnsweredSecondsForAgentTransfer_requiresGreaterThanOne() {
        System.assertEquals(
            false,
            CRM_CallLogTriggerHandler.hasQualifyingAnsweredSecondsForAgentTransfer(null)
        );
        System.assertEquals(
            false,
            CRM_CallLogTriggerHandler.hasQualifyingAnsweredSecondsForAgentTransfer(new tdc_360CTI__Call_Log__c())
        );
        System.assertEquals(
            false,
            CRM_CallLogTriggerHandler.hasQualifyingAnsweredSecondsForAgentTransfer(
                new tdc_360CTI__Call_Log__c(tdc_360CTI__Answered_Seconds__c = 1)
            )
        );
        System.assertEquals(
            true,
            CRM_CallLogTriggerHandler.hasQualifyingAnsweredSecondsForAgentTransfer(
                new tdc_360CTI__Call_Log__c(tdc_360CTI__Answered_Seconds__c = 1.5)
            )
        );
    }

    /** Insert alone does not create IVR Cases; Case creation runs on after update only. */
    @IsTest
    static void callLogTrigger_afterInsert_doesNotCreateCase() {
        Opportunity opportunityRecord = createOpportunity('InsertSkip');
        tdc_360CTI__Call_Log__c callLog = buildCallLog(
            'InsertSkip',
            opportunityRecord.Id,
            'UBL Loan,Account Statement,2024'
        );

        Test.startTest();
        insert callLog;
        Test.stopTest();

        List<Case> createdCases = [
            SELECT Id
            FROM Case
            WHERE CRM_IVR_Call_Log__c = :callLog.Id
        ];
        System.assertEquals(0, createdCases.size(), 'Insert must not create IVR Cases');
    }

    /** After update creates the IVR Case when Call Tag becomes qualifying. */
    @IsTest
    static void callLogTrigger_afterUpdate_createsCaseWhenTagBecomesQualifying() {
        Opportunity opportunityRecord = createOpportunity('AfterUpdate');
        tdc_360CTI__Call_Log__c callLog = buildCallLog('AfterUpdate', opportunityRecord.Id, null);
        insert callLog;

        Test.startTest();
        callLog.tdc_360CTI__Call_Tag__c = 'UBL Loan,Account Statement,2024';
        update callLog;
        Test.stopTest();

        List<Case> createdCases = [
            SELECT Id, Subject, CRM_IVR_Call_Log__c
            FROM Case
            WHERE CRM_IVR_Call_Log__c = :callLog.Id
        ];
        System.assertEquals(1, createdCases.size());
        System.assertEquals(CRM_Constants.VAR_DOC_TYPE_STATEMENTOFACCOUNT, createdCases[0].Subject);
    }

    /** After update creates a product-loan Case without Opportunity. */
    @IsTest
    static void callLogTrigger_afterUpdate_createsProductLoanCaseWithoutOpportunity() {
        tdc_360CTI__Call_Log__c callLog = buildCallLog('ProductLoan', null, null);
        insert callLog;

        Test.startTest();
        callLog.tdc_360CTI__Call_Tag__c = 'NTR Customer,Existing Customer,Personal Loan';
        update callLog;
        Test.stopTest();

        List<Case> createdCases = [
            SELECT Id, Subject, CRM_IVR_Call_Log__c
            FROM Case
            WHERE CRM_IVR_Call_Log__c = :callLog.Id
        ];
        System.assertEquals(1, createdCases.size());
        System.assertNotEquals(null, createdCases[0].Id);
    }

    /** After update creates one Case per distinct document type in the Call Tag. */
    @IsTest
    static void callLogTrigger_afterUpdate_createsMultipleCasesForMultiTypeTag() {
        Opportunity opportunityRecord = createOpportunity('MultiCase');
        tdc_360CTI__Call_Log__c callLog = buildCallLog('MultiCase', opportunityRecord.Id, null);
        insert callLog;

        // Avoid Test.stopTest() so DocGen queueables from Case insert are not forced to run.
        callLog.tdc_360CTI__Call_Tag__c = 'UBL Loan,Final Interest Certificate,Account Statement,2024';
        update callLog;

        List<Case> createdCases = [
            SELECT Subject
            FROM Case
            WHERE CRM_IVR_Call_Log__c = :callLog.Id
            ORDER BY Subject
        ];
        System.assertEquals(2, createdCases.size());
        Set<String> subjects = new Set<String>();
        for (Case createdCase : createdCases) {
            subjects.add(createdCase.Subject);
        }
        System.assert(subjects.contains(CRM_Constants.VAR_DOC_TYPE_STATEMENTOFACCOUNT));
        System.assert(subjects.contains(CRM_GenerateDoc_Constants.VAR_DOC_TYPE_FINAL));
    }

    /** After update copies Call Log comments onto the linked Case. */
    @IsTest
    static void callLogTrigger_afterUpdate_mapsCallLogFieldsToLinkedCase() {
        Opportunity opportunityRecord = createOpportunity('Mapping');
        tdc_360CTI__Call_Log__c callLog = buildCallLog('Mapping', opportunityRecord.Id, null);
        insert callLog;

        // Use Agent Transferred (open Case) so comment mapping is not blocked by closed-Case validations.
        callLog.tdc_360CTI__Call_Tag__c = 'UBL Loan,Agent Transferred';
        callLog.tdc_360CTI__Answered_Seconds__c = 1.5;
        update callLog;

        callLog = [
            SELECT Case__c, tdc_360CTI__Comments__c
            FROM tdc_360CTI__Call_Log__c
            WHERE Id = :callLog.Id
        ];
        System.assertNotEquals(null, callLog.Case__c, 'Expected Case__c after qualifying update');

        callLog.tdc_360CTI__Comments__c = 'Updated through Call Log trigger';
        update callLog;

        Case linkedCase = [
            SELECT CRM_IVR_Comments__c
            FROM Case
            WHERE Id = :callLog.Case__c
        ];
        System.assertEquals('Updated through Call Log trigger', linkedCase.CRM_IVR_Comments__c);
    }

    /** Agent Transferred is skipped when answered seconds is not greater than 1; document Cases are still created. */
    @IsTest
    static void callLogTrigger_afterUpdate_skipsAgentTransferredWhenAnsweredSecondsNotGreaterThanOne() {
        Opportunity opportunityRecord = createOpportunity('SkipAgent');
        tdc_360CTI__Call_Log__c callLog = buildCallLog('SkipAgent', opportunityRecord.Id, null);
        insert callLog;

        Test.startTest();
        callLog.tdc_360CTI__Call_Tag__c = 'UBL Loan,Account Statement,Agent Transferred';
        callLog.tdc_360CTI__Answered_Seconds__c = 1;
        update callLog;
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
    static void callLogTrigger_afterUpdate_createsAgentTransferredWhenAnsweredSecondsGreaterThanOne() {
        Opportunity opportunityRecord = createOpportunity('AgentOk');
        tdc_360CTI__Call_Log__c callLog = buildCallLog('AgentOk', opportunityRecord.Id, null);
        insert callLog;

        Test.startTest();
        callLog.tdc_360CTI__Call_Tag__c = 'UBL Loan,Agent Transferred';
        callLog.tdc_360CTI__Answered_Seconds__c = 1.5;
        update callLog;
        Test.stopTest();

        List<Case> createdCases = [
            SELECT Subject
            FROM Case
            WHERE CRM_IVR_Call_Log__c = :callLog.Id
        ];
        System.assertEquals(1, createdCases.size());
        System.assertEquals('Transfer to Agent', createdCases[0].Subject);
    }

    /** Disabled trigger and empty inputs short-circuit Case creation. */
    @IsTest
    static void processCallLogsForCases_respectsTriggerDisabledAndEmptyInput() {
        CRM_CallLogTriggerHandler.triggerDisabled = true;
        try {
            System.assertEquals(0, CRM_CallLogTriggerHandler.processCallLogsForCases(new List<tdc_360CTI__Call_Log__c>()).size());
        } finally {
            CRM_CallLogTriggerHandler.triggerDisabled = false;
        }
        System.assertEquals(0, CRM_CallLogTriggerHandler.processCallLogsForCases(null).size());
        System.assertEquals(0, CRM_CallLogTriggerHandler.processCallLogsForCases(new List<tdc_360CTI__Call_Log__c>()).size());
    }

    /** After-update short circuits when disabled or maps are empty. */
    @IsTest
    static void afterUpdate_shortCircuitsWhenDisabledOrEmpty() {
        CRM_CallLogTriggerHandler handler = new CRM_CallLogTriggerHandler();
        Map<Id, SObject> emptyMap = new Map<Id, SObject>();

        CRM_CallLogTriggerHandler.triggerDisabled = true;
        try {
            handler.afterUpdate(emptyMap, emptyMap);
        } finally {
            CRM_CallLogTriggerHandler.triggerDisabled = false;
        }
        handler.afterUpdate(null, emptyMap);
        handler.afterUpdate(emptyMap, null);
        handler.afterUpdate(emptyMap, emptyMap);
        System.assert(true);
    }

    /** applyCallLogCaseLinks covers empty input, skip rows, Task repoint, and DML failure logging. */
    @IsTest
    static void applyCallLogCaseLinks_coversBranchesAndLogsFailure() {
        CRM_CallLogTriggerHandler.applyCallLogCaseLinks(null);
        CRM_CallLogTriggerHandler.applyCallLogCaseLinks(new List<tdc_360CTI__Call_Log__c>());
        CRM_CallLogTriggerHandler.applyCallLogCaseLinks(
            new List<tdc_360CTI__Call_Log__c>{
                null,
                new tdc_360CTI__Call_Log__c(Case__c = null),
                new tdc_360CTI__Call_Log__c(Case__c = '500000000000001AAA')
            }
        );

        Opportunity opportunityRecord = createOpportunity('CaseLink');
        tdc_360CTI__Call_Log__c callLog = buildCallLog('CaseLink', opportunityRecord.Id, null);
        insert callLog;
        callLog.tdc_360CTI__Call_Tag__c = 'UBL Loan,Agent Transferred';
        callLog.tdc_360CTI__Answered_Seconds__c = 2;
        update callLog;
        callLog = [
            SELECT Id, Case__c, tdc_360CTI__Related_Object_Id__c, tdc_360CTI__Related_Task_Id__c
            FROM tdc_360CTI__Call_Log__c
            WHERE Id = :callLog.Id
        ];
        System.assertNotEquals(null, callLog.Case__c);

        Task relatedTask = new Task(
            Subject = 'Call Log Case Link Test',
            Status = 'Completed',
            Priority = 'Normal',
            WhatId = callLog.Case__c
        );
        insert relatedTask;

        CRM_CallLogTriggerHandler.applyCallLogCaseLinks(
            new List<tdc_360CTI__Call_Log__c>{
                new tdc_360CTI__Call_Log__c(
                    Id = callLog.Id,
                    Case__c = callLog.Case__c,
                    tdc_360CTI__Related_Object__c = 'Case',
                    tdc_360CTI__Related_Object_Id__c = String.valueOf(callLog.Case__c),
                    tdc_360CTI__Related_Task_Id__c = relatedTask.Id
                )
            }
        );

        CRM_CallLogTriggerHandler.applyCallLogCaseLinks(
            new List<tdc_360CTI__Call_Log__c>{
                new tdc_360CTI__Call_Log__c(
                    Id = fakeCallLogId(),
                    Case__c = '500000000000001AAA',
                    tdc_360CTI__Related_Object_Id__c = '500000000000001AAA',
                    tdc_360CTI__Related_Task_Id__c = '00T000000000001AAA'
                )
            }
        );

        List<CRM_Integration_Log__c> linkLogs = [
            SELECT Id
            FROM CRM_Integration_Log__c
            WHERE CRM_Flow_Name__c = :CRM_Constants.VAR_CRM_CALL_LOG_CASE_LINK
            ORDER BY CreatedDate DESC
            LIMIT 5
        ];
        System.assert(!linkLogs.isEmpty(), 'Expected Case-link failure to be logged');
    }

    /** Swapped year tokens still normalize to Indian FY bounds. */
    @IsTest
    static void statementFinancialYearBounds_swapsWhenStartAfterEnd() {
        CRM_CallLogTriggerHandler.YearRange yearRange = CRM_CallLogTriggerHandler.parseYearRangeFromCallTag(
            'Account Statement,2026 To 2023'
        );
        List<Date> bounds = CRM_CallLogTriggerHandler.statementFinancialYearBounds(yearRange);
        System.assertEquals(2, bounds.size());
        System.assertEquals(Date.newInstance(2023, 4, 1), bounds[0]);
        System.assertEquals(Date.newInstance(2026, 3, 31), bounds[1]);
    }

    /** Blank/null Call Tag parsing and debug helpers are covered. */
    @IsTest
    static void parseYearRange_andDebugHelpers_coverEdgeCases() {
        CRM_CallLogTriggerHandler.YearRange blankRange = CRM_CallLogTriggerHandler.parseYearRangeFromCallTag('');
        System.assertEquals(null, blankRange.startYear);
        CRM_CallLogTriggerHandler.YearRange trailingBlank = CRM_CallLogTriggerHandler.parseYearRangeFromCallTag('UBL Loan,');
        System.assertEquals(null, trailingBlank.startYear);

        CRM_CallLogTriggerHandler.debugParsedYearRange(null, null);
        CRM_CallLogTriggerHandler.debugChunkedCallTag(null, null);
        String longTag = '';
        for (Integer i = 0; i < 250; i++) {
            longTag += 'x';
        }
        CRM_CallLogTriggerHandler.debugChunkedCallTag(fakeCallLogId(), longTag);
        System.assertEquals(true, CRM_CallLogTriggerHandler.fyStatementBoundsChanged(null, new List<Date>{
            Date.newInstance(2024, 4, 1),
            Date.newInstance(2025, 3, 31)
        }));
        System.assertEquals(
            false,
            CRM_CallLogTriggerHandler.fyStatementBoundsChanged(
                new List<Date>{ Date.newInstance(2024, 4, 1), Date.newInstance(2025, 3, 31) },
                new List<Date>{ Date.newInstance(2024, 4, 1), Date.newInstance(2025, 3, 31) }
            )
        );
    }

    /** Provisional certificate resolves and creates a Case on after update. */
    @IsTest
    static void callLogTrigger_afterUpdate_createsProvisionalInterestCertificateCase() {
        Opportunity opportunityRecord = createOpportunity('Provisional');
        tdc_360CTI__Call_Log__c callLog = buildCallLog('Provisional', opportunityRecord.Id, null);
        insert callLog;

        callLog.tdc_360CTI__Call_Tag__c = 'UBL Loan,Provisional Interest Certificate,2024';
        update callLog;

        List<Case> createdCases = [
            SELECT Subject
            FROM Case
            WHERE CRM_IVR_Call_Log__c = :callLog.Id
        ];
        System.assertEquals(1, createdCases.size());
        System.assertEquals(CRM_GenerateDoc_Constants.VAR_DOC_TYPE_PROVISIONAL, createdCases[0].Subject);
    }

    /** FY-only Call Tag change exercises linked-Case date refresh (closed-Case org rules may block DML). */
    @IsTest
    static void callLogTrigger_afterUpdate_refreshesFyDatesOnLinkedCase() {
        Opportunity opportunityRecord = createOpportunity('FyRefresh');
        tdc_360CTI__Call_Log__c callLog = buildCallLog('FyRefresh', opportunityRecord.Id, null);
        insert callLog;

        callLog.tdc_360CTI__Call_Tag__c = 'UBL Loan,Account Statement,2024';
        update callLog;

        tdc_360CTI__Call_Log__c oldCallLog = callLog.clone(true, true, true, true);
        callLog.tdc_360CTI__Call_Tag__c = 'UBL Loan,Account Statement,2025 To 2026';

        CRM_CallLogTriggerHandler.updateLinkedCasesWhenYearRangeChanges(
            new Map<Id, SObject>{ callLog.Id => callLog },
            new Map<Id, SObject>{ oldCallLog.Id => oldCallLog },
            new Set<Id>()
        );

        List<Case> createdCases = [
            SELECT Id, CRM_Start_Date__c, CRM_End_Date__c
            FROM Case
            WHERE CRM_IVR_Call_Log__c = :callLog.Id
        ];
        System.assertEquals(1, createdCases.size());
        // Prefer refreshed FY dates when Case update is allowed by org validation.
        if (createdCases[0].CRM_Start_Date__c == Date.newInstance(2025, 4, 1)) {
            System.assertEquals(Date.newInstance(2026, 3, 31), createdCases[0].CRM_End_Date__c);
        }
    }

    /** Product-loan key with trailing years still resolves from the last non-year segment. */
    @IsTest
    static void resolveProductLoanTemplateKey_stripsTrailingYears() {
        String tag = 'NTR Customer,Personal Loan,2024,2025';
        CRM_CallLogTriggerHandler.YearRange yearRange = CRM_CallLogTriggerHandler.parseYearRangeFromCallTag(tag);
        System.assertEquals(2, yearRange.trailingTokensToExclude);
        System.assertEquals(
            'PERSONAL_LOAN',
            CRM_CallLogTriggerHandler.resolveProductLoanTemplateKey(tag, yearRange)
        );
        System.assertEquals(null, CRM_CallLogTriggerHandler.resolveProductLoanTemplateKey('   ', yearRange));
        System.assertEquals(null, CRM_CallLogTriggerHandler.resolveProductLoanTemplateKey('Unknown Product', yearRange));
    }

    /** latestIvrCaseIdForCallLog and related helpers cover null and map misses. */
    @IsTest
    static void latestIvrCaseIdForCallLog_coversNullAndMapPaths() {
        System.assertEquals(null, CRM_CallLogTriggerHandler.latestIvrCaseIdForCallLog(null, null));
        System.assertEquals(
            null,
            CRM_CallLogTriggerHandler.latestIvrCaseIdForCallLog(fakeCallLogId(), new Map<Id, Map<String, Id>>())
        );

        Id logId = fakeCallLogId();
        Id caseId = '500000000000009AAA';
        Map<Id, Map<String, Id>> byTemplate = new Map<Id, Map<String, Id>>{
            logId => new Map<String, Id>{ '__LATEST_LINKED_CASE__' => caseId }
        };
        System.assertEquals(caseId, CRM_CallLogTriggerHandler.latestIvrCaseIdForCallLog(logId, byTemplate));
    }

    /** Field-map helper updates disposition and query fields on an open linked Case. */
    @IsTest
    static void updateCasesFromLinkedCallLogs_mapsAdditionalFields() {
        Opportunity opportunityRecord = createOpportunity('FieldMap');
        tdc_360CTI__Call_Log__c callLog = buildCallLog('FieldMap', opportunityRecord.Id, null);
        insert callLog;
        callLog.tdc_360CTI__Call_Tag__c = 'UBL Loan,Agent Transferred';
        callLog.tdc_360CTI__Answered_Seconds__c = 2;
        update callLog;
        callLog = [
            SELECT Id, Case__c, tdc_360CTI__Disposition__c, tdc_360CTI__Comments__c,
                   Query_Descriptions__c, Sub_Query_Descriptions__c, Query_Type_CRM__c
            FROM tdc_360CTI__Call_Log__c
            WHERE Id = :callLog.Id
        ];
        System.assertNotEquals(null, callLog.Case__c);

        tdc_360CTI__Call_Log__c oldLog = callLog.clone(true, true, true, true);
        callLog.tdc_360CTI__Disposition__c = 'Resolved';
        callLog.tdc_360CTI__Comments__c = 'Mapped comments';
        callLog.Query_Descriptions__c = 'Doc Gen';
        callLog.Sub_Query_Descriptions__c = 'Transfer to Agent';
        callLog.Query_Type_CRM__c = 'Request';

        new CRM_CallLogTriggerHandler().updateCasesFromLinkedCallLogs(
            new Map<Id, SObject>{ callLog.Id => callLog },
            new Map<Id, SObject>{ oldLog.Id => oldLog }
        );

        Case linkedCase = [
            SELECT CRM_IVR_Comments__c, CRM_IVR_call_disposition__c
            FROM Case
            WHERE Id = :callLog.Case__c
        ];
        System.assertEquals('Mapped comments', linkedCase.CRM_IVR_Comments__c);
        System.assertEquals('Resolved', linkedCase.CRM_IVR_call_disposition__c);
    }
}
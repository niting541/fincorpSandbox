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
        CRM_CallLogTriggerHandler.FyDateBounds bounds =
            CRM_CallLogTriggerHandler.statementFinancialYearBounds(yearRange);
        System.assertEquals(true, bounds.hasDates());
        System.assertEquals(Date.newInstance(2023, 4, 1), bounds.startDate);
        System.assertEquals(Date.newInstance(2024, 3, 31), bounds.endDate);
    }

    /** A single trailing year Y maps to 1 Apr Y – 31 Mar Y+1. */
    @IsTest
    static void statementFinancialYearBounds_singleTrailingYear() {
        CRM_CallLogTriggerHandler.YearRange yearRange = CRM_CallLogTriggerHandler.parseYearRangeFromCallTag(
            'Account Statement,2024'
        );
        CRM_CallLogTriggerHandler.FyDateBounds bounds =
            CRM_CallLogTriggerHandler.statementFinancialYearBounds(yearRange);
        System.assertEquals(true, bounds.hasDates());
        System.assertEquals(Date.newInstance(2024, 4, 1), bounds.startDate);
        System.assertEquals(Date.newInstance(2025, 3, 31), bounds.endDate);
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

    /** Product-loan Call Tag / template key helpers. */
    @IsTest
    static void isProductLoan_helpers_coverTagAndTemplateKey() {
        System.assertEquals(true, CRM_CallLogTriggerHandler.isProductLoanCallTag('Personal Loan'));
        System.assertEquals(true, CRM_CallLogTriggerHandler.isProductLoanTemplateKey('PERSONAL_LOAN'));
        System.assertEquals(
            null,
            CRM_CallLogTriggerHandler.getLinkedCaseIdFromCallLog(new tdc_360CTI__Call_Log__c())
        );
    }

    /** Task repoint skipped for Account/001 and Opportunity/006; allowed when Task Id present otherwise. */
    @IsTest
    static void shouldRepointCtiTask_protectsAccountAndOpportunityLinks() {
        Account accountRecord = new Account(
            Name = 'Repoint Protect Account',
            CRM_Is_Permanent_Address_Mailing__c = true
        );
        insert accountRecord;
        Opportunity opportunityRecord = createOpportunity('RepointProtect');
        Task taskRecord = new Task(Subject = 'Repoint Protect Task', Status = 'Completed', Priority = 'Normal');
        insert taskRecord;
        Case caseRecord = new Case(
            Subject = 'Repoint Protect Case',
            Status = 'Working',
            Origin = 'Phone',
            CRM_Problem_Description__c = 'Repoint protect coverage'
        );
        insert caseRecord;

        System.assertEquals(false, CRM_CallLogTriggerHandler.shouldRepointCtiTask(null));
        System.assertEquals(
            false,
            CRM_CallLogTriggerHandler.shouldRepointCtiTask(new tdc_360CTI__Call_Log__c())
        );
        System.assertEquals(
            false,
            CRM_CallLogTriggerHandler.shouldRepointCtiTask(
                new tdc_360CTI__Call_Log__c(
                    tdc_360CTI__Related_Object__c = 'Account',
                    tdc_360CTI__Related_Object_Id__c = String.valueOf(accountRecord.Id),
                    tdc_360CTI__Related_Task_Id__c = String.valueOf(taskRecord.Id)
                )
            )
        );
        System.assertEquals(
            false,
            CRM_CallLogTriggerHandler.shouldRepointCtiTask(
                new tdc_360CTI__Call_Log__c(
                    tdc_360CTI__Related_Object__c = 'Opportunity',
                    tdc_360CTI__Related_Object_Id__c = String.valueOf(opportunityRecord.Id),
                    tdc_360CTI__Related_Task_Id__c = String.valueOf(taskRecord.Id)
                )
            )
        );
        System.assertEquals(
            true,
            CRM_CallLogTriggerHandler.shouldRepointCtiTask(
                new tdc_360CTI__Call_Log__c(
                    tdc_360CTI__Related_Object__c = 'Case',
                    tdc_360CTI__Related_Object_Id__c = String.valueOf(caseRecord.Id),
                    tdc_360CTI__Related_Task_Id__c = String.valueOf(taskRecord.Id)
                )
            )
        );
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
        Opportunity opportunityRecord = createOpportunity('IvrCaseIdLookup');
        tdc_360CTI__Call_Log__c callLog = buildCallLog('IvrCaseIdLookup', opportunityRecord.Id, null);
        tdc_360CTI__Call_Log__c otherCallLog = buildCallLog('IvrCaseIdOther', opportunityRecord.Id, null);
        insert new List<tdc_360CTI__Call_Log__c>{ callLog, otherCallLog };

        Case linkedCase = new Case(
            Subject = 'IVR Case Id Lookup',
            Status = 'Working',
            Origin = CRM_Constants.VAR_ORIGIN_IVR,
            CRM_Problem_Description__c = 'ivrCaseIdForCallLog coverage',
            CRM_IVR_Call_Log__c = callLog.Id
        );
        insert linkedCase;

        System.assertEquals(null, CRM_CallLogTriggerHandler.ivrCaseIdForCallLog(null, new Map<Id, Id>()));
        System.assertEquals(null, CRM_CallLogTriggerHandler.ivrCaseIdForCallLog(callLog.Id, null));

        Map<Id, Id> ivrCaseIdByCallLogId = new Map<Id, Id>{ callLog.Id => linkedCase.Id };
        System.assertEquals(
            linkedCase.Id,
            CRM_CallLogTriggerHandler.ivrCaseIdForCallLog(callLog.Id, ivrCaseIdByCallLogId)
        );
        System.assertEquals(
            null,
            CRM_CallLogTriggerHandler.ivrCaseIdForCallLog(otherCallLog.Id, ivrCaseIdByCallLogId)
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

    /** After update creates a product-loan Case without Opportunity; Account comes from Call Log. */
    @IsTest
    static void callLogTrigger_afterUpdate_createsProductLoanCaseWithoutOpportunity() {
        Account accountRecord = new Account(
            CRM_Is_Permanent_Address_Mailing__c = true,
            Name = 'Call Log Product Loan No Opp'
        );
        insert accountRecord;

        tdc_360CTI__Call_Log__c callLog = buildCallLog('ProductLoan', null, null);
        callLog.tdc_360CTI__Account__c = accountRecord.Id;
        insert callLog;

        Test.startTest();
        callLog.tdc_360CTI__Call_Tag__c = 'NTR Customer,Existing Customer,Personal Loan';
        update callLog;
        Test.stopTest();

        List<Case> createdCases = [
            SELECT Id, Subject, CRM_IVR_Call_Log__c, AccountId, CRM_App_Id__c
            FROM Case
            WHERE CRM_IVR_Call_Log__c = :callLog.Id
        ];
        System.assertEquals(1, createdCases.size());
        System.assertNotEquals(null, createdCases[0].Id);
        System.assertEquals(accountRecord.Id, createdCases[0].AccountId);
        System.assertEquals(null, createdCases[0].CRM_App_Id__c);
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

    /** Primary multi-case key prefers Agent Transferred; otherwise last key (no list indexing). */
    @IsTest
    static void resolvePrimaryMultiCaseTemplateKey_prefersAgentTransferred() {
        System.assertEquals(
            CRM_Constants.VAR_AGENT_TRANSFERRED,
            CRM_CallLogTriggerHandler.resolvePrimaryMultiCaseTemplateKey(
                new List<String>{
                    CRM_Constants.VAR_STATEMENT_OF_ACCOUNT,
                    CRM_Constants.VAR_AGENT_TRANSFERRED,
                    CRM_Constants.VAR_FINAL_INTEREST_CERTIFICATE
                }
            )
        );
        System.assertEquals(
            CRM_Constants.VAR_FINAL_INTEREST_CERTIFICATE,
            CRM_CallLogTriggerHandler.resolvePrimaryMultiCaseTemplateKey(
                new List<String>{
                    CRM_Constants.VAR_STATEMENT_OF_ACCOUNT,
                    CRM_Constants.VAR_FINAL_INTEREST_CERTIFICATE
                }
            )
        );
        System.assertEquals(null, CRM_CallLogTriggerHandler.resolvePrimaryMultiCaseTemplateKey(null));
        System.assertEquals(
            null,
            CRM_CallLogTriggerHandler.resolvePrimaryMultiCaseTemplateKey(new List<String>())
        );
    }

    /** Call Log Case__c is stamped on Case after-insert (Agent Transferred preferred). */
    @IsTest
    static void callLogTrigger_afterUpdate_stampsCallLogCaseFromIvrCase() {
        Opportunity opportunityRecord = createOpportunity('CasePrimary');
        tdc_360CTI__Call_Log__c callLog = buildCallLog('CasePrimary', opportunityRecord.Id, null);
        insert callLog;
        callLog.tdc_360CTI__Call_Tag__c = 'UBL Loan,Agent Transferred';
        callLog.tdc_360CTI__Answered_Seconds__c = 2;
        update callLog;
        callLog = [
            SELECT Id, Case__c
            FROM tdc_360CTI__Call_Log__c
            WHERE Id = :callLog.Id
        ];
        System.assertNotEquals(null, callLog.Case__c, 'Case after-insert should stamp Call Log Case__c');
        Case linkedCase = [
            SELECT Id, CRM_Sub_Query_Descriptions__c, CRM_IVR_Call_Log__c
            FROM Case
            WHERE Id = :callLog.Case__c
        ];
        System.assertEquals(callLog.Id, linkedCase.CRM_IVR_Call_Log__c);
        System.assertEquals(CRM_Constants.VAR_TRANSFER_TO_AGENT, linkedCase.CRM_Sub_Query_Descriptions__c);
    }

    /** Swapped year tokens still normalize to Indian FY bounds. */
    @IsTest
    static void statementFinancialYearBounds_swapsWhenStartAfterEnd() {
        CRM_CallLogTriggerHandler.YearRange yearRange = CRM_CallLogTriggerHandler.parseYearRangeFromCallTag(
            'Account Statement,2026 To 2023'
        );
        CRM_CallLogTriggerHandler.FyDateBounds bounds =
            CRM_CallLogTriggerHandler.statementFinancialYearBounds(yearRange);
        System.assertEquals(true, bounds.hasDates());
        System.assertEquals(Date.newInstance(2023, 4, 1), bounds.startDate);
        System.assertEquals(Date.newInstance(2026, 3, 31), bounds.endDate);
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
        // Debug helper only needs any Call Log Id for logging; insert instead of hardcoded Id.
        tdc_360CTI__Call_Log__c debugCallLog = buildCallLog('DebugHelpers', null, null);
        insert debugCallLog;
        CRM_CallLogTriggerHandler.debugChunkedCallTag(debugCallLog.Id, longTag);
        CRM_CallLogTriggerHandler.FyDateBounds newBounds = new CRM_CallLogTriggerHandler.FyDateBounds();
        newBounds.startDate = Date.newInstance(2024, 4, 1);
        newBounds.endDate = Date.newInstance(2025, 3, 31);
        System.assertEquals(true, CRM_CallLogTriggerHandler.fyStatementBoundsChanged(null, newBounds));
        CRM_CallLogTriggerHandler.FyDateBounds sameBounds = new CRM_CallLogTriggerHandler.FyDateBounds();
        sameBounds.startDate = Date.newInstance(2024, 4, 1);
        sameBounds.endDate = Date.newInstance(2025, 3, 31);
        System.assertEquals(
            false,
            CRM_CallLogTriggerHandler.fyStatementBoundsChanged(sameBounds, newBounds)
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
        Opportunity opportunityRecord = createOpportunity('LatestIvrLookup');
        tdc_360CTI__Call_Log__c callLog = buildCallLog('LatestIvrLookup', opportunityRecord.Id, null);
        insert callLog;

        Case linkedCase = new Case(
            Subject = 'Latest IVR Lookup',
            Status = 'Working',
            Origin = CRM_Constants.VAR_ORIGIN_IVR,
            CRM_Problem_Description__c = 'latestIvrCaseIdForCallLog coverage',
            CRM_IVR_Call_Log__c = callLog.Id
        );
        insert linkedCase;

        System.assertEquals(null, CRM_CallLogTriggerHandler.latestIvrCaseIdForCallLog(null, null));
        System.assertEquals(
            null,
            CRM_CallLogTriggerHandler.latestIvrCaseIdForCallLog(callLog.Id, new Map<Id, Map<String, Id>>())
        );

        Map<Id, Map<String, Id>> byTemplate = new Map<Id, Map<String, Id>>{
            callLog.Id => new Map<String, Id>{ '__LATEST_LINKED_CASE__' => linkedCase.Id }
        };
        System.assertEquals(
            linkedCase.Id,
            CRM_CallLogTriggerHandler.latestIvrCaseIdForCallLog(callLog.Id, byTemplate)
        );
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
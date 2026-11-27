/*
* Test class for CRM_InsuranceEmailConsolidation.
* Behaviour under test:
*  - A new / reply-all email carrying the insurance address + a department (corporate/retail/nodal)
*    routing address creates duplicate cases; the non-insurance one is deleted (NO cloning -> no
*    duplicate email on the insurance case, which already holds the native copy via insurance routing).
*  - A reply threaded onto a CLOSED insurance case spawns a new insurance case (Branch A).
*  - Emails without the insurance address, and cases with real history, are left untouched.
*/
@isTest
private class CRM_InsuranceEmailConsolidation_Test {

    private static final String INS_ADDR = System.Label.CRM_InsuranceEmail;
    private static final String CORP_ADDR = System.Label.CRM_CorporateEmail;

    @TestSetup
    static void setup() {
        // Ensure the EmailMessage trigger is enabled (avoids null Value__c NPE in handler).
        insert new CRM_Trigger_Execution_Handler__c(
            SetupOwnerId = UserInfo.getOrganizationId(),
            Value__c = false
        );
    }

    private static Id insuranceRtId() {
        return Schema.SObjectType.Case.getRecordTypeInfosByName().get('Insurance').getRecordTypeId();
    }

    private static Id nonInsuranceRtId() {
        for (Schema.RecordTypeInfo rt : Schema.SObjectType.Case.getRecordTypeInfos()) {
            if (rt.isAvailable() && !rt.isMaster() && rt.getName() != 'Insurance') {
                return rt.getRecordTypeId();
            }
        }
        return null;
    }

    private static Case newCase(Id rtId, String subject) {
        return new Case(RecordTypeId = rtId, Status = 'New', Origin = 'Email', Subject = subject);
    }

    /* withInsAddr=true -> To carries the insurance address + the real corporate routing address (a true mixed email). */
    private static EmailMessage newEmail(Id parentId, String msgId, String headers, Boolean withInsAddr) {
        return new EmailMessage(
            ParentId = parentId,
            Incoming = true,
            Status = '0',
            Subject = 'Test',
            FromAddress = 'customer@example.com',
            ToAddress = (withInsAddr ? INS_ADDR + ';' + CORP_ADDR : CORP_ADDR),
            MessageIdentifier = msgId,
            Headers = headers,
            MessageDate = System.now()
        );
    }

    @isTest
    static void testNewMixedEmailDeletesNonInsuranceCase() {
        Id insRt = insuranceRtId();
        Id otherRt = nonInsuranceRtId();
        System.assertNotEquals(null, otherRt, 'Need a non-insurance record type');

        Case insCase = newCase(insRt, 'Insurance Case');
        Case corpCase = newCase(otherRt, 'Corporate Case');
        insert new List<Case>{ insCase, corpCase };

        insert newEmail(insCase.Id, 'MSG-NEW-1', null, true);
        EmailMessage corpEmail = newEmail(corpCase.Id, 'MSG-NEW-1', null, true);
        insert corpEmail;

        CRM_InsuranceEmailConsolidation.processedIds.clear();
        Test.startTest();
        CRM_InsuranceEmailConsolidation.consolidate(new List<EmailMessage>{ corpEmail });
        Test.stopTest();

        System.assertEquals(0, [SELECT COUNT() FROM Case WHERE Id = :corpCase.Id],
            'Corporate case should be deleted for a new mixed insurance email');
        System.assertEquals(1, [SELECT COUNT() FROM Case WHERE Id = :insCase.Id],
            'Insurance case should remain');
    }

    @isTest
    static void testReplyAllDeletesCorpWithoutDuplicating() {
        // Reply-all lands on a fresh corporate case AND (via insurance routing, simulated here) on the
        // insurance case. Consolidation must delete the corporate copy and must NOT add a clone onto the
        // insurance case (no duplicate). The insurance case keeps exactly its native email(s).
        Id insRt = insuranceRtId();
        Id otherRt = nonInsuranceRtId();

        Case insCase = newCase(insRt, 'Insurance Case');
        Case corpCase = newCase(otherRt, 'Corporate Case');
        insert new List<Case>{ insCase, corpCase };

        // Insurance case already holds the native copy of the reply (what E2C insurance routing would create).
        insert newEmail(insCase.Id, 'REPLY-1', null, true);
        // The corporate routing copy of the same reply.
        EmailMessage corpReply = newEmail(corpCase.Id, 'REPLY-1', 'In-Reply-To: <ORIG-1>', true);
        insert corpReply;

        CRM_InsuranceEmailConsolidation.processedIds.clear();
        Test.startTest();
        CRM_InsuranceEmailConsolidation.consolidate(new List<EmailMessage>{ corpReply });
        Test.stopTest();

        System.assertEquals(0, [SELECT COUNT() FROM Case WHERE Id = :corpCase.Id],
            'Corporate case should be deleted');
        System.assertEquals(1, [SELECT COUNT() FROM EmailMessage WHERE ParentId = :insCase.Id],
            'Insurance case must keep exactly its native copy - no duplicate clone added');
    }

    @isTest
    static void testNoInsuranceAddressUntouched() {
        Id otherRt = nonInsuranceRtId();
        Case corpCase = newCase(otherRt, 'Corporate Case');
        insert corpCase;

        EmailMessage corpEmail = newEmail(corpCase.Id, 'MSG-NOINS', null, false); // no insurance address
        insert corpEmail;

        CRM_InsuranceEmailConsolidation.processedIds.clear();
        Test.startTest();
        CRM_InsuranceEmailConsolidation.consolidate(new List<EmailMessage>{ corpEmail });
        Test.stopTest();

        System.assertEquals(1, [SELECT COUNT() FROM Case WHERE Id = :corpCase.Id],
            'Case without the insurance address must be left untouched');
    }

    @isTest
    static void testMarkCasesAckReadyFlagsSurvivor() {
        // markCasesAckReady (called from the EmailMessage after-insert handler, AFTER consolidation) flags the
        // parent case of a surviving incoming email so its acknowledgment email can fire. Deleted duplicate
        // cases are not returned by its query, so they are never flagged. Also verifies null/empty are no-ops.
        Id otherRt = nonInsuranceRtId();
        Case corpCase = newCase(otherRt, 'Survivor Case');
        insert corpCase;
        System.assertEquals(false, [SELECT CRM_Ack_Ready__c FROM Case WHERE Id = :corpCase.Id].CRM_Ack_Ready__c,
            'Case should start not ack-ready');

        // In-memory email pointing at the surviving case (no insert -> isolate the method from trigger/flow).
        EmailMessage em = new EmailMessage(ParentId = corpCase.Id, Incoming = true, Status = '0',
            Subject = 'x', FromAddress = 'c@x.com', ToAddress = CORP_ADDR, MessageDate = System.now());

        Test.startTest();
        CRM_EmailMessageExecution.markCasesAckReady(null);                       // safe no-op
        CRM_EmailMessageExecution.markCasesAckReady(new List<EmailMessage>());   // safe no-op
        CRM_EmailMessageExecution.markCasesAckReady(new List<EmailMessage>{ em });
        Test.stopTest();

        System.assertEquals(true, [SELECT CRM_Ack_Ready__c FROM Case WHERE Id = :corpCase.Id].CRM_Ack_Ready__c,
            'A surviving case should be flagged ack-ready by markCasesAckReady');
    }

    @isTest
    static void testExistingCaseWithHistoryUntouched() {
        Id otherRt = nonInsuranceRtId();
        Case corpCase = newCase(otherRt, 'Existing Corporate Case');
        insert corpCase;

        // Two incoming emails -> the case has real history (count > 1).
        insert newEmail(corpCase.Id, 'HIST-1', null, false);
        EmailMessage reply = newEmail(corpCase.Id, 'HIST-2', null, true); // insurance on a later reply
        insert reply;

        CRM_InsuranceEmailConsolidation.processedIds.clear();
        Test.startTest();
        CRM_InsuranceEmailConsolidation.consolidate(new List<EmailMessage>{ reply });
        Test.stopTest();

        System.assertEquals(1, [SELECT COUNT() FROM Case WHERE Id = :corpCase.Id],
            'A pre-existing case with history must never be deleted');
    }

    @isTest
    static void testReplyToClosedInsuranceCreatesNewCase() {
        Id insRt = insuranceRtId();
        Case insCase = newCase(insRt, 'Insurance Case');
        insert insCase;

        // Close it; if org validation blocks closing, skip gracefully.
        try {
            update new Case(Id = insCase.Id, Status = 'Closed');
        } catch (Exception e) { /* org-specific close rules */ }
        if ([SELECT Status FROM Case WHERE Id = :insCase.Id].Status != 'Closed') { return; }

        // A reply threads onto the CLOSED insurance case (Branch A) -> should spawn a new insurance case.
        // Suppress consolidation during the raw insert; invoke it once explicitly on the committed record.
        CRM_InsuranceEmailConsolidation.bypass = true;
        EmailMessage insReply = new EmailMessage(
            ParentId = insCase.Id, Incoming = true, Status = '0', Subject = 'Reply',
            FromAddress = 'customer@example.com', ToAddress = INS_ADDR,
            MessageIdentifier = 'CLOSED-REPLY', MessageDate = System.now()
        );
        insert insReply;

        CRM_InsuranceEmailConsolidation.bypass = false;
        CRM_InsuranceEmailConsolidation.processedIds.clear();
        Test.startTest();
        CRM_InsuranceEmailConsolidation.consolidate(new List<EmailMessage>{ insReply });
        Test.stopTest();

        List<Case> newCases = [SELECT Id, OwnerId FROM Case
            WHERE RecordTypeId = :insRt AND CRM_Linking_Parent_CaseId__c = :insCase.Id];
        System.assertEquals(1, newCases.size(),
            'A new insurance case linked to the closed case should be created');

        // Defect #1: the new case must be owned by the "Insurance Queue" (not the Insurance Mailing Queue).
        List<Group> insQ = [SELECT Id FROM Group
            WHERE Type = 'Queue' AND DeveloperName = 'CRM_Insurance_Queue' LIMIT 1];
        if (!insQ.isEmpty()) {
            System.assertEquals(insQ[0].Id, newCases[0].OwnerId,
                'New case should be owned by the Insurance Queue');
        }

        // Defect #2: the reply must move to the new case, leaving nothing on the closed case.
        System.assertEquals(0, [SELECT COUNT() FROM EmailMessage
            WHERE ParentId = :insCase.Id AND Incoming = true],
            'The closed case should no longer hold the reply email');
        System.assertEquals(1, [SELECT COUNT() FROM EmailMessage
            WHERE ParentId = :newCases[0].Id AND Incoming = true],
            'The reply should live on the new case');
    }

    @isTest
    static void testDeduplicatesRepliesOnInsuranceCase() {
        // Native E2C can thread one reply (sent to several routing addresses) onto the same insurance case
        // once per address -> identical copies. Consolidation must collapse them to one.
        Id insRt = insuranceRtId();
        Case insCase = newCase(insRt, 'Insurance Case');
        insert insCase;

        insert new EmailMessage(ParentId = insCase.Id, Incoming = true, Status = '0', Subject = 'Orig',
            FromAddress = 'customer@example.com', ToAddress = INS_ADDR, MessageIdentifier = 'ORIG', MessageDate = System.now());
        insert new EmailMessage(ParentId = insCase.Id, Incoming = true, Status = '0', Subject = 'Re: Orig',
            FromAddress = 'customer@example.com', ToAddress = INS_ADDR, MessageIdentifier = 'DUP-1', MessageDate = System.now());
        EmailMessage copy2 = new EmailMessage(ParentId = insCase.Id, Incoming = true, Status = '0', Subject = 'Re: Orig',
            FromAddress = 'customer@example.com', ToAddress = INS_ADDR, MessageIdentifier = 'DUP-1', MessageDate = System.now());
        insert copy2;

        CRM_InsuranceEmailConsolidation.processedIds.clear();
        Test.startTest();
        CRM_InsuranceEmailConsolidation.consolidate(new List<EmailMessage>{ copy2 });
        Test.stopTest();

        System.assertEquals(1, [SELECT COUNT() FROM EmailMessage
            WHERE ParentId = :insCase.Id AND MessageIdentifier = 'DUP-1'],
            'Duplicate reply copies on the insurance case should be collapsed to one');
    }

    @isTest
    static void testSecondEmailSameTransactionNotBlocked() {
        // E2C creates one case+email per routing address as SEPARATE inserts in ONE transaction, so
        // consolidation is invoked multiple times in that transaction. The per-id guard must let each
        // distinct email through (a plain boolean guard wrongly skipped every email after the first).
        Id insRt = insuranceRtId();
        Id otherRt = nonInsuranceRtId();
        Case insCase = newCase(insRt, 'Ins');
        Case corpCase = newCase(otherRt, 'Corp');
        insert new List<Case>{ insCase, corpCase };

        // Real-bug shape: To = retail + corporate, Cc = insurance.
        String toAddr = System.Label.CRM_Customer_care_Email + '; ' + System.Label.CRM_CorporateEmail;
        String ccAddr = INS_ADDR;
        CRM_InsuranceEmailConsolidation.bypass = true;
        EmailMessage insE = new EmailMessage(ParentId = insCase.Id, Incoming = true, Status = '0', Subject = 'M',
            FromAddress = 'c@x.com', ToAddress = toAddr, CcAddress = ccAddr, MessageIdentifier = 'MULTI-1', MessageDate = System.now());
        EmailMessage corpE = new EmailMessage(ParentId = corpCase.Id, Incoming = true, Status = '0', Subject = 'M',
            FromAddress = 'c@x.com', ToAddress = toAddr, CcAddress = ccAddr, MessageIdentifier = 'MULTI-1', MessageDate = System.now());
        insert new List<EmailMessage>{ insE, corpE };
        CRM_InsuranceEmailConsolidation.bypass = false;
        CRM_InsuranceEmailConsolidation.processedIds.clear();

        Test.startTest();
        // Two separate invocations in the same transaction (no clearing between) - as E2C does.
        CRM_InsuranceEmailConsolidation.consolidate(new List<EmailMessage>{ insE });
        CRM_InsuranceEmailConsolidation.consolidate(new List<EmailMessage>{ corpE });
        Test.stopTest();

        System.assertEquals(1, [SELECT COUNT() FROM Case WHERE Id = :insCase.Id], 'Insurance case survives');
        System.assertEquals(0, [SELECT COUNT() FROM Case WHERE Id = :corpCase.Id],
            'Corporate case from the 2nd invocation must be deleted (not blocked by the 1st)');
    }

    @isTest
    static void testBccInsuranceDeletesSiblingByMessageId() {
        // Insurance in BCC: the corporate/retail copies carry NO insurance address (BCC is hidden from them).
        // Detection must fall back to the shared MessageIdentifier with the Insurance case.
        Id insRt = insuranceRtId();
        Id otherRt = nonInsuranceRtId();
        Case insCase = newCase(insRt, 'Ins');
        Case corpCase = newCase(otherRt, 'Corp');
        insert new List<Case>{ insCase, corpCase };

        String toAddr = System.Label.CRM_Customer_care_Email + '; ' + System.Label.CRM_CorporateEmail; // no insurance addr
        CRM_InsuranceEmailConsolidation.bypass = true;
        EmailMessage insE = new EmailMessage(ParentId = insCase.Id, Incoming = true, Status = '0', Subject = 'B',
            FromAddress = 'c@x.com', ToAddress = toAddr, MessageIdentifier = 'BCC-1', MessageDate = System.now());
        EmailMessage corpE = new EmailMessage(ParentId = corpCase.Id, Incoming = true, Status = '0', Subject = 'B',
            FromAddress = 'c@x.com', ToAddress = toAddr, MessageIdentifier = 'BCC-1', MessageDate = System.now());
        insert new List<EmailMessage>{ insE, corpE };
        CRM_InsuranceEmailConsolidation.bypass = false;
        CRM_InsuranceEmailConsolidation.processedIds.clear();

        Test.startTest();
        // Process the corporate copy alone (no insurance address on it) - must still be detected via MessageId.
        CRM_InsuranceEmailConsolidation.consolidate(new List<EmailMessage>{ corpE });
        Test.stopTest();

        System.assertEquals(0, [SELECT COUNT() FROM Case WHERE Id = :corpCase.Id],
            'Corporate case must be deleted via shared MessageIdentifier even when insurance was only in BCC');
        System.assertEquals(1, [SELECT COUNT() FROM Case WHERE Id = :insCase.Id], 'Insurance case remains');
    }

    @isTest
    static void testConsolidateDeletesCorporateCase() {
        // The Invocable run()/Request are currently commented out in the class (the class is invoked directly
        // from the EmailMessage trigger handler), so this drives the same scenario through consolidate():
        // a corporate case created from an insurance-mixed email is deleted.
        Id insRt = insuranceRtId();
        Id otherRt = nonInsuranceRtId();

        Case insCase = newCase(insRt, 'Insurance Case');
        Case corpCase = newCase(otherRt, 'Corporate Case');
        insert new List<Case>{ insCase, corpCase };

        insert newEmail(insCase.Id, 'INV-1', null, true);
        EmailMessage corpEmail = newEmail(corpCase.Id, 'INV-2', null, true);
        insert corpEmail;

        CRM_InsuranceEmailConsolidation.processedIds.clear();
        Test.startTest();
        CRM_InsuranceEmailConsolidation.consolidate(new List<EmailMessage>{ corpEmail });
        Test.stopTest();

        System.assertEquals(0, [SELECT COUNT() FROM Case WHERE Id = :corpCase.Id],
            'A corporate case from an insurance-mixed email should be deleted');
    }

    @isTest
    static void testNormalizeHelper() {
        System.assertEquals('abc@x', CRM_InsuranceEmailConsolidation.normalize('<ABC@X>'),
            'normalize should strip brackets and lowercase');
        System.assertEquals(null, CRM_InsuranceEmailConsolidation.normalize('  '),
            'normalize of blank should be null');
    }
}
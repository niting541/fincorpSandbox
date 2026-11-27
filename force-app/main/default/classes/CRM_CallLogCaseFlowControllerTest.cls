/**
 * UPDATED: Call Log Case Flow - tests for CRM_CallLogCaseFlowController.
 */
@IsTest
private class CRM_CallLogCaseFlowControllerTest {
    @IsTest
    static void getCallLogContext_and_primary_update() {
        Account acc = new Account(Name = 'CallLog Flow Test Acc');
        insert acc;

        Opportunity opp = new Opportunity(
            Name = 'CallLog Flow Test LAN',
            StageName = 'Prospecting',
            CloseDate = Date.today().addDays(30),
            AccountId = acc.Id
        );
        insert opp;

        tdc_360CTI__Call_Log__c callLog = new tdc_360CTI__Call_Log__c(
            tdc_360CTI__Account__c = acc.Id,
            tdc_360CTI__Opportunity__c = opp.Id
        );
        insert callLog;

        Case cas = new Case(
            Subject = 'CallLog Primary Test',
            AccountId = acc.Id,
            CRM_App_Id__c = opp.Id,
            CRM_IVR_Call_Log__c = callLog.Id,
            CRM_Case_Primary__c = true
        );
        insert cas;

        Test.startTest();
        CRM_CallLogCaseFlowController.CallLogContext ctx =
            CRM_CallLogCaseFlowController.getCallLogContext(callLog.Id);
        List<Opportunity> opps = CRM_CallLogCaseFlowController.getOpportunitiesForAccount(acc.Id);
        CRM_CallLogCaseFlowController.applyCasePrimaryToCallLog(callLog.Id, cas.Id, true);
        CRM_CallLogCaseFlowController.applyCasePrimaryToCallLog(callLog.Id, cas.Id, false);
        Test.stopTest();

        System.assertEquals(callLog.Id, ctx.callLogId);
        System.assertEquals(acc.Id, ctx.accountId);
        System.assertEquals(opp.Id, ctx.opportunityId);
        System.assert(!opps.isEmpty(), 'Expected opportunities for account');
        System.assertEquals(
            true,
            CRM_CallLogCaseFlowController.isOpportunityRelatedToAccount(opp.Id, acc.Id),
            'Opp should belong to Account'
        );
        System.assertEquals(
            false,
            CRM_CallLogCaseFlowController.isOpportunityRelatedToAccount(opp.Id, null),
            'Null Account should not match'
        );

        tdc_360CTI__Call_Log__c updated = [
            SELECT Case__c FROM tdc_360CTI__Call_Log__c WHERE Id = :callLog.Id
        ];
        System.assertEquals(cas.Id, updated.Case__c, 'Primary=true should set Call Log Case__c');
    }
}
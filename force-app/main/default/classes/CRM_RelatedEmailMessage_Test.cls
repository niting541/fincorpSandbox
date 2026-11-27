@IsTest
private class CRM_RelatedEmailMessage_Test {

    @IsTest
    static void testGetEmailsByOpportunity() {

        // 1. Create test Opportunity
        Opportunity opp = new Opportunity(
            Name = 'Test Opp',
            StageName = 'Prospecting',
            CloseDate = Date.today(),
            CRM_LMS_ApplicationId__c = '1234'
        );
        insert opp;

        // 2. Create EmailMessage
        // EmailMessage requires: Status, Incoming, MessageDate, Subject
        EmailMessage em = new EmailMessage(
            Subject = 'Test Email',
            FromAddress = 'sender@test.com',
            ToAddress = 'receiver@test.com',
            MessageDate = System.now(),
            Incoming = false,
            Status = '3',      // numeric value that should map to "Sent"
            RelatedToId = opp.Id
        );
        insert em;

        // 3. Create EmailMessageRelation (required for EmailMessage in many orgs)
        /*EmailMessageRelation emr = new EmailMessageRelation(
            EmailMessageId = em.Id,
            RelationId = opp.Id,
            RelationType = 'RelatedTo' // Required for linking
        );
        insert emr;*/

        Test.startTest();
        List<CRM_RelatedEmailMessage.EmailMessageWrapper> result =
            CRM_RelatedEmailMessage.getEmailsByOpportunity(opp.Id);
        Test.stopTest();

        // 4. Assertions
        System.assertEquals(1, result.size(), 'One email should be returned');

        CRM_RelatedEmailMessage.EmailMessageWrapper wrap = result[0];

        System.assertEquals(em.Id, wrap.Id, 'Email Id should match');
        System.assertEquals('Test Email', wrap.Subject, 'Subject should match');
        System.assertEquals('Sent', wrap.StatusLabel, 'Status should map correctly from numeric "3"');
        System.assertNotEquals(null, wrap.MessageDate, 'MessageDate should not be null');
    }


    @IsTest
    static void testNullOpportunity() {
        Test.startTest();
        List<CRM_RelatedEmailMessage.EmailMessageWrapper> result =
            CRM_RelatedEmailMessage.getEmailsByOpportunity(null);
        Test.stopTest();

        System.assertEquals(0, result.size(), 'Should return empty list for null Id');
    }
}
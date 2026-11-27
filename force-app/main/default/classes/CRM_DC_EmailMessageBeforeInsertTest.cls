@isTest
public class CRM_DC_EmailMessageBeforeInsertTest {
@isTest
static void testReplyToEmailMessageIdNullified() {
// Step 1: Create a parent EmailMessage (to use its Id)
EmailMessage parentEmail = new EmailMessage(
Subject = 'Parent Email',
FromAddress = 'sender@example.com',
ToAddress = 'receiver@example.com',
Incoming = false,
Status = '3', // Sent
TextBody = 'Parent email content'
);
insert parentEmail;
// Step 2: Create a child EmailMessage that refers to the parent
EmailMessage emailMsg = new EmailMessage(
Subject = 'Reply Email',
FromAddress = 'test@example.com',
ToAddress = 'recipient@example.com',
Incoming = false,
Status = '3',
TextBody = 'Reply email content.',
DataArchiva_Old_Id__c = 'ARCH12345', // Custom field presenT
    ReplyToEmailMessageId = parentEmail.Id
);
Test.startTest();
insert emailMsg;
Test.stopTest();
// Validate that the trigger nullified the ReplyToEmailMessageId
EmailMessage insertedEmail = [
SELECT Id, ReplyToEmailMessageId
FROM EmailMessage
WHERE Id = :emailMsg.Id
];
System.assertEquals(null, insertedEmail.ReplyToEmailMessageId,'ReplyToEmailMessageId should be null when DataArchiva_Old_Id__c is set.');
}
@isTest
static void testReplyToEmailMessageIdPreserved() {
// Step 1: Create a parent EmailMessage
EmailMessage parentEmail = new EmailMessage(
Subject = 'Parent Email 2',
FromAddress = 'sender@example.com',
ToAddress = 'receiver@example.com',
Incoming = false,
Status = '3',
TextBody = 'Parent email content'
);
insert parentEmail;
// Step 2: Create a child EmailMessage that refers to it, without the custom field
EmailMessage emailMsg = new EmailMessage(
Subject = 'Reply Email 2',
FromAddress = 'test@example.com',
ToAddress = 'recipient@example.com',
Incoming = false,
Status = '3',
TextBody = 'Reply email content.',
ReplyToEmailMessageId = parentEmail.Id);
Test.startTest();
insert emailMsg;
Test.stopTest();
    EmailMessage insertedEmail = [
SELECT Id, ReplyToEmailMessageId
FROM EmailMessage
WHERE Id = :emailMsg.Id
];
System.assertEquals(parentEmail.Id, insertedEmail.ReplyToEmailMessageId,'ReplyToEmailMessageId should be preserved when DataArchiva_Old_Id__c is not set.');
}
                    }
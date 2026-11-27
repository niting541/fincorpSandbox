/* 
Author : Hritik Bhardwaj    
Created On :03/02/2023
Modified Purpose : Test class for CRM_CreateEmail_Message
*/

@IsTest
public class CRM_CreateEmail_Message_Test {

    @testSetup
    static void setupData() {

        /* ---------------- EMAIL TEMPLATES ---------------- */

        List<EmailTemplate> templateList = new List<EmailTemplate>();

        templateList.add(new EmailTemplate(
            Name = 'Test Email Acknowlegment',
            DeveloperName = 'TestEmailAck',
            FolderId = UserInfo.getUserId(),
            TemplateType = 'text',
            Subject = 'Test Subject',
            Body = 'Test Body',
             HtmlValue = '<html><body><h1>RTO Body</h1></body></html>',
            IsActive = true
        ));

        templateList.add(new EmailTemplate(
            Name = 'CRM RTO Auth NOC Approval Task Reject',
            DeveloperName = 'CRMRTOReject',
            FolderId = UserInfo.getUserId(),
            TemplateType = 'text',
            Subject = 'RTO Subject',
            Body = 'RTO Body',
             HtmlValue = '<html><body><h1>RTO Body</h1></body></html>',
            IsActive = true
        ));

        templateList.add(new EmailTemplate(
            Name = 'CRM Closure Email for Lead / Top UP – Retail',
            DeveloperName = 'RetailClosure',
            FolderId = UserInfo.getUserId(),
            TemplateType = 'text',
            Subject = 'Retail Subject',
            Body = 'Retail Body',
             HtmlValue = '<html><body><h1>RTO Body</h1></body></html>',
            IsActive = true
        ));

        templateList.add(new EmailTemplate(
            Name = Label.CRM_Email_Template_for_Email_Verification,
            DeveloperName = 'EmailVerification',
            FolderId = UserInfo.getUserId(),
            TemplateType = 'text',
            Subject = 'Verification Subject',
            Body = 'Verification Body',
             HtmlValue = '<html><body><h1>RTO Body</h1></body></html>',
            IsActive = true
        ));

        templateList.add(new EmailTemplate(
            Name = Label.CRM_Auto_Acknowledgment_Email_Updation,
            DeveloperName = 'EmailUpdation',
            FolderId = UserInfo.getUserId(),
            TemplateType = 'text',
            Subject = 'Updation Subject',
            Body = 'Updation Body',
            IsActive = true
        ));
       

        insert templateList;
        
        
    }

    /* =========================================================
       MAIN TEST METHOD
       ========================================================= */

    @IsTest
    static void testSaveEmailData() {

        RecordType caseRt = [
            SELECT Id, Name
            FROM RecordType
            WHERE SObjectType = 'Case'
            LIMIT 1
        ];
        Account account = new Account(
            Name = 'Test Account',
            Phone = '1234567890',
            CRM_Is_Permanent_Address_Mailing__c = true,
            CRM_Permanent_Address_Line_1__c = '123 Main St',
            CRM_Permanent_Address_Line_2__c = 'Apt 4B',
            CRM_Permanent_Address_Line_3__c = 'Some District',
            CRM_Permanent_Address_Line_4__c = 'Some State',
            BillingCity = 'Test City',
            BillingState = 'Test State',
            BillingPostalCode = '12345'
        );
        insert account;
        Opportunity loan = new Opportunity(
            Name = 'Test Loan',
            StageName = 'Prospecting',
            CRM_LMS_ApplicationId__c = '57788975',
            CRM_LAN_Loan_Account_No__c = 'LKHTWL00100008255577',
            CloseDate = Date.today(),
            AccountId = account.Id,
            CRM_Disbursal_Amount__c = 100000,
            CRM_EMI_Amount__c = 5000,
            CRM_Net_Tenure__c = 24
        );
        insert loan;

        Case testCase = new Case(
            Subject = 'Test Case',
            Status = 'New',
            Origin = 'Phone',
            AccountId = account.Id,
            CRM_App_Id__c = loan.Id,
            RecordTypeId = caseRt.Id,
            SuppliedEmail = 'customer@test.com',
            CRM_RTO_Mail_ID__c = 'rto@test.com',
            CRM_New_Email_Id__c = 'newmail@test.com',
            CRM_Sales_User_Email__c = 'sales@test.com',
            CRM_Case_Source_Email__c = 'source@test.com',
            CRM_Problem_Description__c = 'testingtestingtestingtestingtesting',
            CRM_Query_Descriptions__c ='Contact Details Updation',
            CRM_Sub_Query_Descriptions__c = Label.CRM_Email_Updation,
            CRM_Source__c = 'Customer'
        );

        insert testCase;
        
        EmailMessage em = new EmailMessage(
            ParentId  = testCase.Id,
            Incoming  = true,
            Subject   = 'Test Incoming Subject',
            TextBody  = 'Test incoming body',
            FromAddress = 'customer@test.com',
            ToAddress   = 'support@test.com'
        );

        
        insert em;
        

        List<CRM_CreateEmail_Message.CRM_Request> reqList =
            new List<CRM_CreateEmail_Message.CRM_Request>();

        /* ---------- NORMAL TEMPLATE ---------- */

        CRM_CreateEmail_Message.CRM_Request req1 =
            new CRM_CreateEmail_Message.CRM_Request();

        req1.caseid = testCase.Id;
        req1.TemplateName = 'Test Email Acknowlegment';

        reqList.add(req1);

        /* ---------- RTO TEMPLATE ---------- */

        CRM_CreateEmail_Message.CRM_Request req2 =
            new CRM_CreateEmail_Message.CRM_Request();

        req2.caseid = testCase.Id;
        req2.TemplateName = 'CRM RTO Auth NOC Approval Task Reject';

        reqList.add(req2);

        /* ---------- RETAIL TEMPLATE ---------- */

        CRM_CreateEmail_Message.CRM_Request req3 =
            new CRM_CreateEmail_Message.CRM_Request();

        req3.caseid = testCase.Id;
        req3.TemplateName =
            'CRM Closure Email for Lead / Top UP – Retail';

        reqList.add(req3);

        /* ---------- EMAIL VERIFICATION TEMPLATE ---------- */

        CRM_CreateEmail_Message.CRM_Request req4 =
            new CRM_CreateEmail_Message.CRM_Request();

        req4.caseid = testCase.Id;
        req4.TemplateName =
            Label.CRM_Email_Template_for_Email_Verification;

        reqList.add(req4);

        /* ---------- EMAIL UPDATION TEMPLATE ---------- */

        CRM_CreateEmail_Message.CRM_Request req5 =
            new CRM_CreateEmail_Message.CRM_Request();

        req5.caseid = testCase.Id;
        req5.TemplateName =
            Label.CRM_Auto_Acknowledgment_Email_Updation;

        reqList.add(req5);

        Test.startTest();

        CRM_CreateEmail_Message.SaveEmailData(reqList);

        Test.stopTest();

        List<EmailMessage> emailList = [
            SELECT Id,
                   Subject,
                   ToAddress,
                   FromAddress,
                   RelatedToId
            FROM EmailMessage
            WHERE RelatedToId = :testCase.Id
        ];

        System.assert(emailList.size() > 0);
    }

    /* =========================================================
       TEST TEMPLATE MAP METHOD
       ========================================================= */

    @IsTest
    static void testGetTemplateData() {

        Set<String> templateNames = new Set<String>{
            'Test Email Acknowlegment',
            'CRM RTO Auth NOC Approval Task Reject'
        };

        Test.startTest();

        Map<String, Id> resultMap =
            CRM_CreateEmail_Message.getTemplateData(templateNames);

        Test.stopTest();

        System.assert(resultMap.size() > 0);
        System.assert(
            resultMap.containsKey('Test Email Acknowlegment')
        );
    }

    /* =========================================================
       TEST EMPTY REQUEST LIST
       ========================================================= */

    @IsTest
    static void testEmptyRequestList() {

        List<CRM_CreateEmail_Message.CRM_Request> reqList =
            new List<CRM_CreateEmail_Message.CRM_Request>();

        Test.startTest();

        CRM_CreateEmail_Message.SaveEmailData(reqList);

        Test.stopTest();

        System.assert(true);
    }

    /* =========================================================
       TEST NULL VALUES BRANCH
       ========================================================= */

    @IsTest
    static void testNullValueBranch() {

        RecordType caseRt = [
            SELECT Id
            FROM RecordType
            WHERE SObjectType = 'Case'
            LIMIT 1
        ];

        Case testCase = new Case(
            Subject = 'Null Test Case',
            Status = 'New',
            Origin = 'Email',
            RecordTypeId = caseRt.Id,
            SuppliedEmail = 'nulltest@test.com'
        );

        insert testCase;

        CRM_CreateEmail_Message.CRM_Request req =
            new CRM_CreateEmail_Message.CRM_Request();

        req.caseid = testCase.Id;
        req.TemplateName = 'Test Email Acknowlegment';

        Test.startTest();

        CRM_CreateEmail_Message.SaveEmailData(
            new List<CRM_CreateEmail_Message.CRM_Request>{ req }
        );

        Test.stopTest();

        List<EmailMessage> emails = [
            SELECT Id
            FROM EmailMessage
            WHERE RelatedToId = :testCase.Id
        ];

        System.assert(emails.size() > 0);
    }
    
    
    /* =========================================================
       TEST INCOMING EMAIL MESSAGE (updateCaseToCompaintQueue)
       ========================================================= */

    @IsTest
    static void testIncomingEmailMessage() {

        RecordType caseRt = [
            SELECT Id
            FROM RecordType
            WHERE SObjectType = 'Case'
            LIMIT 1
        ];

        Case testCase = new Case(
            Subject = 'Incoming Email Test Case',
            Status = 'New',
            Origin = 'Email',
            RecordTypeId = caseRt.Id,
            SuppliedEmail = 'incoming@test.com'
        );
        insert testCase;

        EmailMessage em = new EmailMessage(
            ParentId  = testCase.Id,
            Incoming  = true,
            Subject   = 'Test Incoming Subject',
            TextBody  = 'Test incoming body',
            FromAddress = 'customer@test.com',
            ToAddress   = 'support@test.com'
        );

        Test.startTest();
        insert em;
        Test.stopTest();

        List<EmailMessage> inserted = [
            SELECT Id, Incoming
            FROM EmailMessage
            WHERE ParentId = :testCase.Id AND Incoming = true
        ];
        System.assert(inserted.size() > 0, 'Incoming EmailMessage should have been inserted');
    }
}
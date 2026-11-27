@isTest
public class CRM_ProtectedDocController_Test {

    static Id createTestLoan() {
        Account acc = new Account(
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
        insert acc;

        Opportunity opp = new Opportunity(
            Name = 'Test Loan',
            StageName = 'Closed Won',
            CloseDate = Date.today(),
            AccountId = acc.Id,
            CRM_LAN_Loan_Account_No__c = 'HCFAHMLAP00003309054',
            CRM_LMS_ApplicationId__c = '4388450',
            Amount = 100000,
            CRM_Principal_Outstanding__c = 50000,
            CRM_EMI_Overdue__c = 1000
        );
        insert opp;

        return opp.Id;
    }

    @isTest
    static void testPrepareDownload() {
        Id loanId = createTestLoan();
        Test.startTest();
        PageReference pageRef = Page.CRM_GenericProtectedPreview;
        Test.setCurrentPage(pageRef);
        ApexPages.currentPage().getParameters().put('loanId', loanId);
        ApexPages.currentPage().getParameters().put('targetPage', 'TestDoc');
        CRM_ProtectedDocController ctrl = new CRM_ProtectedDocController();
        ctrl.prepareDownload();
        Test.stopTest();
        System.assertNotEquals(null, ctrl.base64Data);
       // System.assert(ctrl.fileName.contains('Preview_Protected'));
    }

    @isTest
    static void testProtectAndDownload() {

        Id loanId = createTestLoan();
        Blob samplePdf = Blob.valueOf('Dummy PDF');
        String base64 = EncodingUtil.base64Encode(samplePdf);
        Test.startTest();
        String result = CRM_ProtectedDocController.protectAndDownload(base64, loanId,'TestDoc');
        Test.stopTest();
        System.assertNotEquals(null, result);
    }

    @isTest
    static void testProtectSOAAndDownload() {
        Id loanId = createTestLoan();
        Blob pdfBlob = Blob.valueOf('Sample PDF');
        ContentVersion cv = new ContentVersion(Title = 'SOA Test', PathOnClient = 'soa.pdf', VersionData = pdfBlob);
        insert cv;

        ContentDocumentLink link = new ContentDocumentLink(
            ContentDocumentId = [SELECT ContentDocumentId FROM ContentVersion WHERE Id = :cv.Id].ContentDocumentId,
            LinkedEntityId = loanId,
            ShareType = 'V'
        );
        insert link;
        Test.startTest();
        String result = CRM_ProtectedDocController.protectSOAAndDownload(loanId);
        Test.stopTest();
        System.assertNotEquals(null, result);
    }
}
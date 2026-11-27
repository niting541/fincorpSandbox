@IsTest
public class CRM_GenericPdfPreviewCtrl_Test {
@testSetup
    static void setupData() {
        id recId = Schema.SObjectType.Account.getRecordTypeInfosByName().get('Person Account').getRecordTypeId();
        Account acc = new Account();
           acc.FirstName = 'Test';
           acc.LastName = 'Test';
          // acc.RecordTypeId = recId;
           acc.CRM_Is_Office_Address_Mailing__c = true;
           acc.PersonEmail = 'Test@test.com';
        acc.PersonBirthdate = system.today();
         acc.Phone = '9876543201';
         //acc.Name = 'TEST TEST';
       
       insert acc;

        // Create Opportunity (Loan Record)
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
    }

    @isTest
    static void testPdfGeneration_Success() {
        Opportunity opp = [SELECT Id FROM Opportunity LIMIT 1];

        // 1. Set Page Parameters
        Test.setCurrentPage(Page.CRM_GenericPdfPreview);
        ApexPages.currentPage().getParameters().put(CRM_Constants.VAR_LOAN_ID, opp.Id);
        ApexPages.currentPage().getParameters().put(CRM_GenerateDoc_Constants.VAR_DOC, 'REPAYMENT');

        // 2. Execute Constructor
        // Note: getContentAsPDF() requires startTest/stopTest to avoid 'Method not allowed' errors
        Test.startTest();
        CRM_GenericPdfPreviewCtrl controller = new CRM_GenericPdfPreviewCtrl();
        Test.stopTest();
    }

    @isTest
    static void testPdfGeneration_InvalidDocType() {
        Opportunity opp = [SELECT Id FROM Opportunity LIMIT 1];

        // Set parameters with an invalid document type
        Test.setCurrentPage(Page.CRM_GenericPdfPreview);
        ApexPages.currentPage().getParameters().put(CRM_Constants.VAR_LOAN_ID, opp.Id);
        ApexPages.currentPage().getParameters().put(CRM_GenerateDoc_Constants.VAR_DOC, 'INVALID_TYPE');

        Test.startTest();
        CRM_GenericPdfPreviewCtrl controller = new CRM_GenericPdfPreviewCtrl();
        Test.stopTest();
    }

    @isTest
    static void testPdfGeneration_MissingLoanId() {
        // Missing Loan ID parameter
        Test.setCurrentPage(Page.CRM_GenericPdfPreview);
        ApexPages.currentPage().getParameters().put(CRM_GenerateDoc_Constants.VAR_DOC, 'REPAYMENT');

        Test.startTest();
        CRM_GenericPdfPreviewCtrl controller = new CRM_GenericPdfPreviewCtrl();
        Test.stopTest();
    }
}
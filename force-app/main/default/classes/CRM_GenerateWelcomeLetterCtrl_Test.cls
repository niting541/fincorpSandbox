@isTest
public class CRM_GenerateWelcomeLetterCtrl_Test {
    static testMethod void GenerateWelcomeLetterApiCall(){
        CRM_TestDataFactory.loadAllBaseData();
        //Get Opportunity record from TestDataFactory class
        Opportunity opp = [SELECT Id,Name, CRM_LAN_Loan_Account_No__c, CRM_LMS_ApplicationId__c,Account.Name, Account.PersonBirthdate , Account.Phone,Account.RecordType.name,CRM_Preferred_Language__c FROM Opportunity  LIMIT 1];
        opp.CRM_Product__c ='TWL';
        opp.CRM_Preferred_Language__c='Telugu';
        update opp;
        
        ApexPages.currentPage().getParameters().put(CRM_Constants.VAR_LOANID,opp.id);
        Test.StartTest();
        CRM_GenerateWelcomeLetterCtrl wc=new CRM_GenerateWelcomeLetterCtrl();
        wc.callAPI();
        Test.StopTest();
    }
    @isTest
    static void testCallAPI_Success() {
        // 1. Setup Account and Opportunity
        Account acc = new Account(
            Name = 'Prateek',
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
            CRM_Preferred_Language__c='Telugu',
            CRM_Product__c='TWL',
            Amount = 100000,
            CRM_Principal_Outstanding__c = 50000,
            CRM_EMI_Overdue__c = 1000
        );
        insert opp;

        // 2. Set Visualforce Page Parameters
        Test.setCurrentPage(Page.CRM_GenerateWelcomeLetter);
        ApexPages.currentPage().getParameters().put(CRM_Constants.VAR_LOANID, opp.Id);

        // 4. Execute Controller
        Test.startTest();
        CRM_GenerateWelcomeLetterCtrl controller = new CRM_GenerateWelcomeLetterCtrl();
        controller.callAPI();
        Test.stopTest();
    }

    @isTest
    static void testCallAPI_NoRecord() {
        // Test scenario where ID is missing or invalid
        Test.setCurrentPage(Page.CRM_GenerateWelcomeLetter);
        ApexPages.currentPage().getParameters().put(CRM_Constants.VAR_LOANID, 'invalidID');

        CRM_GenerateWelcomeLetterCtrl controller = new CRM_GenerateWelcomeLetterCtrl();
        controller.callAPI();

        // Verify that error messages were added to the page
        System.assert(ApexPages.hasMessages(), 'Page should show error message for missing record');
    }
}
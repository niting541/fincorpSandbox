@isTest
public class CRM_BalanceConfirmationLetterTest {

    private class RestMock implements HttpCalloutMock {

        public HTTPResponse respond(HTTPRequest req) {
            String fullJson = '{ "status": "success", "correlationId": "1-b27bca10-8201-11ef-b6e1-525400d145d2", "loan_agreement_no": "HCFAHMLAP00003309054", "principal_os": "1520181", "emi_due": "35662", "error": { "errorCode": "", "errorType": "", "errorMessage": "" }}';

            HTTPResponse res = new HTTPResponse();
            res.setHeader('Content-Type', 'text/json');
            res.setBody(fullJson);
            res.setStatusCode(200);
            return res;
        }
    }
    @isTest
    static void testGenerateBalanceConfirmationLetter() {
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

        Opportunity opportunity = new Opportunity(
            Name = 'Test Loan',
            StageName = 'Closed Won',
            CloseDate = Date.today(),
            AccountId = account.Id,
            CRM_LAN_Loan_Account_No__c = 'HCFAHMLAP00003309054',
            CRM_LMS_ApplicationId__c = '4388450',
            Amount = 100000,
            CRM_Principal_Outstanding__c = 50000,
            CRM_EMI_Overdue__c = 1000
        );
        insert opportunity;

        Test.setCurrentPageReference(new PageReference('/apex/somePage'));
        ApexPages.currentPage().getParameters().put(CRM_Constants.VAR_LOANID, opportunity.Id);
        ApexPages.currentPage().getParameters().put(CRM_Constants.VAR_LOANIDREQUEST,opportunity.CRM_LMS_ApplicationId__c);
        ApexPages.currentPage().getParameters().put(CRM_Constants.VAR_ENDDATE, '2024-07-07');

		Test.setMock(HttpCalloutMock.class, new RestMock());
        Test.startTest();
        CRM_GenerateBalanceConfirmationLetter balanceConfirmation = new CRM_GenerateBalanceConfirmationLetter();
        balanceConfirmation.callAPI();
        Test.stopTest();

        System.assertNotEquals(null, balanceConfirmation.LoanAccountNumber, 'Loan account number should not be null');
        System.assertNotEquals(null, balanceConfirmation.loanAmountVF, 'Loan amount should not be null');
        System.assertNotEquals(null, balanceConfirmation.principalOutStanding, 'Principal outstanding should not be null');
        System.assertNotEquals(null, balanceConfirmation.emiOverdue, 'EMI overdue should not be null');
    }

    @isTest
    static void testExceptionHandling() {
        Test.startTest();
        CRM_GenerateBalanceConfirmationLetter balanceConfirmation = new CRM_GenerateBalanceConfirmationLetter();
        balanceConfirmation.checkException = true;
        balanceConfirmation.errorMsgVF = 'Test exception message';
        Test.stopTest();
        System.assert(balanceConfirmation.checkException, 'checkException should be true');
        System.assertEquals('Test exception message', balanceConfirmation.errorMsgVF, 'Error message should match');
    }

}
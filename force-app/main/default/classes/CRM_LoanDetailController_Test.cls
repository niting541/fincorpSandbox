@isTest
public class CRM_LoanDetailController_Test {
    
    /* static  testmethod void createLoan(){
Account acc = (Account)CRM_TestDataFactory.createSObject('Account',new Map<String,Object>{
'Description' => 'Test',
'CRM_Is_Office_Address_Mailing__c' => true
});
//Get Opportunity record from TestDataFactory class
Opportunity opp = (Opportunity)CRM_TestDataFactory.createSObject('Opportunity',new Map<String,Object>{
'AccountId' => acc.Id,
'CRM_LMS_ApplicationId__c' => '786636',
'CRM_LAN_Loan_Account_No__c' => 'BWDLPL00100000605816'
});
String apiType = 'ChargeInfo';
CRM_LoanDetailController.LoanCallout(opp.id,opp.id,apiType);

}*/
    
    static  testmethod void LoanwithApiResponse(){
        Account acc = (Account)CRM_TestDataFactory.createSObject('Account',new Map<String,Object>{
            'Description' => 'Test',
                'CRM_Is_Office_Address_Mailing__c' => true
                });
        //Get Opportunity record from TestDataFactory class
        CRM_LoanDetailController.LoanDetailWrapper obj = new CRM_LoanDetailController.LoanDetailWrapper();
        obj.fldLabel = 'Test Field Label';
        obj.faceValue = 'Test Value';
        obj.isLabel = true;
        CRM_LoanDetailController.CRM_LoanDetailBean ldBeanObj = new CRM_LoanDetailController.CRM_LoanDetailBean();
        ldBeanObj.npaStage='Regular';
        ldBeanObj.dpd='0';
        ldBeanObj.overdueAmountEMI='100';
        ldBeanObj.overdueAmountLPP='220';
        ldBeanObj.overdueAmountBCC='110';
        ldBeanObj.overdueAmountOthers='300';
        ldBeanObj.loanStatus ='Active';
        ldBeanObj.netMaturityDate='08/03/2023';
        ldBeanObj.cancellationDate='08/03/2023';
        ldBeanObj.closureDate='08/03/2023';
        
        List<CRM_LoanDetailController.LoanDetailWrapper> loanList = new List<CRM_LoanDetailController.LoanDetailWrapper>();
        loanList.add(obj);
        string response = JSON.serialize(loanList);
        
        
        Opportunity opp = (Opportunity)CRM_TestDataFactory.createSObject('Opportunity',new Map<String,Object>{
            'AccountId' => acc.Id,
                'CRM_LMS_ApplicationId__c' => '786636',
                'CRM_LAN_Loan_Account_No__c' => 'BWDLPL00100000605816',
                'CRM_Charge_Api_Response__c' => response,
                'CRM_Charge_Last_Modified_Date__c' => System.Now()});
        String apiType = 'ChargeInfo';
        system.debug('*****'+opp.CRM_Charge_Api_Response__c);
        system.debug('*****'+opp.CRM_Charge_Last_Modified_Date__c);
         Map<String, String> monthMap = new Map<String, String>{
            'JAN' => '01', 'FEB' => '02', 'MAR' => '03', 'APR' => '04',
            'MAY' => '05', 'JUN' => '06', 'JUL' => '07', 'AUG' => '08',
            'SEP' => '09', 'OCT' => '10', 'NOV' => '11', 'DEC' => '12'
        };
        String inputDate= String.valueOf(date.today().format());
        CRM_LoanDetailController.convertCustomDateString(inputDate);
        CRM_LoanDetailController.getLastLoanData(opp.id);
        List<Opportunity> op = new List<Opportunity>();
        op.add(opp);
        CRM_LoanDetailController.saveLoanData('',opp.id,op,system.Now());
        CRM_LoanDetailController.getChargeDetails(opp.id,opp.id,apiType);
        opp.CRM_Charge_Api_Response__c = 'wwwwwwwwwwweeeeeeeeeeeeeeeeqqqqqqqqqqqqqqqqqwwwwwwwwwwww';
        opp.CRM_Charge_Last_Modified_Date__c = Date.today();
        update opp;
        CRM_LoanDetailController.LoanCallout(opp.id,opp.id,apiType);
        
        List<CRM_WebService__mdt> serviceDetails = [SELECT Id, CRM_AuthorizationType__c, CRM_Call_Back_URL__c, CRM_ClientPassword__c,
                                                    CRM_ClientUsername__c, CRM_Client_Id__c, CRM_Client_Secret_Key__c, CRM_ContentType__c,
                                                    CRM_Field_Name__c, CRM_Header__c, CRM_JSONBody2__c, CRM_JSONBody__c, CRM_Login_Domain_URL__c, 
                                                    CRM_Mock_Response__c, CRM_RequestType__c, CRM_ServiceEndPoint__c, CRM_Service_URL__c, CRM_TimeOutPeriod__c, 
                                                    CRM_WebService_Grant_Type__c, CRM_DateFormat__c, CRM_isLogEnabled__c, CRM_isMock__c, CRM_isRequestId__c, MasterLabel, DeveloperName 
                                                    FROM CRM_WebService__mdt WHERE MasterLabel ='CRM_Loan_Insurance_Detail'];
        HttpResponse res = new HttpResponse();
        res.setBody('{"dummyResponse":"response"}');
        CRM_LoanDetailController.saveLog(res,opp.id,serviceDetails[0]);
        
        
        
    }
     @isTest
    static void testConvertCustomDateString() {
        System.assertEquals('', CRM_LoanDetailController.convertCustomDateString(''));
        System.assertEquals('18/09/2025', CRM_LoanDetailController.convertCustomDateString('18/09/2025'));
        System.assertEquals('15/01/2025', CRM_LoanDetailController.convertCustomDateString('15-JAN-2025'));
        System.assertEquals('05/02/2020', CRM_LoanDetailController.convertCustomDateString('05-FEB-20'));
        System.assertEquals('', CRM_LoanDetailController.convertCustomDateString('15-JAN'));
        System.assertEquals('10/null/2025', CRM_LoanDetailController.convertCustomDateString('10-XYZ-2025'));
    }
    
     private class APRMock implements HttpCalloutMock {
        public HttpResponse respond(HttpRequest req) {

            HttpResponse res = new HttpResponse();
            res.setStatusCode(200);
            res.setHeader('Content-Type','application/json');
            res.setBody('{"aprValue":9.75}');
            return res;
        }
    }

    @testSetup
    static void createTestData() {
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

        Opportunity soaopportunity = new Opportunity(
            Name = 'Test Loan',
            StageName = 'Closed Won',
            CloseDate = Date.today(),
            AccountId = account.Id,
            CRM_LAN_Loan_Account_No__c = 'HCFAHMLAP00003309054',
            CRM_LMS_ApplicationId__c = '4388450',
            Amount = 100000,
            CRM_Principal_Outstanding__c = 50000,
            CRM_EMI_Overdue__c = 1000,
            CRM_APR__c = null
        );
        insert soaopportunity;
        Opportunity fcopportunity = new Opportunity(
            Name = 'Test Loan',
            StageName = 'Closed Won',
            CloseDate = Date.today(),
            AccountId = account.Id,
            CRM_LAN_Loan_Account_No__c = 'HCFAHMLAP00003309054',
            CRM_LMS_ApplicationId__c = '4388450',
            Amount = 100000,
            CRM_Principal_Outstanding__c = 50000,
            CRM_EMI_Overdue__c = 1000,
            CRM_Due_Date__c = Date.today().addDays(-10)
        );
        insert fcopportunity;

        // SOA Case
        Case soaCase = new Case(
            AccountId = account.Id,
            CRM_App_Id__c = soaopportunity.Id,
            CRM_Query_Descriptions__c = CRM_Constants.VAR_QUERY_DESCRIPTION_DOCUMENTGENERATION,
            CRM_Sub_Query_Descriptions__c = CRM_Constants.VAR_DOC_TYPE_STATEMENTOFACCOUNT,
            CRM_Mode_Of_Delivery__c = 'Email',
            Origin = 'Web',
            CRM_Source__c = 'Customer',
            CRM_Problem_Description__c = 'Test Problem description',
            Status = 'New'
        );
        insert soaCase;

        // Foreclosure Case
        Case foreclosureCase = new Case(
            AccountId = account.Id,
            CRM_App_Id__c = fcopportunity.Id,
            CRM_Query_Descriptions__c = CRM_Constants.VAR_QUERY_DESCRIPTION_DOCUMENTGENERATION,
            CRM_Sub_Query_Descriptions__c = CRM_Constants.VAR_DOC_TYPE_FORECLOSURE,
            CRM_Mode_Of_Delivery__c = 'Email',
            Origin = 'Web',
            CRM_Source__c = 'Customer',
            CRM_Problem_Description__c = 'Test Problem description',
            Status = 'New'
        );
        insert foreclosureCase;
        CRM_LoanDetailController.LoanAPRRequestWrapper req = new CRM_LoanDetailController.LoanAPRRequestWrapper();
        req.caseId = soaCase.Id;

        List<CRM_LoanDetailController.LoanAPRRequestWrapper> requestList = new List<CRM_LoanDetailController.LoanAPRRequestWrapper>{req};
        Test.setMock(HttpCalloutMock.class, new APRMock());

        Test.startTest();

        CRM_LoanDetailController.getAprValue(requestList);

        Test.stopTest();
    }

    @IsTest
    static void testStatementOfAccountScenario() {

        Test.setMock(HttpCalloutMock.class, new APRMock());

        Case soaCase = [
            SELECT Id, CRM_App_Id__c
            FROM Case
            WHERE CRM_Sub_Query_Descriptions__c = :CRM_Constants.VAR_DOC_TYPE_STATEMENTOFACCOUNT
            LIMIT 1
        ];

        Test.startTest();

        CRM_LoanDetailController.processLoanAPR(soaCase.Id);

        Test.stopTest();

        Opportunity opp = [
            SELECT CRM_APR__c
            FROM Opportunity
            WHERE Id = :soaCase.CRM_App_Id__c
        ];

        List<Departmental_Task__c> tasks = [
            SELECT Id
            FROM Departmental_Task__c
            WHERE CRM_CaseId__c = :soaCase.Id
        ];

    }

    @IsTest
    static void testForeclosureScenario() {

        Test.setMock(HttpCalloutMock.class, new APRMock());

        Case foreclosureCase = [
            SELECT Id, CRM_App_Id__c
            FROM Case
            WHERE CRM_Sub_Query_Descriptions__c = :CRM_Constants.VAR_DOC_TYPE_FORECLOSURE
            LIMIT 1
        ];

        Opportunity opp = [
            SELECT Id, CRM_Due_Date__c
            FROM Opportunity
            WHERE Id = :foreclosureCase.CRM_App_Id__c
        ];

        Date oldDueDate = opp.CRM_Due_Date__c;

        Test.startTest();

        CRM_LoanDetailController.processLoanAPR(foreclosureCase.Id);

        Test.stopTest();

        Opportunity updatedOpp = [
            SELECT CRM_Due_Date__c
            FROM Opportunity
            WHERE Id = :opp.Id
        ];


        List<Departmental_Task__c> tasks = [
            SELECT Id
            FROM Departmental_Task__c
            WHERE CRM_CaseId__c = :foreclosureCase.Id
        ];

    }
    @IsTest
    static void testProcessLoanAPR_CatchBlock_InvalidCase() {
        
         Case cas = new Case(
        	Status = 'New',
        	Origin = 'Phone',
            CRM_Source__c = 'Customer',
            CRM_Problem_Description__c = 'Test Problem description');
        insert cas;
        
        Test.startTest();
        CRM_LoanDetailController.processLoanAPR(cas.Id);
        Test.stopTest();
        
        List<CRM_Integration_Log__c> logs = [
            SELECT Id
            FROM CRM_Integration_Log__c
            WHERE CRM_Flow_Name__c = 'APR Issue/No Task Creation'
        ];
        
        System.assert(logs.size() > 0);
    }
    
    // Handles two sequential callouts: 1st = token, 2nd = waiver details
    private class WaiverMultiCalloutMock implements HttpCalloutMock {
        private Integer callCount = 0;
        private Boolean withData;
        public WaiverMultiCalloutMock(Boolean withData) { this.withData = withData; }
        public HttpResponse respond(HttpRequest req) {
            callCount++;
            HttpResponse res = new HttpResponse();
            res.setStatusCode(200);
            res.setHeader('Content-Type', 'application/json');
            if (callCount == 1) {
                res.setBody('{"access_token":"mock_token_123"}');
            } else {
                String waiverBody = withData
                    ? '{"waiverDetails":[{"PREPAYPENALTY_WAIVE_OFF":100,"CUR_MONTH_INTEREST_WAIVE_OFF":200,"LPP_WAIVE_OFF":50,"BOUNCE_WAIVE_OFF":25,"BAL_PRIN_WAIVE_OFF":500,"INS_PRIN_WAIVE_OFF":300,"INS_INTEREST_WAIVE_OFF":150,"OTHERS_WAIVE_OFF":75,"TOTAL_WAIVE_OFF":1400}]}'
                    : '{"waiverDetails":[]}';
                res.setBody(waiverBody);
            }
            return res;
        }
    }

    @IsTest
    static void testGetWaiverDetails() {
        Opportunity validOpp = [SELECT Id FROM Opportunity WHERE CRM_LMS_ApplicationId__c = '4388450' LIMIT 1];

        Test.startTest();

        // Negative: non-existent ID → QueryException caught and rethrown as AuraHandledException
        Id fakeOppId = '006000000000001AAA';
        Boolean caughtBlankId = false;
        try {
            CRM_LoanDetailController.getWaiverDetails(fakeOppId);
        } catch (AuraHandledException e) {
            caughtBlankId = true;
        }
        System.assert(caughtBlankId, 'Expected AuraHandledException for non-existent Opportunity');

        // Positive: valid ApplicationId, API returns 9 waiver fields
        Test.setMock(HttpCalloutMock.class, new WaiverMultiCalloutMock(true));
        List<CRM_LoanDetailController.WaiverFieldWrapper> result = CRM_LoanDetailController.getWaiverDetails(validOpp.Id);
        System.assertEquals(9, result.size(), 'Should return 9 waiver field wrappers');
        System.assertEquals('Pre-Payment Penalty', result[0].fldLabel);
        System.assertEquals('100', result[0].fldValue);

        // Negative: API returns empty waiverDetails list → empty wrapper list
        Test.setMock(HttpCalloutMock.class, new WaiverMultiCalloutMock(false));
        List<CRM_LoanDetailController.WaiverFieldWrapper> emptyResult = CRM_LoanDetailController.getWaiverDetails(validOpp.Id);
        System.assertEquals(0, emptyResult.size(), 'Should return empty list when waiverDetails is empty');

        Test.stopTest();
    }
}
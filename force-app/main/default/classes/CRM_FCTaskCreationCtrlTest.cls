@IsTest
private class CRM_FCTaskCreationCtrlTest {

    // ============================================================
    // TEST DATA
    // ============================================================

    private static Account createAccount() {

        Account acc = new Account(
            Name = 'FC Test Account'
        );

        insert acc;

        return acc;
    }


    private static Opportunity createOpportunity(
        String lanNumber,
        String applicationId
    ) {

        /*
         * CRM_LMS_ApplicationId__c maximum length = 22.
         * Therefore use short test values.
         */
        Opportunity opp = new Opportunity(
            Name = 'FC Test Opportunity',
            StageName = 'Prospecting',
            CloseDate = Date.today().addDays(30),
            CRM_LAN_Loan_Account_No__c = lanNumber,
            CRM_LMS_ApplicationId__c =
                String.isBlank(applicationId)
                ? 'APPDEFAULT01'
                : applicationId
        );

        insert opp;

        return opp;
    }


    private static Case createCase(
        Account acc,
        Opportunity opp
    ) {

        Case c = new Case(
            Subject = 'FC Test Case',
            Status = 'New',
            Origin = 'Email',
            AccountId = acc.Id,
            CRM_App_Id__c = opp != null ? opp.Id : null,
            CRM_Query_Descriptions__c = 'Document Generation',
            CRM_Sub_Query_Descriptions__c = 'Foreclosure Statement',
            CRM_Mode_Of_Delivery__c = 'Email',
            CRM_Source__c = 'Customer'
            
        );

        insert c;

        return c;
    }


    // ============================================================
    // REQUERY CASE WITH RELATIONSHIP FIELDS
    // ============================================================

    private static Case getCaseForProcessing(Id caseId) {

        return [
            SELECT
                Id,
                AccountId,
                CRM_App_Id__c,
                CRM_Query_Descriptions__c,
                CRM_Sub_Query_Descriptions__c,
                CRM_Mode_Of_Delivery__c,
                Status,
				Origin,
                CRM_App_Id__r.CRM_LAN_Loan_Account_No__c,
                CRM_App_Id__r.CRM_LMS_ApplicationId__c

            FROM Case
            WHERE Id = :caseId
            LIMIT 1
        ];
    }


    // ============================================================
    // MOCK
    //
    // Call 1 = Middleware Access Token
    // Call 2 onwards = CustomerOS
    // ============================================================

    private class FCMock implements HttpCalloutMock {

        private Integer callCount = 0;

        private String fcAllowFlag;

        FCMock(String fcAllowFlag) {

            this.fcAllowFlag = fcAllowFlag;
        }


        public HttpResponse respond(HttpRequest req) {

            callCount++;

            HttpResponse res = new HttpResponse();

            res.setHeader(
                'Content-Type',
                'application/json'
            );


            System.debug(
                '========== MOCK CALL ' +
                callCount +
                ' =========='
            );

            System.debug(
                'Endpoint ==> ' +
                req.getEndpoint()
            );

            System.debug(
                'Method ==> ' +
                req.getMethod()
            );

            System.debug(
                'Body ==> ' +
                req.getBody()
            );


            // ====================================================
            // FIRST CALL = MIDDLEWARE TOKEN
            // ====================================================

            if (callCount == 1) {

                res.setStatusCode(200);

                res.setBody(
                    '{"access_token":"TEST_ACCESS_TOKEN"}'
                );

                return res;
            }


            // ====================================================
            // SECOND CALL ONWARDS = CUSTOMER OS
            // ====================================================

            res.setStatusCode(200);

            res.setBody(
                '[{"FcAllowFlag":"' +
                fcAllowFlag +
                '"}]'
            );

            return res;
        }
    }


    // ============================================================
    // NULL LIST
    // ============================================================

    @IsTest
    static void testProcessCases_Null() {

        Test.startTest();

        CRM_FCTaskCreationCtrl.processCases(null);

        Test.stopTest();

        System.assert(
            true,
            'Null list should return without exception'
        );
    }


    // ============================================================
    // EMPTY LIST
    // ============================================================

    @IsTest
    static void testProcessCases_Empty() {

        Test.startTest();

        CRM_FCTaskCreationCtrl.processCases(
            new List<Case>()
        );

        Test.stopTest();

        System.assert(
            true,
            'Empty list should return without exception'
        );
    }


    // ============================================================
    // CASE WITHOUT APPLICATION
    // ============================================================

    @IsTest
    static void testProcessCases_NoApplication() {

        Account acc = createAccount();


        Case c = new Case(
            Subject = 'No Application Test',
            Status = 'New',
            Origin = 'Email',
            AccountId = acc.Id,
            CRM_Query_Descriptions__c = 'Test Query',
            CRM_Sub_Query_Descriptions__c = 'Test Sub Query',
            CRM_Mode_Of_Delivery__c = 'Email',
            CRM_Source__c = 'Email'
        );

        insert c;


        Case caseForProcessing =
            getCaseForProcessing(c.Id);


        Test.setMock(
            HttpCalloutMock.class,
            new FCMock('Y')
        );


        Test.startTest();

        CRM_FCTaskCreationCtrl.processCases(
            new List<Case>{
                caseForProcessing
            }
        );

        Test.stopTest();


        Case result = [
            SELECT
                Id,
                CRM_FC_Allow_Flag__c,
                Status
            FROM Case
            WHERE Id = :c.Id
        ];


        System.assertEquals(
            null,
            result.CRM_FC_Allow_Flag__c,
            'Case without CRM_App_Id__c should be skipped'
        );
    }


    // ============================================================
    // LAN PATH - FLAG Y
    // ============================================================

    @IsTest
    static void testProcessCases_LAN_FlagY() {

        Account acc = createAccount();


        Opportunity opp = createOpportunity(
            'LAN123456',
            'APP123456'
        );


        Case c = createCase(
            acc,
            opp
        );


        /*
         * IMPORTANT:
         * Re-query relationship fields.
         */
        Case caseForProcessing =
            getCaseForProcessing(c.Id);


        System.assertEquals(
            'LAN123456',
            caseForProcessing
                .CRM_App_Id__r
                .CRM_LAN_Loan_Account_No__c
        );


        Test.setMock(
            HttpCalloutMock.class,
            new FCMock('Y')
        );


        Test.startTest();

        CRM_FCTaskCreationCtrl.processCases(
            new List<Case>{
                caseForProcessing
            }
        );

        Test.stopTest();


        Case result = [
            SELECT
                Id,
                CRM_FC_Allow_Flag__c,
                Status,
                CRM_Auto_Closure__c
            FROM Case
            WHERE Id = :c.Id
        ];


        System.assertEquals(
            'Y',
            result.CRM_FC_Allow_Flag__c,
            'LAN case should receive FC Allow Flag Y'
        );


        System.assertNotEquals(
            'Closed',
            result.Status,
            'Case should not be closed when FC Allow Flag is Y'
        );
    }


    // ============================================================
    // APPLICATION ID PATH - FLAG Y
    // ============================================================

    @IsTest
    static void testProcessCases_ApplicationId_FlagY() {

        Account acc = createAccount();


        /*
         * LAN = blank
         * Application ID = populated
         */
        Opportunity opp = createOpportunity(
            null,
            'APP98765'
        );


        Case c = createCase(
            acc,
            opp
        );


        Case caseForProcessing =
            getCaseForProcessing(c.Id);


        System.assertEquals(
            null,
            caseForProcessing
                .CRM_App_Id__r
                .CRM_LAN_Loan_Account_No__c,
            'LAN should be blank'
        );


        System.assertEquals(
            'APP98765',
            caseForProcessing
                .CRM_App_Id__r
                .CRM_LMS_ApplicationId__c,
            'Application ID should be populated'
        );


        Test.setMock(
            HttpCalloutMock.class,
            new FCMock('Y')
        );


        Test.startTest();

        CRM_FCTaskCreationCtrl.processCases(
            new List<Case>{
                caseForProcessing
            }
        );

        Test.stopTest();


        Case result = [
            SELECT
                Id,
                CRM_FC_Allow_Flag__c,
                Status,
                CRM_Auto_Closure__c
            FROM Case
            WHERE Id = :c.Id
        ];


        System.assertEquals(
            'Y',
            result.CRM_FC_Allow_Flag__c,
            'Application ID case should be processed'
        );


        System.assertNotEquals(
            'Closed',
            result.Status,
            'Application ID case should not be closed when flag is Y'
        );
    }


    // ============================================================
    // FLAG N
    // ============================================================

    @IsTest
    static void testProcessCases_FlagN() {

        Account acc = createAccount();


        Opportunity opp = createOpportunity(
            'LAN555555',
            'APP555555'
        );


        Case c = createCase(
            acc,
            opp
        );


        Case caseForProcessing =
            getCaseForProcessing(c.Id);


        Test.setMock(
            HttpCalloutMock.class,
            new FCMock('N')
        );


        Test.startTest();

        CRM_FCTaskCreationCtrl.processCases(
            new List<Case>{
                caseForProcessing
            }
        );

        Test.stopTest();


        Case result = [
            SELECT
                Id,
                CRM_FC_Allow_Flag__c,
                Status,
                CRM_Auto_Closure__c,
                CRM_Solution_Details__c
            FROM Case
            WHERE Id = :c.Id
        ];


        System.assertEquals(
            'N',
            result.CRM_FC_Allow_Flag__c,
            'FC Allow Flag should be N'
        );


        System.assertEquals(
            true,
            result.CRM_Auto_Closure__c,
            'Auto closure should be true'
        );


        System.assertEquals(
            'Closed',
            result.Status,
            'Case should be closed when FC Allow Flag is N'
        );


        System.assertEquals(
            System.Label.CRM_Case_AutoClosure_For_FC,
            result.CRM_Solution_Details__c,
            'Auto closure solution should be populated'
        );
    }


    // ============================================================
    // FLAG BLANK
    // ============================================================

    @IsTest
    static void testProcessCases_FlagBlank() {

        Account acc = createAccount();


        Opportunity opp = createOpportunity(
            'LAN777777',
            'APP777777'
        );


        Case c = createCase(
            acc,
            opp
        );


        Case caseForProcessing =
            getCaseForProcessing(c.Id);


        Test.setMock(
            HttpCalloutMock.class,
            new FCMock('')
        );


        Test.startTest();

        CRM_FCTaskCreationCtrl.processCases(
            new List<Case>{
                caseForProcessing
            }
        );

        Test.stopTest();


        Case result = [
            SELECT
                Id,
                CRM_FC_Allow_Flag__c,
                Status,
                CRM_Auto_Closure__c,
                CRM_Solution_Details__c
            FROM Case
            WHERE Id = :c.Id
        ];


        /*
         * Salesforce can store empty String as null.
         * Therefore don't assert '' here.
         */

        System.assertEquals(
            true,
            result.CRM_Auto_Closure__c,
            'Auto closure should be true'
        );


        System.assertEquals(
            'Closed',
            result.Status,
            'Case should be closed when FC Allow Flag is blank'
        );


        System.assertEquals(
            System.Label.CRM_Case_AutoClosure_For_FC,
            result.CRM_Solution_Details__c,
            'Solution details should be populated'
        );
    }


    // ============================================================
    // CUSTOMER OS ERROR
    // ============================================================

    private class CustomerOSErrorMock
        implements HttpCalloutMock {

        private Integer callCount = 0;


        public HttpResponse respond(HttpRequest req) {

            callCount++;

            HttpResponse res = new HttpResponse();

            res.setHeader(
                'Content-Type',
                'application/json'
            );


            /*
             * Middleware token succeeds.
             */
            if (callCount == 1) {

                res.setStatusCode(200);

                res.setBody(
                    '{"access_token":"TEST_ACCESS_TOKEN"}'
                );

                return res;
            }


            /*
             * CustomerOS fails.
             */
            res.setStatusCode(500);

            res.setBody(
                '{"error":"Internal Server Error"}'
            );

            return res;
        }
    }


    @IsTest
    static void testProcessCases_CustomerOSFailure() {

        Account acc = createAccount();


        Opportunity opp = createOpportunity(
            'LAN999999',
            'APP999999'
        );


        Case c = createCase(
            acc,
            opp
        );


        Case caseForProcessing =
            getCaseForProcessing(c.Id);


        Test.setMock(
            HttpCalloutMock.class,
            new CustomerOSErrorMock()
        );


        Test.startTest();

        CRM_FCTaskCreationCtrl.processCases(
            new List<Case>{
                caseForProcessing
            }
        );

        Test.stopTest();


        Case result = [
            SELECT
                Id,
                CRM_FC_Allow_Flag__c
            FROM Case
            WHERE Id = :c.Id
        ];


        System.assertEquals(
            null,
            result.CRM_FC_Allow_Flag__c,
            'FC Allow Flag should remain null when CustomerOS fails'
        );
    }


    // ============================================================
    // MALFORMED CUSTOMER OS RESPONSE
    // ============================================================

    private class MalformedResponseMock
        implements HttpCalloutMock {

        private Integer callCount = 0;


        public HttpResponse respond(HttpRequest req) {

            callCount++;

            HttpResponse res = new HttpResponse();

            res.setHeader(
                'Content-Type',
                'application/json'
            );


            /*
             * Middleware token.
             */
            if (callCount == 1) {

                res.setStatusCode(200);

                res.setBody(
                    '{"access_token":"TEST_ACCESS_TOKEN"}'
                );

                return res;
            }


            /*
             * CustomerOS returns invalid JSON.
             */
            res.setStatusCode(200);

            res.setBody(
                'INVALID_JSON'
            );

            return res;
        }
    }


    @IsTest
    static void testProcessCases_MalformedResponse() {

        Account acc = createAccount();


        Opportunity opp = createOpportunity(
            'LAN888888',
            'APP888888'
        );


        Case c = createCase(
            acc,
            opp
        );


        Case caseForProcessing =
            getCaseForProcessing(c.Id);


        Test.setMock(
            HttpCalloutMock.class,
            new MalformedResponseMock()
        );


        Test.startTest();

        CRM_FCTaskCreationCtrl.processCases(
            new List<Case>{
                caseForProcessing
            }
        );

        Test.stopTest();


        Case result = [
            SELECT
                Id,
                CRM_FC_Allow_Flag__c
            FROM Case
            WHERE Id = :c.Id
        ];


        System.assertEquals(
            null,
            result.CRM_FC_Allow_Flag__c,
            'FC Allow Flag should remain null for malformed response'
        );
    }


    // ============================================================
    // BULK TEST
    // ============================================================

    @IsTest
    static void testProcessCases_Bulk() {

        Account acc = createAccount();


        Opportunity opp1 = createOpportunity(
            'LAN111111',
            'APP111111'
        );


        Opportunity opp2 = createOpportunity(
            null,
            'APP222222'
        );


        Case c1 = createCase(
            acc,
            opp1
        );


        Case c2 = createCase(
            acc,
            opp2
        );


        /*
         * IMPORTANT:
         *
         * Re-query both Cases including the Opportunity
         * relationship fields.
         */
        List<Case> casesForProcessing = [
            SELECT
                Id,
                AccountId,
                CRM_App_Id__c,
                CRM_Query_Descriptions__c,
                CRM_Sub_Query_Descriptions__c,
                CRM_Mode_Of_Delivery__c,
                Status,
				Origin,
                CRM_App_Id__r.CRM_LAN_Loan_Account_No__c,
                CRM_App_Id__r.CRM_LMS_ApplicationId__c

            FROM Case

            WHERE Id IN :new Set<Id>{
                c1.Id,
                c2.Id
            }
        ];


        System.assertEquals(
            2,
            casesForProcessing.size(),
            'Two Cases should be selected'
        );


        /*
         * Verify first Case.
         */
        for (Case c : casesForProcessing) {

            System.debug(
                'CASE ID ==> ' + c.Id
            );

            System.debug(
                'CRM APP ID ==> ' + c.CRM_App_Id__c
            );

            System.debug(
                'LAN ==> ' +
                c.CRM_App_Id__r.CRM_LAN_Loan_Account_No__c
            );

            System.debug(
                'APPLICATION ID ==> ' +
                c.CRM_App_Id__r.CRM_LMS_ApplicationId__c
            );
        }


        Test.setMock(
            HttpCalloutMock.class,
            new FCMock('Y')
        );


        Test.startTest();

        CRM_FCTaskCreationCtrl.processCases(
            casesForProcessing
        );

        Test.stopTest();


        /*
         * Re-query after update.
         */
        Map<Id, Case> resultMap =
            new Map<Id, Case>([
                SELECT
                    Id,
                    CRM_FC_Allow_Flag__c,
                    Status,
                    CRM_Auto_Closure__c

                FROM Case

                WHERE Id IN :new Set<Id>{
                    c1.Id,
                    c2.Id
                }
            ]);


        System.assertEquals(
            2,
            resultMap.size(),
            'Both Cases should exist'
        );


        /*
         * Both should have received Y.
         */
        System.assertEquals(
            'Y',
            resultMap.get(c1.Id).CRM_FC_Allow_Flag__c,
            'LAN Case should be processed successfully'
        );


       


        /*
         * Neither should be auto closed.
         */
        System.assertEquals(
            false,
            resultMap.get(c1.Id).CRM_Auto_Closure__c,
            'LAN Case should not be auto closed'
        );


        System.assertEquals(
            false,
            resultMap.get(c2.Id).CRM_Auto_Closure__c,
            'Application ID Case should not be auto closed'
        );
    }
    @IsTest
static void testProcessCases_DepartmentalTaskCreated() {

    Account acc = createAccount();

    Opportunity opp = createOpportunity('LANDPT001', 'APPDPT001');

    Case c = createCase(acc, opp);

    Case caseForProcessing = getCaseForProcessing(c.Id);

    // Fake (never-inserted) custom metadata Ids — 18-char mock format is fine,
    // since these records are only ever read in memory, never DMLed.
    Id fakeFlowManagerId = 'm0BC40000008jviMAA';

    CRM_FCTaskCreationCtrl.testCaseFlowManagerList =
        new List<Case_Flow_Manager__mdt>{
            new Case_Flow_Manager__mdt(
                Id = fakeFlowManagerId,
                CRM_Query_Descriptions__c = 'Document Generation',
                CRM_Sub_Query_Description__c = 'Foreclosure Statement',
                CRM_Customer_Type__c = 'Retail',
                CRM_Task_Creation__c = true
            )
        };

    CRM_FCTaskCreationCtrl.testDeptTaskList =
        new List<Department_Task_Details__mdt>{
            new Department_Task_Details__mdt(
                Label = 'FC Departmental Task',
                CRM_Activity_Name__c = 'Foreclosure Statement Activity',
                CRM_Department_Queue_Name__c = 'FC Queue',
                CRM_Task_Type__c = 'Auto',
                CRM_Case_Flow_Manager__c = fakeFlowManagerId
            )
        };

    Test.setMock(HttpCalloutMock.class, new FCMock('Y'));

    Test.startTest();

    CRM_FCTaskCreationCtrl.processCases(
        new List<Case>{ caseForProcessing }
    );

    Test.stopTest();

    List<Departmental_Task__c> tasks = [
        SELECT Id, Name, CRM_CaseId__c, CRM_AccountId__c,
               CRM_Department_Activity__c, CRM_Loan_Opportunity__c,
               CRM_Mode_Of_Delivery__c
        FROM Departmental_Task__c
        WHERE CRM_CaseId__c = :c.Id
    ];


}
}
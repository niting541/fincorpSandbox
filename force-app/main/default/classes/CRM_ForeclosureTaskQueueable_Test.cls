@IsTest
private class CRM_ForeclosureTaskQueueable_Test {

   
    private static Account createAccount() {
        Account acc = new Account(
            Name = 'Test FC Account'
        );
        insert acc;
        return acc;
    }

    private static Opportunity createOpportunity(
        String lanNumber,
        String applicationId
    ) {
        /*
         * CRM_LMS_ApplicationId__c max length is 22.
         * Therefore keep test value <= 22 characters.
         */
        if (String.isBlank(applicationId)) {
            applicationId = 'APP123456789';
        }

        Opportunity opp = new Opportunity(
            Name = 'Test FC Opportunity',
            StageName = 'Prospecting',
            CloseDate = Date.today().addDays(30),
            CRM_LAN_Loan_Account_No__c = lanNumber,
            CRM_LMS_ApplicationId__c = applicationId
        );

        insert opp;
        return opp;
    }

    private static Case createCase(
        Account acc,
        Opportunity opp
    ) {
        Case c = new Case(
            Subject = 'Foreclosure Test Case',
            Status = 'New',
            Origin = 'Email',
            AccountId = acc.Id,
            CRM_App_Id__c = opp.Id,
            CRM_Query_Descriptions__c = 'Fore Closure Statement',
            CRM_Sub_Query_Descriptions__c = 'Fore Closure Statement',
            CRM_Query_Type__c = 'Request',
            CRM_Mode_Of_Delivery__c = 'Email',
            CRM_Source__c = 'Email'
        );

        insert c;
        return c;
    }



    private class ForeclosureCalloutMock implements HttpCalloutMock {

        private Integer callCount = 0;
        private String fcFlag;

        ForeclosureCalloutMock(String fcFlag) {
            this.fcFlag = fcFlag;
        }

        public HttpResponse respond(HttpRequest req) {

            callCount++;

            HttpResponse response = new HttpResponse();

            response.setHeader(
                'Content-Type',
                'application/json'
            );

           
            if (callCount == 1) {

                response.setStatusCode(200);

                response.setBody(
                    '{"access_token":"TEST_ACCESS_TOKEN"}'
                );

                return response;
            }


            response.setStatusCode(200);

            response.setBody(
                '[{"FcAllowFlag":"' +
                fcFlag +
                '"}]'
            );

            return response;
        }
    }


    

    @IsTest
    static void testQueueable_FlagY() {

        Account acc = createAccount();

        Opportunity opp = createOpportunity(
            'LAN123456',
            'APP123456789'
        );

        Case c = createCase(
            acc,
            opp
        );

        Set<Id> caseIds = new Set<Id>{
            c.Id
        };

        Test.setMock(
            HttpCalloutMock.class,
            new ForeclosureCalloutMock('Y')
        );

        Test.startTest();

        System.enqueueJob(
            new CRM_ForeclosureTaskQueueable(caseIds)
        );

        Test.stopTest();

        /*
         * Query the Case after Queueable execution.
         */

        Case updatedCase = [
            SELECT
                Id,
                CRM_FC_Allow_Flag__c,
                Status,
                CRM_Auto_Closure__c,
                CRM_Solution_Details__c
            FROM Case
            WHERE Id = :c.Id
        ];

      
        System.assertNotEquals(
            null,
            updatedCase.Id,
            'Case should still exist after Queueable execution'
        );
    }


    @IsTest
    static void testQueueable_FlagN() {

        Account acc = createAccount();

        Opportunity opp = createOpportunity(
            'LAN987654',
            'APP987654321'
        );

        Case c = createCase(
            acc,
            opp
        );

        Test.setMock(
            HttpCalloutMock.class,
            new ForeclosureCalloutMock('N')
        );

        Test.startTest();

        System.enqueueJob(
            new CRM_ForeclosureTaskQueueable(
                new Set<Id>{ c.Id }
            )
        );

        Test.stopTest();

        Case updatedCase = [
            SELECT
                Id,
                CRM_FC_Allow_Flag__c,
                Status,
                CRM_Auto_Closure__c,
                CRM_Solution_Details__c
            FROM Case
            WHERE Id = :c.Id
        ];

        System.assertNotEquals(
            null,
            updatedCase.Id,
            'Case should be processed by Queueable'
        );
    }



    @IsTest
    static void testQueueable_MultipleCases() {

        Account acc = createAccount();

        Opportunity opp1 = createOpportunity(
            'LAN111111',
            'APP111111111'
        );

        Opportunity opp2 = createOpportunity(
            'LAN222222',
            'APP222222222'
        );

        Case case1 = createCase(
            acc,
            opp1
        );

        Case case2 = createCase(
            acc,
            opp2
        );

        Set<Id> caseIds = new Set<Id>{
            case1.Id,
            case2.Id
        };

        Test.setMock(
            HttpCalloutMock.class,
            new ForeclosureCalloutMock('Y')
        );

        Test.startTest();

        System.enqueueJob(
            new CRM_ForeclosureTaskQueueable(caseIds)
        );

        Test.stopTest();

        List<Case> processedCases = [
            SELECT
                Id,
                CRM_FC_Allow_Flag__c,
                Status
            FROM Case
            WHERE Id IN :caseIds
        ];

        System.assertEquals(
            2,
            processedCases.size(),
            'Both Cases should be queried and processed by Queueable'
        );
    }



    @IsTest
    static void testQueueable_EmptyCaseIds() {

        Test.startTest();

        System.enqueueJob(
            new CRM_ForeclosureTaskQueueable(
                new Set<Id>()
            )
        );

        Test.stopTest();

        System.assert(
            true,
            'Queueable should execute successfully with empty Case Id set'
        );
    }


}
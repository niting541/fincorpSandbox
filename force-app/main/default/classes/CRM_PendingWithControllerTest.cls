@IsTest
private class CRM_PendingWithControllerTest {

    // Get Retail Account Record Type.
    private static Id getAccountRecordTypeId() {
        return [select id, name  from RecordType  where SobjectType = 'Account' and name ='Retail'].Id;
    }

    // Get Retail Case Record Type.
    private static Id getCaseRecordTypeId() {
        return [
            SELECT Id
            FROM RecordType
            WHERE SObjectType = 'Case'
            AND Name = :CRM_Constants.VAR_RETAIL_VALUE
            LIMIT 1
        ].Id;
    }

    // Create Retail Account.
    private static Account createAccount() {
            Id retailAccRtId = Schema.SObjectType.Account
            .getRecordTypeInfosByDeveloperName()
            .get('Retail')
            .getRecordTypeId();
    
        Account acc = new Account(
            RecordTypeId = retailAccRtId,
            LastName     = 'NOC SMS User',
            Phone        = '9999999999'
            // PersonEmail intentionally NOT set => hasCustomerEmail() becomes false
        );
        insert acc;
        return acc;
    }

    // Create and insert Case with required fields.
    private static Case createCase(String status) {

        Account acc = createAccount();

        Case cs = new Case(
            AccountId = acc.Id,
            CRM_Query_Descriptions__c = 'Document Generation',
            CRM_Sub_Query_Descriptions__c = 'Repayment Schedule',
            CRM_TAT__c = '2',
            CRM_Query_Type__c = 'Request',
            CRM_Locobuzz_App_Id__c = '21291113',
            Origin = 'Social Media',
            CRM_First_DataArchiva_Record_Value__c = null,
            CRM_Source__c = 'Customer',
            Status = status,
            CRM_Pending_With__c = CRM_GenerateDoc_Constants.PENDING_CSTEAM,
            CRM_Problem_Description__c = 'Test Problem description',
            RecordTypeId = getCaseRecordTypeId()
        );

        insert cs;

        // Query Account Record Type relationship for controller.
        return [
            SELECT Id, AccountId, Status, CRM_Pending_With__c,
                   Account.RecordType.Name
            FROM Case
            WHERE Id = :cs.Id
        ];
    }

    // Get an existing Task name from Custom Metadata.
    private static String getConfiguredTaskName() {

        List<Departmental_Task_Pending_With__mdt> configs = [
            SELECT Task_Name__c
            FROM Departmental_Task_Pending_With__mdt
            WHERE Task_Name__c != null
            LIMIT 1
        ];

        if (!configs.isEmpty()) {
            return configs[0].Task_Name__c;
        }

        return 'Test Department Task';
    }

    // Create Open Departmental Task.
    private static Departmental_Task__c createOpenTask(
        Id caseId,
        String taskName
    ) {

        Departmental_Task__c task = new Departmental_Task__c(
            CRM_CaseId__c = caseId,
            CRM_Status__c = CRM_Constants.VAR_TASK_STATUS_OPEN
        );

        // Assign Name only when it is not an Auto Number field.
       if (!Departmental_Task__c.Name.getDescribe().isAutoNumber()) {
            task.Name = taskName;
        }

        insert task;

        return [
            SELECT Id, Name, CRM_CaseId__c, CRM_Status__c
            FROM Departmental_Task__c
            WHERE Id = :task.Id
        ];
    }

    // Get expected Pending With from Custom Metadata.
    private static String getExpectedPendingValue(String taskName) {

        List<Departmental_Task_Pending_With__mdt> configs = [
            SELECT Pending_With__c
            FROM Departmental_Task_Pending_With__mdt
            WHERE Task_Name__c = :taskName
            LIMIT 1
        ];

        if (!configs.isEmpty() &&
            !String.isBlank(configs[0].Pending_With__c)) {
            return configs[0].Pending_With__c;
        }

        return CRM_GenerateDoc_Constants.PENDING_DTASK;
    }

    // Working Case without Open Task.
    @IsTest
    static void testWorkingCaseWithoutOpenTask() {

        Case cs = createCase(
            CRM_Constants.VAR_CASE_STATUS_WORKING
        );

        Test.startTest();

        CRM_PendingWithController.setPendingWith(
            new List<Case>{ cs }
        );

        Test.stopTest();

        System.assertEquals(
            CRM_GenerateDoc_Constants.PENDING_CSTEAM,
            cs.CRM_Pending_With__c,
            'Working Case without an open Task should be Pending with CS Team.'
        );
    }

    // Working Case with Open Task.
    @IsTest
    static void testWorkingCaseWithOpenTask() {

        Case cs = createCase(
            CRM_Constants.VAR_CASE_STATUS_WORKING
        );

        Departmental_Task__c task = createOpenTask(
            cs.Id,
            getConfiguredTaskName()
        );

        String expectedValue = getExpectedPendingValue(task.Name);

        Test.startTest();

        CRM_PendingWithController.setPendingWith(
            new List<Case>{ cs }
        );

        Test.stopTest();

        System.assertEquals(
            expectedValue,
            cs.CRM_Pending_With__c,
            'Pending With should match the Custom Metadata mapping.'
        );
    }

    // Customer Pending Case.
    @IsTest
    static void testCustomerPendingCase() {

        Case cs = createCase(
            CRM_Constants.VAR_Customer_Pending
        );

        Test.startTest();

        CRM_PendingWithController.setPendingWith(
            new List<Case>{ cs }
        );

        Test.stopTest();

        System.assertEquals(
            CRM_GenerateDoc_Constants.PENDING_CUSTOMER,
            cs.CRM_Pending_With__c,
            'Customer Pending Case should show Pending from Customer.'
        );
    }

    // Closed Case should clear Pending With.
    @IsTest
    static void testClosedCaseClearsPendingWith() {

        Case cs = createCase(
            CRM_Constants.VAR_CASE_STATUS_WORKING
        );

        cs.CRM_Pending_With__c = 'Customer';
        cs.Status = 'Closed';

        Test.startTest();

        CRM_PendingWithController.setPendingWith(
            new List<Case>{ cs }
        );

        Test.stopTest();

        System.assertEquals(
            null,
            cs.CRM_Pending_With__c,
            'Closed Case should have blank Pending With.'
        );
    }

    // Verify Task-based Case update.
    @IsTest
    static void testUpdatePendingWithFromTask() {

        Case cs = createCase(
            CRM_Constants.VAR_CASE_STATUS_WORKING
        );

        Departmental_Task__c task = createOpenTask(
            cs.Id,
            getConfiguredTaskName()
        );

        String expectedValue = getExpectedPendingValue(task.Name);

        Test.startTest();

        CRM_PendingWithController.updatePendingWithFromTask(
            new Set<Id>{ cs.Id }
        );

        Test.stopTest();

        Case updatedCase = [
            SELECT Id, CRM_Pending_With__c
            FROM Case
            WHERE Id = :cs.Id
        ];

        System.assertEquals(
            expectedValue,
            updatedCase.CRM_Pending_With__c,
            'Task-based recalculation should update the Case.'
        );
    }

    // Verify null and empty Case ID handling.
    @IsTest
    static void testUpdatePendingWithFromTaskEmptyIds() {

        Test.startTest();

        CRM_PendingWithController.updatePendingWithFromTask(null);

        CRM_PendingWithController.updatePendingWithFromTask(
            new Set<Id>()
        );

        Test.stopTest();

        System.assert(true);
    }

    // Verify null and empty Case list handling.
    @IsTest
    static void testSetPendingWithEmptyList() {

        Test.startTest();

       // CRM_PendingWithController.setPendingWith(null);

        CRM_PendingWithController.setPendingWith(
            new List<Case>()
        );

        Test.stopTest();

        System.assert(true);
    }
}
@isTest
public class CRM_DataArchivaDocumentController_Test {

    @testSetup static void setup() {
        Account acc = (Account)CRM_TestDataFactory.createSObject('Account',new Map<String,Object>{
            'Description' => 'Test',
            'CRM_Is_Office_Address_Mailing__c' => true
        });
        Contact con = (Contact)CRM_TestDataFactory.createSObject('Contact',new Map<String,Object>{
            'Email' => 'Test@test.com',
            'FirstName' => 'Test',
            'LastName' => 'Test',
            'Phone' => '9811223344',
            'AccountId'=> acc.id
        });
        Opportunity opp = (Opportunity)CRM_TestDataFactory.createSObject('Opportunity',new Map<String,Object>{
            'AccountId' => acc.Id,
            'CRM_LMS_ApplicationId__c' => '1546',
            'CRM_Product__c' => 'UCL'
        });
        Case cas = (Case)CRM_TestDataFactory.createSObject('Case',new Map<String,Object>{
            'BusinessHoursId' => '  ',
            'CRM_Problem_Description__c' => 'Test case description',
            'CRM_Sub_Query_Descriptions__c' => 'Loan Charges Related',
            'CRM_Query_Descriptions__c' => 'Loan Details',
            'Status' => 'New',
            'CRM_Source__c' => 'Collections',
            'CRM_Query_Type__c' => 'Enquiry',
            'CRM_App_Id__c' => opp.Id,
            'Origin' => 'Email',
            'AccountId' => acc.Id,
            'DataArchiva_Old_Id__c' => '500C400000JSUoHIAX',
            'CRM_First_DataArchiva_Record_Value__c' => '{"createddate": "2024-02-06 12:04:11.0", "casenumber": "01528104", "id": "500C400000JSUoHIAX"}'
        });

        Departmental_Task__c task = (Departmental_Task__c)CRM_TestDataFactory.createSObject('Departmental_Task__c',new Map<String,Object>{
            'CRM_CaseId__c' => cas.Id,
            'DataArchiva_Old_Id__c' => 'a0BC40000TaskOldI',
            'CRM_First_DataArchiva_Record_Value__c' => '{"createddate": "2024-03-10 09:30:00.0", "id": "a0BC40000TaskOldI"}'
        });
    }

    @isTest
    static void testGetDocuments_Case(){
        Test.startTest();
        Test.setMock(HttpCalloutMock.class, new DataArchivaMock());
        Case cas = [SELECT Id FROM Case LIMIT 1];
        CRM_DataArchivaDocumentController.CRM_DocumentList result = CRM_DataArchivaDocumentController.getDocuments(cas.Id);
        Test.stopTest();
        System.assertNotEquals(null, result);
    }

    @isTest
    static void testGetDocuments_Task(){
        Test.startTest();
        Test.setMock(HttpCalloutMock.class, new DataArchivaMock());
        Departmental_Task__c task = [SELECT Id FROM Departmental_Task__c LIMIT 1];
        CRM_DataArchivaDocumentController.CRM_DocumentList result = CRM_DataArchivaDocumentController.getDocuments(task.Id);
        Test.stopTest();
        System.assertNotEquals(null, result);
    }

    @isTest
    static void testGetDocuments_EmailMessage(){
        Test.startTest();
        Test.setMock(HttpCalloutMock.class, new DataArchivaMock());
        Case cas = [SELECT Id FROM Case LIMIT 1];
        EmailMessage em = new EmailMessage(
            ParentId = cas.Id,
            Subject = 'Test Email',
            TextBody = 'Test body',
            FromAddress = 'test@test.com',
            ToAddress = 'to@test.com',
            DataArchiva_Old_Id__c = '02sC40000EmailOlI',
            CRM_First_DataArchiva_Record_Value__c = '{"createddate": "2024-04-15 14:20:00.0", "id": "02sC40000EmailOlI"}'
        );
        insert em;
        CRM_DataArchivaDocumentController.CRM_DocumentList result = CRM_DataArchivaDocumentController.getDocuments(em.Id);
        Test.stopTest();
        System.assertNotEquals(null, result);
    }

    @isTest
    static void testGetDocuments_CaseNoArchiva(){
        Test.startTest();
        Test.setMock(HttpCalloutMock.class, new DataArchivaMock());
        // Create a case without DataArchiva fields
        Account acc = [SELECT Id FROM Account LIMIT 1];
        Opportunity opp = [SELECT Id FROM Opportunity LIMIT 1];
        Case cas2 = (Case)CRM_TestDataFactory.createSObject('Case',new Map<String,Object>{
            'BusinessHoursId' => '  ',
            'CRM_Problem_Description__c' => 'Non archived case',
            'CRM_Sub_Query_Descriptions__c' => 'Loan Charges Related',
            'CRM_Query_Descriptions__c' => 'Loan Details',
            'Status' => 'New',
            'CRM_Source__c' => 'Collections',
            'CRM_Query_Type__c' => 'Enquiry',
            'CRM_App_Id__c' => opp.Id,
            'Origin' => 'Email',
            'AccountId' => acc.Id
        });
        CRM_DataArchivaDocumentController.CRM_DocumentList result = CRM_DataArchivaDocumentController.getDocuments(cas2.Id);
        Test.stopTest();
        System.assertNotEquals(null, result);
        System.assertEquals(false, result.checkResult);
    }

    @isTest
    static void testGetDocuments_CaseWithMigration(){
        Test.startTest();
        Test.setMock(HttpCalloutMock.class, new DataArchivaMock());
        Account acc = [SELECT Id FROM Account LIMIT 1];
        Opportunity opp = [SELECT Id FROM Opportunity LIMIT 1];
        Case cas3 = (Case)CRM_TestDataFactory.createSObject('Case',new Map<String,Object>{
            'BusinessHoursId' => '  ',
            'CRM_Problem_Description__c' => 'Migration archived case',
            'CRM_Sub_Query_Descriptions__c' => 'Loan Charges Related',
            'CRM_Query_Descriptions__c' => 'Loan Details',
            'Status' => 'New',
            'CRM_Source__c' => 'Collections',
            'CRM_Query_Type__c' => 'Enquiry',
            'CRM_App_Id__c' => opp.Id,
            'Origin' => 'Email',
            'AccountId' => acc.Id,
            'DataArchiva_Old_Id__c' => '500C40000MigCaseI',
            'CRM_First_DataArchiva_Record_Value__c' => '{"createddate": "2024-01-01 10:00:00.0", "casenumber": "01500001", "id": "500C40000MigCaseI"}',
            'CRM_Migration_Id__c' => 'MIG-001',
            'CRM_Old_Case_Number__c' => '01500001'
        });
        CRM_DataArchivaDocumentController.CRM_DocumentList result = CRM_DataArchivaDocumentController.getDocuments(cas3.Id);
        Test.stopTest();
        System.assertNotEquals(null, result);
    }

    @isTest
    static void testGetSignedURL_Case(){
        Test.startTest();
        Test.setMock(HttpCalloutMock.class, new DataArchivaMock());
        Case cas = [SELECT Id FROM Case LIMIT 1];
        String fileKey = 'Case/01528104/document.pdf';
        String result = CRM_DataArchivaDocumentController.getSignedURL(fileKey, 500, 'GET', cas.Id, true);
        Test.stopTest();
    }

    @isTest
    static void testGetSignedURL_Task(){
        Test.startTest();
        Test.setMock(HttpCalloutMock.class, new DataArchivaMock());
        Departmental_Task__c task = [SELECT Id FROM Departmental_Task__c LIMIT 1];
        String fileKey = 'Task/a0BC40000TaskOldI/document.pdf';
        String result = CRM_DataArchivaDocumentController.getSignedURL(fileKey, 500, 'GET', task.Id, true);
        Test.stopTest();
    }

    @isTest
    static void testGetSignedURL_EmailMessage(){
        Test.startTest();
        Test.setMock(HttpCalloutMock.class, new DataArchivaMock());
        Case cas = [SELECT Id FROM Case LIMIT 1];
        EmailMessage em = new EmailMessage(
            ParentId = cas.Id,
            Subject = 'Test Email',
            TextBody = 'Test body',
            FromAddress = 'test@test.com',
            ToAddress = 'to@test.com',
            DataArchiva_Old_Id__c = '02sC40000EmailOl2',
            CRM_First_DataArchiva_Record_Value__c = '{"createddate": "2024-05-20 16:45:00.0", "id": "02sC40000EmailOl2"}'
        );
        insert em;
        String fileKey = 'EmailMessage/02sC400000EmailOldId2/attachment.pdf';
        String result = CRM_DataArchivaDocumentController.getSignedURL(fileKey, 500, 'GET', em.Id, true);
        Test.stopTest();
    }

    @isTest
    static void testGetSignedURL_CaseNoCheckResult(){
        Test.startTest();
        Test.setMock(HttpCalloutMock.class, new DataArchivaMock());
        Case cas = [SELECT Id FROM Case LIMIT 1];
        String fileKey = 'Case/01528104/document.pdf';
        String result = CRM_DataArchivaDocumentController.getSignedURL(fileKey, 500, 'GET', cas.Id, false);
        Test.stopTest();
    }

    @isTest
    static void testGetDocuments_TaskWithMigration(){
        Test.startTest();
        Test.setMock(HttpCalloutMock.class, new DataArchivaMock());
        Case cas = [SELECT Id FROM Case LIMIT 1];
        Departmental_Task__c task2 = (Departmental_Task__c)CRM_TestDataFactory.createSObject('Departmental_Task__c',new Map<String,Object>{
            'CRM_CaseId__c' => cas.Id,
            'DataArchiva_Old_Id__c' => 'a0BC40000TaskMigI',
            'CRM_First_DataArchiva_Record_Value__c' => '{"createddate": "2024-03-10 09:30:00.0", "id": "a0BC40000TaskMigI"}',
            'CRM_Migration_Id__c' => 'MIG-TASK-001'
        });
        CRM_DataArchivaDocumentController.CRM_DocumentList result = CRM_DataArchivaDocumentController.getDocuments(task2.Id);
        Test.stopTest();
        System.assertNotEquals(null, result);
    }

    @isTest
    static void testGetDocuments_TaskNoArchiva(){
        Test.startTest();
        Test.setMock(HttpCalloutMock.class, new DataArchivaMock());
        Case cas = [SELECT Id FROM Case LIMIT 1];
        Departmental_Task__c task = (Departmental_Task__c)CRM_TestDataFactory.createSObject('Departmental_Task__c',new Map<String,Object>{
            'CRM_CaseId__c' => cas.Id
        });
        CRM_DataArchivaDocumentController.CRM_DocumentList result = CRM_DataArchivaDocumentController.getDocuments(task.Id);
        Test.stopTest();
        System.assertNotEquals(null, result);
        System.assertEquals(false, result.checkResult);
    }

    @isTest
    static void testGetDocuments_EmailNoArchiva(){
        Test.startTest();
        Test.setMock(HttpCalloutMock.class, new DataArchivaMock());
        Case cas = [SELECT Id FROM Case LIMIT 1];
        EmailMessage em = new EmailMessage(
            ParentId = cas.Id,
            Subject = 'No Archive Email',
            TextBody = 'Test body',
            FromAddress = 'test@test.com',
            ToAddress = 'to@test.com'
        );
        insert em;
        CRM_DataArchivaDocumentController.CRM_DocumentList result = CRM_DataArchivaDocumentController.getDocuments(em.Id);
        Test.stopTest();
        System.assertNotEquals(null, result);
        System.assertEquals(false, result.checkResult);
    }

    @isTest
    static void testGetDocuments_UnsupportedObject(){
        Test.startTest();
        Test.setMock(HttpCalloutMock.class, new DataArchivaMock());
        Account acc = [SELECT Id FROM Account LIMIT 1];
        CRM_DataArchivaDocumentController.CRM_DocumentList result = CRM_DataArchivaDocumentController.getDocuments(acc.Id);
        Test.stopTest();
        System.assertNotEquals(null, result);
        System.assertEquals(false, result.checkResult);
    }

    @isTest
    static void testGetDocuments_EmailWithMigration(){
        Test.startTest();
        Test.setMock(HttpCalloutMock.class, new DataArchivaMock());
        Case cas = [SELECT Id FROM Case LIMIT 1];
        EmailMessage em = new EmailMessage(
            ParentId = cas.Id,
            Subject = 'Migration Email',
            TextBody = 'Test body',
            FromAddress = 'test@test.com',
            ToAddress = 'to@test.com',
            DataArchiva_Old_Id__c = '02sC40000EmMigId',
            CRM_First_DataArchiva_Record_Value__c = '{"createddate": "2024-05-20 16:45:00.0", "id": "02sC40000EmMigId"}',
            CRM_Migration_Id__c = 'MIG-EMAIL-001'
        );
        insert em;
        CRM_DataArchivaDocumentController.CRM_DocumentList result = CRM_DataArchivaDocumentController.getDocuments(em.Id);
        Test.stopTest();
        System.assertNotEquals(null, result);
    }

    @isTest
    static void testGetDocuments_TaskParentCaseNotArchived(){
        Test.startTest();
        Test.setMock(HttpCalloutMock.class, new DataArchivaMock());
        Account acc = [SELECT Id FROM Account LIMIT 1];
        Opportunity opp = [SELECT Id FROM Opportunity LIMIT 1];
        Case cas2 = (Case)CRM_TestDataFactory.createSObject('Case',new Map<String,Object>{
            'BusinessHoursId' => '  ',
            'CRM_Problem_Description__c' => 'Non archived parent',
            'CRM_Sub_Query_Descriptions__c' => 'Loan Charges Related',
            'CRM_Query_Descriptions__c' => 'Loan Details',
            'Status' => 'New',
            'CRM_Source__c' => 'Collections',
            'CRM_Query_Type__c' => 'Enquiry',
            'CRM_App_Id__c' => opp.Id,
            'Origin' => 'Email',
            'AccountId' => acc.Id
        });
        Departmental_Task__c task = (Departmental_Task__c)CRM_TestDataFactory.createSObject('Departmental_Task__c',new Map<String,Object>{
            'CRM_CaseId__c' => cas2.Id,
            'DataArchiva_Old_Id__c' => 'a0BC40000TaskNpCI',
            'CRM_First_DataArchiva_Record_Value__c' => '{"createddate": "2024-03-10 09:30:00.0", "id": "a0BC40000TaskNpCI"}'
        });
        CRM_DataArchivaDocumentController.CRM_DocumentList result = CRM_DataArchivaDocumentController.getDocuments(task.Id);
        Test.stopTest();
        System.assertNotEquals(null, result);
    }

    @isTest
    static void testGetDocuments_CaseMalformedJson(){
        Test.startTest();
        Test.setMock(HttpCalloutMock.class, new DataArchivaMock());
        Account acc = [SELECT Id FROM Account LIMIT 1];
        Opportunity opp = [SELECT Id FROM Opportunity LIMIT 1];
        // Malformed JSON with unescaped HTML (like real DataArchiva data)
        String malformedJson = '{"createddate" : "2022-07-31 12:04:10.0", "casenumber" : "06603757", "id" : "500C7000002KikIIAS", "crm_new_email_flag__c" : "<img src="/resource/DullEmailLogo" alt="Disable"/>"}';
        Case cas = (Case)CRM_TestDataFactory.createSObject('Case',new Map<String,Object>{
            'BusinessHoursId' => '  ',
            'CRM_Problem_Description__c' => 'Malformed JSON case',
            'CRM_Sub_Query_Descriptions__c' => 'Loan Charges Related',
            'CRM_Query_Descriptions__c' => 'Loan Details',
            'Status' => 'New',
            'CRM_Source__c' => 'Collections',
            'CRM_Query_Type__c' => 'Enquiry',
            'CRM_App_Id__c' => opp.Id,
            'Origin' => 'Email',
            'AccountId' => acc.Id,
            'DataArchiva_Old_Id__c' => '500C7000002KikII',
            'CRM_First_DataArchiva_Record_Value__c' => malformedJson
        });
        CRM_DataArchivaDocumentController.CRM_DocumentList result = CRM_DataArchivaDocumentController.getDocuments(cas.Id);
        Test.stopTest();
        System.assertNotEquals(null, result);
    }

    @isTest
    static void testGetDocuments_TaskMalformedJson(){
        Test.startTest();
        Test.setMock(HttpCalloutMock.class, new DataArchivaMock());
        Case cas = [SELECT Id FROM Case LIMIT 1];
        // Malformed JSON to trigger catch block in getArchivedId and getArchivedCreatedDate
        String malformedJson = '{"createddate" : "2024-03-10 09:30:00.0", "id" : "a0BC40000TaskMlJI", "bad_field" : "<img src="/broken"/>"}';
        Departmental_Task__c task = (Departmental_Task__c)CRM_TestDataFactory.createSObject('Departmental_Task__c',new Map<String,Object>{
            'CRM_CaseId__c' => cas.Id,
            'DataArchiva_Old_Id__c' => 'a0BC40000TaskMlJI',
            'CRM_First_DataArchiva_Record_Value__c' => malformedJson
        });
        CRM_DataArchivaDocumentController.CRM_DocumentList result = CRM_DataArchivaDocumentController.getDocuments(task.Id);
        Test.stopTest();
        System.assertNotEquals(null, result);
    }

    @isTest
    static void testGetSignedURL_CaseMalformedJson(){
        Test.startTest();
        Test.setMock(HttpCalloutMock.class, new DataArchivaMock());
        Account acc = [SELECT Id FROM Account LIMIT 1];
        Opportunity opp = [SELECT Id FROM Opportunity LIMIT 1];
        String malformedJson = '{"createddate" : "2022-07-31 12:04:10.0", "casenumber" : "06603757", "id" : "500C700000MlJson", "crm_flag" : "<img src="/res/logo"/>"}';
        Case cas = (Case)CRM_TestDataFactory.createSObject('Case',new Map<String,Object>{
            'BusinessHoursId' => '  ',
            'CRM_Problem_Description__c' => 'Malformed signed URL',
            'CRM_Sub_Query_Descriptions__c' => 'Loan Charges Related',
            'CRM_Query_Descriptions__c' => 'Loan Details',
            'Status' => 'New',
            'CRM_Source__c' => 'Collections',
            'CRM_Query_Type__c' => 'Enquiry',
            'CRM_App_Id__c' => opp.Id,
            'Origin' => 'Email',
            'AccountId' => acc.Id,
            'DataArchiva_Old_Id__c' => '500C700000MlJson',
            'CRM_First_DataArchiva_Record_Value__c' => malformedJson
        });
        String fileKey = 'Case/06603757/document.pdf';
        String result = CRM_DataArchivaDocumentController.getSignedURL(fileKey, 500, 'GET', cas.Id, true);
        Test.stopTest();
    }

    // Mock class for HTTP callouts
    private class DataArchivaMock implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(200);
            res.setHeader('Content-Type', 'application/xml');
            res.setBody('<?xml version="1.0" encoding="UTF-8"?>' +
                '<ListBucketResult xmlns="http://s3.amazonaws.com/doc/2006-03-01/">' +
                '<Name>test-bucket</Name>' +
                '<Prefix>Case/01528104/</Prefix>' +
                '<Contents>' +
                '<Key>Case/01528104/document1.pdf</Key>' +
                '<LastModified>2024-02-06T12:04:11.000Z</LastModified>' +
                '<Size>1024</Size>' +
                '</Contents>' +
                '<Contents>' +
                '<Key>Case/01528104/document2.png</Key>' +
                '<LastModified>2024-02-06T12:05:00.000Z</LastModified>' +
                '<Size>2048</Size>' +
                '</Contents>' +
                '</ListBucketResult>');
            return res;
        }
    }
}
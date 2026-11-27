/* 
Author : 
Created On :
JIRA US : 
Purpose : 
Dependent Test Class : 
*/
@isTest
public class CRM_UpdateDocToS3_Test {
    
    class MockHttpResponseGenerator implements HttpCalloutMock {
        
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setBody('{"message": "Success"}');
            res.setStatusCode(200);
            return res;
        }
    }
      static testmethod void CRM_UpdateDocToS3Method(){
          
		Case cas = (Case)CRM_TestDataFactory.createSObject('Case',new Map<String,Object>{
		'BusinessHoursId' => '  ',
			'CRM_Problem_Description__c' => 'Test case nnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnn',
			'CRM_Sub_Query_Descriptions__c' => 'Address Change Request',
			'CRM_Query_Descriptions__c' => 'Contact Details Updation',
            'CRM_Source__c' => CRM_Constants.VAR_SOURCE_TYPE_CUSTOMER,
            'Status' =>'Closed'
			});
          
		
        List<ContentVersion> cvList =new List<Contentversion>();
        ContentVersion contentVersion_1=new Contentversion();
        contentVersion_1.title='ABC';
        contentVersion_1.PathOnClient ='test';
        contentVersion_1.FirstPublishLocationId = cas.id;
        Blob b=Blob.valueOf('Unit Test Attachment Body');
        contentVersion_1.versiondata=EncodingUtil.base64Decode('Unit Test Attachment Body');
        cvList.add(contentVersion_1);
          Test.startTest();
          CRM_Constants.ISCONTENTVERTRIGGEREXECUTED = true;

        insert contentVersion_1;
        system.debug('cvList >> '+contentVersion_1);
        
        List<ContentDocument> documents = [SELECT Id, Title, LatestPublishedVersionId FROM ContentDocument limit 1];
        system.debug('documents >> '+documents);
        system.debug('cas.id >> '+cas.id);
        CRM_AadharMasking.ContentType('docx');
        CRM_AadharMasking.ContentType('doc');
        CRM_AadharMasking.ContentType('gif');
        CRM_AadharMasking.ContentType('csv');
        CRM_AadharMasking.ContentType('wav');
        CRM_AadharMasking.ContentType('wmv');
        CRM_AadharMasking.ContentType('mp3');
        CRM_AadharMasking.ContentType('mp4');
        CRM_AadharMasking.ContentType('png');
        CRM_AadharMasking.ContentType('pdf');
        CRM_AadharMasking.ContentType('jpg');
          
    
		CRM_UpdateDocsToS3 obj = new CRM_UpdateDocsToS3();
		DataBase.executeBatch(obj,50); 
		Test.stopTest();
		/*ContentVersion contentVersion_2 = [SELECT Id, Title, ContentDocumentId FROM ContentVersion WHERE Id = :contentVersion_1.Id LIMIT 1];
		List<ContentDocument> documentContentDoc = [SELECT Id, Title, LatestPublishedVersionId FROM ContentDocument];
		System.assertEquals(documentContentDoc.size(), 1);
		System.assertEquals(documentContentDoc[0].Id, contentVersion_2.ContentDocumentId);
		System.assertEquals(documentContentDoc[0].LatestPublishedVersionId, contentVersion_2.Id);
		System.assertEquals(documentContentDoc[0].Title, contentVersion_2.Title);*/
	}
    
    
    static testmethod void CRM_UpdateDocToS3Method2(){
          
		Case cas = (Case)CRM_TestDataFactory.createSObject('Case',new Map<String,Object>{
		'BusinessHoursId' => '  ',
			'CRM_Problem_Description__c' => 'Test case nnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnn',
			'CRM_Sub_Query_Descriptions__c' => 'Address Change Request',
			'CRM_Query_Descriptions__c' => 'Contact Details Updation',
            'CRM_Source__c' => CRM_Constants.VAR_SOURCE_TYPE_CUSTOMER,
            'Status' =>'Closed'
			});
        
        
        Departmental_Task__c depatTaskRec11 = new Departmental_Task__c();
        depatTaskRec11.CRM_CaseId__c = cas.Id;
        depatTaskRec11.Name ='Waiver Application Task';
        //depatTaskRec11.CRM_AccountId__c = acc.Id;
        //depatTaskRec11.CRM_Integration_Status__c = 'Success';
        depatTaskRec11.CRM_Principal_Waiver_Amount__c = 0.00;
        depatTaskRec11.CRM_Department_Activity__c = CRM_Constants.VAR_ACTIVITY_TYPE_GENERATE_DOCUMENT;
        depatTaskRec11.CRM_Department_Action_on_Activity__c =CRM_Constants.VAR_DOC_TYPE_STATEMENTOFACCOUNT ;
        depatTaskRec11.CRM_Status__c =CRM_Constants.VAR_TASK_STATUS_OPEN;
        insert depatTaskRec11 ;
        
        List<ContentVersion> cvList =new List<Contentversion>();
        ContentVersion contentVersion_1=new Contentversion();
        contentVersion_1.title='ABC';
        contentVersion_1.PathOnClient ='test';
        contentVersion_1.FirstPublishLocationId = depatTaskRec11.id;
        Blob b=Blob.valueOf('Unit Test Attachment Body');
        contentVersion_1.versiondata=EncodingUtil.base64Decode('Unit Test Attachment Body');
        cvList.add(contentVersion_1);
        insert contentVersion_1;
        system.debug('cvList >> '+contentVersion_1);
        
        List<ContentDocument> documents = [SELECT Id, Title, LatestPublishedVersionId FROM ContentDocument limit 1];
        system.debug('documents >> '+documents);
        system.debug('cas.id >> '+cas.id);
        CRM_AadharMasking.ContentType('docx');
        CRM_AadharMasking.ContentType('doc');
        CRM_AadharMasking.ContentType('gif');
        CRM_AadharMasking.ContentType('csv');
        CRM_AadharMasking.ContentType('wav');
        CRM_AadharMasking.ContentType('wmv');
        CRM_AadharMasking.ContentType('mp3');
        CRM_AadharMasking.ContentType('mp4');
        CRM_AadharMasking.ContentType('png');
        CRM_AadharMasking.ContentType('pdf');
        CRM_AadharMasking.ContentType('jpg');
        
       ContentDocumentLink cdl = new ContentDocumentLink();
        cdl.ContentDocumentId = [
            SELECT ContentDocumentId 
            FROM ContentVersion 
            WHERE Id =: contentVersion_1.Id
        ].ContentDocumentId;
        cdl.LinkedEntityId = depatTaskRec11.id;
        // ShareType is either 'V', 'C', or 'I'
        // V = Viewer, C = Collaborator, I = Inferred
        cdl.ShareType = CRM_Constants.VAR_V;
        //insert cdl;
        
        Case testCase = new Case(
            Subject = 'Test Case',
            Status = 'Closed',
            Origin = 'Email'
        );
        insert testCase;
        
        EmailMessage email = new EmailMessage(
            Subject = 'Test Email Message',
            ToAddress = 'test@example.com',
            FromAddress = 'sender@example.com',
            Status = '3', // '3' = New
            Incoming = true,
            TextBody = 'Test email body',
            RelatedToId = testCase.Id,
            ParentId = testCase.Id
        );
        insert email;

        // Step 3: Create the ContentVersion (file upload)
        ContentVersion contentVersion = new ContentVersion(
            Title = 'Test Attachment',
            PathOnClient = 'testfile.txt',
            VersionData = Blob.valueOf('Sample file content'),
            IsMajorVersion = true
        );
        insert contentVersion;

        // Step 4: Get ContentDocumentId from inserted ContentVersion
        ContentVersion insertedCV = [
            SELECT Id, ContentDocumentId
            FROM ContentVersion
            WHERE Id = :contentVersion.Id
            LIMIT 1
        ];

        // Step 5: Link file to EmailMessage via ContentDocumentLink
        ContentDocumentLink docLink = new ContentDocumentLink(
            ContentDocumentId = insertedCV.ContentDocumentId,
            LinkedEntityId = testCase.Id,
            ShareType = 'V' // Viewer permission
        );
        insert docLink;
        
		Test.startTest();
		CRM_UpdateDocsToS3 obj = new CRM_UpdateDocsToS3();
		DataBase.executeBatch(obj,50); 
		Test.stopTest();
		/*ContentVersion contentVersion_2 = [SELECT Id, Title, ContentDocumentId FROM ContentVersion WHERE Id = :contentVersion_1.Id LIMIT 1];
		List<ContentDocument> documentContentDoc = [SELECT Id, Title, LatestPublishedVersionId FROM ContentDocument];
		System.assertEquals(documentContentDoc.size(), 1);
		System.assertEquals(documentContentDoc[0].Id, contentVersion_2.ContentDocumentId);
		System.assertEquals(documentContentDoc[0].LatestPublishedVersionId, contentVersion_2.Id);
		System.assertEquals(documentContentDoc[0].Title, contentVersion_2.Title);*/
	}
	
	static testmethod void updateSOAAsyncTask()
    {
         Account acc = (Account)CRM_TestDataFactory.createSObject('Account',new Map<String,Object>{
            'Description' => 'Test',
                'CRM_Is_Office_Address_Mailing__c' => true,
                'RecordtypeId' => Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName().get('Retail').getRecordTypeId(),
                'PersonBirthdate' => Date.newInstance(2024, 02, 2),
                'Phone' => '9171217832'
                });
        acc.PersonEmail = 'test@gmail.com';
        update acc;
        Opportunity opp = (Opportunity)CRM_TestDataFactory.createSObject('Opportunity',new Map<String,Object>{
            'AccountId' => acc.Id,
                'CRM_LAN_Loan_Account_No__c' => '1546',
                'CRM_Deal_Id__c' => 'DEAL1234',
                'CRM_Product__c' => 'TWL',
                'CRM_Cancellation_Date__c' => Date.newInstance(2024, 02, 2),
                'CRM_Loan_Closure_Date__c' => Date.newInstance(2024, 02, 2),
                'CRM_Due_Date__c' => Date.newInstance(2024, 02, 2)
                });
       
        Case cas = (Case)CRM_TestDataFactory.createSObject('Case',new Map<String,Object>{
            'BusinessHoursId' => '  ',
                'CRM_App_Id__c' => opp.Id ,
                 'AccountId' => acc.Id,
                'CRM_Problem_Description__c' => 'Test case nnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnn',
                'CRM_Sub_Query_Descriptions__c' => 'Address Change Request',
                'CRM_Query_Descriptions__c' => 'Contact Details Updation',
                'CRM_Source__c' => CRM_Constants.VAR_SOURCE_TYPE_CUSTOMER
                });
      

        Departmental_Task__c depatTaskRec11 = new Departmental_Task__c();
        depatTaskRec11.CRM_CaseId__c = cas.Id;
        depatTaskRec11.Name ='Waiver Application Task';
        //depatTaskRec11.CRM_AccountId__c = acc.Id;
        //depatTaskRec11.CRM_Integration_Status__c = 'Success';
        depatTaskRec11.CRM_Principal_Waiver_Amount__c = 0.00;
        depatTaskRec11.CRM_Department_Activity__c = CRM_Constants.VAR_ACTIVITY_TYPE_GENERATE_DOCUMENT;
        depatTaskRec11.CRM_Department_Action_on_Activity__c =CRM_Constants.VAR_DOC_TYPE_STATEMENTOFACCOUNT ;
        depatTaskRec11.CRM_Status__c =CRM_Constants.VAR_TASK_STATUS_OPEN;
        insert depatTaskRec11 ;
        
        Opportunity opp1 = (Opportunity)CRM_TestDataFactory.createSObject('Opportunity',new Map<String,Object>{
            'AccountId' => acc.Id,
                'CRM_LAN_Loan_Account_No__c' => '1546',
                'CRM_Deal_Id__c' => 'DEAL1234',
                'CRM_Product__c' => 'LOC',
                'CRM_Cancellation_Date__c' => Date.newInstance(2024, 02, 2),
                'CRM_Loan_Closure_Date__c' => Date.newInstance(2024, 02, 2),
                'CRM_Due_Date__c' => Date.newInstance(2024, 02, 2)
                });
        
        Case cas1 = (Case)CRM_TestDataFactory.createSObject('Case',new Map<String,Object>{
            'BusinessHoursId' => '  ',
                'CRM_App_Id__c' => opp1.Id ,
                 'AccountId' => acc.Id,
                'CRM_Problem_Description__c' => 'Test case nnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnn',
                'CRM_Sub_Query_Descriptions__c' => 'Address Change Request',
                'CRM_Query_Descriptions__c' => 'Contact Details Updation',
                'CRM_Source__c' => CRM_Constants.VAR_SOURCE_TYPE_CUSTOMER
                });
        EmailMessage em1 = new EmailMessage(
            Subject = 'Test Email',
            FromAddress = 'test@test.com',
            ToAddress = 'test2@test.com',
            Status = '3',
            Incoming = true,
            ParentId = cas1.Id
        );
        insert em1;
         Set<String> csids= new  Set<String> ();
        csids.add(cas1.Id);
        csids.add(em1.Id);
        
        Departmental_Task__c depatTaskRec112 = new Departmental_Task__c();
        depatTaskRec112.CRM_CaseId__c = cas1.Id;
        depatTaskRec112.Name ='Waiver Application Task';
        //depatTaskRec11.CRM_AccountId__c = acc.Id;
        //depatTaskRec11.CRM_Integration_Status__c = 'Success';
        depatTaskRec112.CRM_Principal_Waiver_Amount__c = 0.00;
        depatTaskRec112.CRM_Department_Activity__c = CRM_Constants.VAR_ACTIVITY_TYPE_GENERATE_DOCUMENT;
        depatTaskRec112.CRM_Department_Action_on_Activity__c =CRM_Constants.VAR_DOC_TYPE_STATEMENTOFACCOUNT ;
        depatTaskRec112.CRM_Status__c =CRM_Constants.VAR_TASK_STATUS_OPEN;
        insert depatTaskRec112 ;
        
        List<ContentVersion> cvList =new List<Contentversion>();
        ContentVersion contentVersion_1=new Contentversion();
        contentVersion_1.title='ABC';
        contentVersion_1.PathOnClient ='test';
        contentVersion_1.FirstPublishLocationId = cas.id;
        Blob b=Blob.valueOf('Unit Test Attachment Body');
        contentVersion_1.versiondata=EncodingUtil.base64Decode('Unit Test Attachment Body');
        cvList.add(contentVersion_1);
        Test.StartTest();
        CRM_Constants.ISCONTENTVERTRIGGEREXECUTED = true;
        insert contentVersion_1;
        system.debug('cvList >> '+contentVersion_1);
        System.debug('SOQL BEFORE ContentVersion query = ' + Limits.getQueries());
System.debug('SOQL LIMIT = ' + Limits.getLimitQueries());
       // List<ContentDocument> documents = [SELECT Id, Title, LatestPublishedVersionId FROM ContentDocument limit 1];
       // system.debug('documents >> '+documents);
        system.debug('cas.id >> '+cas.id);
        System.debug('### SOQL COUNT AFTER ContentDocument = ' + Limits.getQueries());
        CRM_AadharMasking.ContentType('docx');
        CRM_AadharMasking.ContentType('doc');
        CRM_AadharMasking.ContentType('gif');
        CRM_AadharMasking.ContentType('csv');
        CRM_AadharMasking.ContentType('wav');
        CRM_AadharMasking.ContentType('wmv');
        CRM_AadharMasking.ContentType('mp3');
        CRM_AadharMasking.ContentType('mp4');
        CRM_AadharMasking.ContentType('png');
        CRM_AadharMasking.ContentType('pdf');
        CRM_AadharMasking.ContentType('jpg');
         String pdfBlob = 'TestTestTestTestTestTestTestTestTestTestTestTestTestTestTestTestTest';
        Map<String, Object> soaInputMap = new Map<String, Object>{
                                CRM_Constants.VAR_Task_Id => depatTaskRec11.id,
                                CRM_Constants.VAR_ConVerId => contentVersion_1.Id,
                                CRM_Constants.VAR_BlobData => pdfBlob};
                                String jsonPayload = JSON.serialize(soaInputMap);
         
        CRM_AsyncFutureHandler.updateSOAAsyncTask(jsonPayload);
          Test.stoptest();
       // List<Case> result = CRM_AsyncFutureHandler.flagUnmaskedAadhar(csids);
       // List<Case> result1 = CRM_AsyncFutureHandler.flagUnmaskedAadhar(csids); 
        }
    
    static testMethod void testScheduleExecute() {
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator());

        Test.startTest();
        String jobId = System.schedule('Test CRM_UpdateDocsToS3', '0 0 12 * * ?', new CRM_UpdateDocsToS3());
        Test.stopTest();

        System.assertNotEquals(null, jobId);
    }

}
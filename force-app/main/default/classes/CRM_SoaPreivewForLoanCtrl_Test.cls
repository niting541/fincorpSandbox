@istest
public class CRM_SoaPreivewForLoanCtrl_Test {
    
    static  testmethod void withloan()
    {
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
        //Get Opportunity record from TestDataFactory class
        Opportunity opp = (Opportunity)CRM_TestDataFactory.createSObject('Opportunity',new Map<String,Object>{
            'AccountId' => acc.Id,
                'CRM_LMS_ApplicationId__c' => '1546',
                'CRM_Product__c' => 'UCL',
                'CRM_Request_Id__c'=> '1546',
                'CRM_Due_Date__c' => Date.newInstance(2024, 02, 2)
                });
        Opportunity opp2 = (Opportunity)CRM_TestDataFactory.createSObject('Opportunity',new Map<String,Object>{
            'AccountId' => acc.Id,
                'CRM_LMS_ApplicationId__c' => '1546',
                'CRM_Product__c' => 'LOC',
                'CRM_Request_Id__c'=> '1546',
                'CRM_Due_Date__c' => Date.newInstance(2024, 02, 2)
                });
         Case cas = (Case)CRM_TestDataFactory.createSObject('Case',new Map<String,Object>{
            'BusinessHoursId' => '  ',
                'CRM_Problem_Description__c' => 'Test case nnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnn',
                'CRM_Sub_Query_Descriptions__c' => CRM_GenerateDoc_Constants.VAR_EMI_HOLD_REQUEST,
                'CRM_Query_Descriptions__c' => 'EMI Related',
                'CRM_Source__c' => CRM_Constants.VAR_SOURCE_TYPE_CUSTOMER,
                'Origin' => 'Email'
                });
        
        ContentVersion cv=new Contentversion();
        cv.title='ABC';
        cv.PathOnClient ='test';
        cv.versiondata=Blob.valueOf('This is version data');
        insert cv;
        
        ContentDocumentLink cdl = new ContentDocumentLink();
        cdl.ContentDocumentId = [
            SELECT ContentDocumentId 
            FROM ContentVersion 
            WHERE Id =: cv.Id
        ].ContentDocumentId;
        cdl.LinkedEntityId = cas.id;
        // ShareType is either 'V', 'C', or 'I'
        // V = Viewer, C = Collaborator, I = Inferred
        cdl.ShareType = CRM_Constants.VAR_V;
        insert cdl;
        
        ContentDocumentLink cdl1 = new ContentDocumentLink();
        cdl1.ContentDocumentId = [
            SELECT ContentDocumentId 
            FROM ContentVersion 
            WHERE Id =: cv.Id
        ].ContentDocumentId;
        cdl1.LinkedEntityId = opp.id;
        // ShareType is either 'V', 'C', or 'I'
        // V = Viewer, C = Collaborator, I = Inferred
        cdl1.ShareType = CRM_Constants.VAR_V;
        insert cdl1;
        //Date startDate = Date.valueOf(system.now());
        //Date endDate = Date.valueOf(system.now() + 1);
        String startDate='2013-01-03';
        String endDate='2023-10-05';
        CRM_SoaPreivewForLoanCtrl.SOARequestWrapper req = new CRM_SoaPreivewForLoanCtrl.SOARequestWrapper();
        req.loanId = opp.Id;
        req.startDate = startDate;
        req.endDate = endDate;
        req.subQuery = 'TEST';
        CRM_SoaPreivewForLoanCtrl.generateSOAFromLoanId(req);
        CRM_SoaPreivewForLoanCtrl.getRelatedFilesByRecordId(cas.id);
        
        Opportunity opp1 = (Opportunity)CRM_TestDataFactory.createSObject('Opportunity',new Map<String,Object>{
            'AccountId' => acc.Id,
                'CRM_LMS_ApplicationId__c' => '1546',
                'CRM_Product__c' => 'UCL',
                'CRM_Request_Id__c'=> '002'
                });
        CRM_SoaPreivewForLoanCtrl.updateSOAAsyncLoan('002',cv.id);
        //  CRM_SoaPreivewForLoanCtrl.generateSOAFromLoanId(opp.id,startDate,endDate);
       // CRM_SoaPreivewForLoanCtrl.generateSOAFromLoanIdBulk(req);
        Integer statusCode = CRM_SoaPreivewForLoanCtrl.getLastSoaApiStatusCode(opp.id, CRM_GenerateDoc_Constants.VAR_EMI_HOLD_REQUEST);
       System.assertEquals(200, statusCode,'Expected status code 200 from integration log');
        system.debug('cvList >> '+cv);
        List<ContentDocument> documents = [SELECT Id, Title, LatestPublishedVersionId FROM ContentDocument limit 1];
        
        Departmental_Task__c task = (Departmental_Task__c)CRM_TestDataFactory.createSObject('Departmental_Task__c',new Map<String,Object>{
            'CRM_Status__c' => 'Open',
                'CRM_Description__c' => 'Test',
                'CRM_Description__c' => 'TEST TEST TEST TEST TESTESTESTESTSTSTSTSE fgfgfdgfdgfdgfdgfdgfdgdfgdfgdfgdfgfdgfdg',
                'CRM_CaseId__c' => cas.id
                });
        
        Id cdId = [SELECT ContentDocumentId FROM ContentVersion WHERE Id =: cv.Id].ContentDocumentId;
        ContentDocument cdRec = [select id from contentDocument where id =:cdId];
        cdl1.Visibility = CRM_Constants.VAR_INTERNALUSERS;
        UPDATE cdl1;
        DELETE cdl1;
        update cdRec;
        try{
            DELETE cdRec;
        }catch(Exception e){
            system.debug('Failed scenario');    
        }    
        
    }
    
    static  testmethod void attachmentTest(){
       Case cas = (Case)CRM_TestDataFactory.createSObject('Case',new Map<String,Object>{
            'BusinessHoursId' => '  ',
                'CRM_Problem_Description__c' => 'Test case nnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnn',
                'CRM_Sub_Query_Descriptions__c' => CRM_GenerateDoc_Constants.VAR_EMI_HOLD_REQUEST,
                'CRM_Query_Descriptions__c' => 'EMI Related',
                'CRM_Source__c' => CRM_Constants.VAR_SOURCE_TYPE_CUSTOMER,
                'Origin' => 'Email'
                });
        
        Blob b = Blob.valueOf('Test Data');
        Attachment attachment = new Attachment();
        attachment.ParentId = cas.id;
        attachment.Name = 'Test Attachment for Parent';
        attachment.Body = b;
        Insert attachment;
        try{
            Delete attachment;
        }catch(Exception e){
            system.debug('Failed scenario');    
        } 
        
        CRM_ContentDocumentLinkTriggerHandler handlerCls2 = new CRM_ContentDocumentLinkTriggerHandler();
        
        List<ContentDocumentLink> abc = new List<ContentDocumentLink>();
        
        handlerCls2.BeforeInsert(abc);
        
        handlerCls2.BeforeDelete(null);
        handlerCls2.AfterInsert(null);
        handlerCls2.AfterUpdate(null,null);
        handlerCls2.AfterDelete(null);
        handlerCls2.AfterUndelete(null);
        handlerCls2.IsDisabled();
        
    }
    static testmethod void testGenerateSOA_ODProductPath() {
        String pdfB64 = EncodingUtil.base64Encode(Blob.valueOf('%PDF-1.4\n%…dummy…'));
        Account acc = new Account(Name = 'Test Acc', CRM_Customer_ID__c = 'CUST123',CRM_Is_Office_Address_Mailing__c = true);
        insert acc;
        Opportunity opp = new Opportunity(
            Name = 'OD Test Opp',
            StageName = 'Prospecting',
            CloseDate = Date.today().addDays(10),
            AccountId = acc.Id,
            CRM_Product__c = 'LOC',
            CRM_LMS_ApplicationId__c = '1546'
        );
        insert opp;
        
        //Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(200, '{"correlationId": "1ee41460-f411-11ef-85ff-005056a9ee50","status": "success","error": {"errorCode": "","errorType": "", "errorMessage": ""}}'));
        String startDate='2013-01-03';
        String endDate='2023-10-05';
        CRM_SoaPreivewForLoanCtrl.SOARequestWrapper req =  new CRM_SoaPreivewForLoanCtrl.SOARequestWrapper();
        req.loanId = opp.Id;
        req.startDate = startDate;
        req.endDate = endDate;
        req.subQuery = CRM_GenerateDoc_Constants.VAR_EMI_HOLD_REQUEST;
        Test.startTest();
        Test.setMock(HttpCalloutMock.class, new SOAMockResponse());
        String result = CRM_SoaPreivewForLoanCtrl.generateSOAFromLoanId(req);
        
            // String result1 = CRM_SoaPreivewForLoanCtrl.generateSOAFromLoanIdBulk(req);
        // String result = CRM_SoaPreivewForLoanCtrl.generateSOAFromLoanId(opp.Id, '2025-07-01', '2025-07-10');
        
        List<CRM_Integration_Log__c> logs = [SELECT Id, CRM_Flow_Name__c, CRM_Description__c FROM CRM_Integration_Log__c WHERE CRM_Loan_App__c = :opp.Id ];
        System.assertEquals('Success', result);
        Test.stopTest();
    }
    
     /* @isTest
      static Opportunity testGenerateSOA_ODProductPath() {
        String pdfB64 = EncodingUtil.base64Encode(Blob.valueOf('%PDF-1.4\n%…dummy…'));
List<Opportunity> result = List<Opportunity>();
        Account acc = new Account(Name = 'Test Acc', CRM_Customer_ID__c = 'CUST123',CRM_Is_Office_Address_Mailing__c = true);
        insert acc;
        Opportunity opp = new Opportunity(
            Name = 'OD Test Opp',
            StageName = 'Prospecting',
            CloseDate = Date.today().addDays(10),
            AccountId = acc.Id,
            CRM_Product__c = 'LOC',
            CRM_LMS_ApplicationId__c = '1546'
        );
        insert opp;
        
        //Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(200, '{"correlationId": "1ee41460-f411-11ef-85ff-005056a9ee50","status": "success","error": {"errorCode": "","errorType": "", "errorMessage": ""}}'));
        String startDate='2013-01-03';
        String endDate='2023-10-05';
        CRM_SoaPreivewForLoanCtrl.SOARequestWrapper req =  new CRM_SoaPreivewForLoanCtrl.SOARequestWrapper();
        req.loanId = opp.Id;
        req.startDate = startDate;
        req.endDate = endDate;
        req.subQuery = CRM_GenerateDoc_Constants.VAR_EMI_HOLD_REQUEST;
        Test.startTest();
        Test.setMock(HttpCalloutMock.class, new SOAMockResponse());
               
            result1 = CRM_SoaPreivewForLoanCtrl.generateSOAFromLoanIdBulk(req);
        // String result = CRM_SoaPreivewForLoanCtrl.generateSOAFromLoanId(opp.Id, '2025-07-01', '2025-07-10');
        
        List<CRM_Integration_Log__c> logs = [SELECT Id, CRM_Flow_Name__c, CRM_Description__c FROM CRM_Integration_Log__c WHERE CRM_Loan_App__c = :opp.Id ];
       // System.assertEquals('Success', result);
        Test.stopTest();
    }
     */
    @isTest
    static void testGetLastSoaApiStatusCode_invalidDescription() {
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
                'CRM_Product__c' => 'UCL',
                'CRM_Request_Id__c'=> '1546',
                'CRM_Due_Date__c' => Date.newInstance(2024, 02, 2)
                });
        String loanId = opp.id;
        String validSubQuery = CRM_GenerateDoc_Constants.VAR_EMI_HOLD_REQUEST;
        String flowName = CRM_GenerateDoc_Constants.VAR_EMI_HOLD_SOA_API; 
        Integer result1 = CRM_SoaPreivewForLoanCtrl.getLastSoaApiStatusCode('', '');
        System.assertEquals(200, result1);
        
        Integer result2 = CRM_SoaPreivewForLoanCtrl.getLastSoaApiStatusCode(loanId, 'INVALID');
        System.assertEquals(200, result2);
        
        Integer result3 = CRM_SoaPreivewForLoanCtrl.getLastSoaApiStatusCode(loanId, validSubQuery);
        System.assertEquals(200, result3);
        
        CRM_Integration_Log__c log1 = new CRM_Integration_Log__c(
            CRM_Flow_Name__c = flowName,
            CRM_Loan_App__c = loanId,
            CRM_Description__c = CRM_Constants.VAR_SOASTATUSCODE + ' 200'
        );
        insert log1;
        
        Test.startTest();
        Integer result4 = CRM_SoaPreivewForLoanCtrl.getLastSoaApiStatusCode(loanId, validSubQuery);
        Test.stopTest();
        
        System.assertEquals(200, result4);
        
        CRM_Integration_Log__c log2 = new CRM_Integration_Log__c(
            CRM_Flow_Name__c = flowName,
            CRM_Loan_App__c = loanId,
            CRM_Description__c = 'Some random text'
        );
        insert log2;
        
        Integer result5 = CRM_SoaPreivewForLoanCtrl.getLastSoaApiStatusCode(loanId, validSubQuery);
        
        CRM_Integration_Log__c log3 = new CRM_Integration_Log__c(
            CRM_Flow_Name__c = flowName,
            CRM_Loan_App__c = loanId,
            CRM_Description__c = CRM_Constants.VAR_SOASTATUSCODE + ' null'
        );
        insert log3;
        
        Integer result6 = CRM_SoaPreivewForLoanCtrl.getLastSoaApiStatusCode(loanId, validSubQuery);
        
        CRM_Integration_Log__c log4 = new CRM_Integration_Log__c(
            CRM_Flow_Name__c = flowName,
            CRM_Loan_App__c = loanId,
            CRM_Description__c = CRM_Constants.VAR_SOASTATUSCODE + ' ABC'
        );
        insert log4;
        
        Integer result7 = CRM_SoaPreivewForLoanCtrl.getLastSoaApiStatusCode(loanId, validSubQuery);
        
    }
    
    @isTest
    static void testCreateContentVersionSOA_DeleteFailure() {
       
        Account acc = new Account(Name='Acc', CRM_Is_Office_Address_Mailing__c=true);
        insert acc;
        
        Opportunity opp = new Opportunity(
            Name='Opp',
            StageName='Prospecting',
            CloseDate=Date.today(),
            AccountId=acc.Id,
            CRM_LMS_ApplicationId__c = '1546'
        );
        insert opp;
        ContentVersion cv = new ContentVersion(
            Title = 'Protected Doc',
            PathOnClient = 'protected.pdf',
            VersionData = Blob.valueOf('Protected'),
            IsMajorVersion = true
        );
        insert cv;
        
        ContentDocumentLink cdl;
        ContentDocument cd = [SELECT Id FROM ContentDocument WHERE LatestPublishedVersionId = :cv.Id];
        System.runAs(new User(Id = UserInfo.getUserId())) { // Run as current user
            cdl = new ContentDocumentLink(
                LinkedEntityId = opp.Id,
                ContentDocumentId = cd.Id,
                ShareType = 'I', 
                Visibility = 'InternalUsers'
            );
            insert cdl;
        }
        
        Blob largeBlob = Blob.valueOf('X'.repeat(1500));
        
        Test.startTest();
        CRM_SoaPreivewForLoanCtrl.createContentVersionSOA(largeBlob, opp.Id);
        Test.stopTest();
    }
    
    public class SOAMockResponse implements HttpCalloutMock {
        public HttpResponse respond(HttpRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setStatusCode(200);
            
            String prefix = 'Encoded 64 bit PDF:';
            String base64Data = EncodingUtil.base64Encode(Blob.valueOf('Dummy PDF'));
            String body = '{"soaReportDetails":{"ResponseMessage":["' + prefix + base64Data + '"]}}';
            
            res.setBody(body);
            return res;
        }
    }
    
}
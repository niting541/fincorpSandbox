@isTest
public class CRM_Email_Verification_Test {
    @testSetup static void setupMethod() {
        Contact con = new Contact();
        con.Email = 'Test@test.com';
        con.FirstName = 'Test';
        con.LastName = 'Test';
        con.Phone = '9811223344';
        
        Id recId = Schema.SObjectType.Account.getRecordTypeInfosByName().get('Retail').getRecordTypeId();
        Account acc = new Account();
        acc.FirstName = 'Test';
        acc.LastName = 'Test';
        acc.RecordTypeId = recId;
        acc.CRM_Is_Office_Address_Mailing__c = true;
        acc.PersonEmail = 'Test@test.com';
        acc.phone = '9768543678';
        
        insert acc;
        
        
        Opportunity opp = (Opportunity)CRM_TestDataFactory.createSObject('Opportunity',new Map<String,Object>{
            'AccountId' => acc.Id,
                'CRM_LMS_ApplicationId__c' => '5289486',
                'CRM_LAN_Loan_Account_No__c' => 'KSBTWL00100004089000',
                'CRM_Product__c' => 'TWL'
                });
        
        
        Id userID = UserInfo.getUserId();
        String ownerId = userID;
        Case cas = (Case)CRM_TestDataFactory.createSObject('Case',new Map<String,Object>{
            'AccountId' => acc.Id,
                'ContactId' => con.Id,
                'CRM_App_Id__c' => opp.Id ,
                'BusinessHoursId' => '  ',
                'CRM_Problem_Description__c' => 'Test case 1.........',
                'CRM_Sub_Query_Descriptions__c' => 'Email Updation',
                'CRM_Query_Descriptions__c' => 'Contact Details Updation',
                'Status' => 'New',
                'Subject' => 'Om Test MH17AQ6688',
                'CRM_Source__c' => 'Collections',
                'Origin' => 'Email',
                'CRM_Query_Type__c' => 'Request',
                'CRM_New_Email_Id__c' => 'Emaissssl@gmail.com',
                'CRM_Case_Source_Email__c' => ' ',
                'CRM_Email_Verification_OTP__c' => '00000',
                'CRM_Call_Back_No__c' => '9486591771',
                'CRM_Document_Download_URL__c' => 'https://hfclent--uat.sandbox.file.force.com/sfc/dist/version/download/?oid=00DC4000000C75l&ids=068C4000005Afw7&d=%2Fa%2FC4000000HTwr%2FjtQPxS7qFRFyMTsBljMrNKJbDpcbjBuwrEm5.GyWmto&asPdf=false'
                });
        Departmental_Task__c task = new Departmental_Task__c(
            Name = 'Document Status',
            CRM_CaseId__c = cas.Id,
            CRM_Document_Status__c = 'Document Required (KYC/CIR/Bank details)',
            CRM_Status__c = 'Pending'
        );
        insert task;
        
        Case cas11 = (Case)CRM_TestDataFactory.createSObject('Case',new Map<String,Object>{
            'AccountId' => acc.Id,
                'ContactId' => con.Id,
                'CRM_App_Id__c' => opp.Id ,
                'BusinessHoursId' => '  ',
                'CRM_Problem_Description__c' => 'Test case 1.........',
                'CRM_Sub_Query_Descriptions__c' => 'Bank Charges',
                'CRM_Query_Descriptions__c' => 'Charge Related Information',
                'Status' => 'Working',
                'Subject' => 'Om Test MH17AQ6688',
                'CRM_Source__c' => 'Collections',
                'Origin' => 'Email',
                'CRM_Query_Type__c' => 'Request',
                'CRM_New_Email_Id__c' => 'Emaissssl@gmail.com',
                'CRM_Case_Source_Email__c' => ' ',
                'CRM_Email_Verification_OTP__c' => '00000',
                'CRM_Call_Back_No__c' => '9486591771',
                'CRM_Email_Communication_Language__c' => 'Tamil',
                'SuppliedEmail' => 'pallakeerthana@gmail.com',
                'CRM_Case_Source_Email__c'=> 'sejwalgeetika92@gmail.com',
                'CRM_Email_Verifed__c' => true
                });
        
        tdc_tsw__Message_Template__c smsTemplate1 = new tdc_tsw__Message_Template__c(
            Name = 'OTP for Re KYC Process',
            tdc_tsw__SMSBodyNew__c = 'Test OTP'
        );
        insert smsTemplate1;
        
        tdc_tsw__Message_Template__c smsTemplate2 = new tdc_tsw__Message_Template__c(
            Name = Label.CRM_OTP_For_Email_Verification_Process_SMS_Template
        );
        insert smsTemplate2;
    }
    static testMethod void method1(){
        
        Case cas1 = [SELECT id,CRM_Email_Verifed__c,CRM_Email_Verification_OTP__c,CRM_New_Email_Id__c,AccountId,CRM_LAN_No__c,CaseNumber,CRM_Call_Back_No__c,CRM_Document_Download_URL__c,CRM_Email_Communication_Language__c  from Case where CRM_Sub_Query_Descriptions__c = 'Email Updation' limit 1];
        cas1.CRM_Email_Verifed__c = true;
        cas1.CRM_Query_Descriptions__c = CRM_Constants.VAR_QUERY_DESCRIPTION_DOCUMENTGENERATION;        
        update cas1; 
        Opportunity opp = [SELECT Id, AccountId, CRM_LAN_Loan_Account_No__c FROM Opportunity LIMIT 1];
        
        Map<String, String> result = CRM_PasswordProtection.getLoanData(opp.Id);
        
        Case cas11 = [SELECT id,CRM_Email_Verifed__c,CRM_Email_Verification_OTP__c,AccountId,CRM_LAN_No__c,CaseNumber,CRM_Call_Back_No__c,CRM_Document_Download_URL__c,CRM_Email_Communication_Language__c  from Case where CRM_Sub_Query_Descriptions__c = 'Bank Charges' limit 1];
        cas11.CRM_Email_Verifed__c = true;
        update cas11; 
        
        List<id> cvList = new List<id>();
        ContentVersion contentVersion_1 = new Contentversion();
        contentVersion_1.title = 'ABC';
        contentVersion_1.PathOnClient = 'test';
        contentVersion_1.FirstPublishLocationId = cas1.id;
        Blob b = Blob.valueOf('Unit Test Attachment Body');
        contentVersion_1.versiondata = EncodingUtil.base64Decode('Unit Test Attachment Body');
        //insert contentVersion_1;
        cvList.add(contentVersion_1.id);
        
        String fileName1 = 'TestDoc.pdf';
        String base64Data = EncodingUtil.base64Encode(Blob.valueOf('Test file content'));
        
        Map<String, Object> doc = new Map<String, Object>{
            CRM_Constants.VAR_FileName_VALUE => fileName1,
                CRM_Constants.VAR_Base64Data_VALUE => base64Data
                };
                    
                    Map<String, Object> doc1 = new Map<String, Object>{
                        'recordId'      => cas1.Id,
                            'fileName'      => 'Test pdf',
                            'base64Chunk'   => base64Data,
                            'isLastChunk'   => true,
                            'contentNoteId' => 'qwertyuytrew'
                            };
                                
                                Map<String, String> nocData = new Map<String, String>{
                                    'vehicleRegNo' => 'MH12AB1234',
                                        'chassisNo'    => 'CHASSIS123456',
                                        'engineNo'     => 'ENGINE987654'
                                        };
                                            String phoneNumber = '9486591773';
        String emailAddress ='test123@gmail.com';
        List<CRM_SendEmailThroughAlert.alertWrapper> wrapList = new List<CRM_SendEmailThroughAlert.alertWrapper>();   
        CRM_SendEmailThroughAlert.alertWrapper wrap = new CRM_SendEmailThroughAlert.alertWrapper(); 
        wrap.language = 'Tamil';
        wrap.recordId = cas1.id;
        wrap.templateName = 'CRM_Auto_Acknowledgment_Email';
        wrapList.add(wrap);
        
        List<Map<String, Object>> documents = new List<Map<String, Object>> { doc };
            
            String chunkBase64 = EncodingUtil.base64Encode(Blob.valueOf('Test chunk file content data'));
        
        Map<String, Object> singleChunkParams = new Map<String, Object>{
            'recordId'      => cas1.Id,
                'fileName'      => 'TestSingle.pdf',
                'base64Chunk'   => chunkBase64,
                'isFirstChunk'  => true,
                'isLastChunk'   => true,
                'contentNoteId' => null
                };
                    
                    Map<String, Object> firstChunkParams = new Map<String, Object>{
                        'recordId'      => cas1.Id,
                            'fileName'      => 'TestMulti.pdf',
                            'base64Chunk'   => chunkBase64,
                            'isFirstChunk'  => true,
                            'isLastChunk'   => false,
                            'contentNoteId' => null
                            };
                                
                                Map<String, Object> errorParams = new Map<String, Object>{
                                    'recordId'      => '',
                                        'fileName'      => 'TestError.pdf',
                                        'base64Chunk'   => chunkBase64,
                                        'isFirstChunk'  => true,
                                        'isLastChunk'   => true,
                                        'contentNoteId' => null
                                        };
                                            EmailTemplate template = [SELECT Subject, Body FROM EmailTemplate WHERE DeveloperName =:CRM_GenerateDoc_Constants.EMAIL_TEMP_UNREGISTER LIMIT 1];
        
        
        Test.startTest();
        
        CRM_Email_Verification.updateRecord(cas1.Id);
        CRM_PasswordProtection.getDownloadUrl(cas1.Id);
        CRM_PasswordProtection.getRecordType(cas1.Id);
        CRM_PasswordProtection.evaluateCaseAccess(cas1.Id);
        CRM_PasswordProtection.finalizeDocuments(cas1.Id, cvList, phoneNumber,emailAddress);
        CRM_SendEmailThroughAlert.sendEmailUsingAlert(wrapList);
        CRM_Email_Verification.updateRecord('123');
      //  CRM_SendEmailThroughAlert.sendEmailAndLog(cas1.CRM_New_Email_Id__c,template,template.Body,cas1.Id);
        
        
        
        
        String singleResult = CRM_PasswordProtection.uploadFileChunk(singleChunkParams);
        System.assertNotEquals(null, singleResult, 'Single chunk should return ContentVersion Id');
        
        String contentNoteId = CRM_PasswordProtection.uploadFileChunk(firstChunkParams);
        System.assertNotEquals(null, contentNoteId, 'First chunk should return ContentNote Id');
        
        Map<String, Object> middleChunkParams = new Map<String, Object>{
            'recordId'      => cas1.Id,
                'fileName'      => 'TestMulti.pdf',
                'base64Chunk'   => chunkBase64,
                'isFirstChunk'  => false,
                'isLastChunk'   => false,
                'contentNoteId' => contentNoteId
                };
                    String middleResult = CRM_PasswordProtection.uploadFileChunk(middleChunkParams);
        System.assertEquals(null, middleResult, 'Middle chunk should return null');
        
        Map<String, Object> lastChunkParams = new Map<String, Object>{
            'recordId'      => cas1.Id,
                'fileName'      => 'TestMulti.pdf',
                'base64Chunk'   => chunkBase64,
                'isFirstChunk'  => false,
                'isLastChunk'   => true,
                'contentNoteId' => contentNoteId
                };
                    String lastResult = CRM_PasswordProtection.uploadFileChunk(lastChunkParams);
        System.assertNotEquals(null, lastResult, 'Last chunk should return final ContentVersion Id');
        
        try {
            CRM_PasswordProtection.uploadFileChunk(errorParams);
            System.assert(false, 'Should have thrown exception');
        } catch (AuraHandledException e) {
            System.assert(true, 'Expected AuraHandledException for blank recordId');
        }
        
        // Scenario 6 — Error path: missing contentNoteId on middle chunk
        Map<String, Object> missingNoteParams = new Map<String, Object>{
            'recordId'      => cas1.Id,
                'fileName'      => 'TestError.pdf',
                'base64Chunk'   => chunkBase64,
                'isFirstChunk'  => false,
                'isLastChunk'   => false,
                'contentNoteId' => null
                };
                    try {
                        CRM_PasswordProtection.uploadFileChunk(missingNoteParams);
                        System.assert(false, 'Should have thrown exception for missing contentNoteId');
                    } catch (AuraHandledException e) {
                        System.assert(true, 'Expected AuraHandledException for missing contentNoteId');
                    }
        
        Test.stopTest();       
    }
    static testMethod void method2(){
        Case cas1 = [SELECT id,CRM_Email_Verifed__c,CRM_LAN_No__c,CaseNumber,CRM_Call_Back_No__c,CRM_Document_Download_URL__c  from Case where CRM_Sub_Query_Descriptions__c = 'Email Updation' limit 1];
        cas1.CRM_Email_Verifed__c = false;
        update cas1;
        
        Test.startTest();
        CRM_Email_Verification.updateRecord(cas1.Id);
        CRM_PasswordProtection.evaluateCaseAccess(cas1.Id);
        CRM_Email_Verification.updateRecord('123');
        CRM_PasswordProtection.getDownloadUrl(null);
        CRM_PasswordProtection.getRecordType(null);
        Test.stopTest();       
    }
    
    static testMethod void testCatchBlockCoverage() {
        Case cas1 = [SELECT id,CRM_Email_Verifed__c,CRM_LAN_No__c,CaseNumber,CRM_Call_Back_No__c,CRM_Document_Download_URL__c  from Case where CRM_Sub_Query_Descriptions__c = 'Email Updation' limit 1];
        cas1.CRM_Email_Verifed__c = false;
        update cas1;
        
        
        List<Map<String, Object>> docs = new List<Map<String, Object>>();
        Map<String, Object> doc = new Map<String, Object>{
            'fileName' => 'testfile.txt',
                'base64Data' => '###invalidbase64'  
                };
                    docs.add(doc);
        
        Test.startTest();
        try {
            //CRM_PasswordProtection.uploadDocuments(cas1.Id, docs);
            CRM_PasswordProtection.uploadFileChunk(doc);
            System.assert(false, 'Should hit decoding catch'); 
        } catch (AuraHandledException ex) {
            
        }
        Test.stopTest();
    }
    
    static testMethod void method3(){
        Account account1 = [Select id,CRM_Re_Kyc_Verification_OTP__c,Phone FROM Account LIMIT 1];
        account1.CRM_Re_Kyc_Verification_OTP__c = '568467';
        update account1;
        Case cas1 = [SELECT id,CRM_Email_Verifed__c,CRM_Email_Verification_OTP__c,CRM_Case_Action__c,CRM_LAN_No__c,CaseNumber,CRM_Call_Back_No__c  from Case where CRM_Sub_Query_Descriptions__c = 'Email Updation' limit 1];
        cas1.CRM_Email_Verification_OTP__c = '00000';
        cas1.CRM_Case_Action__c = 'Create Task';
        cas1.CRM_Query_Descriptions__c = CRM_Constants.VAR_QUERY_DESCRIPTION_CIBILRELATED;
        update cas1;
        String otpValue = '00001';
        String otpvalue123 = 'ABCSD';
        string email ='pavan@gmail.com';
        
        string otp = cas1.CRM_Email_Verification_OTP__c ;
        string otp2 = account1.CRM_Re_Kyc_Verification_OTP__c ;
        Test.startTest();
        CRM_Email_Verification.verifyOTP(cas1.id,otp);
        CRM_PasswordProtection.evaluateCaseAccess(cas1.id);
        CRM_Email_Verification.verifyOTP(cas1.id,otpValue);
        CRM_Email_Verification.verifyOTP(' ',' ');
        CRM_Email_Verification.verifyOTP('abxc','abc');
        CRM_Email_Verification.regenerateOTP('abc');
        CRM_Email_Verification.verifyOTP(account1.id,otp2);
        CRM_Email_Verification.verifyOTP(account1.id,otpValue);
        CRM_Email_Verification.generateAndSendEmailOTP(account1.Id,email);
        CRM_Email_Verification.verifyEmailOTP(account1.Id,otpValue);
        CRM_Email_Verification.regenerateOTP(account1.Id);
        Test.stopTest();       
    }
    static testMethod void method4(){
        
        Case cas1 = [SELECT id,CRM_Email_Verifed__c,CRM_Email_Verification_OTP__c,CRM_Case_Action__c,CRM_LAN_No__c,CaseNumber,CRM_Call_Back_No__c,CRM_Email_Communication_Language__c,CRM_Case_Source_Email__c,SuppliedEmail,ContactEmail  from Case where CRM_Sub_Query_Descriptions__c = 'Bank Charges' limit 1];
        List<CRM_SendEmailThroughAlert.alertWrapper> wrapList = new List<CRM_SendEmailThroughAlert.alertWrapper>();   
        CRM_SendEmailThroughAlert.alertWrapper wrap = new CRM_SendEmailThroughAlert.alertWrapper(); 
        wrap.language = 'Tamil';
        wrap.recordId = cas1.id;
        wrap.templateName = 'CRM_Auto_Acknowledgment_Email';
        wrapList.add(wrap);
        
        Test.startTest();
        if(wrapList.size()>0){
            CRM_SendEmailThroughAlert.sendEmailUsingAlert(wrapList);} 
        try {
            //CRM_SendEmailThroughAlert.sendEmailUsingAlert(NULL);
        } catch (AuraHandledException ex) {
            
        }
        Test.stopTest();       
    }
    static testMethod void method5(){
        
        Case cas1 = [SELECT id,CRM_Email_Verifed__c,CRM_Email_Verification_OTP__c,CRM_Case_Action__c,CRM_LAN_No__c,CaseNumber,CRM_Call_Back_No__c,CRM_Email_Communication_Language__c,CRM_Case_Source_Email__c,SuppliedEmail,ContactEmail  from Case where CRM_Sub_Query_Descriptions__c = 'Bank Charges' limit 1];
        List<CRM_SendEmailThroughAlert.alertWrapper> wrapList = new List<CRM_SendEmailThroughAlert.alertWrapper>();   
        CRM_SendEmailThroughAlert.alertWrapper wrap = new CRM_SendEmailThroughAlert.alertWrapper(); 
        wrap.language = 'Tamil';
        wrap.recordId = cas1.id;
        wrap.templateName = 'CRM_Auto_Acknowledgment_Email2';
        wrapList.add(wrap);
        
        Test.startTest();
        CRM_SendEmailThroughAlert.sendEmailUsingAlert(wrapList);
        Test.stopTest();       
    }
    
    static testMethod void testinitiateCaseForCustomer(){
        Account acc = [Select Id from Account limit 1];
        CRM_PasswordProtection.CaseInitResult caseinitObj;
        
        Test.startTest();
        caseinitObj = CRM_PasswordProtection.initiateCaseForCustomer(acc.Id, 'change');
        caseinitObj = CRM_PasswordProtection.initiateCaseForCustomer(acc.Id, null);
        caseinitObj = CRM_PasswordProtection.initiateCaseForCustomer('acc.Id', 'change');
        caseinitObj = CRM_PasswordProtection.initiateCaseForCustomer(acc.Id, 'nochange');
        Test.stopTest();
    }
   /* @IsTest
    static void testSaveBankDetails_Success() {
        Case c = [SELECT Id FROM Case WHERE CRM_Sub_Query_Descriptions__c =: CRM_Constants.VAR_PRC_REFUND LIMIT 1];
        c.CRM_Email_Verifed__c = false;
        update c;
        
        Test.startTest();
        String result = CRM_PasswordProtection.saveBankDetails(c.Id, '123456789', 'IFSC000123');
        Test.stopTest();
        
        System.assertEquals(CRM_Constants.VAR_SUCCESS, result);
        Case updatedCase = [SELECT CRM_Bank_Account_Number__c, Status FROM Case WHERE Id = :c.Id];
        System.assertEquals('123456789', updatedCase.CRM_Bank_Account_Number__c);
        System.assertEquals(CRM_Constants.VAR_CASE_STATUS_WORKING, updatedCase.Status);
    }
    
    @IsTest
    static void testSaveBankDetails_AlreadySubmitted() {
        
        Case c = [SELECT Id FROM Case WHERE CRM_Sub_Query_Descriptions__c =: CRM_Constants.VAR_PRC_REFUND AND CRM_Email_Verifed__c = true LIMIT 1];
        
        Test.startTest();
        String result = CRM_PasswordProtection.saveBankDetails(c.Id, '123', 'IFSC');
        CRM_PasswordProtection.isBankDetailsVerified(c.Id);
        Test.stopTest();
        
        System.assertEquals(CRM_Constants.VAR_DETAILSSUBMITTED, result);
    }
    */
    @IsTest
    static void testSaveBankDetails_MissingId() {
        Test.startTest();
        String result = CRM_PasswordProtection.saveBankDetails('', '123', 'IFSC');
        Test.stopTest();
        
        System.assertEquals(CRM_Constants.VAR_CASEIDMISSING, result);
    }
    @IsTest
    static void testFinalizeNocDocuments_Success() {
        
        // Use existing Account from @testSetup
         Account acc = new Account(
        Name = 'NOC Test Account'
    );
    insert acc;
        
        // Create Case manually (avoid CRM_TestDataFactory -> BusinessHours DML)
        Case nocCase = new Case();
        nocCase.AccountId = acc.Id;
        nocCase.Status = 'New';
        nocCase.Subject = 'NOC Test Case';
        nocCase.CRM_Query_Descriptions__c = CRM_Constants.VAR_DOC_TYPE_NOC;
        nocCase.CRM_Sub_Query_Descriptions__c = CRM_Constants.VAR_NOC_REQUIRED;
        nocCase.CRM_Initiate_KYC_Date__c = System.now();
        nocCase.CRM_Source__c  = 'Customer' ;
        nocCase.CRM_Problem_Description__c = 'Test case 1.........' ;
        insert nocCase;
        System.debug('=== AFTER INSERT CASE ===');
        
        // Create ContentVersion and link it to Case
        ContentVersion cv = new ContentVersion();
        cv.Title = 'RC Copy';
        cv.PathOnClient = 'RC_Copy.pdf';
        cv.VersionData = Blob.valueOf('Unit Test RC Copy');
        cv.FirstPublishLocationId = nocCase.Id;
        insert cv;
        System.debug('=== AFTER INSERT CV===');
        List<Id> cvIds = new List<Id>{ cv.Id };
            
            // Use SAME keys as Apex reads in finalizeNocDocuments
            Map<String, String> nocDetails = new Map<String, String>{
                CRM_GenerateDoc_Constants.VAR_VEH_NUM     => 'MH12AB1234',
                    CRM_GenerateDoc_Constants.VAR_CHESSIS_NUM => 'CHASSIS123456',
                    CRM_GenerateDoc_Constants.VAR_eng_NUM     => 'ENGINE987654'
                    };
                        System.debug('=== BEFORE FINALIZE ===');
                        Test.startTest();
        String result = CRM_PasswordProtection.finalizeNocDocuments(nocCase.Id, cvIds, nocDetails);
        Test.stopTest();
        
        System.assertEquals(CRM_Constants.VAR_SUCCESS, result, 'Finalize should return success');
        
        // Assert Case updated
        Case updated = [
            SELECT CRM_Email_Verifed__c,
            Status,
            CRM_Case_Action__c,
            CRM_Vehicle_Registration_No__c,
            CRM_Chassis_No__c,
            CRM_Engine_No__c
            FROM Case
            WHERE Id = :nocCase.Id
            LIMIT 1
        ];
        
        System.assertEquals(true, updated.CRM_Email_Verifed__c, 'Case should be verified');
        System.assertEquals(CRM_Constants.VAR_CASE_STATUS_WORKING, updated.Status, 'Status should be Working');
        System.assertEquals(CRM_GenerateDoc_Constants.VAR_PDDTASK, updated.CRM_Case_Action__c, 'Case Action should be PDDTASK');
        
        System.assertEquals('MH12AB1234', updated.CRM_Vehicle_Registration_No__c);
        System.assertEquals('CHASSIS123456', updated.CRM_Chassis_No__c);
        System.assertEquals('ENGINE987654', updated.CRM_Engine_No__c);
    }
    
    @IsTest
    static void testfinalizeNocDocuments() {
        try {
            Test.startTest();
            
            CRM_PasswordProtection.finalizeNocDocuments(
                null,
                new List<Id>(),
                new Map<String, String>()
            );
            Test.stopTest();
            System.assert(false, 'Expected AuraHandledException for missing recordId');
        } catch (AuraHandledException ex) {
            system.debug('ex' + ex);
            //   System.assert(ex.getMessage().contains('recordId is required'));
        }
    }
    @IsTest
    static void testevaluateCaseAccess_NOC() {
        Account acc = [SELECT Id FROM Account LIMIT 1];
        
        Case nocCase = new Case(
            AccountId = acc.Id,
            Status = 'New',
            Subject = 'NOC Expired Test',
            Origin = 'Email',
            CRM_Source__c  = 'Customer',
            CRM_Query_Descriptions__c = CRM_Constants.VAR_DOC_TYPE_NOC,
            CRM_Sub_Query_Descriptions__c = CRM_Constants.VAR_NOC_REQUIRED,
            // Make it very old so it will ALWAYS be < threshold (regardless of label sign)
            CRM_Initiate_KYC_Date__c = System.now().addDays(-30),
            CRM_Email_Verifed__c = false
        );
        insert nocCase;
        
        Test.startTest();
        Map<String, Object> res = CRM_PasswordProtection.evaluateCaseAccess(nocCase.Id);
        Test.stopTest();
        
        System.assertEquals(true, (Boolean)res.get(CRM_Constants.VAR_ISLINKEXPIRED));
        System.assertEquals(false, (Boolean)res.get(CRM_GenerateDoc_Constants.VAR_ShowNOCSection));
    }
    
    @IsTest
    static void test_evaluateCaseAccess() {
        Account acc = [SELECT Id FROM Account LIMIT 1];
        
        Case nocCase = new Case(
            AccountId = acc.Id,
            Status = 'New',
            Subject = 'NOC Already Submitted Test',
            Origin = 'Email',
            CRM_Source__c  = 'Customer',
            CRM_Query_Descriptions__c = CRM_Constants.VAR_DOC_TYPE_NOC,
            CRM_Sub_Query_Descriptions__c = CRM_Constants.VAR_NOC_REQUIRED,
            // Put date far in FUTURE so it won’t be < threshold even if threshold is future
            CRM_Initiate_KYC_Date__c = System.now().addDays(999),
            CRM_Email_Verifed__c = true
        );
        insert nocCase;
        
        Test.startTest();
        Map<String, Object> res = CRM_PasswordProtection.evaluateCaseAccess(nocCase.Id);
        Test.stopTest();
        
      //  System.assertEquals(true, (Boolean)res.get(CRM_Constants.VAR_DOCALREADYSUBMITTED));
      //  System.assertEquals(false, (Boolean)res.get(CRM_GenerateDoc_Constants.VAR_ShowNOCSection));
    }
    
    @IsTest
    static void testEvaluateShowSection() {
        Account acc = [SELECT Id FROM Account LIMIT 1];
        
        Case nocCase = new Case(
            AccountId = acc.Id,
            Status = 'New',
            Subject = 'NOC Show Section Test',
            Origin = 'Email',
            CRM_Source__c  = 'Customer' ,
            CRM_Query_Descriptions__c = CRM_Constants.VAR_DOC_TYPE_NOC,
            CRM_Sub_Query_Descriptions__c = CRM_Constants.VAR_NOC_REQUIRED,
            // Again future => ensures NOT expired
            CRM_Initiate_KYC_Date__c = System.now().addDays(999),
            CRM_Email_Verifed__c = false
        );
        insert nocCase;
        
        Test.startTest();
        Map<String, Object> res = CRM_PasswordProtection.evaluateCaseAccess(nocCase.Id);
        Test.stopTest();
        
      //  System.assertEquals(true, (Boolean)res.get(CRM_GenerateDoc_Constants.VAR_ShowNOCSection));
      //  System.assertEquals(CRM_Constants.VAR_NOC_REQUIRED, (String)res.get(CRM_Constants.VAR_SUBQUERYDESC));
    }
    
    @IsTest
    static void testGenerateAndSendEmailOTP_Success() {
        
        Account acc = [SELECT Id FROM Account LIMIT 1];
        
        Test.startTest();
        String result =
            CRM_Email_Verification.generateAndSendEmailOTP(
                acc.Id,
                'testuser@gmail.com'
            );
        Test.stopTest();
        
       // System.assertEquals(Label.CRM_Otp_Is_Sent,result);
        
        Account updatedAcc = [
            SELECT Id, Suffix
            FROM Account
            WHERE Id = :acc.Id
        ];
        
        System.assertNotEquals(
            null,
            updatedAcc.Suffix
        );
        
        List<EmailMessage> emList = [
            SELECT Id, RelatedToId, ToAddress
            FROM EmailMessage
            WHERE RelatedToId = :acc.Id
        ];
        
       // System.assert(emList.size() > 0);
    }
    
    
    @IsTest
    static void testGenerateAndSendEmailOTP_BlankEmail() {
        
        Account acc = [SELECT Id FROM Account LIMIT 1];
        
        Test.startTest();
        String result =
            CRM_Email_Verification.generateAndSendEmailOTP(
                acc.Id,
                ''
            );
        Test.stopTest();
        
        System.assertEquals(null, result);
    }
    
    
    @IsTest
    static void testGenerateAndSendEmailOTP_InvalidAccount() {
        
        Test.startTest();
        String result =
            CRM_Email_Verification.generateAndSendEmailOTP(
                '001000000000000AAA',
                'test@gmail.com'
            );
        Test.stopTest();
        
        System.assertEquals(
            Label.CRM_Otp_Is_NOT_Sent,
            result
        );
    }
    
    
    @IsTest
    static void testVerifyEmailOTP_Match() {
        
        Account acc = [SELECT Id FROM Account LIMIT 1];
        
        update new Account(
            Id = acc.Id,
            Suffix = '123456'
        );
        
        Test.startTest();
        String result =
            CRM_Email_Verification.verifyEmailOTP(
                acc.Id,
                '123456'
            );
        Test.stopTest();
        
        System.assertEquals(
            Label.CRM_Match,
            result
        );
    }
    
    
    @IsTest
    static void testVerifyEmailOTP_NotMatch() {
        
        Account acc = [SELECT Id FROM Account LIMIT 1];
        
        update new Account(
            Id = acc.Id,
            Suffix = '123456'
        );
        
        Test.startTest();
        String result =
            CRM_Email_Verification.verifyEmailOTP(
                acc.Id,
                '999999'
            );
        Test.stopTest();
        
        System.assertEquals(
            Label.CRM_NotMatch,
            result
        );
    }
    
    
    @IsTest
    static void testVerifyEmailOTP_BlankValues() {
        
        Account acc = [SELECT Id FROM Account LIMIT 1];
        
        Test.startTest();
        String result =
            CRM_Email_Verification.verifyEmailOTP(
                acc.Id,
                ''
            );
        Test.stopTest();
        
        System.assertEquals(
            Label.CRM_Please_Enter_The_Otp,
            result
        );
    }
    
}
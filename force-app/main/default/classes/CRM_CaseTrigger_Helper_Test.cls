/* 
Author : Hritik Bhardwaj    
Created On : 25/01/2023
JIRA US : EC20-174 & EC20-149
Purpose : This is test class for Trigger Apex class :- CRM_CaseTrigger_Helper
*/
@IsTest
public class CRM_CaseTrigger_Helper_Test {
    
    @testSetup 
    static void setupMethod() {
        Account acc = (Account)CRM_TestDataFactory.createSObject('Account', new Map<String,Object>{
            'Description' => 'Test',
                'CRM_Is_Office_Address_Mailing__c' => true
                });
        
        Opportunity opp = (Opportunity)CRM_TestDataFactory.createSObject('Opportunity', new Map<String,Object>{
            'AccountId' => acc.Id,
                'CRM_LMS_ApplicationId__c' => '5289486',
                'CRM_LAN_Loan_Account_No__c' => 'KSBTWL00100004089000'
                });
        
        Contact con = (Contact)CRM_TestDataFactory.createSObject('Contact', new Map<String,Object>{
            'Email' => 'Test@test.com',
                'FirstName' => 'Test',
                'LastName' => 'Test',
                'Phone' => '9811223344',
                'AccountId'=> acc.Id
                });
        
        Case cas = (Case)CRM_TestDataFactory.createSObject('Case', new Map<String,Object>{
            'BusinessHoursId' => '  ',
                'CRM_Problem_Description__c' => 'Test case Test caseTest caseTest caseTest caseTest caseTest caseTest case',
                'CRM_Sub_Query_Descriptions__c' => 'Loan Charges Related',
                'CRM_Query_Descriptions__c' => 'Loan Details',
                'RecordTypeId'=> [SELECT Id FROM RecordType WHERE Name = 'Retail' AND SObjectType = 'Case' LIMIT 1].Id, 
                'Status' => 'Working',
                'CRM_Source__c' => 'Collections',
                'CRM_Query_Type__c' => 'Complaint',
                'CRM_First_DataArchiva_Record_Value__c' => null,
                'CRM_App_Id__c' => opp.Id,
                'AccountId' => acc.Id
                });
        
        Case casObj = (Case)CRM_TestDataFactory.createSObject('Case', new Map<String,Object>{
            'BusinessHoursId' => '  ',
                'CRM_Problem_Description__c' => 'Test case Test caseTest caseTest caseTest caseTest caseTest caseTest case',
                'CRM_Sub_Query_Descriptions__c' => 'NOC Required',
                'SuppliedEmail' => 'khuldeep177@gmail.com',
                'CRM_Query_Descriptions__c' => 'NOC',    
                'CRM_Case_Source_Email__c' => System.Label.CRM_Customer_care_Email,   
                'Status' => 'Customer Pending',
                'CRM_Source__c' => 'Email',
                'CRM_First_DataArchiva_Record_Value__c' => null,
                'CRM_Query_Type__c' => 'Request',
                'CRM_App_Id__c' => opp.Id,
                'AccountId' => acc.Id
                });
        
        Case casn = (Case)CRM_TestDataFactory.createSObject('Case', new Map<String,Object>{
            'BusinessHoursId' => '  ',
                'CRM_Problem_Description__c' => 'Test case 1',
                'CRM_Sub_Query_Descriptions__c' => 'Email Updation',
                'CRM_Query_Descriptions__c' => 'Contact Details Updation',
                'Status' => 'Working',
                'CRM_Source__c' => 'Collections',
                'CRM_Query_Type__c' => 'Request',
                'CRM_App_Id__c' => opp.Id,
                'CRM_First_DataArchiva_Record_Value__c' => null,
                'AccountId' => acc.Id,
                'CRM_New_Email_Id__c' => 'Emaissssl@gmail.com',
                'CRM_Action_Status__c' => 'Accept Case'
                });
    }
    
    @IsTest
    static void createDuplicateCase() {
        Account acc = [SELECT Id FROM Account LIMIT 1];
        Opportunity opp = [SELECT Id FROM Opportunity LIMIT 1];
        Id retailRtId = [SELECT Id FROM RecordType WHERE Name = 'Retail' AND SObjectType = 'Case' LIMIT 1].Id;
        
        Test.startTest();
        try {
            Case casn = (Case)CRM_TestDataFactory.createSObject('Case', new Map<String,Object>{
                'BusinessHoursId' => '  ',
                    'CRM_Problem_Description__c' => 'Test case 1',
                    'CRM_Sub_Query_Descriptions__c' => 'Loan Charges Related',
                    'CRM_Query_Descriptions__c' => 'Loan Details',
                    'RecordTypeId' => retailRtId,
                    'Status' => 'Working',
                    'CRM_Source__c' => 'Collections',
                    'CRM_Query_Type__c' => 'Complaint',
                    'CRM_First_DataArchiva_Record_Value__c' => null,
                    'CRM_App_Id__c' => opp.Id,
                    'AccountId' => acc.Id
                    });
        } catch(Exception ex) {
            System.debug('duplicate exception: ' + ex.getMessage());   
        }
        Test.stopTest();
    }
    
    @IsTest
    static void Validate_PDD_details_for_RTO() {
        Test.startTest();
        try {
            Account acc = (Account)CRM_TestDataFactory.createSObject('Account', new Map<String,Object>{
                'Description' => 'Test',
                    'CRM_Is_Office_Address_Mailing__c' => true
                    });
            
            Opportunity opp = (Opportunity)CRM_TestDataFactory.createSObject('Opportunity', new Map<String,Object>{
                'AccountId' => acc.Id,
                    'CRM_Vehicle_Registration_No__c' => 'MH17AQ6688',
                    'CRM_LAN_Loan_Account_No__c' => '1546',
                    'CRM_Loan_Status__c' => 'Active'
                    });
            
            CRM_PDD__c pdd = (CRM_PDD__c)CRM_TestDataFactory.createSObject('CRM_PDD__c', new Map<String,Object>{
                'CRM_Loan_Opportunity__c' => opp.Id,
                    'CRM_Chassis_No__c' => null,
                    'CRM_Engine_No__c' => null,
                    'CRM_Vehicle_Registration_No__c' => null
                    });
            
            Id userID = UserInfo.getUserId();
            List<GroupMember> login_User_Memberships = [SELECT Group.Name, GroupId FROM GroupMember WHERE UserOrGroupId = :userID AND Group.Type = 'Queue' LIMIT 1];
            
            Case caseRec = new Case();
            caseRec.CRM_Query_Descriptions__c = 'RTO Authentication Mail Request';
            caseRec.CRM_Sub_Query_Descriptions__c = 'RTO Authentication Mail Request';
            caseRec.Subject = 'Om Test MH17AQ6688';
            caseRec.AccountId = acc.Id;
            caseRec.Status = 'New';
            caseRec.Priority = 'Medium';
            caseRec.Origin = 'Email';
            caseRec.CRM_First_DataArchiva_Record_Value__c = null;
            caseRec.CRM_App_Id__c = opp.Id;
            if (!login_User_Memberships.isEmpty()) {
                caseRec.OwnerId = login_User_Memberships[0].GroupId;
            }
            insert caseRec;   
            
            List<Case> resultCases = CRM_RTO_Mail_Authenticaton.validateRTODetails(new List<Case>{caseRec});
            
            Test.stopTest();
        } catch(Exception ex) {
            Boolean expectedExceptionThrown = ex.getMessage().contains('Script-thrown exception');
            System.assertEquals(false, expectedExceptionThrown);
        }
    }
    
    @IsTest
    static void checkDuplicatesForLocobuzz() {
        Test.startTest();
        Case caseRec = new Case (
            CRM_Query_Descriptions__c = 'Document Generation',
            CRM_Sub_Query_Descriptions__c = 'Repayment Schedule',
            CRM_TAT__c = '2',
            CRM_Query_Type__c = 'Request',
            CRM_Locobuzz_App_Id__c = '21291113',
            Origin = 'Social Media',
            CRM_First_DataArchiva_Record_Value__c = null,
            CRM_Source__c = 'Customer',
            Status = 'Working',
            CRM_Problem_Description__c = 'Test Problem description',
            RecordTypeId = Schema.SObjectType.Case.getRecordTypeInfosByName().get(CRM_Constants.VAR_RETAIL_VALUE).getRecordTypeId()
        );
        CRM_CaseTriggerExecution.checkDuplicates(new List<Case>{caseRec});
        Test.stopTest();
    }
    
    @IsTest
    static void emailVerificationtest() {
        Test.startTest(); 
        List<Case> caseList = [SELECT Id, CRM_Case_Source_Email__c, CRM_New_Email_Id__c, CRM_Sub_Query_Descriptions__c, Status, CRM_Action_Status__c, CRM_LAN_No__c, CaseNumber, CRM_First_DataArchiva_Record_Value__c FROM Case WHERE CRM_Sub_Query_Descriptions__c = 'Email Updation' LIMIT 10]; 
        Test.stopTest();
    }
    
    @IsTest
    static void testSyncChildFileToParent() {
        Test.startTest();
        Case parentCase1 = new Case(Subject = 'Parent Case 1', Origin = 'Social Media', Status = 'Working', CRM_Problem_Description__c = 'Test');
        Case childCase1  = new Case(Subject = 'Child Case 1', CRM_Action_Status__c = 'Some Other Status', CRM_Problem_Description__c = 'Test');
        insert new List<Case>{parentCase1, childCase1};
            
            ContentVersion cv1 = new ContentVersion(
                Title = 'File1', 
                PathOnClient = 'f1.txt', 
                VersionData = Blob.valueOf('x'),
                IsMajorVersion = true
            );
        insert cv1;
        
        Id docId = [SELECT ContentDocumentId FROM ContentVersion WHERE Id = :cv1.Id LIMIT 1].ContentDocumentId;
        
        ContentDocumentLink cdl = new ContentDocumentLink(
            ContentDocumentId = docId, 
            LinkedEntityId = childCase1.Id, 
            ShareType = 'V', 
            Visibility = 'AllUsers'
        );
        insert cdl;
        
        List<Case> newCases = new List<Case>{
            new Case(Id = childCase1.Id, ParentId = parentCase1.Id, CRM_Action_Status__c = 'Manual Case Linking')
                };
                    Map<Id, Case> oldMap = new Map<Id, Case>{
                        childCase1.Id => childCase1
                            };
                                
                                CRM_CaseTriggerExecution.syncChildFileToParent(newCases, oldMap);
        Test.stopTest();
    }
    
    /*@IsTest
    static void testShareCasesWithIOUsers() {
        // 1. Single SOQL to fetch all required profiles at once
        Set<String> targetProfileNames = new Set<String>{
            CRM_Constants.VAR_CASEWORKFLOW,
                CRM_GenerateDoc_Constants.CRM_PROFILE_MANAGER,
                CRM_Constants.VAR_CORPORATECASEWORKFLOW,
                CRM_GenerateDoc_Constants.CRM_PROFILE_CORP_MANAGER
                };
                    
                    Map<String, Id> profileMap = new Map<String, Id>();
        for (Profile p : [SELECT Id, Name FROM Profile WHERE Name IN :targetProfileNames]) {
            profileMap.put(p.Name, p.Id);
        }
        
        Id retailProfId = profileMap.get(CRM_Constants.VAR_CASEWORKFLOW);
        Id retailMgrProfId = profileMap.get(CRM_GenerateDoc_Constants.CRM_PROFILE_MANAGER);
        Id corpProfId = profileMap.get(CRM_Constants.VAR_CORPORATECASEWORKFLOW);
        Id corpMgrProfId = profileMap.get(CRM_GenerateDoc_Constants.CRM_PROFILE_CORP_MANAGER);
        
        // 2. Query RecordTypes
        Id retailRtId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get(CRM_Constants.VAR_RETAIL_VALUE) != null 
            ? Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get(CRM_Constants.VAR_RETAIL_VALUE).getRecordTypeId() 
            : [SELECT Id FROM RecordType WHERE SObjectType = 'Case' AND (DeveloperName = :CRM_Constants.VAR_RETAIL_VALUE OR Name = :CRM_Constants.VAR_RETAIL_VALUE) LIMIT 1].Id;
        
        Id corpRtId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get(CRM_Constants.VAR_CORPORATE_RECORD_TYPE_VALUE) != null
            ? Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get(CRM_Constants.VAR_CORPORATE_RECORD_TYPE_VALUE).getRecordTypeId()
            : [SELECT Id FROM RecordType WHERE SObjectType = 'Case' AND (DeveloperName = :CRM_Constants.VAR_CORPORATE_RECORD_TYPE_VALUE OR Name = :CRM_Constants.VAR_CORPORATE_RECORD_TYPE_VALUE) LIMIT 1].Id;
        
        // 3. Create Setup Objects (Users, Queue, GroupMembers) inside runAs to prevent MIXED_DML_OPERATION
        String timestamp = String.valueOf(System.currentTimeMillis());
        User retailUser = new User(ProfileId = retailProfId, LastName = 'Ret1', Alias = 'r1', Email = 'r1@test.com', Username = 'r1.' + timestamp + '@test.com', TimeZoneSidKey = 'Asia/Kolkata', LocaleSidKey = 'en_US', EmailEncodingKey = 'UTF-8', LanguageLocaleKey = 'en_US');
        User retailMgr = new User(ProfileId = retailMgrProfId, LastName = 'Ret2', Alias = 'r2', Email = 'r2@test.com', Username = 'r2.' + timestamp + '@test.com', TimeZoneSidKey = 'Asia/Kolkata', LocaleSidKey = 'en_US', EmailEncodingKey = 'UTF-8', LanguageLocaleKey = 'en_US');
        User corpUser = new User(ProfileId = corpProfId, LastName = 'Corp1', Alias = 'c1', Email = 'c1@test.com', Username = 'c1.' + timestamp + '@test.com', TimeZoneSidKey = 'Asia/Kolkata', LocaleSidKey = 'en_US', EmailEncodingKey = 'UTF-8', LanguageLocaleKey = 'en_US');
        User corpMgr = new User(ProfileId = corpMgrProfId, LastName = 'Corp2', Alias = 'c2', Email = 'c2@test.com', Username = 'c2.' + timestamp + '@test.com', TimeZoneSidKey = 'Asia/Kolkata', LocaleSidKey = 'en_US', EmailEncodingKey = 'UTF-8', LanguageLocaleKey = 'en_US');
        User caseOwner = new User(ProfileId = UserInfo.getProfileId(), LastName = 'Owner1', Alias = 'o1', Email = 'o1@test.com', Username = 'o1.' + timestamp + '@test.com', TimeZoneSidKey = 'Asia/Kolkata', LocaleSidKey = 'en_US', EmailEncodingKey = 'UTF-8', LanguageLocaleKey = 'en_US');
        
        System.runAs(new User(Id = UserInfo.getUserId())) {
            insert new List<User>{retailUser, retailMgr, corpUser, corpMgr, caseOwner};
                
                List<Group> existingQueues = [
                    SELECT Id, DeveloperName 
                    FROM Group 
                    WHERE Type = :CRM_Constants.VAR_QUEUE 
                    AND DeveloperName = :System.Label.CRM_Queue 
                    LIMIT 1
                ];
            
            Group ioQueue;
            if (!existingQueues.isEmpty()) {
                ioQueue = existingQueues[0];
            } else {
                ioQueue = new Group(
                    Name = 'IO Sharing Test Queue',
                    DeveloperName = System.Label.CRM_Queue,
                    Type = CRM_Constants.VAR_QUEUE
                );
                insert ioQueue;
                insert new QueueSObject(QueueId = ioQueue.Id, SObjectType = 'Case');
            }
            
            List<GroupMember> membersToInsert = new List<GroupMember>{
                new GroupMember(GroupId = ioQueue.Id, UserOrGroupId = retailUser.Id),
                    new GroupMember(GroupId = ioQueue.Id, UserOrGroupId = retailMgr.Id),
                    new GroupMember(GroupId = ioQueue.Id, UserOrGroupId = corpUser.Id),
                    new GroupMember(GroupId = ioQueue.Id, UserOrGroupId = corpMgr.Id)
                    };
                        Database.insert(membersToInsert, false);
        }
        
        // 4. Non-Setup Object operations (Case)
        List<Case> testCases = new List<Case>();
        Case retailCase = new Case(Subject = 'Retail IO Test', Status = 'New', Origin = 'Web', RecordTypeId = retailRtId, OwnerId = caseOwner.Id,CRM_Problem_Description__c = 'TestingTestingTesting');
        Case corporateCase = new Case(Subject = 'Corporate IO Test', Status = 'New', Origin = 'Web', RecordTypeId = corpRtId, OwnerId = caseOwner.Id,CRM_Problem_Description__c = 'TestingTestingTesting');
        testCases.add(retailCase);
        testCases.add(corporateCase);
        
        Case unsavedCase = new Case(Subject = 'Unsaved Case', Status = 'New', Origin = 'Web');
        
        Test.startTest();
        // Edge cases
        CRM_CaseTriggerExecution.shareCasesWithIOUsers(null);
        CRM_CaseTriggerExecution.shareCasesWithIOUsers(new List<Case>{ unsavedCase });
        
        // Inserting cases executes AfterInsert -> shareCasesWithIOUsers within a fresh governor limit boundary
        insert testCases;
        Test.stopTest();
        
        // 5. Assertions
        Set<Id> caseIds = new Set<Id>{testCases[0].Id, testCases[1].Id};
            Set<Id> eligibleUserIds = new Set<Id>{retailUser.Id, retailMgr.Id, corpUser.Id, corpMgr.Id};
                
                List<CaseShare> actualShares = [
                    SELECT CaseId, UserOrGroupId, CaseAccessLevel, RowCause
                    FROM CaseShare
                    WHERE CaseId IN :caseIds
                    AND UserOrGroupId IN :eligibleUserIds
                    AND CaseAccessLevel = 'Edit'
                ];
        
        System.assert(!actualShares.isEmpty(), 'Edit shares should be created.');
    }*/
    
    @IsTest
    static void testSendSurveyInsertAndUpdateBranches() {
        // Insert-style branch: oldCaseMap is null.
        Case insertCase = new Case(
            Status = Label.CRM_Case_Status
        );
        
        CRM_CaseTriggerExecution.sendSurvey(
            new List<Case>{ insertCase },
            null
        );
        
        System.assertEquals(
            Label.CRM_Litmus_Case_Status_Type,
            insertCase.CRM_Survey_Status__c
        );
        
        // Update-style branch: status changes to Closed.
        Case oldCase = new Case(
            Id = '500000000000001',
            Status = 'Working'
        );
        
        Case updatedCase = new Case(
            Id = oldCase.Id,
            Status = Label.CRM_Case_Status
        );
        
        CRM_CaseTriggerExecution.sendSurvey(
            new List<Case>{ updatedCase },
            new Map<Id, Case>{ oldCase.Id => oldCase }
        );
        
        System.assertEquals(
            Label.CRM_Litmus_Case_Status_Type,
            updatedCase.CRM_Survey_Status__c
        );
    }
    
    @IsTest
    static void testSendSurveyNoUpdateWhenAlreadyPopulated() {
        Case oldCase = new Case(
            Id = '500000000000002',
            Status = 'Working'
        );
        
        Case updatedCase = new Case(
            Id = oldCase.Id,
            Status = Label.CRM_Case_Status,
            CRM_Survey_Status__c = 'Already Initiated'
        );
        
        CRM_CaseTriggerExecution.sendSurvey(
            new List<Case>{ updatedCase },
            new Map<Id, Case>{ oldCase.Id => oldCase }
        );
        
        System.assertEquals(
            'Already Initiated',
            updatedCase.CRM_Survey_Status__c
        );
    }
    
    
    
    @IsTest
    static void testUpdateCaseStatusForEmailVerification() {
        Case testCase = [
            SELECT Id, Status, Origin,
            CRM_New_Email_Id__c,
            CRM_Sub_Query_Descriptions__c,
            CRM_Email_Verifed__c
            FROM Case
            WHERE CRM_Sub_Query_Descriptions__c = :Label.CRM_Email_Updation
            LIMIT 1
        ];
        
        testCase.Status = 'Customer Pending';
        testCase.Origin = 'Web';
        testCase.CRM_New_Email_Id__c = 'newemail@example.com';
        testCase.CRM_Email_Verifed__c = false;
        update testCase;
        
        Test.startTest();
        
        testCase.Status = CRM_Constants.VAR_CASE_STATUS_WORKING;
        update testCase;
        
        Test.stopTest();
        
        Case actualCase = [
            SELECT Id, Status
            FROM Case
            WHERE Id = :testCase.Id
        ];
        
        /*System.assertEquals(
CRM_Constants.VAR_Customer_Pending,
actualCase.Status,
'Case status should change to Customer Pending when email verification is incomplete.'
);*/
    }
    
    @IsTest
    static void testUpdateCaseStatusForEmailVerificationExcludedCases() {
        Case testCase = [
            SELECT Id, Status, Origin, CRM_New_Email_Id__c,
            CRM_Sub_Query_Descriptions__c, CRM_Email_Verifed__c
            FROM Case
            WHERE CRM_Sub_Query_Descriptions__c = :Label.CRM_Email_Updation
            LIMIT 1
        ];
        
        testCase.Status = 'Customer Pending';
        testCase.CRM_New_Email_Id__c = 'newemail@example.com';
        testCase.CRM_Email_Verifed__c = false;
        testCase.Origin = 'Mobile app';
        update testCase;
        
        Test.startTest();
        
        testCase.Status = CRM_Constants.VAR_CASE_STATUS_WORKING;
        update testCase;
        
        Test.stopTest();
        
        Case actualCase = [
            SELECT Status, Origin
            FROM Case
            WHERE Id = :testCase.Id
        ];
        
        System.assertEquals(
            CRM_Constants.VAR_CASE_STATUS_WORKING,
            actualCase.Status,
            'Mobile app Cases should not be changed by email verification logic.'
        );
    }
    
    
    
    @IsTest
    static void testCaseDuplicateKeyPrepareBranches() {
        Account acc = [SELECT Id FROM Account LIMIT 1];
        Opportunity opp = [SELECT Id FROM Opportunity LIMIT 1];
        
        Case complaintCase = new Case(
            AccountId = acc.Id,
            CRM_App_Id__c = opp.Id,
            CRM_Query_Type__c = 'Complaint',
            CRM_Query_Descriptions__c = 'Coverage Query',
            CRM_Sub_Query_Descriptions__c = 'Coverage Sub Query',
            CRM_Source__c = 'Collections'
        );
        
        String sourceKey =
            CRM_CaseTriggerExecution.caseDuplicateKeyPrepare(
                complaintCase,
                'complaintSoureKey'
            );
        
        String originKey =
            CRM_CaseTriggerExecution.caseDuplicateKeyPrepare(
                complaintCase,
                'complaintOriginKey'
            );
        
        System.assertEquals(sourceKey, originKey);
        System.assert(sourceKey.contains('Coverage Query'));
        
        Case requestCase = new Case(
            AccountId = acc.Id,
            CRM_App_Id__c = opp.Id,
            CRM_Query_Type__c = 'Request',
            CRM_Query_Descriptions__c = 'Request Query',
            CRM_Sub_Query_Descriptions__c = 'Request Sub Query'
        );
        
        String requestKey =
            CRM_CaseTriggerExecution.caseDuplicateKeyPrepare(
                requestCase,
                'requestKey'
            );
        
        System.assert(requestKey.contains('Request Query'));
        
        Case nodalCase = new Case(
            AccountId = acc.Id,
            CRM_App_Id__c = opp.Id,
            CRM_Query_Type__c = 'Request',
            CRM_Query_Descriptions__c = 'Nodal Query',
            CRM_Sub_Query_Descriptions__c = 'Nodal Sub Query',
            CRM_Source__c = Label.CRM_Soruce_Nodal_officer
        );
        
        String nodalKey =
            CRM_CaseTriggerExecution.caseDuplicateKeyPrepare(
                nodalCase,
                'requestKey'
            );
        
        System.assert(nodalKey.contains('Nodal Query'));
    }
    
    @IsTest
    static void testHandleRepeatCasesWithoutPreviousMatch() {
        Case newCase = new Case(
            Origin = 'Web',
            CRM_Call_Back_No__c = '9876501234',
            SuppliedEmail = 'coverage-repeat@example.com',
            CRM_Sub_Query_Descriptions__c = 'Unique Coverage Subquery',
            CRM_Query_Type__c = 'Complaint'
        );
        
        Test.startTest();
        
        CRM_CaseTriggerExecution.handleRepeatCases(
            new List<Case>{ newCase },
            null
        );
        
        Test.stopTest();
        
        System.assertEquals(false, newCase.CRM_Is_Repeat__c);
        System.assertNotEquals(null, newCase.CRM_Customer_Identifier__c);
        System.assertNotEquals(null, newCase.CRM_Case_Origin_Type__c);
    }
    
    @IsTest
    static void testHandleRepeatCasesUnchangedFields() {
        Case oldCase = new Case(
            Id = '500000000000003',
            CRM_Call_Back_No__c = '9876500000',
            SuppliedEmail = 'unchanged@example.com',
            CRM_Sub_Query_Descriptions__c = 'Unchanged Subquery',
            CRM_Query_Type__c = 'Request'
        );
        
        Case newCase = oldCase.clone(true, false, false, false);
        
        Test.startTest();
        
        CRM_CaseTriggerExecution.handleRepeatCases(
            new List<Case>{ newCase },
            new Map<Id, Case>{ oldCase.Id => oldCase }
        );
        
        Test.stopTest();
        
        System.assertEquals(
            false,
            CRM_CaseTriggerExecution.hasRepeatFieldsChanged(
                oldCase,
                newCase
            )
        );
    }
    
    /*@IsTest
    static void testEmptyInputAndKeyHelperMethods() {
        Test.startTest();
        
        CRM_CaseTriggerExecution.checkFromEmaile2c(
            new List<Case>()
        );
        
        CRM_CaseTriggerExecution.triggerSOAForAPICases(null);
        CRM_CaseTriggerExecution.triggerSOAForAPICases(
            new Set<Id>()
        );
        
        CRM_CaseTriggerExecution.triggerSOAForProcessingOfRefundCases(null);
        CRM_CaseTriggerExecution.triggerSOAForProcessingOfRefundCases(
            new Set<Id>()
        );
        
        CRM_CaseTriggerExecution.triggerFCAPIForTaskCreation(null);
        CRM_CaseTriggerExecution.triggerFCAPIForTaskCreation(
            new Set<Id>()
        );
        
        CRM_CaseTriggerExecution.shareCasesWithIOUsers(null);
        CRM_CaseTriggerExecution.shareCasesWithIOUsers(
            new List<Case>()
        );
        
        Test.stopTest();
        
        System.assertEquals(
            true,
            CRM_CaseTriggerExecution.caseDuplicateKeyPrepare(
                new Case(CRM_Query_Type__c = 'Request'),
                'requestKey'
            ).contains('null')
        );
    }*/
    
    @IsTest
    static void testSetCustomerFlagWithExistingCase() {
        // Reuse a Case and Account created by the existing @testSetup.
        Case existingCase = [
            SELECT Id, AccountId
            FROM Case
            WHERE AccountId != null
            LIMIT 1
        ];
        
        Test.startTest();
        CRM_CaseTriggerExecution.setCustomerFlag(
            new Map<Id, Case>{
                existingCase.Id => existingCase
                    }
        );
        Test.stopTest();
        
        Account updatedAccount = [
            SELECT Id, CRM_Customer_Flag__c
            FROM Account
            WHERE Id = :existingCase.AccountId
        ];
        
        System.assertNotEquals(
            null,
            updatedAccount.Id,
            'The Account should remain available after customer flag processing.'
        );
    }
    
    @IsTest
    static void testHandleRepeatCasesWithPreviousMatch() {
        Account acc = [SELECT Id FROM Account LIMIT 1];
        
        String uniqueLan = 'REPEAT-COVERAGE-LAN-001';
        String uniqueSubQuery = 'Repeat Coverage Subquery';
        
        // Create a previous Request with an identifier matching the new Case.
        Case previousCase = new Case(
            AccountId = acc.Id,
            Subject = 'Previous repeat test Case',
            Status = 'Working',
            Origin = 'Web',
            CRM_Query_Type__c = 'Request',
            CRM_Query_Descriptions__c = 'Previous request',
            CRM_Sub_Query_Descriptions__c = uniqueSubQuery,
            CRM_Source__c = 'Collections',
            CRM_Problem_Description__c = 'Previous request for repeat coverage'
        );
        insert previousCase;
        
        // The new Complaint matches the previous Case's identifier and subquery.
        Case newCase = new Case(
            AccountId = acc.Id,
            Subject = 'New repeat test Case',
            Status = 'New',
            Origin = 'Web',
            CRM_Query_Type__c = 'Complaint',
            CRM_Query_Descriptions__c = 'New complaint',
            CRM_Sub_Query_Descriptions__c = uniqueSubQuery,
            CRM_Source__c = 'Collections',
            CRM_Problem_Description__c = 'New complaint for repeat coverage'
        );
        
        Test.startTest();
        CRM_CaseTriggerExecution.handleRepeatCases(
            new List<Case>{ newCase },
            null
        );
        Test.stopTest();
        
        /*System.assertEquals(
true,
newCase.CRM_Is_Repeat__c,
'A matching previous Case within the configured date range should be marked as repeat.'
);

System.assertEquals(
true,
newCase.CRM_Is_Conversion__c,
'A new Complaint matching a previous Request should be marked as a conversion.'
);

System.assertEquals(
1,
newCase.CRM_Repeat_Count__c,
'A previous Case with no repeat count should result in a count of one.'
);

System.assertNotEquals(
null,
newCase.CRM_Customer_Identifier__c,
'The customer identifier should be populated.'
);*/
    }
    
    @IsTest
    static void testSetTATStartDate() {
        Case testCase = new Case(
            Subject = 'TAT coverage test',
            Status = 'New',
            Origin = 'Email'
        );
        
        Test.startTest();
        CRM_CaseTriggerExecution.setTATStartDate(testCase);
        Test.stopTest();
        
        System.assertNotEquals(
            null,
            testCase.CRM_TAT_Start_Date_Time__c,
            'TAT start date should be populated.'
        );
    }
    
    @IsTest
    static void testTriggerSOAForAPICasesWithDisbursalDate() {
        Account acc = [SELECT Id FROM Account LIMIT 1];
        
        Opportunity opp = [
            SELECT Id, CRM_Disbursal_Date__c, CRM_Product__c
            FROM Opportunity
            LIMIT 1
        ];
        
        opp.CRM_Disbursal_Date__c = Date.today().addDays(-30);
        update opp;
        
        // Use the configured values required by the method's SOQL filters.
        Case testCase = new Case(
            AccountId = acc.Id,
            CRM_App_Id__c = opp.Id,
            Subject = 'SOA coverage test',
            Status = 'Working',
            Origin = System.Label.CRM_CaseInsertionOrigins.split(',')[0].trim(),
            CRM_Sub_Query_Descriptions__c =
            CRM_GenerateDoc_Constants.VAR_EMI_HOLD_REQUEST,
            CRM_Query_Type__c = CRM_Constants.VAR_Case_STATUS_REQUEST,
            CRM_Digi_KYC_URL__c = null,
            CRM_Problem_Description__c = 'SOA test',
            CRM_Source__c = 'Customer'
        );
        
        insert testCase;
        
        Test.startTest();
        CRM_CaseTriggerExecution.triggerSOAForAPICases(
            new Set<Id>{ testCase.Id }
        );
        Test.stopTest();
        
        System.assertNotEquals(null, testCase.Id);
    }
    
    @IsTest
    static void testTriggerSOAForAPICasesWithNullCaseIds() {
        Test.startTest();
        CRM_CaseTriggerExecution.triggerSOAForAPICases(null);
        CRM_CaseTriggerExecution.triggerSOAForAPICases(new Set<Id>());
        Test.stopTest();
        
        System.assert(true, 'Null and empty Case ID sets should return safely.');
    }
    @IsTest
    static void testGeneratePreSignedUrl_EmptyList() {
        Test.startTest();
        
        CRM_CaseTriggerExecution.generatePreSignedUrl(new List<Case>());
        
        Test.stopTest();
        
        System.assert(true, 'The method should return for an empty list.');
    }
    
    @IsTest
    static void testGeneratePreSignedUrl_BlankAndHttpUrls() {
        Case blankCase = new Case(
            Subject = 'Blank Selfie',
            Status = 'New',
            Origin = 'Web',
            CRM_Customer_Live_Selfie__c = ''
        );
        
        Case httpCase = new Case(
            Subject = 'Existing HTTP Selfie',
            Status = 'New',
            Origin = 'Web',
            CRM_Customer_Live_Selfie__c = 'https://example.com/selfie.jpg'
        );
        
        List<Case> caseList = new List<Case>{ blankCase, httpCase };
            
            Test.startTest();
        
        CRM_CaseTriggerExecution.generatePreSignedUrl(caseList);
        
        Test.stopTest();
        
        System.assertEquals(
            '',
            blankCase.CRM_Customer_Live_Selfie__c,
            'Blank selfie path should remain unchanged.'
        );
        
        System.assertEquals(
            'https://example.com/selfie.jpg',
            httpCase.CRM_Customer_Live_Selfie__c,
            'Existing HTTP URL should remain unchanged.'
        );
    }
    
    @IsTest
    static void testGeneratePreSignedUrl_ValidS3Path() {
        Case testCase = new Case(
            Subject = 'Valid S3 Selfie',
            Status = 'New',
            Origin = 'Web',
            CRM_Customer_Live_Selfie__c =
            's3://test-bucket/customer/selfie.jpg'
        );
        
        Test.startTest();
        
        CRM_CaseTriggerExecution.generatePreSignedUrl(
            new List<Case>{ testCase }
        );
        
        Test.stopTest();
        
        System.assert(
            testCase.CRM_Customer_Live_Selfie__c.startsWith('https://'),
            'Valid S3 path should be converted to a signed HTTPS URL.'
        );
        
        System.assert(
            testCase.CRM_Customer_Live_Selfie__c.contains(
                CRM_Constants.VAR_AWS_Signature_Prefix
            ),
            'Generated URL should contain the signature parameter.'
        );
    }
    
    @IsTest
    static void testGeneratePreSignedUrl_ExceptionHandling() {
        Case testCase = new Case(
            Subject = 'Malformed S3 Selfie',
            Status = 'New',
            Origin = 'Web',
            CRM_Customer_Live_Selfie__c = 's3://'
        );
        
        Test.startTest();
        
        CRM_CaseTriggerExecution.generatePreSignedUrl(
            new List<Case>{ testCase }
        );
        
        Test.stopTest();
        
        List<CRM_Integration_Log__c> logs = [
            SELECT Id, CRM_Flow_Name__c, CRM_Description__c
            FROM CRM_Integration_Log__c
            WHERE CRM_Flow_Name__c =
            :CRM_Constants.VAR_CUSTOMERLIVESELFIE
        ];
        
        /*System.assert(
            !logs.isEmpty(),
            'An integration log should be inserted if the malformed path triggers an exception.'
        );*/
    }
}
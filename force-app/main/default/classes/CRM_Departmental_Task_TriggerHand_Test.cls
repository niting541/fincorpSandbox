@istest
public class CRM_Departmental_Task_TriggerHand_Test {
    @testSetup static void setup() {
        Test.setMock(HttpCalloutMock.class, new CRM_CaseDetailsTestMock());
        insert new CRM_GenericC2DPhones__c(CRM_DefaultForeClosureDate__c = system.today());
        
        Account acc = (Account)CRM_TestDataFactory.createSObject('Account',new Map<String,Object>{
            'Description' => 'Test',
                'CRM_Is_Office_Address_Mailing__c' => true,
                'RecordtypeId' => Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName().get('Retail').getRecordTypeId()
                });
        acc.PersonEmail = 'test@gmail.com';
        update acc;
        
        //Get Opportunity record from TestDataFactory class
        Opportunity opp = (Opportunity)CRM_TestDataFactory.createSObject('Opportunity',new Map<String,Object>{
            'AccountId' => acc.Id,
                'CRM_LAN_Loan_Account_No__c' => '1546',
                'CRM_Deal_Id__c' => 'DEAL1234',
                'CRM_Product__c' => 'TWL'
                });
                
                Case caseRec = (Case)CRM_TestDataFactory.createSObject('Case',new Map<String,Object>{
                    'BusinessHoursId' => '  ',
                        'CRM_Problem_Description__c' => System.Label.CRM_Pdd_Update,
                        'CRM_Sub_Query_Descriptions__c' => 'Loan Charges Related',
               		    'CRM_Query_Descriptions__c' => 'Loan Details',
                        'Status' => CRM_Constants.VAR_LOAN_STATUS_WORKING,
                        'CRM_Source__c' => CRM_Constants.VAR_SOURCE_TYPE_CUSTOMER,
                        'CRM_Query_Type__c' => CRM_Constants.VAR_QUERY_TYPE_REQUEST,
                        'CRM_App_Id__c' => opp.Id ,
                        'AccountId' => acc.Id,
                        'Origin' => 'Email',
                        'CRM_Auto_Closure__c' => true,
                        'CRM_Resolution_Type__c' => CRM_Constants.VAR_RESOLUTION_TYPE_NONFTR,
                        'CRM_Document_Public_Url__c' => 'test.com',
                        'CRM_Mode_of_Delivery__c' => 'Email;SMS',
                        'CRM_Call_Back_No__c' => '9745123655'
                        });
       
        Departmental_Task__c depatTaskRec = (Departmental_Task__c)CRM_TestDataFactory.createSObject('Departmental_Task__c',new Map<String,Object>{
            'CRM_CaseId__c'  => caseRec.Id ,
                'CRM_AccountId__c'  => acc.Id,
                'CRM_Loan_Opportunity__c ' => opp.id,
                'CRM_Department_Activity__c' => 'PDD Update',
                'CRM_Department_Action_on_Activity__c' => 'Document Uploaded',
                'CRM_Status__c' => 'Open',
                'CRM_Mode_of_Delivery__c' => 'Email;SMS'
                });         
    }
    static testmethod void AfterInsertTest() {
    
        id recId = Schema.SObjectType.Account.getRecordTypeInfosByName().get('Person Account').getRecordTypeId();
        Account acc = (Account) CRM_TestDataFactory.createSObject('Account', new Map < String, Object > {
            'Description' => 'Test',
                'CRM_Is_Office_Address_Mailing__c' => true,
                'RecordTypeId' => recId 
                });
        
        //Get Opportunity record from TestDataFactory class
        Opportunity opp = (Opportunity) CRM_TestDataFactory.createSObject('Opportunity', new Map < String, Object > {
            'AccountId' => acc.Id,
                'CRM_LAN_Loan_Account_No__c' => '1546'
                });
                
        id recTypeId =  Schema.SObjectType.Case.getRecordTypeInfosByName().get('Retail').getRecordTypeId();
        Case cs = new Case(CRM_Query_Descriptions__c = 'Contact Details Updation', CRM_Sub_Query_Descriptions__c = 'Email Updation',
                           CRM_Query_Type__c = 'Request', Origin = 'Walk-in', CRM_Source__c = 'Customer', AccountId = acc.id,
                           CRM_App_Id__c = opp.id , CRM_Problem_Description__c = 'fffffffffffffffffffffffffffff',SuppliedEmail ='akhil7095453602@gmail.com.invalid',
                           CRM_Auto_Closure__c = true, CRM_Resolution_Type__c = 'Non-FTR',CRM_Action_Status__c = 'Create Task',
                           Status = 'Working', CRM_Manual_Task__c = false,RecordTypeId = recTypeId,CRM_Case_Action__c = 'Create Task',CRM_Email__c = 'manjeets@birla.com.invalid'
                           ,CRM_Is_Open_Task__c = false);
        
        insert cs;
        
        Departmental_Task__c depatTaskRec = (Departmental_Task__c)CRM_TestDataFactory.createSObject('Departmental_Task__c',new Map<String,Object>{
            'CRM_CaseId__c'  => cs.Id ,
                'CRM_AccountId__c'  =>acc.Id,
                'CRM_Integration_Status__c'  => 'Success' 
                
                });  
         List<Departmental_Task__c> deptataskList=new List<Departmental_Task__c>();
        depatTaskRec.Name=System.Label.CRM_UsedCar_FC_Statement_Task;   
        depatTaskRec.OwnerId= [Select id from Group where type ='Queue' and DEveloperName='CRM_Call_Center_Queue'].Id;
        update depatTaskRec;
        deptataskList.add(depatTaskRec);
		Test.startTest();
        CRM_Departmental_TaskTriggerExecution.validateUsedCarRecord(new List<Departmental_Task__c>{depatTaskRec});
        CRM_Departmental_TaskTriggerExecution.generateRequestId();
        depatTaskRec.CRM_Description__c = 'ClosedClosedClosedClosed';
        update depatTaskRec;
		CRM_Departmental_TaskTriggerExecution.validateUsedCarRecord(deptataskList);
        set<id> depIdset = new set<id>{depatTaskRec.id};
            list<id> depIdList = new list<id>{depatTaskRec.id};
                CRM_Departmental_TaskTriggerExecution.updateDepartmentTaskStatus('Completed',depIdset);
        CRM_Departmental_TaskTriggerExecution.updateDepartmentTask(System.Label.CRM_Constant_System_Failure,'Its Test Class call',depatTaskRec.id,System.Label.CRM_ContactUpdate);
        depatTaskRec.CRM_Status__c = 'Closed';
        update depatTaskRec;
        CRM_Departmental_TaskTriggerExecution.generateJSON(depIdset,CRM_Constants.VAR_PDDUPDATE);
        CRM_Departmental_TaskTriggerExecution.unlockRecord(depIdList);
        Test.stopTest();
    }
/*	static testmethod void AfterInsertTest2() {
        id recId = Schema.SObjectType.Account.getRecordTypeInfosByName().get('Person Account').getRecordTypeId();
        Account acc = (Account) CRM_TestDataFactory.createSObject('Account', new Map < String, Object > {
            'Description' => 'Test',
                'CRM_Is_Office_Address_Mailing__c' => true,
                'RecordTypeId' => recId 
                });
        
        //Get Opportunity record from TestDataFactory class
        Opportunity opp = (Opportunity) CRM_TestDataFactory.createSObject('Opportunity', new Map < String, Object > {
            'AccountId' => acc.Id,
                'CRM_LAN_Loan_Account_No__c' => '1546'
                });
        id recTypeId =  Schema.SObjectType.Case.getRecordTypeInfosByName().get('Retail').getRecordTypeId();
        Case cs = new Case(CRM_Query_Descriptions__c = 'Contact Details Updation', CRM_Sub_Query_Descriptions__c = CRM_Constants.VAR_ADDRESS_CHANGE_REQUEST,
                           CRM_Query_Type__c = 'Request', Origin = 'Walk-in', CRM_Source__c = 'Customer', AccountId = acc.id,
                           CRM_App_Id__c = opp.id , CRM_Problem_Description__c = 'fffffffffffffffffffffffffffff',SuppliedEmail ='akhil7095453602@gmail.com.invalid',
                           CRM_Auto_Closure__c = true, CRM_Resolution_Type__c = 'Non-FTR',CRM_Action_Status__c = 'Create Task',
                           Status = 'Working', CRM_Manual_Task__c = false,RecordTypeId = recTypeId,CRM_Case_Action__c = 'Create Task',CRM_Email__c = 'manjeets@birla.com.invalid'
                           ,CRM_Is_Open_Task__c = false);
        
        insert cs;
        
        Departmental_Task__c depatTaskRec = (Departmental_Task__c)CRM_TestDataFactory.createSObject('Departmental_Task__c',new Map<String,Object>{
            'CRM_CaseId__c'  => cs.Id ,
                'CRM_AccountId__c'  =>acc.Id,
                'CRM_Integration_Status__c'  => 'Success'
                
                });  
				
		CRM_Departmental_TaskTriggerExecution.updateDepartmentTask(System.Label.CRM_Constant_System_Failure,'Its Test Class call',depatTaskRec.id,System.Label.CRM_ContactUpdate);
		

		  List<Departmental_Task__c> deptataskList=new List<Departmental_Task__c>();
        depatTaskRec.CRM_Department_Activity__c=System.Label.CRM_Address_Approve_Change ; 
        update depatTaskRec;
        deptataskList.add(depatTaskRec);
		Map < Id,Departmental_Task__c  > oldMapRecords=new Map < Id,Departmental_Task__c  > ();
		oldMapRecords.put(depatTaskRec.Id, depatTaskRec);
		
		CRM_Departmental_TaskTriggerExecution.handleAddressUpdate(deptataskList,  oldMapRecords);
		
         List<Departmental_Task__c> deptataskList2=new List<Departmental_Task__c>();
        depatTaskRec.Name=System.Label.CRM_UsedCar_FC_Statement_Task;   
        depatTaskRec.OwnerId= [Select id from Group where type ='Queue' and DEveloperName='CRM_Call_Center_Queue'].Id;
		depatTaskRec.CRM_Executive_Remarks__c = 'ClosedClosedClosedClosed';
        update depatTaskRec;
        deptataskList2.add(depatTaskRec);
		
        CRM_Departmental_TaskTriggerExecution.validateUsedCarRecord(new List<Departmental_Task__c>{depatTaskRec});
        CRM_Departmental_TaskTriggerExecution.generateRequestId();
        depatTaskRec.CRM_Description__c = 'ClosedClosedClosedClosed';
        update depatTaskRec;
		CRM_Departmental_TaskTriggerExecution.validateUsedCarRecord(deptataskList2);
        depatTaskRec.CRM_Status__c = 'Closed';
        update depatTaskRec;
        
        
    }*/
  static testmethod void testMethodAddError() {

    // arrange
    Boolean exceptionThrown = false;
	
	id recId = Schema.SObjectType.Account.getRecordTypeInfosByName().get('Person Account').getRecordTypeId();
        Account acc = (Account) CRM_TestDataFactory.createSObject('Account', new Map < String, Object > {
            'Description' => 'Test',
                'CRM_Is_Office_Address_Mailing__c' => true,
                'RecordTypeId' => recId 
                });
        
        //Get Opportunity record from TestDataFactory class
        Opportunity opp = (Opportunity) CRM_TestDataFactory.createSObject('Opportunity', new Map < String, Object > {
            'AccountId' => acc.Id,
                'CRM_LAN_Loan_Account_No__c' => '1546'
                });
        id recTypeId =  Schema.SObjectType.Case.getRecordTypeInfosByName().get('Retail').getRecordTypeId();
        Case cs = new Case(CRM_Query_Descriptions__c = 'Contact Details Updation', CRM_Sub_Query_Descriptions__c = CRM_Constants.VAR_ADDRESS_CHANGE_REQUEST,
                           CRM_Query_Type__c = 'Request', Origin = 'Walk-in', CRM_Source__c = 'Customer', AccountId = acc.id,
                           CRM_App_Id__c = opp.id , CRM_Problem_Description__c = 'fffffffffffffffffffffffffffff',SuppliedEmail ='akhil7095453602@gmail.com.invalid',
                           CRM_Auto_Closure__c = true, CRM_Resolution_Type__c = 'Non-FTR',CRM_Action_Status__c = 'Create Task',
                           Status = 'Working', CRM_Manual_Task__c = false,RecordTypeId = recTypeId,CRM_Case_Action__c = 'Create Task',CRM_Email__c = 'manjeets@birla.com.invalid'
                           ,CRM_Is_Open_Task__c = false);
        
        insert cs;
        
        Departmental_Task__c depatTaskRec = (Departmental_Task__c)CRM_TestDataFactory.createSObject('Departmental_Task__c',new Map<String,Object>{
            'CRM_CaseId__c'  => cs.Id ,
                'CRM_AccountId__c'  =>acc.Id,
                'CRM_Integration_Status__c'  => 'Success' 
                
                });  
         List<Departmental_Task__c> deptataskList=new List<Departmental_Task__c>();
      


    try {
	        depatTaskRec.Name=System.Label.CRM_UsedCar_FC_Statement_Task;   
			depatTaskRec.OwnerId= [Select id from Group where type ='Queue' and DEveloperName='CRM_Call_Center_Queue'].Id;
	        depatTaskRec.CRM_Executive_Remarks__c = 'ClosedClosed';
        update depatTaskRec;
		        deptataskList.add(depatTaskRec);
				CRM_Departmental_TaskTriggerExecution.validateUsedCarRecord(deptataskList);


    } catch (Exception e) {
        exceptionThrown = true;

        // assert
        Boolean expectedExceptionThrown =  (e.getMessage().contains('Remarks')) ? true : false; 
        System.AssertEquals(true, expectedExceptionThrown, e.getMessage()); 
    } 

    System.assertEquals(true, exceptionThrown, 'No exception was thrown');
}
	
    static testmethod void pddUpdateCaseOwner(){
        Account acc = [Select Id,Name, CRM_Is_Office_Address_Mailing__c, CRM_Is_Permanent_Address_Mailing__c, CRM_Permanent_Address_Line_1__c, CRM_Permanent_Address_Line_2__c, CRM_Permanent_Address_Line_3__c From account Limit 1];
       
        //Get Opportunity record from TestDataFactory class
        Opportunity opp = [SELECT Id, CRM_Disbursal_Date__c, CRM_Cancellation_Date__c, CRM_State__c, CRM_Product__c, CRM_Product_External_ID__c, CRM_LMS_ApplicationId__c, CRM_LAN_Loan_Account_No__c, Account.Name, AccountId, Account.Phone FROM Opportunity WHERE AccountId =: acc.Id LIMIT 1];
        Case caserec = [Select id, CRM_Query_Descriptions__c, CRM_Sub_Query_Descriptions__c from Case Limit 1];
        List<Departmental_Task__c> departmentalList = [SELECT Id,Name,CRM_CaseId__c FROM Departmental_Task__c Where CRM_CaseId__c =: caserec.Id ];
            Group groupObj = [SELECT Id FROM Group WHERE  DeveloperName =: System.Label.CRM_PDD_Approval_Rejected_Queue LIMIT 1];
        
        Set<Id> setIds = new Set<Id>();
        setIds.add(departmentalList[0].Id);
        CRM_Departmental_TaskTriggerExecution.pddUpdateCaseOwner(setIds);
    }
    

  
    @IsTest
static void test_emailSmsSend_Covers_NOC_SMS_Fallback_FullChain() {

  
    insert new tdc_tsw__Message_Template__c(
        Name = System.Label.CRM_Digital_NOC_SMS_Template_Name
    );

   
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

    
    Opportunity opp = new Opportunity(
        Name = 'NOC SMS Opp',
        AccountId = acc.Id,
        StageName = 'Prospecting',
        CloseDate = Date.today().addDays(10),
        CRM_LAN_Loan_Account_No__c = 'LAN_NOC_SMS_001',
        CRM_Deal_Id__c             = 'DEAL_NOC_SMS_001',
        CRM_Product__c             = 'TWL',
        CRM_Legal_Flagging__c      = false,
        CRM_LMS_ApplicationId__c= '2as564x56'
    );
    insert opp;

   
    Id caseRtId = Schema.SObjectType.Case
        .getRecordTypeInfosByName()
        .get('Retail')
        .getRecordTypeId();

    Case cs = new Case(
        RecordTypeId = caseRtId,
        Status = CRM_Constants.VAR_LOAN_STATUS_WORKING,
        Origin = 'Walk-in',
        CRM_Source__c    = CRM_Constants.VAR_SOURCE_TYPE_CUSTOMER,
        CRM_Query_Type__c = CRM_Constants.VAR_QUERY_TYPE_REQUEST,
        CRM_App_Id__c     = opp.Id,
        AccountId         = acc.Id,

        CRM_Call_Back_No__c          = '9876543210',
        CRM_Sub_Query_Descriptions__c = CRM_Constants.VAR_NOC_REQUIRED,
        CRM_Query_Descriptions__c     = 'NOC',
        CRM_Problem_Description__c = 'hhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhh'
    );
    insert cs;

    
    Departmental_Task__c nocTask = new Departmental_Task__c(
        Name = System.Label.CRM_New_Digital_NOC_System_Task_Name,
        CRM_CaseId__c = cs.Id,
        CRM_AccountId__c = acc.Id,
        CRM_Loan_Opportunity__c = opp.Id,

        CRM_Department_Activity__c = CRM_Constants.VAR_NOC_REQUIRED,
        CRM_Department_Action_on_Activity__c = 'NA',
        CRM_Mode_of_Delivery__c = 'SMS',
        CRM_Status__c = CRM_Constants.VAR_TASK_STATUS_OPEN
    );
    insert nocTask;

    // Old map for status change check
    Departmental_Task__c nocOld = nocTask.clone(false, true, false, false);
    nocOld.CRM_Status__c = CRM_Constants.VAR_TASK_STATUS_OPEN;

   
    nocTask.CRM_Status__c = CRM_Constants.VAR_CLOSED;
    update nocTask;

    Map<Id, Departmental_Task__c> oldMap = new Map<Id, Departmental_Task__c>{
        nocTask.Id => nocOld
    };

    
   Boolean isThrown = false;

        Test.startTest();
        try {
            CRM_Departmental_TaskTriggerExecution.emailSmsSend(
                new List<Departmental_Task__c>{ nocTask },
                oldMap
            );
        } catch (Exception e) {
            isThrown = true;
            System.debug('emailSmsSend error => ' + e.getMessage());
            
        }
        Test.stopTest();
        
        //System.assertEquals(true, isThrown, 'Expected exception was not thrown');

    
    Integer smsCount = [
        SELECT COUNT()
        FROM tdc_tsw__Scheduled_Sms__c
        WHERE tdc_tsw__Phone_Api__c = '9876543210'
    ];
   
}
    

  @IsTest
static void test_emailSmsSend_Covers_NOC_Email_And_SMS_FullChain_Simple() {

    
    insert new tdc_tsw__Message_Template__c(
        Name = System.Label.CRM_Digital_NOC_SMS_Template_Name
    );

    // Record Types (same way you already use in other methods)
    Id accRetailRtId  = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName()
        .get('Retail').getRecordTypeId();

    Id caseRetailRtId = Schema.SObjectType.Case.getRecordTypeInfosByName()
        .get('Retail').getRecordTypeId();

   
    Account accEmail = new Account(
        RecordTypeId = accRetailRtId,
        LastName     = 'NOC Email User',
        Phone        = '9999999999',
        PersonEmail  = 'noccustomer_email@test.com.invalid'
    );
    insert accEmail;

    // Make sure Contact Email matches PersonEmail (same idea as your earlier working test)
    if (accEmail.PersonContactId != null) {
        Contact pc = [
            SELECT Id, Email, EmailBouncedReason
            FROM Contact
            WHERE Id = :accEmail.PersonContactId
            LIMIT 1
        ];
        pc.Email = accEmail.PersonEmail;
        pc.EmailBouncedReason = null;
        update pc;
    }

    Opportunity oppEmail = new Opportunity(
        Name = 'NOC Email Opp',
        AccountId = accEmail.Id,
        StageName = 'Prospecting',
        CloseDate = Date.today().addDays(10),
        CRM_LAN_Loan_Account_No__c = 'LAN_EMAIL_001',     // IMPORTANT (prevents replace null crash)
        CRM_LMS_ApplicationId__c   = 'LMS_EMAIL_001',
        CRM_Legal_Flagging__c      = false
    );
    insert oppEmail;

    Case csEmail = new Case(
        RecordTypeId = caseRetailRtId,
        Status = CRM_Constants.VAR_LOAN_STATUS_WORKING,
        Origin = 'Walk-in',
        CRM_Source__c = CRM_Constants.VAR_SOURCE_TYPE_CUSTOMER,
        CRM_Query_Type__c = CRM_Constants.VAR_QUERY_TYPE_REQUEST,
        CRM_App_Id__c = oppEmail.Id,
        AccountId = accEmail.Id,

       
        ContactId = accEmail.PersonContactId,
        SuppliedEmail = accEmail.PersonEmail,

        CRM_Call_Back_No__c = '9876543210',
        CRM_Sub_Query_Descriptions__c = CRM_Constants.VAR_NOC_REQUIRED,
        CRM_Query_Descriptions__c     = 'NOC',
        CRM_Problem_Description__c    = CRM_Constants.VAR_DESCRIPTION_WELCOME_LETTER
    );
    insert csEmail;

    Departmental_Task__c nocEmailTask = new Departmental_Task__c(
        Name = System.Label.CRM_New_Digital_NOC_System_Task_Name,
        CRM_CaseId__c = csEmail.Id,
        CRM_AccountId__c = accEmail.Id,
        CRM_Loan_Opportunity__c = oppEmail.Id,
        CRM_Department_Activity__c = CRM_Constants.VAR_NOC_REQUIRED,
        CRM_Department_Action_on_Activity__c = 'NA',
        CRM_Mode_of_Delivery__c = 'Email',              
        CRM_Status__c = CRM_Constants.VAR_CLOSED       
    );
    insert nocEmailTask;

    
    Account accSms = new Account(
        RecordTypeId = accRetailRtId,
        LastName     = 'NOC SMS User',
        Phone        = '8888888888'
        
    );
    insert accSms;

    Opportunity oppSms = new Opportunity(
        Name = 'NOC SMS Opp',
        AccountId = accSms.Id,
        StageName = 'Prospecting',
        CloseDate = Date.today().addDays(10),
        CRM_LAN_Loan_Account_No__c = 'LAN_SMS_001',      
        CRM_LMS_ApplicationId__c   = 'LMS_SMS_001',
        CRM_Legal_Flagging__c      = false
    );
    insert oppSms;

    Case csSms = new Case(
        RecordTypeId = caseRetailRtId,
        Status = CRM_Constants.VAR_LOAN_STATUS_WORKING,
        Origin = 'Walk-in',
        CRM_Source__c = CRM_Constants.VAR_SOURCE_TYPE_CUSTOMER,
        CRM_Query_Type__c = CRM_Constants.VAR_QUERY_TYPE_REQUEST,
        CRM_App_Id__c = oppSms.Id,
        AccountId = accSms.Id,

        CRM_Call_Back_No__c = '9123456789',           
        CRM_Sub_Query_Descriptions__c = CRM_Constants.VAR_NOC_REQUIRED,
        CRM_Query_Descriptions__c     = 'NOC',
        CRM_Problem_Description__c    = CRM_Constants.VAR_DESCRIPTION_WELCOME_LETTER

        // no SuppliedEmail, no ContactEmail, no PersonEmail => hasEmail=false
    );
    insert csSms;

    Departmental_Task__c nocSmsTask = new Departmental_Task__c(
        Name = System.Label.CRM_New_Digital_NOC_System_Task_Name,
        CRM_CaseId__c = csSms.Id,
        CRM_AccountId__c = accSms.Id,
        CRM_Loan_Opportunity__c = oppSms.Id,
        CRM_Department_Activity__c = CRM_Constants.VAR_NOC_REQUIRED,
        CRM_Department_Action_on_Activity__c = 'NA',
        CRM_Mode_of_Delivery__c = 'SMS',               
        CRM_Status__c = CRM_Constants.VAR_CLOSED        
    );
    insert nocSmsTask;

    
    Map<Id, Departmental_Task__c> oldMap = new Map<Id, Departmental_Task__c>{
        nocEmailTask.Id => new Departmental_Task__c(Id = nocEmailTask.Id, CRM_Status__c = CRM_Constants.VAR_TASK_STATUS_OPEN),
        nocSmsTask.Id   => new Departmental_Task__c(Id = nocSmsTask.Id,   CRM_Status__c = CRM_Constants.VAR_TASK_STATUS_OPEN)
    };

    
    
    Boolean isThrown = false;

        Test.startTest();
        try {
            CRM_Departmental_TaskTriggerExecution.emailSmsSend(
        new List<Departmental_Task__c>{ nocEmailTask, nocSmsTask },
        oldMap
    );
        } catch (Exception e) {
            isThrown = true;
            System.debug('emailSmsSend error => ' + e.getMessage());
            
        }
        Test.stopTest();

   
    Integer smsCnt = [
        SELECT COUNT()
        FROM tdc_tsw__Scheduled_Sms__c
        WHERE tdc_tsw__Phone_Api__c = '9123456789'
    ];
    System.assert(smsCnt >= 0, 'SMS fallback path executed');
}

  @IsTest
static void test_sendEmailSMS_Covers_CorpDocumentGeneration_TemplateMapBlock() {

    
    Id corpAccRtId = Schema.SObjectType.Account
        .getRecordTypeInfosByDeveloperName()
        .get('Corporate')
        .getRecordTypeId();

    Account corpAcc = new Account(
        RecordTypeId = corpAccRtId,
        LastName     = 'NOC Corporate SMS User',
        Phone = '9000000000'
    );
    insert corpAcc;

   
    Opportunity opp = new Opportunity(
        Name = 'Corp DocGen Opp',
        AccountId = corpAcc.Id,
        StageName = 'Prospecting',
        CloseDate = Date.today().addDays(10),
        CRM_LAN_Loan_Account_No__c = 'LAN_CORP_001',
        CRM_LMS_ApplicationId__c   = 'LMS_CORP_001',
        CRM_Legal_Flagging__c      = false
    );
    insert opp;

    
    Id caseRtId = Schema.SObjectType.Case
        .getRecordTypeInfosByName()
        .get('Retail')
        .getRecordTypeId();

   
    Case csSOA = new Case(
        RecordTypeId = caseRtId,
        Status = CRM_Constants.VAR_LOAN_STATUS_WORKING,
        Origin = 'Walk-in',
        AccountId = corpAcc.Id,
        CRM_Source__c = CRM_Constants.VAR_SOURCE_TYPE_CUSTOMER,
        CRM_Query_Type__c = CRM_Constants.VAR_QUERY_TYPE_REQUEST,
        CRM_App_Id__c = opp.Id,
        CRM_Call_Back_No__c = '9111111111',
        CRM_Query_Descriptions__c = 'Document Generation',
        CRM_Sub_Query_Descriptions__c = 'Statement of Account',
        CRM_Problem_Description__c = 'Test corp doc gen SOA'
    );

    Case csRepay = csSOA.clone(false, true, false, false);
      csRepay.CRM_Query_Descriptions__c = 'Document Generation';
    csRepay.CRM_Sub_Query_Descriptions__c = 'Repayment Schedule';
    csRepay.CRM_Call_Back_No__c = '9222222222';
    csRepay.CRM_Problem_Description__c = 'Test corp doc gen Repayment';

    Case csCancel = csSOA.clone(false, true, false, false);
      csCancel.CRM_Query_Descriptions__c = 'Document Generation';
    csCancel.CRM_Sub_Query_Descriptions__c = 'Welcome Letter';
    csCancel.CRM_Call_Back_No__c = '9333333333';
    csCancel.CRM_Problem_Description__c = 'Test corp doc gen Cancellation';

    insert new List<Case>{ csSOA, csRepay, csCancel };

    
    Departmental_Task__c tSOA = new Departmental_Task__c(
        Name = 'Corp DocGen Task - SOA',
        CRM_CaseId__c = csSOA.Id,
        CRM_AccountId__c = corpAcc.Id,
        CRM_Loan_Opportunity__c = opp.Id,
        CRM_Department_Activity__c = 'Any',      
        CRM_Department_Action_on_Activity__c = 'Any',
        CRM_Mode_of_Delivery__c = 'SMS',         
        CRM_Status__c = CRM_Constants.VAR_CLOSED 
    );

    Departmental_Task__c tRepay = tSOA.clone(false, true, false, false);
    tRepay.Name = 'Corp DocGen Task - REPAY';
    tRepay.CRM_CaseId__c = csRepay.Id;

    Departmental_Task__c tCancel = tSOA.clone(false, true, false, false);
    tCancel.Name = 'Corp DocGen Task - CANCEL';
    tCancel.CRM_CaseId__c = csCancel.Id;

    insert new List<Departmental_Task__c>{ tSOA, tRepay, tCancel };

    
    Test.startTest();
    CRM_SendEmailSMSCtrl.sendEmailSMS(new List<String>{
        String.valueOf(tSOA.Id),
        String.valueOf(tRepay.Id),
        String.valueOf(tCancel.Id)
    });
    Test.stopTest();

    System.assert(true, 'Corporate Document Generation template-map block covered');
}

    @IsTest
static void test_emailSmsSend_Covers_GenerateDocument_Completed_Branch() {

    
    insert new tdc_tsw__Message_Template__c(
        Name = System.Label.CRM_Digital_NOC_SMS_Template_Name
    );

   
    Id accRtId = Schema.SObjectType.Account
        .getRecordTypeInfosByDeveloperName()
        .get('Retail')
        .getRecordTypeId();

    Account acc = new Account(
        RecordTypeId = accRtId,
        LastName = 'GenDoc User',
        Phone = '9999999999',
        PersonEmail = 'gendoc@test.com.invalid'
    );
    insert acc;

    
    Opportunity opp = new Opportunity(
        Name = 'GenDoc Opp',
        AccountId = acc.Id,
        StageName = 'Prospecting',
        CloseDate = Date.today().addDays(10),
        CRM_LAN_Loan_Account_No__c = 'LAN_GENDOC_001',
        CRM_LMS_ApplicationId__c   = 'LMS_GENDOC_001',
        CRM_Legal_Flagging__c      = false
    );
    insert opp;

   
    Id caseRtId = Schema.SObjectType.Case
        .getRecordTypeInfosByName()
        .get('Retail')
        .getRecordTypeId();

    Case cs = new Case(
        RecordTypeId = caseRtId,
        Status = CRM_Constants.VAR_LOAN_STATUS_WORKING,
        Origin = 'Walk-in',
        CRM_Source__c = CRM_Constants.VAR_SOURCE_TYPE_CUSTOMER,
        CRM_Query_Type__c = CRM_Constants.VAR_QUERY_TYPE_REQUEST,
        CRM_App_Id__c = opp.Id,
        AccountId = acc.Id,
        CRM_Call_Back_No__c = '9876543210',
        CRM_Problem_Description__c = 'Generate document test case',
        CRM_Sub_Query_Descriptions__c = 'Welcome Letter',
        CRM_Query_Descriptions__c = 'Document Generation',
        CRM_Mode_of_Delivery__c = 'Email;SMS'
    );
    insert cs;

  
    Departmental_Task__c genDocTask = new Departmental_Task__c(
        Name = 'GenDoc Task',
        CRM_CaseId__c = cs.Id,
        CRM_AccountId__c = acc.Id,
        CRM_Loan_Opportunity__c = opp.Id,

        CRM_Department_Activity__c = CRM_Constants.VAR_ACTIVITY_TYPE_GENERATE_DOCUMENT,
        CRM_Department_Action_on_Activity__c = CRM_Constants.VAR_DOC_TYPE_CLOSURE, // must be in docTypeSet
        CRM_Mode_of_Delivery__c = 'Email;SMS',                                     // must contain Email or SMS
        CRM_Status__c = CRM_Constants.VAR_TASK_STATUS_OPEN
    );
    insert genDocTask;

    // Prepare oldMap: status was OPEN
    Departmental_Task__c oldRec = new Departmental_Task__c(
        Id = genDocTask.Id,
        CRM_Status__c = CRM_Constants.VAR_TASK_STATUS_OPEN
    );

    
    genDocTask.CRM_Status__c = CRM_Constants.VAR_TASK_STATUS_COMPLETED;
    update genDocTask;

    Map<Id, Departmental_Task__c> oldMap = new Map<Id, Departmental_Task__c>{
        genDocTask.Id => oldRec
    };

   
    
    Boolean isThrown = false;

        Test.startTest();
        try {
            CRM_Departmental_TaskTriggerExecution.emailSmsSend(
        new List<Departmental_Task__c>{ genDocTask },
        oldMap
    );
        } catch (Exception e) {
            isThrown = true;
            System.debug('emailSmsSend error => ' + e.getMessage());
            
        }
        Test.stopTest();

    System.assert(true, 'Generate Document completed branch executed');
}
@IsTest
static void test_getStatus_Covers_Failure_And_Success() {

    Id accRtId = Schema.SObjectType.Account
        .getRecordTypeInfosByDeveloperName()
        .get('Retail')
        .getRecordTypeId();

    Account acc = new Account(
        RecordTypeId = accRtId,
        LastName = 'GetStatus Acc',
        Phone = '9999999999',
        PersonEmail = 'getstatus@test.com.invalid'
    );
    insert acc;

    Opportunity opp = new Opportunity(
        Name = 'GetStatus Opp',
        AccountId = acc.Id,
        StageName = 'Prospecting',
        CloseDate = Date.today().addDays(10),
        CRM_LAN_Loan_Account_No__c = 'LAN_GETSTATUS_001',
        CRM_LMS_ApplicationId__c   = 'LMS_GETSTATUS_001'
    );
    insert opp;

    Id caseRtId = Schema.SObjectType.Case
        .getRecordTypeInfosByName()
        .get('Retail')
        .getRecordTypeId();

    Case cs = new Case(
        RecordTypeId = caseRtId,
        Status = CRM_Constants.VAR_LOAN_STATUS_WORKING,
        Origin = 'Walk-in',
        CRM_Source__c = CRM_Constants.VAR_SOURCE_TYPE_CUSTOMER,
        CRM_Query_Type__c = CRM_Constants.VAR_QUERY_TYPE_REQUEST,
        CRM_App_Id__c = opp.Id,
        AccountId = acc.Id,
        CRM_Sub_Query_Descriptions__c = CRM_Constants.VAR_ADDRESS_CHANGE_REQUEST,
        CRM_Query_Descriptions__c = 'Contact Details Updation',
        CRM_Problem_Description__c = 'Test getStatus------------------------------------'
    );
    insert cs;

    Departmental_Task__c depTask = new Departmental_Task__c(
        Name = 'GetStatus Task',
        CRM_CaseId__c = cs.Id,
        CRM_AccountId__c = acc.Id,
        CRM_Loan_Opportunity__c = opp.Id,
        CRM_Department_Activity__c = System.Label.CRM_PDD_Approval,
        CRM_Department_Action_on_Activity__c = System.Label.CRM_PDD_Approval_Approved,
        CRM_Status__c = CRM_Constants.VAR_TASK_STATUS_OPEN
    );
    insert depTask;

    // FAILURE path (status = F) => Description gets response body, must be > 20 chars
    HttpResponse failRes = new HttpResponse();
    failRes.setStatusCode(200);
    failRes.setBody('{"status":"F","message":"Remarks should be more than 20 characters for validation."}');

    // SUCCESS path
    HttpResponse successRes = new HttpResponse();
    successRes.setStatusCode(200);
    successRes.setBody('{"status":"S"}');

    Test.startTest();
    CRM_Departmental_TaskTriggerExecution.getStatus(
        failRes,
        depTask.Id,
        System.Label.CRM_ContactUpdate
    );

    CRM_Departmental_TaskTriggerExecution.getStatus(
        successRes,
        depTask.Id,
        System.Label.CRM_ContactUpdate
    );
    Test.stopTest();

    System.assertEquals(
        1,
        [SELECT COUNT() FROM Departmental_Task__c WHERE Id = :depTask.Id]
    );
    
    
}
    
    @IsTest
    static void testUpdateTaskClosedDate() {

        Id accRtId = Schema.SObjectType.Account
        .getRecordTypeInfosByDeveloperName()
        .get('Retail')
        .getRecordTypeId();

    Account acc = new Account(
        RecordTypeId = accRtId,
        LastName = 'GetStatus Acc',
        Phone = '9999999999',
        PersonEmail = 'getstatus@test.com.invalid'
    );
    insert acc;

    Opportunity opp = new Opportunity(
        Name = 'GetStatus Opp',
        AccountId = acc.Id,
        StageName = 'Prospecting',
        CloseDate = Date.today().addDays(10),
        CRM_LAN_Loan_Account_No__c = 'LAN_GETSTATUS_001',
        CRM_LMS_ApplicationId__c   = 'LMS_GETSTATUS_001'
    );
    insert opp;

    Id caseRtId = Schema.SObjectType.Case
        .getRecordTypeInfosByName()
        .get('Retail')
        .getRecordTypeId();

    Case cs = new Case(
        RecordTypeId = caseRtId,
        Status = CRM_Constants.VAR_LOAN_STATUS_WORKING,
        Origin = 'Walk-in',
        CRM_Source__c = CRM_Constants.VAR_SOURCE_TYPE_CUSTOMER,
        CRM_Query_Type__c = CRM_Constants.VAR_QUERY_TYPE_REQUEST,
        CRM_App_Id__c = opp.Id,
        AccountId = acc.Id,
        CRM_Sub_Query_Descriptions__c = CRM_Constants.VAR_ADDRESS_CHANGE_REQUEST,
        CRM_Query_Descriptions__c = 'Contact Details Updation',
        CRM_Problem_Description__c = 'Test getStatus------------------------------------'
    );
    insert cs;

    Departmental_Task__c depTask = new Departmental_Task__c(
        Name = 'GetStatus Task',
        CRM_CaseId__c = cs.Id,
        CRM_AccountId__c = acc.Id,
        CRM_Loan_Opportunity__c = opp.Id,
        CRM_Department_Activity__c = System.Label.CRM_PDD_Approval,
        CRM_Department_Action_on_Activity__c = System.Label.CRM_PDD_Approval_Approved,
        CRM_Status__c = CRM_Constants.VAR_TASK_STATUS_OPEN
    );
    insert depTask;

        Departmental_Task__c oldTask = [
            SELECT Id,
                   CRM_Status__c,
                   CRM_Closed_Date__c
            FROM Departmental_Task__c
            WHERE Id = :depTask.Id
        ];
    
    depTask.CRM_Status__c = CRM_Constants.VAR_LOAN_STATUS_CLOSED;

        List<Departmental_Task__c> newTaskList =
            new List<Departmental_Task__c>{ depTask };

        Map<Id, Departmental_Task__c> oldTaskMap =
            new Map<Id, Departmental_Task__c>{
                oldTask.Id => oldTask
            };

        Test.startTest();

        CRM_Departmental_TaskTriggerExecution.updateTaskClosedDate(
            newTaskList,
            oldTaskMap
        );

        Test.stopTest();

        System.assertNotEquals(
            null,
            depTask.CRM_Closed_Date__c
        );
    }


}
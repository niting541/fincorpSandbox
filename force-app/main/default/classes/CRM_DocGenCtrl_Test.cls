/* 
Author : Rajesh sahu   
Created On :
JIRA US :  
Purpose : 
Dependent Test Class : CRM_DocGenCalloutQueueable, CRM_DocGenCtrl , CRM_UpdateTinyUrlQueueable , CRM_SendEmailSMSCtrl , CRM_SendSmsQueueable
*/
@isTest
private class CRM_DocGenCtrl_Test{
    @testSetup static void setup() {
        Test.setMock(HttpCalloutMock.class, new CRM_CaseDetailsTestMock());
        insert new CRM_GenericC2DPhones__c(CRM_DefaultForeClosureDate__c = system.today());
        
        Account acc = (Account)CRM_TestDataFactory.createSObject('Account',new Map<String,Object>{
            'Description' => 'Test',
                'CRM_Is_Office_Address_Mailing__c' => true,
                'RecordtypeId' => Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName().get('Retail').getRecordTypeId(),
                'PersonBirthdate' => Date.newInstance(2024, 02, 2),
                'Phone' => '9171217832'
                });
        acc.PersonEmail = 'test@gmail.com';
        update acc;
        
        //Get Opportunity record from TestDataFactory class
        Opportunity opp = (Opportunity)CRM_TestDataFactory.createSObject('Opportunity',new Map<String,Object>{
            'AccountId' => acc.Id,
                'CRM_LAN_Loan_Account_No__c' => '1546',
                'CRM_Deal_Id__c' => 'DEAL1234',
                'CRM_Product__c' => 'LPL',
                'CRM_Cancellation_Date__c' => Date.newInstance(2024, 02, 2),
                'CRM_Loan_Closure_Date__c' => Date.newInstance(2024, 02, 2),
                'CRM_Due_Date__c' => Date.newInstance(2024, 02, 2)
                });
        
        Map<String,Case> docCaseMap = new Map<String,Case>{CRM_Constants.VAR_DOC_TYPE_CLOSURE => null,
            CRM_Constants.VAR_DOC_TYPE_REPAYMENT => null,
            CRM_Constants.VAR_DOC_TYPE_FORECLOSURE=> null ,
            CRM_Constants.VAR_DOC_TYPE_TAX_INVOICE=> null,
            CRM_Constants.VAR_DOC_TYPE_CANCEL => null,
            CRM_GenerateDoc_Constants.VAR_DOC_TYPE_PROVISIONAL => null,
            CRM_GenerateDoc_Constants.VAR_DOC_TYPE_FINAL => null,
            CRM_GenerateDoc_Constants.VAR_DOC_TYPE_BALANCECONFIRMATION => null};
                
                
                Case caseRec = (Case)CRM_TestDataFactory.createSObject('Case',new Map<String,Object>{
                    'BusinessHoursId' => '  ',
                        'CRM_Problem_Description__c' => CRM_Constants.VAR_DESCRIPTION_WELCOME_LETTER,
                        'CRM_Sub_Query_Descriptions__c' => CRM_Constants.VAR_DOC_TYPE_WELCOME,
                        'CRM_Query_Descriptions__c' => CRM_Constants.VAR_QUERY_DESCRIPTION_DOCUMENTGENERATION,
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
                        'CRM_End_Date__c' => Date.newInstance(2024, 09, 15),
                        'CRM_Call_Back_No__c' => '9234567890',
                        'CRM_Email_Communication_Language__c' => 'Hindi'
                        });
       
        for(String docType : docCaseMap.keyset()){
            case tempCase = caseRec.clone();  
            tempCase.CRM_Sub_Query_Descriptions__c = docType;
            docCaseMap.put(docType,tempCase);
        }
        insert docCaseMap.values();
        Departmental_Task__c depatTaskRec = (Departmental_Task__c)CRM_TestDataFactory.createSObject('Departmental_Task__c',new Map<String,Object>{
            'CRM_CaseId__c'  => caseRec.Id ,
                'CRM_AccountId__c'  => acc.Id,
                'CRM_Loan_Opportunity__c ' => opp.id,
                'CRM_Department_Activity__c' => CRM_Constants.VAR_ACTIVITY_TYPE_GENERATE_DOCUMENT,
                'CRM_Department_Action_on_Activity__c' => CRM_Constants.VAR_DOC_TYPE_WELCOME,
                'CRM_Status__c' => 'Open',
                'CRM_Mode_of_Delivery__c' => 'Email;SMS'
                });  
        List<Departmental_Task__c> taskList = new List<Departmental_Task__c>();
        for(String docType : docCaseMap.keyset()){
            Departmental_Task__c temptask = depatTaskRec.clone();  
            temptask.CRM_Department_Action_on_Activity__c = docType;
            temptask.CRM_CaseId__c = docCaseMap.get(docType).id;
            taskList.add(temptask);
        }
        insert taskList;
        Account acc2 = (Account)CRM_TestDataFactory.createSObject('Account',new Map<String,Object>{
            'Description' => 'TestAccount2',
                'CRM_Is_Residential_Address_Mailing__c' => true,
                'CRM_Residential_Address_Line_1__c' => 'testing',
                'CRM_Residential_Address_Line_2__c' => 'testing',
                'CRM_Residential_Address_Line_3__c' => 'Testing Address',
                'RecordtypeId' => Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName().get('Retail').getRecordTypeId(),
                'Phone' => '9171217832'
                });

         //Get Opportunity record from TestDataFactory class
        Opportunity opp2 = (Opportunity)CRM_TestDataFactory.createSObject('Opportunity',new Map<String,Object>{
            'AccountId' => acc2.Id,
                'CRM_LAN_Loan_Account_No__c' => '154678',
                'CRM_Deal_Id__c' => 'DEAL1234',
                'CRM_Product__c' => 'LPL',
                'CRM_Cancellation_Date__c' => Date.newInstance(2024, 02, 2),
                'CRM_Loan_Closure_Date__c' => Date.newInstance(2024, 02, 2),
                'CRM_Due_Date__c' => Date.newInstance(2024, 02, 2)
                });
         Case caseRec2 = (Case)CRM_TestDataFactory.createSObject('Case',new Map<String,Object>{
            'BusinessHoursId' => '  ',
                'CRM_Problem_Description__c' => CRM_Constants.VAR_DESCRIPTION_CANCELLATIONLETTER,
                'CRM_Sub_Query_Descriptions__c' => CRM_Constants.VAR_DOC_TYPE_CANCEL,
                'CRM_Query_Descriptions__c' => CRM_Constants.VAR_QUERY_DESCRIPTION_DOCUMENTGENERATION,
                'Status' => CRM_Constants.VAR_LOAN_STATUS_WORKING,
                'CRM_Source__c' => CRM_Constants.VAR_SOURCE_TYPE_CUSTOMER,
                'CRM_Query_Type__c' => CRM_Constants.VAR_QUERY_TYPE_REQUEST,
                'CRM_App_Id__c' => opp2.Id ,
                'AccountId' => acc2.Id,
                'Origin' => 'Email',
                'CRM_Auto_Closure__c' => true,
                'CRM_Resolution_Type__c' => CRM_Constants.VAR_RESOLUTION_TYPE_NONFTR,
                'CRM_Document_Public_Url__c' => 'test.com',
                'CRM_Mode_of_Delivery__c' => 'Email;SMS',
                'CRM_Call_Back_No__c' => '9234567890'
                });

        Departmental_Task__c depatTaskRec2 = (Departmental_Task__c)CRM_TestDataFactory.createSObject('Departmental_Task__c',new Map<String,Object>{
                'CRM_CaseId__c' => caseRec2.Id ,
                'CRM_AccountId__c' => acc2.Id,
                'CRM_Loan_Opportunity__c' => opp2.id,
                'CRM_Department_Activity__c' => CRM_Constants.VAR_ACTIVITY_TYPE_GENERATE_DOCUMENT,
                'CRM_Department_Action_on_Activity__c' => CRM_Constants.VAR_DOC_TYPE_CANCEL,
                'CRM_Status__c' => 'Open',
                'CRM_Mode_of_Delivery__c' => 'Email;SMS'
                });  

        /*Account acc3 = (Account)CRM_TestDataFactory.createSObject('Account',new Map<String,Object>{
            'Description' => 'TestAccount3',
                'CRM_Is_Permanent_Address_Mailing__c' => true,
                'CRM_Permanent_Address_Line_1__c' => 'testing',
                'CRM_Permanent_Address_Line_2__c' => 'testing',
                'CRM_Permanent_Address_Line_3__c' => 'Testing Address',
                'RecordtypeId' => Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName().get('Corporate').getRecordTypeId(),
                'PersonBirthdate' => Date.newInstance(2024, 02, 2),
                'Phone' => '9171217832'
                });

         //Get Opportunity record from TestDataFactory class
        Opportunity opp3 = (Opportunity)CRM_TestDataFactory.createSObject('Opportunity',new Map<String,Object>{
            'AccountId' => acc3.Id,
               'CRM_LAN_Loan_Account_No__c' => '6545354',
                'CRM_Deal_Id__c' => 'DEAL1234',
                'CRM_Product__c' => 'LPL',
                'CRM_Cancellation_Date__c' => Date.newInstance(2024, 02, 2),
                'CRM_Due_Date__c' => Date.newInstance(2024, 02, 2)
                });
         Case caseRec3 = (Case)CRM_TestDataFactory.createSObject('Case',new Map<String,Object>{
            'BusinessHoursId' => '  ',
                'CRM_Problem_Description__c' => CRM_Constants.VAR_DESCRIPTION_CANCELLATIONLETTER,
                'CRM_Sub_Query_Descriptions__c' => CRM_Constants.VAR_DOC_TYPE_CANCEL,
                'CRM_Query_Descriptions__c' => CRM_Constants.VAR_ACTIVITY_TYPE_GENERATE_DOCUMENT,
                'Status' => CRM_Constants.VAR_LOAN_STATUS_WORKING,
                'CRM_Source__c' => CRM_Constants.VAR_SOURCE_TYPE_CUSTOMER,
                'CRM_Query_Type__c' => CRM_Constants.VAR_QUERY_TYPE_REQUEST,
                'CRM_App_Id__c' => opp3.Id ,
                'AccountId' => acc3.Id,
                'Origin' => 'Email',
                'CRM_Auto_Closure__c' => true,
                'CRM_Resolution_Type__c' => CRM_Constants.VAR_RESOLUTION_TYPE_NONFTR,
                'CRM_Document_Public_Url__c' => 'test.com',
                'CRM_Mode_of_Delivery__c' => 'Email;SMS',
                'CRM_Call_Back_No__c' => '1234567890'
                });
        Departmental_Task__c depatTaskRec3 = (Departmental_Task__c)CRM_TestDataFactory.createSObject('Departmental_Task__c',new Map<String,Object>{
                'CRM_CaseId__c' => caseRec3.Id ,
                'CRM_AccountId__c' => acc3.Id,
                'CRM_Loan_Opportunity__c' => opp3.id,
                'CRM_Department_Activity__c' => CRM_Constants.VAR_ACTIVITY_TYPE_GENERATE_DOCUMENT,
                'CRM_Department_Action_on_Activity__c' => CRM_Constants.VAR_DOC_TYPE_CANCEL,
                'CRM_Status__c' => 'Open',
                'CRM_Mode_of_Delivery__c' => 'Email;SMS'
                });  */
        
    }
    @istest
    public static void documentGenerateTest(){ 	
        Test.startTest();
        List <Departmental_Task__c> taskList = [select id,CRM_Status__c,CRM_Loan_Opportunity__r.CRM_Deal_Id__c, CRM_Loan_Opportunity__r.CRM_Cancellation_Date__c,CRM_Loan_Opportunity__r.CRM_Preferred_Language__c from Departmental_Task__c LIMIT 1];
        ID jobID = System.enqueueJob(new CRM_UpdateTinyUrlQueueable(taskList));
        Test.stopTest();
    }
    @istest
    public static void sendEmailSMSTest(){ 	
        Test.startTest();
        List <Departmental_Task__c> taskList = [SELECT Id,CRM_CaseId__r.CreatedDate, CRM_CaseId__r.CRM_App_Id__c,CRM_CaseId__r.Origin,//Added by Akash for email handling with origin as email 
                                              CRM_CaseId__r.CRM_App_Id__r.CRM_LAN_Loan_Account_No__c, CRM_CaseId__r.SuppliedEmail,
                                              CRM_CaseId__r.CRM_Sub_Query_Descriptions__c,CRM_CaseId__r.CRM_Query_Descriptions__c, CRM_CaseId__r.CaseNumber, CRM_CaseId__r.ContactId,CRM_CaseId__r.ContactEmail,
                                              CRM_CaseId__r.CRM_Call_Back_No__c, CRM_Mode_of_Delivery__c, CRM_CaseId__c ,CRM_CaseId__r.CRM_Query_Type__c,CRM_Status__c,CRM_CaseId__r.CRM_Case_Source_Email__c,
                                              CRM_AccountId__r.RecordType.Name,CRM_CaseId__r.CRM_Is_Allow_Email__c,CRM_Loan_Opportunity__r.CRM_Preferred_Language__c from Departmental_Task__c WHERE CRM_CaseId__r.Status !=: CRM_Constants.VAR_CLOSED];
        List <String> idsList = new List <String>();
        for(Departmental_Task__c depObj : taskList){
            depObj.CRM_Status__c = 'Closed'; 
            depObj.CRM_Description__c = 'This is description related to the test class for doc gen1';
            idsList.add(depObj.Id);
        }
        UPDATE taskList;
        CRM_SendEmailSMSCtrl.sendEmailSMS(idsList);
        Test.stopTest();
    }
    static  testmethod void testStart() {
         //Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(500, 'Internal Server Error'));
        Test.startTest();
        Account acc3 = (Account)CRM_TestDataFactory.createSObject('Account',new Map<String,Object>{
            'Description' => 'TestAccount3',
                'CRM_Is_Permanent_Address_Mailing__c' => true,
                'CRM_Permanent_Address_Line_1__c' => 'testing',
                'CRM_Permanent_Address_Line_2__c' => 'testing',
                'CRM_Permanent_Address_Line_3__c' => 'Testing Address',
                'RecordtypeId' => Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName().get('Corporate').getRecordTypeId(),
                'PersonBirthdate' => Date.newInstance(2024, 02, 2),
                'Phone' => '9171217832'
                });
        //insert acc3;

         //Get Opportunity record from TestDataFactory class
        Opportunity opp3 = (Opportunity)CRM_TestDataFactory.createSObject('Opportunity',new Map<String,Object>{
            'AccountId' => acc3.Id,
               'CRM_LAN_Loan_Account_No__c' => '6545354',
                'CRM_Deal_Id__c' => 'DEAL1234',
                'CRM_Product__c' => 'LPL',
                'CRM_Cancellation_Date__c' => Date.newInstance(2024, 02, 2),
                'CRM_Due_Date__c' => Date.newInstance(2024, 02, 2)
                });
        //insert opp3;
         Case caseRec3 = (Case)CRM_TestDataFactory.createSObject('Case',new Map<String,Object>{
            'BusinessHoursId' => '  ',
                'CRM_Problem_Description__c' => CRM_Constants.VAR_DESCRIPTION_CANCELLATIONLETTER,
                'CRM_Sub_Query_Descriptions__c' => CRM_Constants.VAR_DOC_TYPE_CANCEL,
                'CRM_Query_Descriptions__c' => CRM_Constants.VAR_QUERY_DESCRIPTION_DOCUMENTGENERATION,
                'Status' => CRM_Constants.VAR_LOAN_STATUS_WORKING,
                'CRM_Source__c' => CRM_Constants.VAR_SOURCE_TYPE_CUSTOMER,
                'CRM_Query_Type__c' => CRM_Constants.VAR_QUERY_TYPE_REQUEST,
                'CRM_App_Id__c' => opp3.Id ,
                'AccountId' => acc3.Id,
                'Origin' => 'Email',
                'CRM_Auto_Closure__c' => true,
                'CRM_Resolution_Type__c' => CRM_Constants.VAR_RESOLUTION_TYPE_NONFTR,
                'CRM_Document_Public_Url__c' => 'test.com',
                'CRM_Mode_of_Delivery__c' => 'Email;SMS',
                'CRM_Call_Back_No__c' => '1234567890'
                });
        //insert caseRec3;
        Departmental_Task__c depatTaskRec3 = (Departmental_Task__c)CRM_TestDataFactory.createSObject('Departmental_Task__c',new Map<String,Object>{
                'CRM_CaseId__c' => caseRec3.Id ,
                'CRM_AccountId__c' => acc3.Id,
                'CRM_Loan_Opportunity__c' => opp3.id,
                'CRM_Department_Activity__c' => CRM_Constants.VAR_ACTIVITY_TYPE_GENERATE_DOCUMENT,
                'CRM_Department_Action_on_Activity__c' => CRM_Constants.VAR_DOC_TYPE_CANCEL,
                'CRM_Status__c' => 'Open',
                'CRM_Mode_of_Delivery__c' => 'Email;SMS'
                }); 
        
        List <Departmental_Task__c> taskList = [select id,CRM_Status__c,CRM_Loan_Opportunity__r.CRM_Deal_Id__c, CRM_Loan_Opportunity__r.CRM_Cancellation_Date__c,CRM_Loan_Opportunity__r.CRM_Preferred_Language__c from Departmental_Task__c where id =:depatTaskRec3.id LIMIT 1];
        ID jobID = System.enqueueJob(new CRM_UpdateTinyUrlQueueable(taskList));
        //insert depatTaskRec3;
        Test.stopTest();
    }
    
    static testmethod void testForeclosure() {
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(200, '{"status":"success"}'));
        String successResponseJson = '{"status":"OK","response":{"agreementNo":"AG123","installments":"5"}}';
Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(200, successResponseJson));
        Test.startTest();
        Account acc3 = (Account)CRM_TestDataFactory.createSObject('Account',new Map<String,Object>{
            'Description' => 'TestAccount3',
                'CRM_Is_Permanent_Address_Mailing__c' => true,
                'CRM_Permanent_Address_Line_1__c' => 'testing',
                'CRM_Permanent_Address_Line_2__c' => 'testing',
                'CRM_Permanent_Address_Line_3__c' => 'Testing Address',
                'RecordtypeId' => Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName().get('Corporate').getRecordTypeId(),
                'PersonBirthdate' => Date.newInstance(2024, 02, 2),
                'Phone' => '9171217832'
                });
        //insert acc3;

         //Get Opportunity record from TestDataFactory class
        Opportunity opp3 = (Opportunity)CRM_TestDataFactory.createSObject('Opportunity',new Map<String,Object>{
            'AccountId' => acc3.Id,
               'CRM_LAN_Loan_Account_No__c' => '6545354',
                'CRM_Deal_Id__c' => 'DEAL1234',
                'CRM_Product__c' => 'LPL',
                'CRM_Cancellation_Date__c' => Date.newInstance(2024, 02, 2),
                'CRM_Due_Date__c' => Date.newInstance(2024, 02, 2)
                });
        //insert opp3;
         Case caseRec3 = (Case)CRM_TestDataFactory.createSObject('Case',new Map<String,Object>{
            'BusinessHoursId' => '  ',
                'CRM_Problem_Description__c' => CRM_Constants.VAR_DESCRIPTION_CANCELLATIONLETTER,
                'CRM_Sub_Query_Descriptions__c' => 'Fore Closure Statement',
                'CRM_Query_Descriptions__c' => CRM_Constants.VAR_QUERY_DESCRIPTION_DOCUMENTGENERATION,
                'Status' => CRM_Constants.VAR_LOAN_STATUS_WORKING,
                'CRM_Source__c' => CRM_Constants.VAR_SOURCE_TYPE_CUSTOMER,
                'CRM_Query_Type__c' => CRM_Constants.VAR_QUERY_TYPE_REQUEST,
                'CRM_App_Id__c' => opp3.Id ,
                'AccountId' => acc3.Id,
                'Origin' => 'Email',
                'CRM_Auto_Closure__c' => true,
                'CRM_Resolution_Type__c' => CRM_Constants.VAR_RESOLUTION_TYPE_NONFTR,
                'CRM_Document_Public_Url__c' => 'test.com',
                'CRM_Mode_of_Delivery__c' => 'Email;SMS',
                'CRM_Call_Back_No__c' => '1234567890'
                });
        //insert caseRec3;
        Departmental_Task__c depatTaskRec3 = (Departmental_Task__c)CRM_TestDataFactory.createSObject('Departmental_Task__c',new Map<String,Object>{
                'CRM_CaseId__c' => caseRec3.Id ,
                'CRM_AccountId__c' => acc3.Id,
                'CRM_Loan_Opportunity__c' => opp3.id,
                'CRM_Department_Activity__c' => CRM_Constants.VAR_ACTIVITY_TYPE_GENERATE_DOCUMENT,
                'CRM_Department_Action_on_Activity__c' => CRM_Constants.VAR_DOC_TYPE_Foreclosure,
                'CRM_Status__c' => 'Open',
                'CRM_Mode_of_Delivery__c' => 'Email;SMS'
                }); 
        List <Departmental_Task__c> taskList = [select id,CRM_Status__c,CRM_Loan_Opportunity__r.CRM_Deal_Id__c, CRM_Loan_Opportunity__r.CRM_Cancellation_Date__c,CRM_Loan_Opportunity__r.CRM_Preferred_Language__c from Departmental_Task__c where id =:depatTaskRec3.id LIMIT 1];
        ID jobID = System.enqueueJob(new CRM_UpdateTinyUrlQueueable(taskList));
        
        Test.stopTest();
    }
    static testmethod void testProvesional() {
       Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(200, '{"status":"success"}'));
        String successResponseJson = '{"status":"OK","response":{"agreementNo":"AG123","installments":"5"}}';
Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(200, successResponseJson));
        Test.startTest();
        Account acc3 = (Account)CRM_TestDataFactory.createSObject('Account',new Map<String,Object>{
            'Description' => 'TestAccount3',
                'CRM_Is_Permanent_Address_Mailing__c' => true,
                'CRM_Permanent_Address_Line_1__c' => 'testing',
                'CRM_Permanent_Address_Line_2__c' => 'testing',
                'CRM_Permanent_Address_Line_3__c' => 'Testing Address',
                'RecordtypeId' => Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName().get('Corporate').getRecordTypeId(),
                'PersonBirthdate' => Date.newInstance(2024, 02, 2),
                'Phone' => '9171217832'
                });
        //insert acc3;

         //Get Opportunity record from TestDataFactory class
        Opportunity opp3 = (Opportunity)CRM_TestDataFactory.createSObject('Opportunity',new Map<String,Object>{
            'AccountId' => acc3.Id,
               'CRM_LAN_Loan_Account_No__c' => '6545354',
                'CRM_Deal_Id__c' => 'DEAL1234',
                'CRM_Product__c' => 'LPL',
                'CRM_Cancellation_Date__c' => Date.newInstance(2024, 02, 2),
                'CRM_Due_Date__c' => Date.newInstance(2024, 02, 2)
                });
        //insert opp3;
         Case caseRec3 = (Case)CRM_TestDataFactory.createSObject('Case',new Map<String,Object>{
            'BusinessHoursId' => '  ',
                'CRM_Problem_Description__c' => CRM_Constants.VAR_DESCRIPTION_CANCELLATIONLETTER,
                'CRM_Sub_Query_Descriptions__c' => 'Provisional Interest Certificate',
                'CRM_Query_Descriptions__c' => CRM_Constants.VAR_QUERY_DESCRIPTION_DOCUMENTGENERATION,
                'Status' => CRM_Constants.VAR_LOAN_STATUS_WORKING,
                'CRM_Source__c' => CRM_Constants.VAR_SOURCE_TYPE_CUSTOMER,
                'CRM_Query_Type__c' => CRM_Constants.VAR_QUERY_TYPE_REQUEST,
                'CRM_App_Id__c' => opp3.Id ,
                'AccountId' => acc3.Id,
                'Origin' => 'Email',
                'CRM_Auto_Closure__c' => true,
                'CRM_Resolution_Type__c' => CRM_Constants.VAR_RESOLUTION_TYPE_NONFTR,
                'CRM_Document_Public_Url__c' => 'test.com',
                'CRM_Mode_of_Delivery__c' => 'Email;SMS',
                'CRM_Call_Back_No__c' => '1234567890'
                });
        //insert caseRec3;
        Departmental_Task__c depatTaskRec3 = (Departmental_Task__c)CRM_TestDataFactory.createSObject('Departmental_Task__c',new Map<String,Object>{
                'CRM_CaseId__c' => caseRec3.Id ,
                'CRM_AccountId__c' => acc3.Id,
                'CRM_Loan_Opportunity__c' => opp3.id,
                'CRM_Department_Activity__c' => CRM_Constants.VAR_ACTIVITY_TYPE_GENERATE_DOCUMENT,
                'CRM_Department_Action_on_Activity__c' => 'Provisional Interest Certificate',
                'CRM_Status__c' => 'Open',
                'CRM_Mode_of_Delivery__c' => 'Email;SMS'
                }); 
        List <Departmental_Task__c> taskList = [select id,CRM_Status__c,CRM_Loan_Opportunity__r.CRM_Deal_Id__c, CRM_Loan_Opportunity__r.CRM_Cancellation_Date__c,CRM_Loan_Opportunity__r.CRM_Preferred_Language__c from Departmental_Task__c where id =:depatTaskRec3.id LIMIT 1];
        ID jobID = System.enqueueJob(new CRM_UpdateTinyUrlQueueable(taskList));
        
        Test.stopTest();
    }
 
    
    private class MockHttpResponseGenerator implements HttpCalloutMock {
        private Integer statusCode;
        private String responseBody;
        
        MockHttpResponseGenerator(Integer statusCode, String responseBody) {
            this.statusCode = statusCode;
            this.responseBody = responseBody;
        }
        
        public HttpResponse respond(HttpRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(statusCode);
            res.setBody(responseBody);
            return res;
        }
    }
   
}
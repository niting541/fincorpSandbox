/* 
Author : Rajesh sahu   
Created On : 05/07/2023
JIRA US : 
Purpose : 
Dependent Test Class : CRM_UpdateTinyUrlQueueable
*/
@isTest
public class CRM_UpdateTinyUrlQueueable_Test {
    @testSetup static void setup() {
        Test.setMock(HttpCalloutMock.class, new CRM_CaseDetailsTestMock());
        insert new CRM_GenericC2DPhones__c(CRM_DefaultForeClosureDate__c = system.today());

        Account acc = (Account) CRM_TestDataFactory.createSObject('Account', new Map < String, Object > {
            'Description' => 'Test',
            'CRM_Is_Office_Address_Mailing__c' => true,
            'RecordtypeId' => Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName().get('Retail').getRecordTypeId()
        });
        acc.PersonEmail = 'test@gmail.com';
        update acc;
        //Get Opportunity record from TestDataFactory class
        Opportunity opp = (Opportunity) CRM_TestDataFactory.createSObject('Opportunity', new Map < String, Object > {
            'AccountId' => acc.Id,
            'CRM_LAN_Loan_Account_No__c' => '1546',
            'CRM_Product__c' => 'LPL',
            'CRM_Due_Date__c' => Date.newInstance(2024, 02, 2)

        });
        Map < String, Case > docCaseMap = new Map < String, Case > {
            CRM_Constants.VAR_DOC_TYPE_CLOSURE => null,
            CRM_Constants.VAR_DOC_TYPE_REPAYMENT => null,
            CRM_Constants.VAR_DOC_TYPE_FORECLOSURE => null,
            CRM_Constants.VAR_DOC_TYPE_Tax_Invoice => null
        };

        Case caseRec = (Case) CRM_TestDataFactory.createSObject('Case', new Map < String, Object > {
            'BusinessHoursId' => '  ',
            'CRM_Problem_Description__c' => CRM_Constants.VAR_DESCRIPTION_WELCOME_LETTER,
            'CRM_Sub_Query_Descriptions__c' => CRM_Constants.VAR_DOC_TYPE_WELCOME,
            'CRM_Query_Descriptions__c' => CRM_Constants.VAR_QUERY_DESCRIPTION_DOCUMENTGENERATION,
            'Status' => CRM_Constants.VAR_LOAN_STATUS_WORKING,
            'CRM_Source__c' => CRM_Constants.VAR_SOURCE_TYPE_CUSTOMER,
            'CRM_Query_Type__c' => CRM_Constants.VAR_QUERY_TYPE_REQUEST,
            'Origin' => 'GenAI',
            'CRM_App_Id__c' => opp.Id,
            'AccountId' => acc.Id,
            'CRM_Auto_Closure__c' => true,
            'CRM_Resolution_Type__c' => CRM_Constants.VAR_RESOLUTION_TYPE_NONFTR,
            'CRM_Document_Public_Url__c' => 'test.com',
            'CRM_Mode_of_Delivery__c' => 'Email;SMS',
            'CRM_Call_Back_No__c' => '9234567890'
        });
        /*Case caseRec1 = (Case) CRM_TestDataFactory.createSObject('Case', new Map < String, Object > {
            'BusinessHoursId' => '  ',
            'CRM_Problem_Description__c' => 'TestingTestingTestingTestingTestingTesting',
            'CRM_Sub_Query_Descriptions__c' => 'Repayment Schedule',
            'CRM_Query_Descriptions__c' => CRM_Constants.VAR_ACTIVITY_TYPE_GENERATE_DOCUMENT,
            'Status' => CRM_Constants.VAR_LOAN_STATUS_WORKING,
            'Origin' => 'GenAI',
            'CRM_Source__c' => CRM_Constants.VAR_SOURCE_TYPE_CUSTOMER,
            'CRM_Query_Type__c' => CRM_Constants.VAR_QUERY_TYPE_REQUEST,
            'CRM_App_Id__c' => opp.Id,
            'AccountId' => acc.Id,
            'CRM_Auto_Closure__c' => true,
            'CRM_Resolution_Type__c' => CRM_Constants.VAR_RESOLUTION_TYPE_NONFTR,
            'CRM_Document_Public_Url__c' => 'test.com',
            'CRM_Mode_of_Delivery__c' => 'SMS'
        });*/
        for (String docType: docCaseMap.keyset()) {
            case tempCase = caseRec.clone();
            tempCase.CRM_Sub_Query_Descriptions__c = docType;
            docCaseMap.put(docType, tempCase);
        }
        insert docCaseMap.values();
        Departmental_Task__c depatTaskRec = (Departmental_Task__c) CRM_TestDataFactory.createSObject('Departmental_Task__c', new Map < String, Object > {
            'CRM_CaseId__c' => caseRec.Id,
            'CRM_AccountId__c' => acc.Id,
            'CRM_Loan_Opportunity__c ' => opp.id,
            'CRM_Department_Activity__c' => CRM_Constants.VAR_ACTIVITY_TYPE_GENERATE_DOCUMENT,
            'CRM_Department_Action_on_Activity__c' => CRM_Constants.VAR_DOC_TYPE_WELCOME,
            'CRM_Status__c' => 'Open',
            'CRM_Mode_of_Delivery__c' => 'Email;SMS'
        });
        List < Departmental_Task__c > taskList = new List < Departmental_Task__c > ();
        for (String docType: docCaseMap.keyset()) {
            Departmental_Task__c temptask = depatTaskRec.clone();
            temptask.CRM_Department_Action_on_Activity__c = docType;
            temptask.CRM_CaseId__c = docCaseMap.get(docType).id;
            taskList.add(temptask);
        }
        insert taskList;
    }
    static testmethod void tinyURLCheckMethod() {
        Test.setMock(HttpCalloutMock.class, new CRM_CaseDetailsTestMock());
        List < Departmental_Task__c > taskList = [SELECT Id, CRM_CaseId__r.ContactEmail,CRM_Loan_Opportunity__r.CRM_Preferred_Language__c FROM Departmental_Task__c];
        Test.startTest();
        ID jobID = System.enqueueJob(new CRM_UpdateTinyUrlQueueable(taskList, taskList, taskList.size(), new List <
            case > (), new List < CRM_Integration_Log__c > ()));
        Test.stopTest();
    }
    static testmethod void testQueueableConstructor() {
        List<Departmental_Task__c> depTasks = [
            SELECT Id, CRM_CaseId__c, CRM_Status__c,CRM_Loan_Opportunity__r.CRM_Preferred_Language__c
            FROM Departmental_Task__c
        ];
        Test.startTest();
        CRM_UpdateTinyUrlQueueable job = new CRM_UpdateTinyUrlQueueable(depTasks);
        System.enqueueJob(job);
        Test.stopTest();
    }
    static testmethod void testdocumentToGenAI(){
        List<Departmental_Task__c> depTasks = [
            SELECT Id, CRM_CaseId__c, CRM_Status__c
            FROM Departmental_Task__c
        ];
        String tinyUrl = 'https://tinyurl.com/27bwl8mz';
        Test.startTest();
       	CRM_UpdateTinyUrlQueueable.documentToGenAI(depTasks[0].CRM_CaseId__c,tinyUrl);
        Test.stopTest();
    }

}
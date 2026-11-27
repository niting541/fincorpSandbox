/* 
Author : Ritesh Jaiswal    
Created On :21 May 2023
Purpose : To hit the Litmus API on the basis of Status
Dependent : 
*/
@isTest
public class CRM_LitmusScenario_Test {
    
    @testSetup static void setup(){
    	Test.setMock(HttpCalloutMock.class, new CRM_CaseDetailsTestMock());
    	Account acc = (Account) CRM_TestDataFactory.createSObject('Account', new Map < String, Object > {
            'Description' => 'Test',
            'CRM_Is_Office_Address_Mailing__c' => true
        });
        Contact cont = (Contact) CRM_TestDataFactory.createSObject('Contact', new Map < String, Object > {
            'AccountId' => acc.Id,
            'Phone' => '9872346754'
        });
        //Get Opportunity record from TestDataFactory class
        Opportunity opp = (Opportunity) CRM_TestDataFactory.createSObject('Opportunity', new Map < String, Object > {
            'AccountId' => acc.Id,
            'CRM_LAN_Loan_Account_No__c' => '1546'
        });
        Case caseRec = new Case();
        caseRec.Subject = 'Om Test';
        caseRec.AccountId = acc.Id;
        caseRec.ContactId = cont.Id;
        caseRec.Status = 'New';
        caseRec.Priority = 'Medium';
        caseRec.Origin = 'Email';
        caseRec.CRM_Survey_Status__c = 'Initiated';
        caseRec.CRM_Call_Back_No__c = '9872346754';
        insert caseRec;
        caseRec.Priority = 'High';
        caseRec.Status = 'Closed';
        Update caserec;
        EmailMessage emailRec = (EmailMessage) CRM_TestDataFactory.createSObject('EmailMessage', new Map < String, Object > {
            'Subject' => 'Case via Email complain',
            'TextBody' => 'New complain',
            'ParentId' => caseRec.Id
        });
        Departmental_Task__c depatTaskRec = (Departmental_Task__c) CRM_TestDataFactory.createSObject('Departmental_Task__c', new Map < String, Object > {
            'CRM_CaseId__c' => caseRec.Id,
            'CRM_AccountId__c' => acc.Id,
            'CRM_Integration_Status__c' => 'Success'
        });
        depatTaskRec.CRM_Status__c = 'Open';
        Update depatTaskRec;
        Delete depatTaskRec;
    }
    static testmethod void testScenarioforLitmusSuccess(){
        Test.setMock(HttpCalloutMock.class, new CRM_CaseDetailsTestMock());
        Test.startTest();
        	Database.executeBatch(new CRM_LitmusIntegrationExceution());
        Test.stopTest();
    }
    
    static testmethod void testScenarioforLitmusFailure(){
        Test.startTest();
        	Database.executeBatch(new CRM_LitmusIntegrationExceution());
        Test.stopTest();
    }
    static testMethod void deactivateUsers(){
    	Test.startTest();  
        	new CRM_DeactivateUsers().execute(null);
        Test.stopTest();
    }
}
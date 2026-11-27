/* 
Author : Rajesh sahu   
Created On : 05/07/2023
JIRA US : 
Purpose : 
Dependent Test Class : CRM_CalloutQueueable
*/
@isTest
public class CRM_CalloutQueueable_Test {
    @testSetup static void setup() {
       Account acc = (Account)CRM_TestDataFactory.createSObject('Account',new Map<String,Object>{
            'Description' => 'Test',
                'CRM_Is_Office_Address_Mailing__c' => true
                });
        
        //Get Opportunity record from TestDataFactory class
        Opportunity opp = (Opportunity)CRM_TestDataFactory.createSObject('Opportunity',new Map<String,Object>{
            'AccountId' => acc.Id,
                'CRM_LAN_Loan_Account_No__c' => '1546'
                });
        
        Case caseRec = new Case();
        caseRec.Subject = 'Om Test';
        caseRec.AccountId = acc.Id;
        caseRec.Status ='New';
        caseRec.Priority = 'Medium';
        caseRec.Origin = 'Email';
        insert caseRec;
        caseRec.Priority='High';
        update caserec;
      
       Departmental_Task__c depatTaskRec = (Departmental_Task__c)CRM_TestDataFactory.createSObject('Departmental_Task__c',new Map<String,Object>{
                'CRM_CaseId__c'  => caseRec.Id ,
                'CRM_AccountId__c'  =>acc.Id,
                'CRM_Integration_Status__c'  => 'Success',
                'CRM_Department_Activity__c' => System.Label.CRM_PDD_Approval
                });  
        
                    
    }
    static  testmethod void DepartmentTaskQueueableCallout(){ 	
        List<Departmental_Task__c> taskList =  [SELECT Id FROM Departmental_Task__c];
        for(Departmental_Task__c depatTaskRec: taskList){
            depatTaskRec.CRM_Status__c='Open';
            depatTaskRec.CRM_Department_Action_on_Activity__c = System.Label.CRM_PDD_Approval_Approved;
        }
        update taskList;
        Test.startTest();
        	ID jobID = System.enqueueJob(new CRM_CalloutQueueable(new set<Id>{taskList[0].Id}));
        Test.stopTest();
    }
}
/* 
Author : Ritesh Jaiswal    
Created On :
JIRA US : 
Purpose : 
Dependent Test Class : 
*/
@isTest
public class CRM_EmailCaseandDepartmentalFlow_Test
{
    static  testmethod void forCaseAndEmailExecution()
    {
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
      
      EmailMessage emailRec = (EmailMessage)CRM_TestDataFactory.createSObject('EmailMessage',new Map<String,Object>{
                'Subject'  => 'Case via Email complain',
                'TextBody'  =>'New complain',
                'ParentId'  => caseRec.Id                
                });  
        
       Departmental_Task__c depatTaskRec = (Departmental_Task__c)CRM_TestDataFactory.createSObject('Departmental_Task__c',new Map<String,Object>{
                'CRM_CaseId__c'  => caseRec.Id ,
                'CRM_AccountId__c'  =>acc.Id,
                'CRM_Integration_Status__c'  => 'Success'           
                });  
        
        depatTaskRec.CRM_Status__c='Open';
        update depatTaskRec;
        delete depatTaskRec;
        
        
    }
    
        static  testmethod void FieldSetControllerTestMethod()
    {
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
      
      EmailMessage emailRec = (EmailMessage)CRM_TestDataFactory.createSObject('EmailMessage',new Map<String,Object>{
                'Subject'  => 'Case via Email complain',
                'TextBody'  =>'New complain',
                'ParentId'  => caseRec.Id                
                });  
        
       Departmental_Task__c depatTaskRec = (Departmental_Task__c)CRM_TestDataFactory.createSObject('Departmental_Task__c',new Map<String,Object>{
                'CRM_CaseId__c'  => caseRec.Id ,
                'CRM_AccountId__c'  =>acc.Id,
                'CRM_Integration_Status__c'  => 'Success'           
                });  
        
        depatTaskRec.CRM_Status__c='Open';
        update depatTaskRec;
        delete depatTaskRec;
        
        
    }
}
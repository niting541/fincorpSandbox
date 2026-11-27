@istest
public class CRM_WorkOrder_Helper_Test{
    static  testmethod void addressUpdateTest(){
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
                'CRM_Status__c' => 'open',
                'CRM_Description__c' => 'test descrption test descrption test descrption test descrption ',
                'CRM_Integration_Status__c'  => 'Success', 
                 'CRM_Department_Activity__c'  => System.Label.CRM_Address_Approve_Change,    
                'CRM_Department_Action_on_Activity__c' => 'Address Not Approved'
                });   
        
        Departmental_Task__c updAddress = [select id ,CRM_AccountId__r.CRM_Current_Address_LMS_Id__c,CRM_CaseId__r.CRM_Address_Line_1__c,
                                           CRM_CaseId__r.CRM_Address_Line_2__c,CRM_CaseId__r.CRM_Address_Line_3__c,CRM_CaseId__r.CRM_Address_Line_4__c,
                                           CRM_Loan_Opportunity__r.CRM_LMS_ApplicationId__c,CRM_CaseId__r.CRM_Address_Mailing_Type__c,
                                           CRM_CaseId__r.CRM_City__c,CRM_CaseId__r.CRM_Country__c,CRM_AccountId__r.CRM_Customer_ID__c,CRM_CaseId__r.CRM_Address_State__c,CRM_CaseId__r.CRM_PIN_Code__c,
                                           CRM_Department_Action_on_Activity__c,CRM_Department_Activity__c from Departmental_Task__c where id=:depatTaskRec.id];       
        updAddress.CRM_Department_Action_on_Activity__c= System.Label.CRM_WorkOrder_Address;
        update updAddress; 
        Map<Id,Departmental_Task__c> oldMapRecord = new Map<Id,Departmental_Task__c>{depatTaskRec.Id=>depatTaskRec};
            CRM_WorkOrder_Helper.handleAddressUpdate(new List<Departmental_Task__c>{updAddress},oldMapRecord);
    }
}
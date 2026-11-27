/* 
Author : Rajesh sahu   
Created On :
JIRA US : 
Purpose : 
Dependent Test Class : CRM_DocGenSOACalloutQueueable
*/
@isTest
public class CRM_DocGenSOACalloutQueueable_Test{
    static  testmethod void DocGenSOACalloutQueueableTest(){ 	
        Test.setMock(HttpCalloutMock.class, new CRM_CaseDetailsTestMock());
        
        Account acc = (Account)CRM_TestDataFactory.createSObject('Account',new Map<String,Object>{
            'Description' => 'Test',
                'CRM_Is_Office_Address_Mailing__c' => true,
                'RecordtypeId' => Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName().get('Retail').getRecordTypeId()
                });
        acc.PersonEmail='test@gmail.com';
        update acc;
        //Get Opportunity record from TestDataFactory class
        Opportunity opp = (Opportunity)CRM_TestDataFactory.createSObject('Opportunity',new Map<String,Object>{
            'AccountId' => acc.Id,
                'CRM_LAN_Loan_Account_No__c' => '1546',
                'CRM_Product__c' => 'TWL'
                });
        
                Case caseRec = (Case)CRM_TestDataFactory.createSObject('Case',new Map<String,Object>{
                    'BusinessHoursId' => '  ',
                        'CRM_Problem_Description__c' => CRM_Constants.VAR_DESCRIPTION_WELCOME_LETTER,
                        'CRM_Sub_Query_Descriptions__c' => CRM_Constants.VAR_DOC_TYPE_STATEMENTOFACCOUNT,
                        'CRM_Query_Descriptions__c' => CRM_Constants.VAR_QUERY_DESCRIPTION_DOCUMENTGENERATION,
                        'Status' => CRM_Constants.VAR_LOAN_STATUS_WORKING,
                        'CRM_Source__c' => CRM_Constants.VAR_SOURCE_TYPE_CUSTOMER,
                        'CRM_Query_Type__c' => CRM_Constants.VAR_QUERY_TYPE_REQUEST,
                        'CRM_App_Id__c' => opp.Id ,
                        'AccountId' => acc.Id,
                        'CRM_Auto_Closure__c' => true,
                        'CRM_Resolution_Type__c' => CRM_Constants.VAR_RESOLUTION_TYPE_NONFTR,
                        'CRM_Document_Public_Url__c'=>'test.com',
                        'CRM_Mode_of_Delivery__c'=>'Email;SMS',
                        'CRM_Call_Back_No__c'=>'1234567890'
                        });
        Departmental_Task__c depatTaskRec = (Departmental_Task__c)CRM_TestDataFactory.createSObject('Departmental_Task__c',new Map<String,Object>{
            'CRM_CaseId__c'  => caseRec.Id ,
                'CRM_AccountId__c'  =>acc.Id,
                'CRM_Loan_Opportunity__c ' => opp.id,
                'CRM_Department_Activity__c' =>  CRM_Constants.VAR_ACTIVITY_TYPE_GENERATE_DOCUMENT,
                'CRM_Department_Action_on_Activity__c' =>  CRM_Constants.VAR_DOC_TYPE_STATEMENTOFACCOUNT,
                'CRM_Status__c'=>'Open',
                'CRM_Mode_of_Delivery__c'=>'Email;SMS'
                });  
    }
}
@isTest
public class CRM_RetryBatch_Test {
    
    static  testmethod void RetryBatchTest()
    {
        Account acc = (Account)CRM_TestDataFactory.createSObject('Account',new Map<String,Object>{
            'Description' => 'Test',
                'CRM_Is_Office_Address_Mailing__c' => true
                });
        
        //Get Opportunity record from TestDataFactory class
        Opportunity opp = (Opportunity)CRM_TestDataFactory.createSObject('Opportunity',new Map<String,Object>{
            'AccountId' => acc.Id,
                'CRM_LAN_Loan_Account_No__c' => '1546',
                 'CRM_Due_Date__c' => Date.newInstance(2024, 02, 2)
                });
        
        Case caseRec = new Case();
        caseRec.Subject = 'Om Test';
        caseRec.AccountId = acc.Id;
        caseRec.Status ='New';
        caseRec.Priority = 'Medium';
        caseRec.Origin = 'Email';
        insert caseRec;
        
      
        Departmental_Task__c depatTaskRec = (Departmental_Task__c)CRM_TestDataFactory.createSObject('Departmental_Task__c',new Map<String,Object>{
                'CRM_CaseId__c'  => caseRec.Id ,
                'CRM_AccountId__c'  =>acc.Id,
                'CRM_Status__c' => 'System Failure',
                'CRM_Description__c' => 'test descrption test descrption test descrption test descrption ',
                'CRM_Integration_Status__c'  => 'Success', 
                'CRM_Department_Activity__c'  => 'Address Approve Change',    
                'CRM_Department_Action_on_Activity__c' => 'Welcome Letter',
                'No_of_Callout__c' => 2.0
                });  
        
     Case caseRec1 = (Case)CRM_TestDataFactory.createSObject('Case',new Map<String,Object>{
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
                        'CRM_Call_Back_No__c'=>'9123456789'
                        });
        Departmental_Task__c depatTaskRec1 = (Departmental_Task__c)CRM_TestDataFactory.createSObject('Departmental_Task__c',new Map<String,Object>{
            'CRM_CaseId__c'  => caseRec1.Id ,
                'CRM_AccountId__c'  =>acc.Id,
                'CRM_Loan_Opportunity__c ' => opp.id,
                'CRM_Department_Activity__c' =>  CRM_Constants.VAR_ACTIVITY_TYPE_GENERATE_DOCUMENT,
                'CRM_Department_Action_on_Activity__c' =>  CRM_Constants.VAR_DOC_TYPE_STATEMENTOFACCOUNT,
                'CRM_Status__c' => 'System Failure',
                'CRM_Mode_of_Delivery__c'=>'Email;SMS'
                });  
        
          Test.startTest();
        CRM_RetryBatch obj = new CRM_RetryBatch();
        CRM_RetryBatchSchedule schCls = new CRM_RetryBatchSchedule();
        String sch = '0 0 23 * * ?'; 
        system.schedule('Test schCls Check', sch, schCls); 
        DataBase.executeBatch(obj);
        Test.stopTest();
        
     /*   Departmental_Task__c updAddress = [select id ,CRM_Department_Action_on_Activity__c,CRM_Department_Activity__c from Departmental_Task__c where id=:depatTaskRec.id];       
        updAddress.CRM_Department_Action_on_Activity__c='Approved';
        updAddress.CRM_Department_Activity__c='Address Approve Change';
        update updAddress; */ 
    }
     @isTest
    static void testGenerateBCLDocument() {
        
        Account acc = (Account)CRM_TestDataFactory.createSObject('Account',new Map<String,Object>{
            'Description' => 'Test',
                'CRM_Is_Office_Address_Mailing__c' => true
                });
        
        //Get Opportunity record from TestDataFactory class
        Opportunity opp = (Opportunity)CRM_TestDataFactory.createSObject('Opportunity',new Map<String,Object>{
            'AccountId' => acc.Id,
                'CRM_LAN_Loan_Account_No__c' => '1546',
                 'CRM_Due_Date__c' => Date.newInstance(2024, 02, 2)
                });
        CRM_Utility.generateBCLDocumentWrapper wrapper = new CRM_Utility.generateBCLDocumentWrapper();
        wrapper.documentName = System.Label.CRM_GenerateBalanceConfirmationLetter_Page; 
        wrapper.apiResponse = 'Test API Response';
        wrapper.endDate = Date.today().addDays(10);
        wrapper.customerName = 'John Doe';
        wrapper.LoanId = opp.id; // Sample Loan ID

        Test.startTest();
        Blob result = CRM_Utility.generateBCLDocument(wrapper); 
        Test.stopTest();
    }


}
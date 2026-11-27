@isTest
public class CRM_GenerateRePaymentScheduleCtrl_Test {

      static  testmethod void withTask()
    {
         Account acc = (Account)CRM_TestDataFactory.createSObject('Account',new Map<String,Object>{
            'Description' => 'Test',
            'CRM_Is_Office_Address_Mailing__c' => true
        });
         Contact con = (Contact)CRM_TestDataFactory.createSObject('Contact',new Map<String,Object>{
            'Email' => 'Test@test.com',
            'FirstName' => 'Test',
            'LastName' => 'Test',
            'Phone' => '9811223344',
            'AccountId'=> acc.id
        });
        //Get Opportunity record from TestDataFactory class
        Opportunity opp = (Opportunity)CRM_TestDataFactory.createSObject('Opportunity',new Map<String,Object>{
            'AccountId' => acc.Id,
            'CRM_LMS_ApplicationId__c' => '1546',
            'CRM_Product__c' => 'UCL'
        });
        Departmental_Task__c task = (Departmental_Task__c)CRM_TestDataFactory.createSObject('Departmental_Task__c',new Map<String,Object>{
            'CRM_Status__c' => 'Open',
            'CRM_Description__c' => 'Test',
            'CRM_Description__c' => 'TEST TEST TEST TEST TESTESTESTESTSTSTSTSE fgfgfdgfdgfdgfdgfdgfdgdfgdfgdfgdfgfdgfdg'
        });
      
     //   'taskID';
        PageReference pageRef = Page.CRM_GenerateRePaymentSchedule; // Add your VF page Name here
        pageRef.getParameters().put('taskId', String.valueOf(task.Id));
        Test.setCurrentPage(pageRef);
        CRM_GenerateRePaymentScheduleCtrl ob= new CRM_GenerateRePaymentScheduleCtrl();
        ob.callAPI();  
    }
    
    static  testmethod void withoutTask()
    {
         Account acc = (Account)CRM_TestDataFactory.createSObject('Account',new Map<String,Object>{
            'Description' => 'Test',
            'CRM_Is_Office_Address_Mailing__c' => true
        });
        
         Contact con = (Contact)CRM_TestDataFactory.createSObject('Contact',new Map<String,Object>{
            'Email' => 'Test@test.com',
            'FirstName' => 'Test',
            'LastName' => 'Test',
            'Phone' => '9811223344',
            'AccountId'=> acc.id
        });
        //Get Opportunity record from TestDataFactory class
        Opportunity opp = (Opportunity)CRM_TestDataFactory.createSObject('Opportunity',new Map<String,Object>{
            'AccountId' => acc.Id,
            'CRM_LMS_ApplicationId__c' => '1546',
            'CRM_Product__c' => 'UCL'
        });

        PageReference pageRef = Page.CRM_GenerateRePaymentSchedule; // Add your VF page Name here
        pageRef.getParameters().put('LoanId', String.valueOf(opp.Id));
        Test.setCurrentPage(pageRef);
        CRM_GenerateRePaymentScheduleCtrl ob= new CRM_GenerateRePaymentScheduleCtrl();
        ob.callAPI();
      
    } 
    
     static  testmethod void oDProductwithTask()
    {
         Account acc = (Account)CRM_TestDataFactory.createSObject('Account',new Map<String,Object>{
            'Description' => 'Test',
            'CRM_Is_Office_Address_Mailing__c' => true,
            'CRM_Customer_ID__c' => '75658748'
        });
         Contact con = (Contact)CRM_TestDataFactory.createSObject('Contact',new Map<String,Object>{
            'Email' => 'Test@test.com',
            'FirstName' => 'Test',
            'LastName' => 'Test',
            'Phone' => '9811223344',
            'AccountId'=> acc.id
        });
        //Get Opportunity record from TestDataFactory class
        Opportunity opp = (Opportunity)CRM_TestDataFactory.createSObject('Opportunity',new Map<String,Object>{
            'AccountId' => acc.Id,
            'CRM_LMS_ApplicationId__c' => '1546',
            'CRM_Product__c' => 'LOC'
        });
        Case cas = (Case)CRM_TestDataFactory.createSObject('Case',new Map<String,Object>{
            'BusinessHoursId' => '  ',
                'CRM_App_Id__c' => opp.Id ,
                 'AccountId' => acc.Id,
                'CRM_Problem_Description__c' => 'Test case nnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnn',
                'CRM_Sub_Query_Descriptions__c' => 'Address Change Request',
                'CRM_Query_Descriptions__c' => 'Contact Details Updation',
                'CRM_Source__c' => CRM_Constants.VAR_SOURCE_TYPE_CUSTOMER
                });
        Departmental_Task__c task = (Departmental_Task__c)CRM_TestDataFactory.createSObject('Departmental_Task__c',new Map<String,Object>{
            'CRM_Status__c' => 'Open',
            'CRM_Description__c' => 'Test',
            'CRM_AccountId__c' => acc.Id,
            'CRM_CaseId__c' => cas.Id,
            'CRM_Description__c' => 'TEST TEST TEST TEST TESTESTESTESTSTSTSTSE fgfgfdgfdgfdgfdgfdgfdgdfgdfgdfgdfgfdgfdg'
        });
      
     //   'taskID';
        PageReference pageRef = Page.CRM_GenerateRePaymentSchedule; // Add your VF page Name here
        pageRef.getParameters().put('taskId', String.valueOf(task.Id));
        Test.setCurrentPage(pageRef);
        CRM_GenerateRePaymentScheduleCtrl ob= new CRM_GenerateRePaymentScheduleCtrl();
        ob.callAPI();
    }
    
    static  testmethod void oDProductwithoutTask()
    {
         Account acc = (Account)CRM_TestDataFactory.createSObject('Account',new Map<String,Object>{
            'Description' => 'Test',
            'CRM_Is_Office_Address_Mailing__c' => true,
            'CRM_Customer_ID__c' => '75658748'
        });
        
         Contact con = (Contact)CRM_TestDataFactory.createSObject('Contact',new Map<String,Object>{
            'Email' => 'Test@test.com',
            'FirstName' => 'Test',
            'LastName' => 'Test',
            'Phone' => '9811223344',
            'AccountId'=> acc.id
        });
        //Get Opportunity record from TestDataFactory class
        Opportunity opp = (Opportunity)CRM_TestDataFactory.createSObject('Opportunity',new Map<String,Object>{
            'AccountId' => acc.Id,
            'CRM_LMS_ApplicationId__c' => '1546',
            'CRM_Product__c' => 'LOC'
        });

        PageReference pageRef = Page.CRM_GenerateRePaymentSchedule; // Add your VF page Name here
        pageRef.getParameters().put('LoanId', String.valueOf(opp.Id));
        Test.setCurrentPage(pageRef);
        CRM_GenerateRePaymentScheduleCtrl ob= new CRM_GenerateRePaymentScheduleCtrl();
        ob.callAPI();
      
    } 
}
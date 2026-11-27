@istest
public class CRM_LoanclosureTask_Controller_Test {
    static  testmethod void openLoanClosure()
    {
        Account acc = (Account)CRM_TestDataFactory.createSObject('Account',new Map<String,Object>{
            'Description' => 'Test',
            'CRM_Is_Office_Address_Mailing__c' => true
        });
        //Get Opportunity record from TestDataFactory class
        Opportunity opp = (Opportunity)CRM_TestDataFactory.createSObject('Opportunity',new Map<String,Object>{
            'AccountId' => acc.Id,
            'CRM_LMS_ApplicationId__c' => '4346009'
        });
        
          //Get Opportunity record from TestDataFactory class
        Departmental_Task__c DeptDetail = (Departmental_Task__c)CRM_TestDataFactory.createSObject('Departmental_Task__c',new Map<String,Object>{
            'CRM_Status__c' => 'Open',
             'Name' => 'Loan Closure Task',   
            'CRM_Loan_Opportunity__c'   => opp.Id 
                          
        });
        
        DeptDetail.CRM_Status__c = 'FinOne Check';
        update DeptDetail;
        
    }
    static  testmethod void LoanClosure(){
        
        Account acct = (Account)CRM_TestDataFactory.createSObject('Account',new Map<String,Object>{
            'Description' => 'Test',
            'CRM_Is_Office_Address_Mailing__c' => true
        });
        //Get Opportunity record from TestDataFactory class
        Opportunity oppt = (Opportunity)CRM_TestDataFactory.createSObject('Opportunity',new Map<String,Object>{
            'AccountId' => acct.Id,
            'CRM_LMS_ApplicationId__c' => '1411'
        });
        
          //Get Opportunity record from TestDataFactory class
        Departmental_Task__c DeptDet = (Departmental_Task__c)CRM_TestDataFactory.createSObject('Departmental_Task__c',new Map<String,Object>{
            'CRM_Status__c' => 'Open',
            'Name' => 'Loan Closure Task',      
            'CRM_Loan_Opportunity__c'   => oppt.Id 
                          
        });
         Map<String, Departmental_Task__c> TaskMap = new Map<String, Departmental_Task__c>();
        TaskMap.put(DeptDet.Id, DeptDet);
        List<Departmental_Task__c> RestoreTaskOpenStatu =CRM_LoanclosureTask_Controller.RestoreTaskOpenStatus(TaskMap);
        
        DeptDet.CRM_Status__c = 'FinOne Check';
        update DeptDet;
        
    }
    static  testmethod void LoanClosurebatch(){
        
        Account acctn = (Account)CRM_TestDataFactory.createSObject('Account',new Map<String,Object>{
            'Description' => 'Test',
            'CRM_Is_Office_Address_Mailing__c' => true
        });
        //Get Opportunity record from TestDataFactory class
        Opportunity opptn = (Opportunity)CRM_TestDataFactory.createSObject('Opportunity',new Map<String,Object>{
            'AccountId' => acctn.Id,
            'CRM_LAN_Loan_Account_No__c' => '1546'
        });
        
          //Get Opportunity record from TestDataFactory class
        Departmental_Task__c DeptDetn = (Departmental_Task__c)CRM_TestDataFactory.createSObject('Departmental_Task__c',new Map<String,Object>{
            'CRM_Status__c' => 'Open',
            'Name' => 'Loan Closure Task',      
            'CRM_Loan_Opportunity__c'   => opptn.Id 
                          
        });
        
        
         test.starttest();
         CRM_LoanclosureTask_Schedulable myClass = new CRM_LoanclosureTask_Schedulable();   
         String chron = '0 0 23 * * ?';        
         system.schedule('Test Sched', chron, myClass);
         test.stopTest();
        
       /* CRM_LoanClosureHttpBatchApex opptybatch = new CRM_LoanClosureHttpBatchApex(true);
		//Status = ‘Submitted’;
		opptybatch = 'select Id from Departmental_Task__c where Id=\''+DeptDetn.id+'\'';
		Database.executebatch(opptybatch);
        Test.stopTest();*/
        
        
    }
        
    }
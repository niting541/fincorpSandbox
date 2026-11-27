@istest
public class CRM_LoanInsuranceDetailController_Test {
    
    static testmethod void withoutInsurance()
    {
        Account acc = (Account)CRM_TestDataFactory.createSObject('Account',new Map<String,Object>{
            'Description' => 'Test',
                'CRM_Is_Office_Address_Mailing__c' => true
                });
        //Get Opportunity record from TestDataFactory class
        Opportunity opp = (Opportunity)CRM_TestDataFactory.createSObject('Opportunity',new Map<String,Object>{
            'AccountId' => acc.Id,
                'CRM_LMS_ApplicationId__c' => '1546'
                });
        
        CRM_LoanInsuranceDetailController.InsuranceDetailsCallout(opp.id);
    }
    
    static testmethod void withInsurance()
    {
        Account acc = (Account)CRM_TestDataFactory.createSObject('Account',new Map<String,Object>{
            'Description' => 'Test',
                'CRM_Is_Office_Address_Mailing__c' => true
                });
        //Get Opportunity record from TestDataFactory class
        Opportunity opp = (Opportunity)CRM_TestDataFactory.createSObject('Opportunity',new Map<String,Object>{
            'AccountId' => acc.Id,
                'CRM_LMS_ApplicationId__c' => '1546'
                });
        CRM_Loan_Insurance_Details__c InsDetail = (CRM_Loan_Insurance_Details__c)CRM_TestDataFactory.createSObject('CRM_Loan_Insurance_Details__c',new Map<String,Object>{
            'CRM_Insurance_Company_Name__c' => 'New Insurance',
                'CRM_Loan__c'   => opp.Id 
                });
        
        CRM_LoanInsuranceDetailController.InsuranceDetailsCallout(opp.id);
        
    }
}
@isTest
public class CRM_CollateralDetailsController_Test {

    static  testmethod void withCollateral()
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
        
          //Get Opportunity record from TestDataFactory class
        CRM_Collateral_Detail__c InsDetail = (CRM_Collateral_Detail__c)CRM_TestDataFactory.createSObject('CRM_Collateral_Detail__c',new Map<String,Object>{
            'CRM_Collateral_Description__c' => 'description',
            'CRM_Collateral_Loan__c'   => opp.Id 
        });
        
        CRM_CollateralDetailsController.CollateralDetailsCallout(opp.Id);
        CRM_CollateralDetailsController.getLastCollateralDetail(opp.Id);
        
    }
    
    static  testmethod void withoutCollateral()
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
        
        CRM_CollateralDetailsController.CollateralDetailsCallout(opp.Id);
        CRM_CollateralDetailsController.getLastCollateralDetail(opp.Id);
        
    }
}
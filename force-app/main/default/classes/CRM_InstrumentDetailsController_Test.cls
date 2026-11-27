@istest
public class CRM_InstrumentDetailsController_Test {

    static  testmethod void withInsurance()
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
        CRM_Instrument_Detail__c InsDetail = (CRM_Instrument_Detail__c)CRM_TestDataFactory.createSObject('CRM_Instrument_Detail__c',new Map<String,Object>{
            'CRM_Bank__c' => '1546',
            'CRM_Loan_Opportunity__c'   => opp.Id 
        });
        
        CRM_InstrumentDetailsController.InstrumentDetailsCallout(opp.Id);
        CRM_InstrumentDetailsController.getLastInstrumentDetail(opp.Id);
        //system.assertEquals('Result Found', result);
        
    }
    
    static  testmethod void withoutInsurance()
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
        
        CRM_InstrumentDetailsController.InstrumentDetailsCallout(opp.Id);
        CRM_InstrumentDetailsController.getLastInstrumentDetail(opp.Id);
        
    }

}
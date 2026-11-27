@istest
public class CRM_CaseCreationFromWebsite_Test {
    
    static testmethod void createWebsiteCase()
    {
        Account acc = (Account)CRM_TestDataFactory.createSObject('Account',new Map<String,Object>{
            'Description' => 'Test',
                'CRM_Is_Office_Address_Mailing__c' => true
                });
        //Get Opportunity record from TestDataFactory class
        Opportunity opp = (Opportunity)CRM_TestDataFactory.createSObject('Opportunity',new Map<String,Object>{
            'AccountId' => acc.Id,
                'CRM_LAN_Loan_Account_No__c' => '1546',
                'CRM_APP_ID__c' => '1546'
                });
        CRM_CaseCreationFromWebsite.CRM_CaseRequest caseReq = new CRM_CaseCreationFromWebsite.CRM_CaseRequest();
        caseReq.appId = '1546';
        caseReq.mobileNumber = '9877223311';
        caseReq.emailId = 'test@test.com'; 
        caseReq.queryDescription = 'Loan Closure';
        caseReq.problemDescription = 'Test Case Test Case Test Case Test Case Test Case  ';
        caseReq.querySubDescription = 'Loan Settlement';
        caseReq.customerName ='Test Customer';
        caseReq.product = 'Test Product';
        caseReq.fileName = 'Test File';
        String request = System.JSON.serialize(caseReq);
        CRM_CaseCreationFromWebsite.CreateWebCase(request);
        CRM_CaseCreationFromWebsite.GetOppurtunityData(caseReq.appId);
        // for error case scenario
        CRM_CaseCreationFromWebsite.GetOppurtunityData('1122');
    }
    
}
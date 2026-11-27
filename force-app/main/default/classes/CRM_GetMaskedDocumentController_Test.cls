@isTest
public class CRM_GetMaskedDocumentController_Test {
    
    @testSetup static void setup() {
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
        Opportunity opp = (Opportunity)CRM_TestDataFactory.createSObject('Opportunity',new Map<String,Object>{
            'AccountId' => acc.Id,
            'CRM_LMS_ApplicationId__c' => '1546',
            'CRM_Product__c' => 'UCL'
        });
        Case cas = (Case)CRM_TestDataFactory.createSObject('Case',new Map<String,Object>{
            'BusinessHoursId' => '  ',
            'CRM_Problem_Description__c' => 'Test case Test caseTest caseTest caseTest caseTest caseTest caseTest case',
            'CRM_Sub_Query_Descriptions__c' => 'Loan Charges Related',
            'CRM_Query_Descriptions__c' => 'Loan Details',
            'Status' => 'New',
            'CRM_Source__c' => 'Collections',
            'CRM_Query_Type__c' => 'Enquiry',
            'CRM_App_Id__c' => opp.Id ,
            'Origin' => 'Email',
            'AccountId' => acc.Id
        });   
    }
    @istest
    public static void awsDocumentTest(){
        Test.starttest();
        Case cas = [SELECT ID FROM Case LIMIT 1];
        CRM_GetMaskedDocumentController.getAwsIntegrateEmailMsg(cas.Id);
        CRM_GetMaskedDocumentController.getAwsIntegrate(cas.Id);
        CRM_GetMaskedDocumentController.getDigiKYCAwsFiles(cas.Id);
        string fileKey = 'Case/00735737/MicrosoftTeams-image1/MicrosoftTeams-image1.png';
        CRM_GetMaskedDocumentController.getSignedURL(fileKey, 500,'GET', cas.Id, false);
        CRM_GetMaskedDocumentController.getDigiKYCSignedURL(fileKey, 500,'GET', cas.Id, false); 
        Test.stoptest();
    }   
}
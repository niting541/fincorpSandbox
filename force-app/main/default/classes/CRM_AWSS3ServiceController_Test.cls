@isTest
public class CRM_AWSS3ServiceController_Test {
    
    static  testmethod void awsTest()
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
        
        CRM_AWSS3ServiceController.getAwsIntegrate(opp.Id);
        String fileKey = 'TestKey'; 
        Integer expires= 1;
        String method= 'GET';
        CRM_AWSS3ServiceController.getSignedURL(fileKey,expires,method,opp.Id);
        
    }

}
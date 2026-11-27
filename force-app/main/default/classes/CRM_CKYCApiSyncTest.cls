@isTest
public class CRM_CKYCApiSyncTest {
    
    static testmethod void TEST123()
    {
        Account acc = (Account)CRM_TestDataFactory.createSObject('Account',new Map<String,Object>{
            'Description' => 'Test',
                'CRM_Is_Office_Address_Mailing__c' => true,
                'CRM_Customer_ID__c' => '17964'
                });
        Opportunity opp = (Opportunity)CRM_TestDataFactory.createSObject('Opportunity',new Map<String,Object>{
            'AccountId' => acc.Id,
                'CRM_LAN_Loan_Account_No__c' => '1546',
                'CRM_Product__c' => 'TWL',
                'CRM_LMS_ApplicationId__c' => '18003'
                });
        
        Case cas = (Case)CRM_TestDataFactory.createSObject('Case',new Map<String,Object>{
            'BusinessHoursId' => '  ',
                'CRM_Problem_Description__c' => 'Test case nnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnn',
                'CRM_Sub_Query_Descriptions__c' => 'Address Change Request',
                'CRM_Query_Descriptions__c' => 'Contact Details Updation',
                'CRM_CKYC_S3_URL__c' => 'https://herofin-crm-uat.s3.ap-south-1.amazonaws.com/Case/09076257/RealSAadhaar.pngMasked/RealSAadhaar.pngMasked.png',
                'CRM_App_Id__c' => opp.id,
                'CRM_Source__c' => CRM_Constants.VAR_SOURCE_TYPE_CUSTOMER,
                'Status' => 'Closed'
                });
        
        Departmental_Task__c depatTaskRec11 = new Departmental_Task__c();
        depatTaskRec11.CRM_CaseId__c = cas.Id;
        depatTaskRec11.Name ='Waiver Application Task';
        depatTaskRec11.CRM_AccountId__c = acc.Id;
        depatTaskRec11.CRM_Integration_Status__c = 'Success';
        depatTaskRec11.CRM_Principal_Waiver_Amount__c = 0.00;
        depatTaskRec11.CRM_Department_Activity__c = CRM_Constants.VAR_ACTIVITY_TYPE_GENERATE_DOCUMENT;
        depatTaskRec11.CRM_Department_Action_on_Activity__c =CRM_Constants.VAR_DOC_TYPE_STATEMENTOFACCOUNT ;
        depatTaskRec11.CRM_Status__c = CRM_Constants.VAR_LOAN_STATUS_CLOSED;
        depatTaskRec11.CRM_Subject__c = null;
        insert depatTaskRec11 ;
        
        List<ContentVersion> cvList =new List<ContentVersion>();
        ContentVersion contentVersion_1=new ContentVersion();
        contentVersion_1.title='ABC';
        contentVersion_1.PathOnClient ='test';
        contentVersion_1.FirstPublishLocationId = cas.id;
        Blob b=Blob.valueOf('Unit Test Attachment Body');
        contentVersion_1.versiondata=EncodingUtil.base64Decode('Unit Test Attachment Body');
        cvList.add(contentVersion_1);
        insert contentVersion_1;
        system.debug('cvList >> '+contentVersion_1);
        
     /*   List<ContentDocument> documents = [SELECT Id, Title, LatestPublishedVersionId FROM ContentDocument limit 1];
        system.debug('documents >> '+documents);
        system.debug('cas.id >> '+cas.id);
        CRM_AadharMasking.ContentType('docx');
        CRM_AadharMasking.ContentType('doc');
        CRM_AadharMasking.ContentType('gif');
        CRM_AadharMasking.ContentType('csv');
        CRM_AadharMasking.ContentType('wav');
        CRM_AadharMasking.ContentType('wmv');
        CRM_AadharMasking.ContentType('mp3');
        CRM_AadharMasking.ContentType('mp4');
        CRM_AadharMasking.ContentType('png');
        CRM_AadharMasking.ContentType('pdf');
        CRM_AadharMasking.ContentType('jpg');*/
        
        Test.startTest();
    CRM_CKYCApiSync obj = new CRM_CKYCApiSync();
    DataBase.executeBatch(obj); 
    Test.stopTest();
        
        
    }
    static testmethod void TEST1()
    {
      Account acc = (Account)CRM_TestDataFactory.createSObject('Account',new Map<String,Object>{
            'Description' => 'Test',
                'CRM_Is_Office_Address_Mailing__c' => true
                });
        Opportunity opp = (Opportunity)CRM_TestDataFactory.createSObject('Opportunity',new Map<String,Object>{
            'AccountId' => acc.Id,
                'CRM_LAN_Loan_Account_No__c' => '1546',
                'CRM_Product__c' => null
                });
        
        Case cas = (Case)CRM_TestDataFactory.createSObject('Case',new Map<String,Object>{
            'BusinessHoursId' => '  ',
                'CRM_Problem_Description__c' => 'Test case nnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnn',
                'CRM_Sub_Query_Descriptions__c' => 'Address Change Request',
                'CRM_Query_Descriptions__c' => 'Contact Details Updation',
                'CRM_CKYC_S3_URL__c' => ' ',
                'CRM_App_Id__c' => opp.id,
                'CRM_Source__c' => CRM_Constants.VAR_SOURCE_TYPE_CUSTOMER
                });
        
        Departmental_Task__c depatTaskRec11 = new Departmental_Task__c();
        depatTaskRec11.CRM_CaseId__c = cas.Id;
        depatTaskRec11.Name ='Waiver Application Task';
        depatTaskRec11.CRM_AccountId__c = acc.Id;
        depatTaskRec11.CRM_Integration_Status__c = 'Success';
        depatTaskRec11.CRM_Principal_Waiver_Amount__c = 0.00;
        depatTaskRec11.CRM_Department_Activity__c = CRM_Constants.VAR_ACTIVITY_TYPE_GENERATE_DOCUMENT;
        depatTaskRec11.CRM_Department_Action_on_Activity__c =CRM_Constants.VAR_DOC_TYPE_STATEMENTOFACCOUNT ;
       depatTaskRec11.CRM_Status__c =System.Label.CRM_Constant_System_Failure;
        depatTaskRec11.CRM_Loan_Opportunity__c=opp.id;
        
        insert depatTaskRec11 ;
        
        List<ContentVersion> cvList =new List<Contentversion>();
        ContentVersion contentVersion_1=new Contentversion();
        contentVersion_1.title='ABC';
        contentVersion_1.PathOnClient ='test';
        contentVersion_1.FirstPublishLocationId = cas.id;
        Blob b=Blob.valueOf('Unit Test Attachment Body');
        contentVersion_1.versiondata=EncodingUtil.base64Decode('Unit Test Attachment Body');
        cvList.add(contentVersion_1);
        insert contentVersion_1;
        system.debug('cvList >> '+contentVersion_1);
        
        List<ContentDocument> documents = [SELECT Id, Title, LatestPublishedVersionId FROM ContentDocument limit 1];
        system.debug('documents >> '+documents);
        system.debug('cas.id >> '+cas.id);
        CRM_AadharMasking.ContentType('docx');
        CRM_AadharMasking.ContentType('doc');
        CRM_AadharMasking.ContentType('gif');
        CRM_AadharMasking.ContentType('csv');
        CRM_AadharMasking.ContentType('wav');
        CRM_AadharMasking.ContentType('wmv');
        CRM_AadharMasking.ContentType('mp3');
        CRM_AadharMasking.ContentType('mp4');
        CRM_AadharMasking.ContentType('png');
        CRM_AadharMasking.ContentType('pdf');
        CRM_AadharMasking.ContentType('jpg');
        
        Test.startTest();
    CRM_CKYCApiSync obj = new CRM_CKYCApiSync();
    DataBase.executeBatch(obj); 
    Test.stopTest();  
    }

}
@isTest
public class CRM_ContentVersionTriggerExecution_Test {
    static testMethod void handleContentVersionInsertion() {
        Case cas = (Case)CRM_TestDataFactory.createSObject('Case',new Map<String,Object>{
            'BusinessHoursId' => '  ',
                'CRM_Problem_Description__c' => 'Test case nnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnn',
                'CRM_Sub_Query_Descriptions__c' => 'Address Change Request',
                'CRM_Query_Descriptions__c' => 'Contact Details Updation',
                'CRM_Source__c' => CRM_Constants.VAR_SOURCE_TYPE_CUSTOMER
                });
        List<ContentVersion> cvList =new List<Contentversion>();
        ContentVersion cv=new Contentversion();
        cv.title='ABC';
        cv.PathOnClient ='test';
        cv.FirstPublishLocationId = cas.id;
        Blob b=Blob.valueOf('Unit Test Attachment Body');
        cv.versiondata=EncodingUtil.base64Decode('Unit Test Attachment Body');
        cvList.add(cv);
        insert cvList;
        system.debug('cvList >> '+cvList);
        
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
    }
}
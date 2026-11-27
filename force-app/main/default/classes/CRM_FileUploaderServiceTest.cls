@isTest
public class CRM_FileUploaderServiceTest {

    @isTest
    static void testUploadFiles_success() {
        Case testCase = new Case(
            Subject = 'Test File Upload Case',
            CRM_Problem_Description__c = 'Test issue for upload validation'
        );
        insert testCase;

        String fileName = 'TestFile.txt';
        Blob fileBlob = Blob.valueOf('This is a test file.');
        String base64Data = EncodingUtil.base64Encode(fileBlob);

        List<Map<String, Object>> fileList = new List<Map<String, Object>>();
        fileList.add(new Map<String, Object>{
            'fileName' => fileName,
            'base64Data' => base64Data
        });

        Test.startTest();
        CRM_FileUploaderService.uploadFiles(fileList, testCase.Id,true);
        Test.stopTest();

        List<ContentVersion> versions = [
            SELECT Id, Title, ContentDocumentId FROM ContentVersion WHERE Title = :fileName
        ];
        System.assertEquals(1, versions.size());
        System.assertNotEquals(null, versions[0].ContentDocumentId);

        List<ContentDocumentLink> links = [
            SELECT Id FROM ContentDocumentLink WHERE LinkedEntityId = :testCase.Id
        ];
        System.assertEquals(1, links.size());
    }

    @isTest
    static void testUploadFiles_missingParentId() {
        List<Map<String, Object>> fileList = new List<Map<String, Object>>();
        fileList.add(new Map<String, Object>{
            'fileName' => 'TestFile.txt',
            'base64Data' => EncodingUtil.base64Encode(Blob.valueOf('Some test data'))
        });

    }

    @isTest
    static void testUploadFiles_missingFileData() {
        Case testCase = new Case(
            Subject = 'Test Case',
            CRM_Problem_Description__c = 'Test case description'
        );
        insert testCase;

        List<Map<String, Object>> fileList = new List<Map<String, Object>>();
        fileList.add(new Map<String, Object>{
            'fileName' => 'EmptyFile.txt',
            'base64Data' => ''
        });

        
    }
}
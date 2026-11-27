@IsTest
public class CRM_CustomMetadataUtilsTest {
    @IsTest
    static void testDeployment() {
        String metdataName ='test_metdataName';
        String recordDevName = 'test_recordDevName';
        String fieldName='test_fieldName';
        String val='test_val' ;
        Datetime lastDate = System.now();
        Test.startTest();
        CRM_CustomMetadataUtils.updateCustomMetadata('metdataName', 'recordDevName', 'fieldName', 'val');
        CRM_CustomMetadataUtils.customMetadataWrapper data = new CRM_CustomMetadataUtils.customMetadataWrapper();
                data.metdataName = 'CRM_Interest_Certificate_Setting__mdt';
                data.recordDevName = 'CRM_Sinch_Api_Bearer_Token';
                data.fieldName = 'Value__c';
                data.timeStamp = 'Last_Modified_Timestamp__c';
                data.val = 'eyJhbGciOiJSUzI1NiIsInR5cCIgOiAiSldUIiwia2lkIiA6ICIxQ';
                data.value = System.now();
                CRM_CustomMetadataUtils.updateCustomMetadataDate(data);
        Test.stopTest();
    }
}
/*
* @description :  CRM_CustomMetadataUtils - This apex class is used to perform the DML on the custom metadata records for cross sell batch.
*/
public without sharing class CRM_CustomMetadataUtils implements Metadata.DeployCallback {
    //Inteface method 
    public void handleResult(Metadata.DeployResult result, Metadata.DeployCallbackContext context) {
    }
     
    //Update Custom Metadata record
    public static void updateCustomMetadata(String metdataName, String recordDevName, String fieldName, String val){
        Metadata.CustomMetadata cMetadata = new Metadata.CustomMetadata();
        cMetadata.fullName = metdataName + '.' + recordDevName;
        cMetadata.label = recordDevName;
        Metadata.CustomMetadataValue cMetadataValue = new Metadata.CustomMetadataValue();
        cMetadataValue.Field = fieldName;
        cMetadataValue.Value = val;
        cMetadata.values.add(cMetadataValue);
        Metadata.DeployContainer mdContainer = new Metadata.DeployContainer();
        mdContainer.addMetadata(cMetadata);
        CRM_CustomMetadataUtils callback = new CRM_CustomMetadataUtils();
		if(!Test.isRunningTest()) {
            Metadata.Operations.enqueueDeployment(mdContainer, callback);
        }
    }
    public static void updateCustomMetadataDate(customMetadataWrapper wrapper){
        Metadata.CustomMetadata cMetadata = new Metadata.CustomMetadata();
        cMetadata.fullName = wrapper.metdataName + '.' + wrapper.recordDevName;
        cMetadata.label = wrapper.recordDevName;
        if(String.isNotBlank(wrapper.val) && wrapper.fieldName == 'Value__c'){
        Metadata.CustomMetadataValue cMetadataValue = new Metadata.CustomMetadataValue();
            cMetadataValue.Field = wrapper.fieldName;
            cMetadataValue.Value = wrapper.val;
        cMetadata.values.add(cMetadataValue);
        }
        if(wrapper.value != null && wrapper.timeStamp == 'Last_Modified_Timestamp__c'){
             Metadata.CustomMetadataValue cMetadataValue2 = new Metadata.CustomMetadataValue();
            cMetadataValue2.Field = wrapper.timeStamp;
            cMetadataValue2.Value = wrapper.value;
            cMetadata.values.add(cMetadataValue2);
        }
        Metadata.DeployContainer mdContainer = new Metadata.DeployContainer();
        mdContainer.addMetadata(cMetadata);
        CRM_CustomMetadataUtils callback = new CRM_CustomMetadataUtils();
		if(!Test.isRunningTest()) {
            Metadata.Operations.enqueueDeployment(mdContainer, callback);
        }
    }
    public class customMetadataWrapper {
        @AuraEnabled public String metdataName { get; set; }
        @AuraEnabled public String recordDevName { get; set; }
        @AuraEnabled public String fieldName { get; set; }
        @AuraEnabled public String timeStamp { get; set; }
        @AuraEnabled public String val { get; set; }
        @AuraEnabled public Datetime value { get; set; }
    }
}
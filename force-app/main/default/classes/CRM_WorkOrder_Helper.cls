/*
Class Name    		:	CRM_WorkOrder_Helper
Created By    		:	Birlasoft
Creation date 		:	1/10/2023
Description   		: 	
Change details		: 
*/
public class CRM_WorkOrder_Helper {
    
    /*****************************************************
* Method Name: handleAddressUpdate
* Author     : 
* Description: This method is used to make Callout
* Created Date: 14/02/2023
* Related Component : 
*****************************************************/
    public static void handleAddressUpdate(List<Departmental_Task__c> workOrderList, Map<Id,Departmental_Task__c> oldMapRecord){
        for(Departmental_Task__c wOrder : workOrderList){
            Departmental_Task__c oldRecord = oldMapRecord.get(wOrder.Id);
            if(wOrder.CRM_Department_Action_on_Activity__c.equalsIgnoreCase(System.Label.CRM_WorkOrder_Address) && 
               oldRecord.CRM_Department_Action_on_Activity__c != System.Label.CRM_WorkOrder_Address){
                   generateJSON(wOrder.Id, System.Label.CRM_Address);
               }
        }
    }
    
    /*****************************************************
* Method Name: generateJSON
* Author     : 
* Description: This method is used to generate JSON
* Created Date: 14/02/2023
* Related Component : 
*****************************************************/
    public static void generateJSON(String Id, String actionName){
        CRM_WebService__mdt loanDetail = CRM_Utility.getWebServiceDetails(actionName);
        String JsonDynamic = loanDetail.CRM_JSONBody__c;
        String request ;
        if(!String.isEmpty(JsonDynamic)){
            Map<String, String> fieldMap = (Map<String,String>)JSON.deserialize(JsonDynamic, Map<String,String>.Class);
            Departmental_Task__c wRecord = getRecordDetails(Id, fieldMap);
            if(wRecord.Id != null && fieldMap.size() > 0){
                request  = generateJSON(wRecord, fieldMap);
                callFinOneAPI(wRecord.Id, request, actionName);
            }
        }
    }
    /*****************************************************
* Method Name: generateJSON
* Author     : 
* Description: This method is used to generate JSON
* Created Date: 14/02/2023
* Related Component : 
*****************************************************/
    public static String generateJSON(Departmental_Task__c wRecord, Map<String, String> fieldMap){
        JSONGenerator gen = JSON.createGenerator(true);
        gen.writeStartObject();
        for(String keys : fieldMap.keySet()){
            if(!fieldMap.get(keys).contains(System.Label.CRM_Constant_Dummy)){
                Object value = getFieldValue(wRecord, fieldMap.get(keys));
                String fieldValue = String.valueOf(value != null ? value : '');
                gen.writeStringField(keys, fieldValue);
            }
            if(fieldMap.get(keys) == System.Label.CRM_Dummy_requestId){
                gen.writeStringField(keys, generateRequestId()); 
            }
            if( fieldMap.get(keys) == System.Label.CRM_Dummy_sourceId){
                  gen.writeStringField(keys, System.Label.CRM_SFDC_Constant); 
            }
        }
        gen.writeEndObject();
        return gen.getAsString();  
    }
    
    /*****************************************************
* Method Name: getRecordDetails
* Author     : 
* Description: This method is used to get Record Details
* Created Date: 14/02/2023
* Related Component : 
*****************************************************/
    public Static Departmental_Task__c getRecordDetails(String Id, Map<String,String> fieldMap){
        String query = 'SELECT Id,';
        if(fieldMap.size()>0){
            for(String fieldName : fieldMap.keySet()){
                if(fieldMap.containsKey(fieldName) && !fieldMap.get(fieldName).contains(System.Label.CRM_Constant_Dummy)){
                    query = query + fieldMap.get(fieldName) + ' ,';
                }
            }
        }
        query = query.removeEnd(',') + ' FROM Departmental_Task__c WHERE Id =\'' + String.escapeSingleQuotes(Id) + '\'' + ' LIMIT 1';
        Departmental_Task__c record = database.query(query);
        return record;
    }
    
    /*****************************************************
* Method Name: getFieldValue
* Author     : 
* Description: This method is used to get related Record details
* Created Date: 14/02/2023
* Related Component : 
*****************************************************/
    public static Object getFieldValue(SObject record, String field) {
        if (record == null)
            return null;
        if (!field.contains('.'))
            return record.get(field);
        return getFieldValue(record.getSObject(field.substringBefore('.')), field.substringAfter('.'));
    }
    
    /*****************************************************
* Method Name: callFinOneAPI
* Author     : 
* Description: This method is used to make callout with finone
* Created Date: 14/02/2023
* Related Component : 
*****************************************************/
    public static void callFinOneAPI(String wOrderId, String requestBody, String actionName){
        System.debug('RequestBody in WO helper----'+ requestBody);
        CRM_AsyncFutureHandler.callFinOneAPI(wOrderId,requestBody,actionName);
    }
    
    /*****************************************************
* Method Name: updateWorkOrder
* Author     : 
* Description: This method is used to update callout result in workorder
* Created Date: 14/02/2023
* Related Component : 
*****************************************************/ 
    public static void updateWorkOrder(String status, String Description, String Id){
        Departmental_Task__c wOrder = new Departmental_Task__c();
        if(!String.isEmpty(Id)){
            wOrder.Id = Id;
            if(status == System.Label.CRM_Success_Message){
                wOrder.CRM_Integration_Status__c = System.Label.CRM_Success_Message;  
            } else {
                wOrder.CRM_Integration_Status__c = System.Label.CRM_Constant_Error;
                wOrder.CRM_Status__c = System.Label.CRM_Constant_System_Failure;
                wOrder.CRM_Description__c = Description;
                wOrder.CRM_Department_Action_on_Activity__c = System.Label.CRM_Address_Error_Update;
            }
            update wOrder;
        }
    }
    
    /*****************************************************
* Method Name: generateRequestId
* Author     : 
* Description: This method is used to generate RequestId
* Created Date: 14/02/2023
* Related Component : 
*****************************************************/
    private static String generateRequestId(){
        String requestId = '';
        try{
            String hashString = System.Label.CRM_Constant_1000 + String.valueOf(Datetime.now().formatGMT(System.Label.CRM_Constant_DateTime_Format));
            Blob hash = Crypto.generateDigest(System.Label.CRM_Constant_MD5, Blob.valueOf(hashString));
            String hexDigest = EncodingUtil.convertToHex(hash);
            hexDigest=hexDigest.substring(1,19);
            requestId =hexDigest;
        }
        catch(Exception e){
            requestId = CRM_Constants.VAR_DEFAULT_REQUEST_ID;
        }
        return requestId;
    } 
}
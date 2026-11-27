/*
Class Name          :   CRM_DataArchivaDocumentController
Created By          :   Khuldeep
Creation date       :   01/06/2026
Description         :   This Class is used to get Documents from S3 for DataArchiva archived records (Case, Task, EmailMessage).
Change details      : 
*/
public without sharing class CRM_DataArchivaDocumentController {

    @AuraEnabled(cacheable=true)
    public static CRM_DocumentList getDocuments(String recordId) {
        CRM_DocumentList objDocList = new CRM_DocumentList();
        List<CRM_DocumentData> docList = new List<CRM_DocumentData>();
        Boolean checkResult = false;
        String prodCode = '';
        String lanBucket = '';
        String Prefix = '';
        DateTime createdDateTime;
        String objCaseID = recordId;

        String ObjectType = getObjectType(recordId);

        if(ObjectType == CRM_Constants.VAR_TASK){
            List<Departmental_Task__c> TaskList = [Select id, CRM_CaseId__c, CRM_Migration_Id__c, createdDate,
                        DataArchiva_Old_Id__c, CRM_First_DataArchiva_Record_Value__c 
                        FROM Departmental_Task__c 
                        WHERE ID =: recordId];
            if(TaskList.isEmpty() || TaskList[0].DataArchiva_Old_Id__c == null){
                objDocList.docList = docList;
                objDocList.checkResult = checkResult;
                return objDocList;
            }
            objCaseID = TaskList[0].CRM_CaseId__c;
            Prefix = CRM_Constants.VAR_PREFIX_task;
            if(TaskList[0].CRM_Migration_Id__c != null){
                lanBucket = TaskList[0].CRM_Migration_Id__c;
            }else{
                String archiveId = getArchivedId(TaskList[0].CRM_First_DataArchiva_Record_Value__c);
                lanBucket = (archiveId != null) ? archiveId : TaskList[0].Id;
            }
            createdDateTime = getArchivedCreatedDate(TaskList[0].CRM_First_DataArchiva_Record_Value__c, TaskList[0].createdDate);

        }else if(ObjectType == CRM_Constants.VAR_EMAILMESSAGE){
            List<EmailMessage> messageList = [Select id, CRM_Migration_Id__c, ParentId, createdDate,
                           DataArchiva_Old_Id__c, CRM_First_DataArchiva_Record_Value__c 
                           FROM EmailMessage 
                           WHERE ID =: recordId];
            if(messageList.isEmpty() || messageList[0].DataArchiva_Old_Id__c == null){
                objDocList.docList = docList;
                objDocList.checkResult = checkResult;
                return objDocList;
            }
            objCaseID = messageList[0].ParentId;
            Prefix = CRM_Constants.VAR_PREFIX_email;
            if(messageList[0].CRM_Migration_Id__c != null){
                lanBucket = messageList[0].CRM_Migration_Id__c;
            }else{
                String archiveId = getArchivedId(messageList[0].CRM_First_DataArchiva_Record_Value__c);
                lanBucket = (archiveId != null) ? archiveId : messageList[0].Id;
            }
            createdDateTime = getArchivedCreatedDate(messageList[0].CRM_First_DataArchiva_Record_Value__c, messageList[0].createdDate);

        }else if(ObjectType == CRM_Constants.VAR_CAPCASE){
            objCaseID = recordId;
        }else{
            objDocList.docList = docList;
            objDocList.checkResult = checkResult;
            return objDocList;
        }

        // Get parent Case details
        List<Case> csList = [Select id, CaseNumber, CRM_App_Id__r.crm_product_external_id__C,
                             CRM_App_Id__r.CRM_Product__c, CRM_Migration_Id__c, CRM_Old_Case_Number__c, createdDate,
                             DataArchiva_Old_Id__c, CRM_First_DataArchiva_Record_Value__c 
                             FROM Case 
                             WHERE Id =: objCaseID];
        if(csList.isEmpty()){
            objDocList.docList = docList;
            objDocList.checkResult = checkResult;
            return objDocList;
        }

        prodCode = csList[0].CRM_App_Id__r?.CRM_Product__c;

        // For Case object type, check DataArchiva and set lanBucket/prefix
        if(ObjectType == CRM_Constants.VAR_CAPCASE){
            if(csList[0].DataArchiva_Old_Id__c == null || csList[0].CRM_First_DataArchiva_Record_Value__c == null){
                objDocList.docList = docList;
                objDocList.checkResult = checkResult;
                return objDocList;
            }
            // DataArchiva archived case - determine lanBucket
            if(!String.isBlank(csList[0].CRM_Migration_Id__c) && !String.isBlank(csList[0].CRM_Old_Case_Number__c)){
                lanBucket = csList[0].CRM_Old_Case_Number__c;
            }else{
                String archiveCaseNumber = getArchivedCaseNumber(csList[0].CRM_First_DataArchiva_Record_Value__c);
                lanBucket = (archiveCaseNumber != null) ? archiveCaseNumber : csList[0].CaseNumber;
            }
            createdDateTime = getArchivedCreatedDate(csList[0].CRM_First_DataArchiva_Record_Value__c, csList[0].createdDate);
        }else{
            // For Task/EmailMessage, get createdDateTime from parent Case if it's also archived
            if(csList[0].DataArchiva_Old_Id__c != null && csList[0].CRM_First_DataArchiva_Record_Value__c != null){
                createdDateTime = getArchivedCreatedDate(csList[0].CRM_First_DataArchiva_Record_Value__c, csList[0].createdDate);
            }else{
                createdDateTime = csList[0].createdDate;
            }
        }

        // Determine configProductStr
        String configProductStr = !String.isblank(prodCode) && CRM_ProductVsNamedCredMapping__mdt.getinstance(prodCode) != null
                                    ? CRM_ProductVsNamedCredMapping__mdt.getinstance(prodCode).CRM_NamedCredential__c
                                    : createdDateTime >= (DateTime)JSON.deserialize('"' + LABEL.CRM_Old_S3_Bucket_Sync_Date + '"', DateTime.class) ?
                                      LABEL.CRM_DefaultS3Bucket : LABEL.CRM_Default_UCL_Bucket;

        // Prefix decision for Case object type
        if(ObjectType == CRM_Constants.VAR_CAPCASE){
            if(configProductStr == LABEL.CRM_DefaultS3Bucket && String.isNotBlank(csList[0].CRM_Old_Case_Number__c) && String.isNotBlank(csList[0].CRM_Migration_Id__c)){
                Prefix = CRM_Constants.VAR_PREFIX_Cases;
            }else{
                Prefix = CRM_Constants.VAR_PREFIX;
            }
        }

        // S3 callout
        if(!String.isBlank(configProductStr)){
            CRM_WebService__mdt adharMskDtl = CRM_Utility.getWebServiceDetails(CRM_Constants.VAR_ADHARMASK);
            adharMskDtl.CRM_ServiceEndPoint__c = CRM_Constants.VAR_CALLOUT+configProductStr+Prefix+lanBucket+'/';
            adharMskDtl.CRM_RequestType__c = CRM_Constants.VAR_GET;
            HTTPResponse res = CRM_CalloutUtil.apiCallout(adharMskDtl, '', null);
            Integer StatusCode = Integer.valueof(res.getStatusCode());
            if(StatusCode == 200){
                String xmlResBody = res.getBody();
                Dom.Document doc = new Dom.Document();
                doc.load(xmlResBody);
                Dom.XMLNode rootElement = doc.getRootElement();
                for(Dom.XMLNode childElement : rootElement.getChildElements()){
                    if(childElement.getName() == CRM_Constants.VAR_CONTENTS){
                        checkResult = true;
                        for(Dom.XMLNode detailElement : childElement.getChildElements()){
                            if(detailElement.getName() == CRM_Constants.VAR_KEY){
                                CRM_DocumentData docDetail = new CRM_DocumentData();
                                docDetail.docKey = detailElement.getText();
                                List<String> keyStrList = docDetail.docKey.split('/');
                                docDetail.docName = keyStrList.get(keyStrList.size()-1);
                                docList.add(docDetail);
                            }
                        }
                    }
                }
                if(!checkResult && ObjectType == CRM_Constants.VAR_CAPCASE && configProductStr != LABEL.CRM_Default_UCL_Bucket){
                    docList = getUCLDefaultIntegrate(csList[0]);
                }
            }else{
                CRM_LoanDetailController.savelog(res, csList[0].id, adharMskDtl);
            }
        }

        objDocList.docList = docList;
        objDocList.checkResult = checkResult;
        return objDocList;
    }

    @AuraEnabled
    public static String getSignedURL(String fileKey, Integer expires, String method, String recordId, Boolean checkResult){
        String configProductStr = LABEL.CRM_DefaultS3Bucket;
        DateTime createdDateTime;
        String objCaseID = recordId;

        String ObjectType = getObjectType(recordId);

        if(ObjectType == CRM_Constants.VAR_TASK){
            List<Departmental_Task__c> TaskList = [Select id, CRM_CaseId__c, CRM_Migration_Id__c, createdDate,
                                                   DataArchiva_Old_Id__c, CRM_First_DataArchiva_Record_Value__c 
                                                   FROM Departmental_Task__c 
                                                   WHERE ID =: recordId];
            objCaseID = TaskList[0].CRM_CaseId__c;
            if(TaskList[0].DataArchiva_Old_Id__c != null){
                createdDateTime = getArchivedCreatedDate(TaskList[0].CRM_First_DataArchiva_Record_Value__c, TaskList[0].createddate);
            }else{
                createdDateTime = TaskList[0].createddate;
            }
        }else if(ObjectType == CRM_Constants.VAR_EMAILMESSAGE){
            List<EmailMessage> messageList = [Select id, CRM_Migration_Id__c, ParentId, createdDate,
                                              DataArchiva_Old_Id__c, CRM_First_DataArchiva_Record_Value__c 
                                              FROM EmailMessage 
                                              WHERE ID =: recordId];
            objCaseID = messageList[0].ParentId;
            if(messageList[0].DataArchiva_Old_Id__c != null){
                createdDateTime = getArchivedCreatedDate(messageList[0].CRM_First_DataArchiva_Record_Value__c, messageList[0].createddate);
            }else{
                createdDateTime = messageList[0].createddate;
            }
        }

        List<Case> csList = [Select id, CaseNumber, CRM_App_Id__r.CRM_Product__c, createdDate,
                             DataArchiva_Old_Id__c, CRM_First_DataArchiva_Record_Value__c 
                             FROM Case WHERE Id =:objCaseID];

        if(csList != null && !csList.isEmpty()){
            if(csList[0].DataArchiva_Old_Id__c != null && csList[0].CRM_First_DataArchiva_Record_Value__c != null){
                createdDateTime = getArchivedCreatedDate(csList[0].CRM_First_DataArchiva_Record_Value__c, csList[0].createdDate);
            }else{
                createdDateTime = csList[0].createdDate;
            }
            if(csList[0].CRM_App_Id__r?.CRM_Product__c != null){
                String prodId = csList[0].CRM_App_Id__r?.CRM_Product__c;
                configProductStr = !String.isblank(prodId) && CRM_ProductVsNamedCredMapping__mdt.getinstance(prodId) != null 
                               ? CRM_ProductVsNamedCredMapping__mdt.getinstance(prodId).CRM_NamedCredential__c 
                               : createdDateTime >= (DateTime)JSON.deserialize('"' + LABEL.CRM_Old_S3_Bucket_Sync_Date + '"', DateTime.class) ?
                               LABEL.CRM_DefaultS3Bucket : LABEL.CRM_Default_UCL_Bucket;
            }
        }

        if(ObjectType == CRM_Constants.VAR_CAPCASE && !checkResult){
            configProductStr = LABEL.CRM_Default_UCL_Bucket;
        }

        CRM_AWS_Credential__mdt aws = CRM_AWS_Credential__mdt.getInstance(configProductStr);
        if(aws != null){
            String accessKey = aws.CRM_Access_Key__c;
            String secretKey = aws.CRM_Secret_Key__c;
            String bucketName = aws.CRM_Bucket_Name__c;
            String bucketRegion = aws.CRM_Bucket_Region__c;
            Datetime currentDateTime = Datetime.now();
            String dateOnly = currentDateTime.formatGmt(CRM_Constants.VAR_DTFORMT);
            String req = dateOnly + '/' + bucketRegion + CRM_Constants.VAR_AWSREQ;
            String xAmzCredentialStr = accessKey + '/' + req;
            String xAmzDate = currentDateTime.formatGmt(CRM_Constants.VAR_YRMDHS);
            String xAmzSignedHeaders = CRM_Constants.VAR_HOST;
            String host = bucketName + CRM_Constants.VAR_S3DOT + bucketRegion + CRM_Constants.VAR_AMZCOM;
            String location = CRM_Constants.VAR_HTTPS + host + '/' + fileKey;
            String canonicalRequest =
                method + CRM_Constants.VAR_LINE_BREAK +
                '/' + uriEncode(fileKey, false) + CRM_Constants.VAR_LINE_BREAK +
                uriEncode(CRM_Constants.VAR_AMZALG, true) + CRM_Constants.VAR_EQUALS + uriEncode(CRM_Constants.VAR_AWSSHA, true) + '&' +
                uriEncode(CRM_Constants.VAR_AMZCRED, true) + CRM_Constants.VAR_EQUALS + uriEncode(xAmzCredentialStr, true) + '&' +
                uriEncode(CRM_Constants.VAR_AMZDT, true) + CRM_Constants.VAR_EQUALS + uriEncode(xAmzDate, true) + '&' +
                uriEncode(CRM_Constants.VAR_AMZEXP, true) + CRM_Constants.VAR_EQUALS + uriEncode(String.valueOf(expires), true) + '&' +
                uriEncode(CRM_Constants.VAR_AMZSING, true) + CRM_Constants.VAR_EQUALS + uriEncode(xAmzSignedHeaders, true) + CRM_Constants.VAR_LINE_BREAK +
                CRM_Constants.VAR_HOSTSEMC + host + CRM_Constants.VAR_NN +
                CRM_Constants.VAR_HOSTN +
                CRM_Constants.VAR_UNPAY;

            String stringToSign =
                CRM_Constants.VAR_AWSHMAC +
                xAmzDate + CRM_Constants.VAR_LINE_BREAK +
                req + CRM_Constants.VAR_LINE_BREAK +
                EncodingUtil.convertToHex(
                    Crypto.generateDigest(CRM_Constants.VAR_SHA, Blob.valueOf(canonicalRequest))
                );
            Blob dateKey = Crypto.generateMac(CRM_Constants.VAR_MACKEY, Blob.valueOf(dateOnly), Blob.valueOf(CRM_Constants.VAR_AWS4 + secretKey));
            Blob dateRegionKey = Crypto.generateMac(CRM_Constants.VAR_MACKEY, Blob.valueOf(bucketRegion), dateKey);
            Blob dateRegionServiceKey = Crypto.generateMac(CRM_Constants.VAR_MACKEY, Blob.valueOf(CRM_Constants.VAR_S3), dateRegionKey);
            Blob signingKey = Crypto.generateMac(CRM_Constants.VAR_MACKEY, Blob.valueOf(CRM_Constants.VAR_AWS4REQ), dateRegionServiceKey);
            Blob signature = Crypto.generateMac(CRM_Constants.VAR_MACKEY, Blob.valueOf(stringToSign), signingKey);
            String signatureStr = EncodingUtil.convertToHex(signature);
            return location + '?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Credential=' + EncodingUtil.urlEncode(xAmzCredentialStr, CRM_Constants.VAR_UTF) + '&X-Amz-Date=' + xAmzDate + '&X-Amz-Expires=' + String.valueOf(expires) + '&X-Amz-Signature=' + signatureStr + '&X-Amz-SignedHeaders=host';
        }
        return null;
    }

    private static List<CRM_DocumentData> getUCLDefaultIntegrate(Case caseRec){
        List<CRM_DocumentData> docList = new List<CRM_DocumentData>();
        String lanBucket = caseRec.CaseNumber;
        String configProductStr = LABEL.CRM_Default_UCL_Bucket;
        String Prefix = CRM_Constants.VAR_PREFIX;
        CRM_WebService__mdt adharMskDtl = CRM_Utility.getWebServiceDetails(CRM_Constants.VAR_ADHARMASK);
        adharMskDtl.CRM_ServiceEndPoint__c = CRM_Constants.VAR_CALLOUT+configProductStr+Prefix+lanBucket+'/';
        adharMskDtl.CRM_RequestType__c = CRM_Constants.VAR_GET;
        HTTPResponse res = CRM_CalloutUtil.apiCallout(adharMskDtl, '', null);
        Integer StatusCode = Integer.valueof(res.getStatusCode());
        if(StatusCode == 200){
            String xmlResBody = res.getBody();
            Dom.Document doc = new Dom.Document();
            doc.load(xmlResBody);
            Dom.XMLNode rootElement = doc.getRootElement();
            for(Dom.XMLNode childElement : rootElement.getChildElements()){
                if(childElement.getName() == CRM_Constants.VAR_CONTENTS){
                    for(Dom.XMLNode detailElement : childElement.getChildElements()){
                        if(detailElement.getName() == CRM_Constants.VAR_KEY){
                            CRM_DocumentData docDetail = new CRM_DocumentData();
                            docDetail.docKey = detailElement.getText();
                            List<String> keyStrList = docDetail.docKey.split('/');
                            docDetail.docName = keyStrList.get(keyStrList.size()-1);
                            docList.add(docDetail);
                        }
                    }
                }
            }
        }
        return docList;
    }

    private static String getObjectType(Id recordId){
        return recordId.getSObjectType().getDescribe().getName();
    }

    private static DateTime getArchivedCreatedDate(String dataArchivaJson, DateTime fallbackDate) {
        if (String.isBlank(dataArchivaJson)) {
            return fallbackDate;
        }
        try {
            Map<String, Object> archiveData = (Map<String, Object>) JSON.deserializeUntyped(dataArchivaJson);
            String archiveCreatedDate = (String) archiveData.get('createddate');
            if (!String.isBlank(archiveCreatedDate)) {
                if (archiveCreatedDate.contains('.')) {
                    archiveCreatedDate = archiveCreatedDate.substringBefore('.');
                }
                return DateTime.valueOfGmt(archiveCreatedDate);
            }
        } catch(Exception e) {
            // Fallback: extract createddate using string methods for malformed JSON
            String archiveCreatedDate = extractJsonValue(dataArchivaJson, 'createddate');
            if (!String.isBlank(archiveCreatedDate)) {
                if (archiveCreatedDate.contains('.')) {
                    archiveCreatedDate = archiveCreatedDate.substringBefore('.');
                }
                return DateTime.valueOfGmt(archiveCreatedDate);
            }
        }
        return fallbackDate;
    }

    private static String getArchivedCaseNumber(String dataArchivaJson) {
        if (String.isBlank(dataArchivaJson)) {
            return null;
        }
        try {
            Map<String, Object> archiveData = (Map<String, Object>) JSON.deserializeUntyped(dataArchivaJson);
            String archiveCaseNumber = (String) archiveData.get('casenumber');
            return String.isBlank(archiveCaseNumber) ? null : archiveCaseNumber;
        } catch(Exception e) {
            String archiveCaseNumber = extractJsonValue(dataArchivaJson, 'casenumber');
            return String.isBlank(archiveCaseNumber) ? null : archiveCaseNumber;
        }
    }

    private static String getArchivedId(String dataArchivaJson) {
        if (String.isBlank(dataArchivaJson)) {
            return null;
        }
        try {
            Map<String, Object> archiveData = (Map<String, Object>) JSON.deserializeUntyped(dataArchivaJson);
            String archiveId = (String) archiveData.get('id');
            return String.isBlank(archiveId) ? null : archiveId;
        } catch(Exception e) {
            String archiveId = extractJsonValue(dataArchivaJson, 'id');
            return String.isBlank(archiveId) ? null : archiveId;
        }
    }

    private static String extractJsonValue(String jsonStr, String key) {
        // Fallback string extraction for malformed JSON
        String searchKey = '"' + key + '"';
        Integer keyIndex = jsonStr.toLowerCase().indexOf(searchKey.toLowerCase());
        if (keyIndex == -1) {
            return null;
        }
        Integer colonIndex = jsonStr.indexOf(':', keyIndex + searchKey.length());
        if (colonIndex == -1) {
            return null;
        }
        Integer valueStart = jsonStr.indexOf('"', colonIndex + 1);
        if (valueStart == -1) {
            return null;
        }
        Integer valueEnd = jsonStr.indexOf('"', valueStart + 1);
        if (valueEnd == -1) {
            return null;
        }
        return jsonStr.substring(valueStart + 1, valueEnd);
    }

    private static String uriEncode(String input, Boolean encodeSlash) {
        String result = '';
        for (Integer i = 0; i < input.length(); i++) {
            String ch = input.substring(i, i + 1);
            if ((ch >= 'A' && ch <= 'Z') || (ch >= 'a' && ch <= 'z') || (ch >= '0' && ch <= '9') || ch == '_' ||
                ch == '-' || ch == '~' || ch == '.') {
                    result += ch;
            } else if (ch == '/') {
                result += encodeSlash ? '%2F' : ch;
            } else {
                String hexValue = EncodingUtil.convertToHex(Blob.valueOf(ch)).toUpperCase();
                if (hexValue.length() == 2) {
                    result += '%' + hexValue;
                } else if (hexValue.length() == 4) {
                    result += '%' + hexValue.substring(0, 2) + '%' + hexValue.substring(2);
                }
            }
        }
        return result;
    }

    public class CRM_DocumentList{
        @AuraEnabled
        public List<CRM_DocumentData> docList{get;set;}
        @AuraEnabled
        public Boolean checkResult{get;set;}
    }

    public class CRM_DocumentData{
        @AuraEnabled
        public String docKey{get;set;}
        @AuraEnabled
        public String docName{get;set;}
    }
}
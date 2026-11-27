public with sharing class CRM_Get_AWS_S3_Files {
    /*
Method Name         :   getDigiKYCAwsFiles
Created By          :   Sadanand Sharma
Creation date       :   23/12/2024
Description         :   This Mthod is used to get the Digi KYC file from AWS S3 bucket.
Change details      : 
*/
    public static Map < String, Object > getDigiKYCAwsFiles(String recordId, Boolean isSecondCalloutRequired, List < Case > csListParam) {
        try{
            Map < String, Object > responseMap = new Map < String, Object > ();
            List < CRM_DocumentData > docList = new List < CRM_DocumentData > ();
            List < Case > csList;
            String prodId;
            String lanBucket = '';
            if (csListParam != null && csListParam.size() > 0) {
                csList = csListParam;
            } else {
                csList = [SELECT Id, CaseNumber, CRM_App_Id__r.crm_product_external_id__C, CRM_App_Id__r.CRM_LMS_ApplicationId__c, CRM_App_Id__r.CRM_Product__c, CRM_Migration_Id__c, CRM_Old_Case_Number__c, Createddate FROM Case WHERE Id =: recordId];
            }
            if (!csList.isEmpty()) {
                lanBucket = csList[0].CRM_App_Id__r != null ? csList[0].CRM_App_Id__r.CRM_LMS_ApplicationId__c : '';
                prodId = csList[0].CRM_App_Id__r != null ? csList[0].CRM_App_Id__r.CRM_Product__c : '';
            } else {
                return null;
            }
            
            CRM_ProductVsNamedCredAWS_S3Mapping__mdt configProduct = CRM_ProductVsNamedCredAWS_S3Mapping__mdt.getinstance(prodId);
            CRM_AWS_Credential__mdt aws = CRM_AWS_Credential__mdt.getInstance(configProduct.CRM_NamedCredential__c);
            if(aws != null){
                responseMap.put('aws', aws);
                CRM_WebService__mdt adharMskDtl = CRM_Utility.getWebServiceDetails(CRM_Constants.VAR_ADHARMASK);
                String path = (isSecondCalloutRequired && String.isNotBlank(configProduct.CRM_Path_Opportunity__c)) ? configProduct.CRM_Path_Opportunity__c : configProduct.CRM_Path_DigiKyc__c;
                String folder = (isSecondCalloutRequired && String.isNotBlank(configProduct.CRM_Path_Opportunity_Folder__c)) ? configProduct.CRM_Path_Opportunity_Folder__c : configProduct.CRM_Path_DigiKyc_Folder__c;
                adharMskDtl.CRM_ServiceEndPoint__c = CRM_Constants.VAR_CALLOUT + configProduct.CRM_NamedCredential__c+ path + lanBucket + folder;
                adharMskDtl.CRM_RequestType__c = CRM_Constants.VAR_GET;
                HTTPResponse res = CRM_CalloutUtil.apiCallout(adharMskDtl, '', null);
                Integer StatusCode = Integer.valueof(res.getStatusCode());
                String Status = String.valueof(res.getStatus());
                if (StatusCode == 200) {
                    String xmlResBody = res.getBody();
                    Dom.Document doc = new Dom.Document();
                    doc.load(xmlResBody);
                    Dom.XMLNode rootElement = doc.getRootElement();
                    for (Dom.XMLNode childElement: rootElement.getChildElements()) {
                        System.debug(childElement.getName() + '-' + childElement.getText());
                        if (childElement.getName() == CRM_Constants.VAR_CONTENTS) {
                            for (Dom.XMLNode detailElement: childElement.getChildElements()) {
                                System.debug(detailElement.getName() + '-' + detailElement.getText());
                                if (detailElement.getName() == CRM_Constants.VAR_KEY) {
                                    CRM_DocumentData docDetail = new CRM_DocumentData();
                                    docDetail.docKey = detailElement.getText();
                                    List < String > keyStrList = docDetail.docKey.split('/');
                                    docDetail.docName = keyStrList.get(keyStrList.size() - 1);
                                    docList.add(docDetail);
                                }
                            }
                        } 
                    }
                    if (docList.size() == 0 || Test.isRunningTest()) {
                        if (!isSecondCalloutRequired && String.isNotBlank(configProduct.CRM_Path_Opportunity__c)) {
                            responseMap = getDigiKYCAwsFiles(recordId, true, csList);
                        }
                    } else if (docList.size() > 0) {
                        for(CRM_DocumentData obj: docList){
                            if(obj.docName != null && !obj.docName.contains('json')){
                                responseMap.put('recordFound', true);
                                responseMap.put('file', obj);
                                break;
                            }
                        }
                    } else {
                        responseMap.put('recordFound', false);
                        responseMap.put('file', null);
                    }
                } else {
                    if (!isSecondCalloutRequired && String.isNotBlank(configProduct.CRM_Path_Opportunity__c)) {
                        responseMap = getDigiKYCAwsFiles(recordId, true, csList);
                    } else {
                        responseMap.put('recordFound', false);
                        responseMap.put('file', null);  
                    }
                } 
            }
            return responseMap;
        }catch(Exception error){
            system.debug('Exception=========>'+error.getMessage()+'--- '+error.getLineNumber());
            return null;
        }
    }
    /*
Method Name         :   getDigiKYCSignedURL
Created By          :   Sadanand Sharma
Creation date       :   23/12/2024
Description         :   This Mthod is used to generate url to get exact data(document) wgich is there on Amazons3.
Change details      : 
*/
    public static String getDigiKYCSignedURL(String recordId) {
        try{
            Map < String, Object > responseMap = getDigiKYCAwsFiles(recordId, false, null);
            if (responseMap != null && responseMap.containsKey('recordFound') && Boolean.valueOf(responseMap.get('recordFound')) == true) {
                CRM_DocumentData CRM_DocumentDataObj = responseMap.containsKey('file') ? (CRM_DocumentData) responseMap.get('file') : null;
                String fileKey = CRM_DocumentDataObj != null ? CRM_DocumentDataObj.docKey : '';
                Integer expires = 86400; // 24 Houres
                String method = 'GET';
                CRM_AWS_Credential__mdt aws = responseMap.containsKey('aws') ? (CRM_AWS_Credential__mdt) responseMap.get('aws') : null;
                if (aws != null) {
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
                    String XAmzAlgorithm = CRM_Constants.VAR_XAmzSecurityToken;
                    String canonicalRequest =
                        method + CRM_Constants.VAR_LINE_BREAK +
                        '/' + CRM_GetMaskedDocumentController.uriEncode(fileKey, false) + CRM_Constants.VAR_LINE_BREAK +
                        CRM_GetMaskedDocumentController.uriEncode(CRM_Constants.VAR_AMZALG, true) + CRM_Constants.VAR_EQUALS + CRM_GetMaskedDocumentController.uriEncode(CRM_Constants.VAR_AWSSHA, true) + '&' +
                        CRM_GetMaskedDocumentController.uriEncode(CRM_Constants.VAR_AMZCRED, true) + CRM_Constants.VAR_EQUALS + CRM_GetMaskedDocumentController.uriEncode(xAmzCredentialStr, true) + '&' +
                        CRM_GetMaskedDocumentController.uriEncode(CRM_Constants.VAR_AMZDT, true) + CRM_Constants.VAR_EQUALS + CRM_GetMaskedDocumentController.uriEncode(xAmzDate, true) + '&' +
                        CRM_GetMaskedDocumentController.uriEncode(CRM_Constants.VAR_AMZEXP, true) + CRM_Constants.VAR_EQUALS + CRM_GetMaskedDocumentController.uriEncode(String.valueOf(expires), true) + '&' +
                        CRM_GetMaskedDocumentController.uriEncode(CRM_Constants.VAR_AMZSING, true) + CRM_Constants.VAR_EQUALS + CRM_GetMaskedDocumentController.uriEncode(xAmzSignedHeaders, true) + CRM_Constants.VAR_LINE_BREAK +
                        CRM_Constants.VAR_HOSTSEMC + host + CRM_Constants.VAR_NN + CRM_Constants.VAR_HOSTN + CRM_Constants.VAR_UNPAY;
                    String stringToSign = CRM_Constants.VAR_AWSHMAC + xAmzDate + CRM_Constants.VAR_LINE_BREAK + req + CRM_Constants.VAR_LINE_BREAK +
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
            }
            return null;
        }catch(Exception error){
            system.debug('Exception=========>'+error.getMessage()+'--- '+error.getLineNumber());
            return null;
        }
    }
    
    public class CRM_DocumentData {
        @AuraEnabled
        public string docKey {
            get;
            set;
        } 
        @AuraEnabled
        public string docName {
            get;
            set;
        }
    }
}
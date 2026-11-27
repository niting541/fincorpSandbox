/*
Class Name          :   CRM_AWSS3ServiceController
Created By          :   Birlasoft
Creation date       :   01/04/2023
Description         :   This class is used to show loan documents using the lwc component.
Change details      : 
*/
public without sharing class CRM_AWSS3ServiceController {
    
    /*
   Method Name         :   getAwsIntegrate
   Created By          :   Birlasoft(Rajesh)
   Description         :   This Method is used to get Aws files on salesforce on the bases of Application Id
   */ 
   @AuraEnabled(cacheable=true)
   public static List<CRM_DocumentData> getAwsIntegrate(String recordId) { 
       Date s3OldBucket = Date.ValueOf(Label.CRM_Old_S3_Bucket_Sync_Date);
       List<CRM_DocumentData> docList = new List<CRM_DocumentData>();
       List<Opportunity> oppList = [SELECT Id, Account.recordType.Name , CRM_LMS_ApplicationId__c, CRM_Product__c 
                                    FROM Opportunity 
                                    WHERE Id =:recordId AND CRM_LMS_ApplicationId__c != null];
       if(oppList?.size() > 0){
           String lanBucket = oppList.get(0).CRM_LMS_ApplicationId__c;
           String configProductStr = LABEL.CRM_DefaultS3Bucket;
           String prodId = oppList.get(0).CRM_Product__c;
           if(prodId != null && CRM_ProductVsNamedCredMapping__mdt.getinstance(prodId) != null){                                             
               configProductStr = CRM_ProductVsNamedCredMapping__mdt.getinstance(prodId).CRM_NamedCredential__c;
           }
           CRM_AWS_Credential__mdt aws = CRM_AWS_Credential__mdt.getInstance(configProductStr);
           if(aws != null && aws.CRM_Documents__c != null && String.isNotBlank(aws.CRM_Documents__c)){ 
                CRM_WebService__mdt apiDetails = CRM_Utility.getWebServiceDetails(CRM_Constants.VAR_AWSS3SERVICE);
                String ServiceEndPoint = apiDetails.CRM_ServiceEndPoint__c;
                if(String.isNotEmpty(ServiceEndPoint)){
                    ServiceEndPoint = ServiceEndPoint.replace(CRM_Constants.VAR_NAMEDCREDENTIALS, configProductStr);
                    apiDetails.CRM_ServiceEndPoint__c = ServiceEndPoint.replace(CRM_Constants.VAR_lANBUCKET, lanBucket);    
                }
               HTTPResponse res = CRM_CalloutUtil.getAWSService(apiDetails);
               Integer StatusCode = Integer.valueof(res.getStatusCode());
               String Status = String.valueof(res.getStatus());
               if(StatusCode == 200){
                    String xmlResBody = res.getBody();
                    Dom.Document doc = new Dom.Document();  
                    doc.load(xmlResBody);  
                    Dom.XMLNode rootElement = doc.getRootElement(); 
                    for ( Dom.XMLNode childElement : rootElement.getChildElements() ) {
                       if(childElement.getName() == CRM_Constants.VAR_CONTENTS){
                           for (Dom.XMLNode detailElement : childElement.getChildElements()){
                                if(detailElement.getName() == CRM_Constants.VAR_KEY){
                                    CRM_DocumentData docDetail = new CRM_DocumentData();
                                    docDetail.docKey = detailElement.getText();
                                    List<String> keyStrList = docDetail.docKey.split('/');
                                    docDetail.docName = keyStrList.get(keyStrList.size()-1);
                                    String folderName = keyStrList.get(keyStrList.size()-2);
                                    docList.add(docDetail);
                               }
                           }   
                       }  
                   }
               }  
           }
       }
       return docList;
   }
   
    /*
   Method Name         :   getSignedURL
   Created By          :   Birlasoft(Rajesh)
   Description         :   This Mthod is used to generate url to get exact data(document) which is there on Amazons3.
   */ 
   @AuraEnabled
   public static String getSignedURL(String fileKey, Integer expires, String method, String recordId){
       List<Opportunity> oppList = [SELECT Id, Name, CRM_APP_ID__c, Account.recordType.Name, CRM_LAN_Loan_Account_No__c, CRM_Product__c 
                                    FROM Opportunity 
                                    WHERE Id =:recordId];
       if(oppList?.size() > 0){
           if(oppList.get(0).Account.recordType.Name != null){
               String configProductStr = LABEL.CRM_DefaultS3Bucket;//Added by Akash for LCPS-296
               String prodId = oppList.get(0).CRM_Product__c;
               if(prodId != null && CRM_ProductVsNamedCredMapping__mdt.getinstance(prodId) != null){                                             
                   configProductStr = CRM_ProductVsNamedCredMapping__mdt.getinstance(prodId).CRM_NamedCredential__c;
               }
               CRM_AWS_Credential__mdt aws = CRM_AWS_Credential__mdt.getInstance(configProductStr);
               if(aws != null){
                   String accessKey = aws.CRM_Access_Key__c;
                   String secretKey = aws.CRM_Secret_Key__c;
                   String bucketName = aws.CRM_Bucket_Name__c;
                   String bucketRegion = aws.CRM_Bucket_Region__c;
                   Datetime currentDateTime = Datetime.now();
                   String dateOnly = currentDateTime.formatGmt(CRM_Constants.VAR_DATE_YYYYMMDD);
                   String req =  dateOnly + '/'+ bucketRegion + CRM_Constants.VAR_AWSREQ;
                   String xAmzCredentialStr = accessKey + '/' + req;
                   String xAmzDate = currentDateTime.formatGmt(CRM_Constants.VAR_YRMDHS);
                   String xAmzSignedHeaders = CRM_Constants.VAR_HOST;
                   String host = bucketName + CRM_Constants.VAR_S3DOT + bucketRegion +CRM_Constants.VAR_AMAZONAWS;
                   String location = CRM_Constants.VAR_HTTPS +host+ '/' + fileKey;
                   String canonicalRequest =
                       method+CRM_Constants.VAR_LINE_BREAK +
                       '/' + uriEncode(fileKey, false) + CRM_Constants.VAR_LINE_BREAK +
                       uriEncode(CRM_Constants.VAR_AMZALG, true)+ CRM_Constants.VAR_EQUALS + uriEncode(CRM_Constants.VAR_AWSSHA, true) + '&' +
                       uriEncode(CRM_Constants.VAR_AMZCRED, true) + CRM_Constants.VAR_EQUALS + uriEncode(xAmzCredentialStr, true) + '&' +
                       uriEncode(CRM_Constants.VAR_AMZDT, true) + CRM_Constants.VAR_EQUALS + uriEncode(xAmzDate, true) + '&' +
                       uriEncode(CRM_Constants.VAR_AMZEXP, true)+ CRM_Constants.VAR_EQUALS + uriEncode(String.valueOf(expires), true) + '&' +
                       uriEncode(CRM_Constants.VAR_AMZSING, true) + CRM_Constants.VAR_EQUALS + uriEncode(xAmzSignedHeaders, true) +CRM_Constants.VAR_LINE_BREAK +
                       CRM_Constants.VAR_HOSTSEMC+host + CRM_Constants.VAR_NN  +
                       CRM_Constants.VAR_HOSTN +
                      CRM_Constants.VAR_UNPAY;
                   String StringToSign =
                      CRM_Constants.VAR_AWSHMAC +
                       xAmzDate + CRM_Constants.VAR_LINE_BREAK +
                       req + CRM_Constants.VAR_LINE_BREAK +
                       EncodingUtil.convertToHex(
                           Crypto.generateDigest(CRM_Constants.VAR_SHA, Blob.valueOf(canonicalRequest))
                       );
                   Blob dateKey = Crypto.generateMac(CRM_Constants.VAR_MACKEY, Blob.valueOf(dateOnly), Blob.valueOf(CRM_Constants.VAR_AWS4  + secretKey));
                   Blob dateRegionKey = Crypto.generateMac(CRM_Constants.VAR_MACKEY, Blob.valueOf(bucketRegion), dateKey);
                   Blob dateRegionServiceKey = Crypto.generateMac(CRM_Constants.VAR_MACKEY, Blob.valueOf(CRM_Constants.VAR_S3), dateRegionKey);
                   Blob signingKey = Crypto.generateMac(CRM_Constants.VAR_MACKEY, Blob.valueOf(CRM_Constants.VAR_AWS4REQ), dateRegionServiceKey);
                   Blob signature = Crypto.generateMac(CRM_Constants.VAR_MACKEY, Blob.valueOf(StringToSign), signingKey);
                   String signatureStr = EncodingUtil.convertToHex(signature);
                   return location + '?'+CRM_Constants.VAR_S3_FILE_GET_PARAM+'=' + EncodingUtil.urlEncode(xAmzCredentialStr, 'UTF-8') + '&X-Amz-Date=' + xAmzDate + '&X-Amz-Expires=' + String.valueOf(expires) +'&X-Amz-Signature=' + signatureStr + '&X-Amz-SignedHeaders=host';
               }
           }   
       }
       return null;
   }
   
   /*
   Method Name         :   getSignedURL
   Created By          :   Birlasoft(Rajesh)
   Description         :   This Mthod is used for convert uri encode to show s3 file
   */ 
   public static String uriEncode(String input, Boolean encodeSlash) {
       String result = '';
       for (Integer i = 0; i < input.length(); i++) {
           String ch = input.subString(i, i + 1);
           if ((ch >= 'A' && ch <= 'Z') || (ch >= 'a'
                                            && ch <= 'z') || (ch >= '0' && ch <= '9') || ch == '_' ||
               ch == '-' || ch == '~' || ch == '.') {
                   result += ch;
               } else if (ch == '/') {
                   result += encodeSlash ? '%2F' : ch;
               } else {
                   String hexValue = EncodingUtil.convertToHex(Blob.valueOf(ch)).toUpperCase();
                   if (hexValue.length() == 2) {
                       result += '%' + hexValue;
                   } else if (hexValue.length() == 4) {
                       result += '%' + hexValue.subString(0, 2) + '%' + hexValue.subString(2);
                   }                
               }
       }
       return result;
   }
   
    //Wrapper class is used for show data on lwc component
   public class CRM_DocumentData{
       @AuraEnabled public String docKey{get;set;}
       @AuraEnabled public String docName{get;set;}
       public CRM_DocumentData(){}
   } 
}
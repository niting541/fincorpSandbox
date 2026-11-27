/*
Class Name          :   CRM_GetMaskedDocumentController
Created By          :   Birlasoft(Manjeet)
Creation date       :   04/04/2023
Description         :   This Class is used to get Documents on Case Object, over documents Tab.
Change details      : 
*/
public without sharing class CRM_GetMaskedDocumentController {
	@AuraEnabled(cacheable=true)
    public static CRM_DocumentList getAwsIntegrate(String recordId) { 
        
        CRM_DocumentList objDocList = new CRM_DocumentList();
        List<CRM_DocumentData> docList = new List<CRM_DocumentData>();
        Boolean checkResult = false;
        String prodCode = '';
        String lanBucket = ''; 
        DateTime createdDateTime;//Added by Akash for LCPS-296
        list<Case> csList = [Select id, CaseNumber,CRM_App_Id__r.crm_product_external_id__C,CRM_App_Id__r.CRM_Product__c,CRM_Migration_Id__c,CRM_Old_Case_Number__c,createddate,
                             DataArchiva_Old_Id__c, CRM_First_DataArchiva_Record_Value__c 
                             FROM Case 
                             WHERE Id =:recordId ];//Added by Akash for LCPS-296
        if(!csList.isEmpty()){
            prodCode = csList[0].CRM_App_Id__r?.CRM_Product__c ; 
            if(csList[0].DataArchiva_Old_Id__c != null && csList[0].CRM_First_DataArchiva_Record_Value__c != null){
                // DataArchiva archived case scenario
                if(!String.isBlank(csList[0].CRM_Migration_Id__c) && !String.isBlank(csList[0].CRM_Old_Case_Number__c)){
                    lanBucket = csList[0].CRM_Old_Case_Number__c;
                }else{
                    String archiveCaseNumber = getArchivedCaseNumber(csList[0].CRM_First_DataArchiva_Record_Value__c);
                    lanBucket = (archiveCaseNumber != null) ? archiveCaseNumber : csList[0].CaseNumber;
                }
                createdDateTime = getArchivedCreatedDate(csList[0].CRM_First_DataArchiva_Record_Value__c, csList[0].CreatedDate);
            }else{
                // Existing logic for non-archived cases
                if(!String.isBlank(csList[0].CRM_Migration_Id__c) && !String.isBlank(csList[0].CRM_Old_Case_Number__c)){
                    lanBucket =  csList[0].CRM_Old_Case_Number__c;// This is Done for Hitorical Case Record which are migrated.
                }else{
                    lanBucket =  csList[0].CaseNumber;//Added by Akash for LCPS 296 //This is Done for new Case Record which are uploaded to S3.
                }
                createdDateTime = csList[0].CreatedDate;
            }
        }else{
            return null; 
        }
        String configProductStr = !String.isblank(prodCode) && CRM_ProductVsNamedCredMapping__mdt.getinstance(prodCode) != null
                                    ? CRM_ProductVsNamedCredMapping__mdt.getinstance(prodCode).CRM_NamedCredential__c
                                    : createdDateTime >= (DateTime)JSON.deserialize('"' + LABEL.CRM_Old_S3_Bucket_Sync_Date + '"', DateTime.class) ?
                                      LABEL.CRM_DefaultS3Bucket : LABEL.CRM_Default_UCL_Bucket;
              //Addedby Akash to check if date is older than deployed date and product is not in metadata it should pick uc.
        /*Modified  by Akash for LCPS-296*/
        if(!String.isBlank(configProductStr)){
            //Prefix Decision as per Historical case or New Cases

            String Prefix;
            if(configProductStr == LABEL.CRM_DefaultS3Bucket && String.isNotBlank(csList[0].CRM_Old_Case_Number__c) && String.isNotBlank(csList[0].CRM_Migration_Id__c)){
                prefix = CRM_Constants.VAR_PREFIX_Cases;  
            }else{
                prefix = CRM_Constants.VAR_PREFIX;    
            }
            /*Modified  by Akash for LCPS-296*/
            // String Prefix = CRM_Constants.VAR_PREFIX_task;
            CRM_WebService__mdt adharMskDtl = CRM_Utility.getWebServiceDetails(CRM_Constants.VAR_ADHARMASK);
            adharMskDtl.CRM_ServiceEndPoint__c = CRM_Constants.VAR_CALLOUT+configProductStr+Prefix+lanBucket+'/';
            adharMskDtl.CRM_RequestType__c = CRM_Constants.VAR_GET;
            HTTPResponse res = CRM_CalloutUtil.apiCallout(adharMskDtl, '', null);  
            Integer StatusCode = Integer.valueof(res.getStatusCode());
            String Status = String.valueof(res.getStatus());
            if(StatusCode == 200){
                String xmlResBody = res.getBody();
                Dom.Document doc = new Dom.Document();  
                doc.load(xmlResBody);  
                Dom.XMLNode rootElement = doc.getRootElement();  
                for (Dom.XMLNode childElement : rootElement.getChildElements() ) {
                    system.debug(childElement.getName() + '-' + childElement.getText());
                    if(childElement.getName() == CRM_Constants.VAR_CONTENTS){
						checkResult = true;
                        for (Dom.XMLNode detailElement : childElement.getChildElements()){
                            system.debug(detailElement.getName() + '-' + detailElement.getText());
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
                if((!checkResult && csList?.size()>0 && configProductStr != LABEL.CRM_Default_UCL_Bucket) || Test.isRunningTest()){
                    docList =  getUCLDefaultIntegrate(csList[0]);
				}
            } 
            else{
                CRM_LoanDetailController.savelog(res,csList[0].id,adharMskDtl);
            }
        }
        objDocList.docList = docList;
        objDocList.checkResult = checkResult;
        return objDocList;
    }
	/*
    Method Name         :   getDigiKYCAwsFiles
    Created By          :   Sadanand Sharma
    Creation date       :   19/09/2024
    Description         :   This Mthod is used to get the Digi KYC ALL the files from AWS S3 bucket.
    Change details      : 
    */    
    @AuraEnabled(cacheable=true)
    public static CRM_DocumentList getDigiKYCAwsFiles(String recordId) { 
        
        CRM_DocumentList objDocList = new CRM_DocumentList();
        List<CRM_DocumentData> docList = new List<CRM_DocumentData>();
        Boolean checkResult = false;
        String lanBucket = ''; 
        List<Case> csList = [SELECT Id, CaseNumber,CRM_App_Id__r.crm_product_external_id__C, CRM_App_Id__r.CRM_LMS_ApplicationId__c, CRM_App_Id__r.CRM_Product__c, CRM_Migration_Id__c, CRM_Old_Case_Number__c, Createddate 
                             FROM Case 
                             WHERE Id =:recordId ]; 
        if (!csList.isEmpty()) {
            lanBucket = csList[0].CRM_App_Id__r != null ?  csList[0].CRM_App_Id__r.CRM_LMS_ApplicationId__c : '';
        } else {
            return null; 
        }
        
        CRM_WebService__mdt adharMskDtl = CRM_Utility.getWebServiceDetails(CRM_Constants.VAR_ADHARMASK);
        adharMskDtl.CRM_ServiceEndPoint__c = CRM_Constants.VAR_CALLOUT+LABEL.CRM_DigiKYC_AWS_S3_Bucket+LABEL.CRM_DigiKYC_AWS_S3_Prefix+lanBucket+LABEL.CRM_DigiKYC_AWS_S3_Prefix2;
        adharMskDtl.CRM_RequestType__c = CRM_Constants.VAR_GET;
        HTTPResponse res = CRM_CalloutUtil.apiCallout(adharMskDtl, '', null);  
        Integer StatusCode = Integer.valueof(res.getStatusCode());
        String Status = String.valueof(res.getStatus());
        if (StatusCode == 200) {
            String xmlResBody = res.getBody();
            Dom.Document doc = new Dom.Document();  
            doc.load(xmlResBody);  
            Dom.XMLNode rootElement = doc.getRootElement();  
            for (Dom.XMLNode childElement : rootElement.getChildElements() ) {
                system.debug(childElement.getName() + '-' + childElement.getText());
                if (childElement.getName() == CRM_Constants.VAR_CONTENTS) {
                    checkResult = true;
                    for (Dom.XMLNode detailElement : childElement.getChildElements()) {
                        System.debug(detailElement.getName() + '-' + detailElement.getText());
                        if (detailElement.getName() == CRM_Constants.VAR_KEY) {
                            CRM_DocumentData docDetail = new CRM_DocumentData();
                            docDetail.docKey = detailElement.getText();
                            List<String> keyStrList = docDetail.docKey.split('/');
                            docDetail.docName = keyStrList.get(keyStrList.size()-1);
                            docList.add(docDetail);
                        }
                    }   
                }  
            }
            if ((!checkResult && csList?.size() > 0 && LABEL.CRM_DigiKYC_AWS_S3_Bucket != LABEL.CRM_Default_UCL_Bucket) || Test.isRunningTest()) {
                docList = getUCLDefaultIntegrate(csList[0]);
            }
        } else{
            CRM_LoanDetailController.savelog(res,csList[0].id,adharMskDtl);
        }
        objDocList.docList = docList;
        objDocList.checkResult = checkResult;
        return objDocList;
    }

    /*
    Method Name         :   getDigiKYCSignedURL
    Created By          :   Sadanand Sharma
    Creation date       :   19/09/2024
    Description         :   This Mthod is used to generate url to get exact data(document) wgich is there on Amazons3.
    Change details      : 
    */    
    @AuraEnabled
    public static String getDigiKYCSignedURL(String fileKey, Integer expires, String method, String recordId, Boolean checkResult) {  
        String configProductStr = LABEL.CRM_DigiKYC_AWS_S3_Bucket;
        DateTime createdDateTime;
        
        List<Case> csList = [SELECT Id, CaseNumber, CRM_App_Id__r.CRM_Product__c, CreatedDate 
                            FROM Case WHERE Id =:recordId];//Added by Akash for LCPS-296         
        CRM_AWS_Credential__mdt aws = CRM_AWS_Credential__mdt.getInstance(configProductStr);
        if (aws!= null) {
            String accessKey = aws.CRM_Access_Key__c;
            String secretKey = aws.CRM_Secret_Key__c;
            String bucketName =aws.CRM_Bucket_Name__c;
            String bucketRegion =aws.CRM_Bucket_Region__c;
            Datetime currentDateTime = Datetime.now();
            String dateOnly = currentDateTime.formatGmt(CRM_Constants.VAR_DTFORMT);
            String req =  dateOnly + '/'+ bucketRegion + CRM_Constants.VAR_AWSREQ;
            String xAmzCredentialStr = accessKey + '/' + req;
            String xAmzDate = currentDateTime.formatGmt(CRM_Constants.VAR_YRMDHS);
            String xAmzSignedHeaders = CRM_Constants.VAR_HOST;
            String host = bucketName + CRM_Constants.VAR_S3DOT + bucketRegion + CRM_Constants.VAR_AMZCOM;
            String location = CRM_Constants.VAR_HTTPS +host+ '/' + fileKey;
            String XAmzAlgorithm=CRM_Constants.VAR_XAmzSecurityToken;
            String canonicalRequest =
                method+ CRM_Constants.VAR_LINE_BREAK +
                '/' + uriEncode(fileKey, false) + CRM_Constants.VAR_LINE_BREAK +
                uriEncode(CRM_Constants.VAR_AMZALG, true) + CRM_Constants.VAR_EQUALS + uriEncode(CRM_Constants.VAR_AWSSHA, true) + '&' +
                uriEncode(CRM_Constants.VAR_AMZCRED, true) + CRM_Constants.VAR_EQUALS + uriEncode(xAmzCredentialStr, true) + '&' +
                uriEncode(CRM_Constants.VAR_AMZDT, true) + CRM_Constants.VAR_EQUALS + uriEncode(xAmzDate, true) + '&' +
                uriEncode(CRM_Constants.VAR_AMZEXP, true) + CRM_Constants.VAR_EQUALS + uriEncode(String.valueOf(expires), true) + '&' +
                uriEncode(CRM_Constants.VAR_AMZSING, true) + CRM_Constants.VAR_EQUALS + uriEncode(xAmzSignedHeaders, true) + CRM_Constants.VAR_LINE_BREAK +
                CRM_Constants.VAR_HOSTSEMC+host + CRM_Constants.VAR_NN +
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
            return location + '?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Credential=' + EncodingUtil.urlEncode(xAmzCredentialStr, CRM_Constants.VAR_UTF) + '&X-Amz-Date=' + xAmzDate + '&X-Amz-Expires=' + String.valueOf(expires) +'&X-Amz-Signature=' + signatureStr + '&X-Amz-SignedHeaders=host';      
        } 
        return null; 
    }

    @AuraEnabled(cacheable=true)
    public static List<CRM_DocumentData> getUCLDefaultIntegrate(Case caseRec){   
		
        List<CRM_DocumentData> docList = new List<CRM_DocumentData>();
        String prodCode = caseRec.CRM_App_Id__r?.CRM_Product__c;
        String lanBucket = caseRec.CaseNumber; 
        DateTime createdDateTime = caseRec.CreatedDate;
		String configProductStr = LABEL.CRM_Default_UCL_Bucket;
		String Prefix = CRM_Constants.VAR_PREFIX;
		CRM_WebService__mdt adharMskDtl = CRM_Utility.getWebServiceDetails(CRM_Constants.VAR_ADHARMASK);
		adharMskDtl.CRM_ServiceEndPoint__c = CRM_Constants.VAR_CALLOUT+configProductStr+Prefix+lanBucket+'/';
		adharMskDtl.CRM_RequestType__c = CRM_Constants.VAR_GET;
		HTTPResponse res = CRM_CalloutUtil.apiCallout(adharMskDtl, '', null);  
		Integer StatusCode = Integer.valueof(res.getStatusCode());
		String Status = String.valueof(res.getStatus());
		if(StatusCode == 200){
			String xmlResBody = res.getBody();
			Dom.Document doc = new Dom.Document();  
			doc.load(xmlResBody);  
			Dom.XMLNode rootElement = doc.getRootElement();  
			for (Dom.XMLNode childElement : rootElement.getChildElements() ) {
				if(childElement.getName() == CRM_Constants.VAR_CONTENTS){
					for (Dom.XMLNode detailElement : childElement.getChildElements()){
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
	
    @AuraEnabled(cacheable=true)
    public static List<CRM_DocumentData> getAwsIntegrateEmailMsg(String recordId) {    
        //Variables
        List<CRM_DocumentData> docList = new List<CRM_DocumentData>();
        List<Departmental_Task__c> TaskList = new List<Departmental_Task__c>();
        List<EmailMessage> messageList = new List<EmailMessage>();
        String prodCode = '';                
        String objCaseID = '';
        String Prefix='';
        String lanBucket = '';   
        DateTime createdDateTime;//Added by Akash for LCPS-296
        String ObjectType = getObjectType(recordId);
        if(ObjectType == CRM_Constants.VAR_TASK){
            TaskList = [Select id, CRM_CaseId__c, CRM_Migration_Id__c, createdDate,
                        DataArchiva_Old_Id__c, CRM_First_DataArchiva_Record_Value__c 
                        FROM Departmental_Task__c 
                        WHERE ID =: recordId];
            objCaseID = TaskList[0].CRM_CaseId__c;
            Prefix = CRM_Constants.VAR_PREFIX_task;
            if(TaskList[0].DataArchiva_Old_Id__c != null){
                // DataArchiva archived task scenario
                if(TaskList[0].CRM_Migration_Id__c != null){
                    lanBucket = TaskList[0].CRM_Migration_Id__c;
                }else{
                    String archiveId = getArchivedId(TaskList[0].CRM_First_DataArchiva_Record_Value__c);
                    lanBucket = (archiveId != null) ? archiveId : TaskList[0].Id;
                }
                createdDateTime = getArchivedCreatedDate(TaskList[0].CRM_First_DataArchiva_Record_Value__c, TaskList[0].createdDate);
            }else{
                lanBucket = TaskList[0].CRM_Migration_Id__c!= null ? TaskList[0].CRM_Migration_Id__c : TaskList[0].Id;
                createdDateTime = TaskList[0].createdDate;
            }
            
        }else if(ObjectType == CRM_Constants.VAR_EMAILMESSAGE){
            messageList = [Select id, CRM_Migration_Id__c, ParentId, createdDate,
                           DataArchiva_Old_Id__c, CRM_First_DataArchiva_Record_Value__c 
                           FROM EmailMessage 
                           WHERE ID =: recordId];
            objCaseID = messageList[0].ParentId;
            Prefix = CRM_Constants.VAR_PREFIX_email;
            if(messageList[0].DataArchiva_Old_Id__c != null){
                // DataArchiva archived email message scenario
                if(messageList[0].CRM_Migration_Id__c != null){
                    lanBucket = messageList[0].CRM_Migration_Id__c;
                }else{
                    String archiveId = getArchivedId(messageList[0].CRM_First_DataArchiva_Record_Value__c);
                    lanBucket = (archiveId != null) ? archiveId : messageList[0].Id;
                }
                createdDateTime = getArchivedCreatedDate(messageList[0].CRM_First_DataArchiva_Record_Value__c, messageList[0].createdDate);
            }else{
                lanBucket = messageList[0].CRM_Migration_Id__c!= null ? messageList[0].CRM_Migration_Id__c : messageList[0].Id;
                createdDateTime = messageList[0].createdDate;
            }
            
        }else if(ObjectType == CRM_Constants.VAR_CAPCASE){
            objCaseID = recordId;
        }       
        list<Case> csList = [Select id, CaseNumber, CRM_App_Id__r.crm_product_external_id__C,
                             CRM_App_Id__r.CRM_Product__c, CRM_Migration_Id__c, CRM_Old_Case_Number__c, createdDate,
                             DataArchiva_Old_Id__c, CRM_First_DataArchiva_Record_Value__c 
                             FROM Case 
                             WHERE Id =: objCaseID ];        
        if(!csList.isEmpty()){
            prodCode = csList[0].CRM_App_Id__r?.CRM_Product__c ;
            if(csList[0].DataArchiva_Old_Id__c != null && csList[0].CRM_First_DataArchiva_Record_Value__c != null){
                // DataArchiva archived case scenario
                createdDateTime = getArchivedCreatedDate(csList[0].CRM_First_DataArchiva_Record_Value__c, csList[0].createdDate);
            }else{
                createdDateTime = csList[0].createdDate;//Added by Akash for LCPS-296
            }
        }
        if(String.isBlank(lanBucket)){
            //Prefix Decision as per Historical case or New Cases
            if(csList[0].DataArchiva_Old_Id__c != null && csList[0].CRM_First_DataArchiva_Record_Value__c != null){
                // DataArchiva archived case scenario
                if(!String.isBlank(csList[0].CRM_Migration_Id__c) && !String.isBlank(csList[0].CRM_Old_Case_Number__c)){
                    lanBucket = csList[0].CRM_Old_Case_Number__c;
                }else{
                    String archiveCaseNumber = getArchivedCaseNumber(csList[0].CRM_First_DataArchiva_Record_Value__c);
                    lanBucket = (archiveCaseNumber != null) ? archiveCaseNumber : csList[0].CaseNumber;
                }
            }else{
                lanBucket = csList[0].CaseNumber ; //New Case number Assignment , //Added by Akash for LCPS-296       
                if(!String.isBlank(csList[0].CRM_Migration_Id__c) && !String.isBlank(csList[0].CRM_Old_Case_Number__c)){
                    lanBucket =  csList[0].CRM_Old_Case_Number__c;// This is Done for Hitorical Case Record which are migrated.
                }
            }
        }
        String configProductStr = LABEL.CRM_DefaultS3Bucket;//Added by Akash for LCPS 296
        
        configProductStr = !String.isblank(prodCode) && CRM_ProductVsNamedCredMapping__mdt.getinstance(prodCode) != null 
                           ? CRM_ProductVsNamedCredMapping__mdt.getinstance(prodCode).CRM_NamedCredential__c 
                           : createdDateTime >= (DateTime)JSON.deserialize('"' + LABEL.CRM_Old_S3_Bucket_Sync_Date + '"', DateTime.class) ?
                           LABEL.CRM_DefaultS3Bucket : LABEL.CRM_Default_UCL_Bucket;
        
        if(ObjectType == CRM_Constants.VAR_CAPCASE && configProductStr == LABEL.CRM_DefaultS3Bucket && String.isNotBlank(csList[0].CRM_Old_Case_Number__c) && String.isNotBlank(csList[0].CRM_Migration_Id__c)){
            prefix = CRM_Constants.VAR_PREFIX_Cases;  
        }else if (ObjectType == CRM_Constants.VAR_CAPCASE){
            prefix = CRM_Constants.VAR_PREFIX;    
        }
		if(!String.isBlank(configProductStr)){
            CRM_WebService__mdt adharMskDtl = CRM_Utility.getWebServiceDetails(CRM_Constants.VAR_ADHARMASK);
            adharMskDtl.CRM_ServiceEndPoint__c = CRM_Constants.VAR_CALLOUT+configProductStr+Prefix+lanBucket+'/';
            adharMskDtl.CRM_RequestType__c = CRM_Constants.VAR_GET;

            system.debug('--  adharMskDtl.CRM_ServiceEndPoint__c---'+  adharMskDtl.CRM_ServiceEndPoint__c);
            system.debug('--  adharMskDtl.CRM_RequestType__c---'+  adharMskDtl.CRM_RequestType__c);
            HTTPResponse res = CRM_CalloutUtil.apiCallout(adharMskDtl, '', null);  
            Integer StatusCode = Integer.valueof(res.getStatusCode());
            String Status = String.valueof(res.getStatus());            
            if(StatusCode == 200){
                String xmlResBody = res.getBody();                
                Dom.Document doc = new Dom.Document();  
                doc.load(xmlResBody);  
                Dom.XMLNode rootElement = doc.getRootElement();  
                for ( Dom.XMLNode childElement : rootElement.getChildElements() ) {
                    system.debug(childElement.getName() + '-' + childElement.getText());
                    if(childElement.getName() == CRM_Constants.VAR_CONTENTS){
                        for (Dom.XMLNode detailElement : childElement.getChildElements()){                            
                            system.debug(detailElement.getName() + '-' + detailElement.getText());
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
            else{
                CRM_LoanDetailController.savelog(res,csList[0].id,adharMskDtl);
            }
        }
        return docList;
    }
    
    public static String getObjectType(Id recordId){
        String objectName = '';
        objectName = recordId.getSObjectType().getDescribe().getName();
        System.debug(objectName);
        return objectName;
    }
    /*
Method Name         :   getSignedURL
Created By          :   Birlasoft(Manjeet)
Creation date       :   06/04/2023
Description         :   This Mthod is used to generate url to get exact data(document) wgich is there on Amazons3.
Change details      : 
*/    
    @AuraEnabled
    public static String getSignedURL(String fileKey, Integer expires,String method, String recordId, Boolean checkResult){ 
        system.debug('filekey============>'+fileKey); 
		String configProductStr = LABEL.CRM_DefaultS3Bucket;
        DateTime createdDateTime;
        String objCaseID = recordID;
        if(getObjectType(recordId) == CRM_Constants.VAR_TASK){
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
        }else if(getObjectType(recordId) == CRM_Constants.VAR_EMAILMESSAGE){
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
        list<Case> csList = [Select id, CaseNumber,CRM_App_Id__r.CRM_Product__c,createdDate,
                             DataArchiva_Old_Id__c, CRM_First_DataArchiva_Record_Value__c 
                             FROM Case WHERE Id =:objCaseID];//Added by Akash for LCPS-296
        
        if(csList != null && !csList.isempty()){
            // Check if DataArchiva fields are populated and extract createddate from JSON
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
		if(getObjectType(recordId) == CRM_Constants.VAR_CAPCASE && !checkResult){
			configProductStr = LABEL.CRM_Default_UCL_Bucket;
		}
		  
        CRM_AWS_Credential__mdt aws= CRM_AWS_Credential__mdt.getInstance(configProductStr);
        if(aws!=null){
            String accessKey = aws.CRM_Access_Key__c;
            String secretKey = aws.CRM_Secret_Key__c;
            String bucketName =aws.CRM_Bucket_Name__c;
            String bucketRegion =aws.CRM_Bucket_Region__c;
            Datetime currentDateTime = Datetime.now();
            String dateOnly = currentDateTime.formatGmt(CRM_Constants.VAR_DTFORMT);
            String req =  dateOnly + '/'+ bucketRegion + CRM_Constants.VAR_AWSREQ;
            String xAmzCredentialStr = accessKey + '/' + req;
            String xAmzDate = currentDateTime.formatGmt(CRM_Constants.VAR_YRMDHS);
            String xAmzSignedHeaders = CRM_Constants.VAR_HOST;
            String host = bucketName + CRM_Constants.VAR_S3DOT + bucketRegion + CRM_Constants.VAR_AMZCOM;
            String location = CRM_Constants.VAR_HTTPS +host+ '/' + fileKey;
            String XAmzAlgorithm=CRM_Constants.VAR_XAmzSecurityToken;
            String canonicalRequest =
                method+ CRM_Constants.VAR_LINE_BREAK +
                '/' + uriEncode(fileKey, false) + CRM_Constants.VAR_LINE_BREAK +
                uriEncode(CRM_Constants.VAR_AMZALG, true) + CRM_Constants.VAR_EQUALS + uriEncode(CRM_Constants.VAR_AWSSHA, true) + '&' +
                uriEncode(CRM_Constants.VAR_AMZCRED, true) + CRM_Constants.VAR_EQUALS + uriEncode(xAmzCredentialStr, true) + '&' +
                uriEncode(CRM_Constants.VAR_AMZDT, true) + CRM_Constants.VAR_EQUALS + uriEncode(xAmzDate, true) + '&' +
                uriEncode(CRM_Constants.VAR_AMZEXP, true) + CRM_Constants.VAR_EQUALS + uriEncode(String.valueOf(expires), true) + '&' +
                uriEncode(CRM_Constants.VAR_AMZSING, true) + CRM_Constants.VAR_EQUALS + uriEncode(xAmzSignedHeaders, true) + CRM_Constants.VAR_LINE_BREAK +
                CRM_Constants.VAR_HOSTSEMC+host + CRM_Constants.VAR_NN +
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
            return location + '?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Credential=' + EncodingUtil.urlEncode(xAmzCredentialStr, CRM_Constants.VAR_UTF) + '&X-Amz-Date=' + xAmzDate + '&X-Amz-Expires=' + String.valueOf(expires) +'&X-Amz-Signature=' + signatureStr + '&X-Amz-SignedHeaders=host';      
        } 
        return null; 
    }
    public static string uriEncode(String input, Boolean encodeSlash) {
        String result = '';
        for (Integer i = 0; i < input.length(); i++) {
            String ch = input.substring(i, i + 1);
            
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
                        result += '%' + hexValue.substring(0, 2) + '%' + hexValue.substring(2);
                    } 
                }
        } 
        return result;
    }
	
    /*
    Method Name  : getArchivedCreatedDate
    Description  : Extracts 'createddate' from CRM_First_DataArchiva_Record_Value__c JSON. Returns fallback if not found.
    */
    private static DateTime getArchivedCreatedDate(String dataArchivaJson, DateTime fallbackDate) {
        if (String.isBlank(dataArchivaJson)) {
            return fallbackDate;
        }
        Map<String, Object> archiveData = (Map<String, Object>) JSON.deserializeUntyped(dataArchivaJson);
        String archiveCreatedDate = (String) archiveData.get('createddate');
        if (!String.isBlank(archiveCreatedDate)) {
            // Format is "2026-02-06 12:04:11.0" - strip milliseconds for DateTime.valueOfGmt
            if (archiveCreatedDate.contains('.')) {
                archiveCreatedDate = archiveCreatedDate.substringBefore('.');
            }
            return DateTime.valueOfGmt(archiveCreatedDate);
        }
        return fallbackDate;
    }

    /*
    Method Name  : getArchivedCaseNumber
    Description  : Extracts 'casenumber' from CRM_First_DataArchiva_Record_Value__c JSON. Returns null if not found.
    */
    private static String getArchivedCaseNumber(String dataArchivaJson) {
        if (String.isBlank(dataArchivaJson)) {
            return null;
        }
        Map<String, Object> archiveData = (Map<String, Object>) JSON.deserializeUntyped(dataArchivaJson);
        String archiveCaseNumber = (String) archiveData.get('casenumber');
        return String.isBlank(archiveCaseNumber) ? null : archiveCaseNumber;
    }

    /*
    Method Name  : getArchivedId
    Description  : Extracts 'id' from CRM_First_DataArchiva_Record_Value__c JSON. Returns null if not found.
    */
    private static String getArchivedId(String dataArchivaJson) {
        if (String.isBlank(dataArchivaJson)) {
            return null;
        }
        Map<String, Object> archiveData = (Map<String, Object>) JSON.deserializeUntyped(dataArchivaJson);
        String archiveId = (String) archiveData.get('id');
        return String.isBlank(archiveId) ? null : archiveId;
    }

	public class CRM_DocumentList{
        @AuraEnabled
        public List<CRM_DocumentData> docList{get;set;}
        @AuraEnabled
        public Boolean checkResult{get;set;}
    }
    
    public class CRM_DocumentData{
        @AuraEnabled
        public string docKey{get;set;}
        @AuraEnabled
        public string docName{get;set;}
        public CRM_DocumentData(){}
    }  
}
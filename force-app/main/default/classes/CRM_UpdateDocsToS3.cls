/*
Class Name          :   CRM_Update_Docs_To_S3
Created By          :   Birlasoft(Manjeet)
Creation date       :   01/04/2023
Description         :   This Batch is used to Post(Create) record in Amazon s3 against documents attched on Case.
Change details      : 
*/  
global class CRM_UpdateDocsToS3 implements Schedulable, Database.Batchable<sObject>, Database.AllowsCallouts {
    //Added by Akash for LCPS-240
    Map<Id,case> addressChangeReqMap = new Map<Id,case>();
    Map<Id,Case> s3FilePathUpdateMap = new Map<Id,Case>();
    List<CRM_Integration_Log__c> integrationLogList = new List<CRM_Integration_Log__c>();
    //Ended by Akash for LCPS-240
    global void execute(SchedulableContext ctx){
        Id batchJobId = Database.executeBatch(this, 50);
    }
    
    global Database.QueryLocator start(Database.BatchableContext BC) { 
        String query;
        if(!test.isRunningTest()){
            query = 'SELECT Id, ContentDocumentId FROM ContentVersion WHERE CreatedDate = LAST_N_DAYS:'+ String.valueOf(Label.CRM_S3Sync_Last_N_DAYS);//Added by Akash for configurable date last date LCPS-296
        }
        else{
            query = 'SELECT Id, ContentDocumentId FROM ContentVersion WHERE CreatedDate = LAST_N_DAYS:'+ String.valueOf(Label.CRM_S3Sync_Last_N_DAYS);
        }
        return Database.getQueryLocator(query);
    }
    
    global void execute(Database.BatchableContext BC, List<ContentVersion> cdlList) { 
       // try {
            Set<Id> conDoctSet = new Set<Id>();
            for(ContentVersion cv : cdlList){
                conDoctSet.add(cv.ContentDocumentId);
            }
            Map<Id,Id> conDocumentIdVsLinkedEntityIdMap = new  Map<Id,Id>();
            Map<Id,Case> csIdCaseMap = new  Map<Id,Case>();
            Map<Id,sobject> genericsObjectDataMap = new Map<Id,sobject>();//Added by Akash for configurable date last date LCPS-296
            
            //SOQL Changes added by Akash for LCPS-240 (typeof added since polymorphic relation)
            //SOQL changes added by Akash for LCPS-296 for Departmental Tasks file S3 Sync
            //SOQL changes added by Akash for LCPS-751 for EmailMessage file S3 Sync
            //SOQL CHANGES ADDED FOR Avoiding AADHAR FLAGGED CASES 
            for(ContentDocumentLink cdL : [SELECT Id, LinkedEntityId, ContentDocumentId, ContentDocument.Title,
                                           TYPEOF LinkedEntity WHEN Departmental_Task__c THEN CRM_CaseId__r.Status, CreatedDate, CRM_CaseId__r.CRM_Is_Aadhar_Masked__c END,
                                           TYPEOF LinkedEntity WHEN Case THEN CRM_Sub_Query_Descriptions__c,caseNumber , Id, CreatedDate, Status, CRM_Is_Aadhar_Masked__c END,
                                           TYPEOF LinkedEntity WHEN EmailMessage THEN Id, Parent.CaseNumber, Parent.Status, Parent.CRM_Is_Aadhar_Masked__c, Parent.CRM_App_Id__r.CRM_Product__c, CRM_Migration_Id__c, ParentId END
                                           FROM ContentDocumentLink 
                                           WHERE ContentDocumentId IN : conDoctSet]){                          
                //Added by Akash for configurable date last date LCPS-296
                if(String.valueof(cdL.LinkedEntityId)?.startsWith(CRM_Constants.VAR_500) && cdl.LinkedEntity != null){
                    system.debug('inside data');
                    //Added by Akash for LCPS-240
                    //Added by Akash for LCPS - 832
                    Case caseRec = new Case();
                    caseRec = cdl.LinkedEntity;
                    
                    system.debug('caseRec-->'+ caseRec);
                    system.debug('caseRec.CRM_Is_Aadhar_Masked__c-->'+ caseRec.CRM_Is_Aadhar_Masked__c);
                    system.debug('caseRec.CRM_Sub_Query_Descriptions__c-->'+ caseRec.CRM_Sub_Query_Descriptions__c);
                    system.debug('caseRec number-->'+ caseRec.caseNumber);
                    
                    //ADDED FOR Avoiding AADHAR FLAGGED CASES 
                    if(caseRec != null && caseRec.CRM_Is_Aadhar_Masked__c && (caseRec?.Status?.EqualsIgnoreCase(CRM_Constants.VAR_CLOSED) || 
										caseRec?.CRM_Sub_Query_Descriptions__c?.equalsIgnoreCase(System.Label.CRM_AddressChangeRequest))){
                                            system.debug('sub query of case is'+caseRec.CRM_Sub_Query_Descriptions__c);
                                            system.debug('casenumber is:'+caserec.caseNumber);
                        conDocumentIdVsLinkedEntityIdMap.put(cdL.ContentDocumentId, cdL.LinkedEntityId);
                        
                        if(String.isNotBlank(caseRec.CRM_Sub_Query_Descriptions__c) && caseRec.CRM_Is_Aadhar_Masked__c
                            && caseRec.CRM_Sub_Query_Descriptions__c.equalsIgnoreCase(System.Label.CRM_AddressChangeRequest)){
                                addressChangeReqMap.put(caseRec.Id, caseRec);
                                system.debug('inside data2');
                        }
                    }    
                    //Ended by Akash for LCPS-240
                }                          
                /*Added by Akash for configurable date last date LCPS-296*/
                if(cdl.LinkedEntity != null && String.valueof(cdL.LinkedEntityId?.getsobjecttype()).equalsIgnoreCase(CRM_Constants.VAR_TASK)){
                    Departmental_Task__c depTask = new Departmental_Task__c();
                    depTask = cdl.LinkedEntity;
                    if(depTask != null && depTask.CRM_CaseId__r?.CRM_Is_Aadhar_Masked__c && depTask.CRM_CaseId__c != null && depTask.CRM_CaseId__r?.Status?.EqualsIgnoreCase(CRM_Constants.VAR_CLOSED)){
                        conDocumentIdVsLinkedEntityIdMap.put(cdL.ContentDocumentId, cdL.LinkedEntityId);  
                    }
                }                             
                /*Ended by Akash for configurable date last date LCPS-296*/                                 
                /*Added by Akash for LCPS-751 Sync emailMessage related docs*/
                if(cdl.LinkedEntity != null && String.valueof(cdL.LinkedEntityId?.getsobjecttype()).equalsIgnoreCase(CRM_Constants.VAR_EMAILMESSAGE)){
                    //Added by Akash for LCPS-751 Sync emailMessage related docs
                    EmailMessage emMessage = new EmailMessage();
                    emMessage = cdl.LinkedEntity;
                    if(emMessage != null && emMessage.ParentId != null && emMessage.Parent?.CRM_Is_Aadhar_Masked__c && emMessage.Parent?.Status?.EqualsIgnoreCase(CRM_Constants.VAR_CLOSED)){
                        conDocumentIdVsLinkedEntityIdMap.put(cdL.ContentDocumentId, cdL.LinkedEntityId);
                    }
                    //Ended by Akash for LCPS-751 Sync emailMessage related docs
                }
                /*Ended by Akash for LCPS-751 Sync emailMessage related docs*/
            }             
            if(!conDocumentIdVsLinkedEntityIdMap?.isEmpty()){  

                //Changes added By Akash in existing SOQL LCPS-296
                for(Case cs : [SELECT Id, CaseNumber, CRM_Old_Case_Number__c, CRM_Migration_Id__c, CRM_App_Id__r.crm_product_external_id__C, 
                               CRM_App_Id__r.CRM_Product__c, CRM_App_Id__r.CRM_Loan_Status__c, CreatedDate
                               FROM Case 
                               where Id IN :conDocumentIdVsLinkedEntityIdMap.values()]){
                                   system.debug('inside data3');
                    csIdCaseMap.put(cs.Id, cs);
                }

                //Added by Akash for configurable date last date LCPS-296  
                for(Departmental_Task__c deptTask: [SELECT ID, Name, CRM_Migration_Id__c,CRM_CaseId__r.CRM_App_Id__r.CRM_Product__c,CRM_CaseId__r.CaseNumber, CRM_CaseId__c, CRM_Loan_Opportunity__r.CRM_Product__c, CreatedDate 
                                                    FROM Departmental_Task__c 
                                                    WHERE ID IN : conDocumentIdVsLinkedEntityIdMap.values() AND CRM_CaseId__r.Status = : CRM_Constants.VAR_CLOSED]){                                   
                    genericsObjectDataMap.put(deptTask.Id, deptTask);//This map can contain other object related details also for future purpose
                }
                //Ended by Akash for configurable date last date LCPS-296

                /*Added by Akash for LCPS-751 Sync emailMessage related docs*/
                for(EmailMessage eMessage : [SELECT ID, Parent.CaseNumber, Parent.Status, Parent.CRM_App_Id__r.CRM_Product__c, CRM_Migration_Id__c 
                                            FROM EmailMessage
                                            WHERE ID IN: conDocumentIdVsLinkedEntityIdMap.values() AND Parent.Status = : CRM_Constants.VAR_CLOSED]){
                    genericsObjectDataMap.put(eMessage.Id, eMessage);                                
                }
                /*Ended by Akash for LCPS-751 Sync emailMessage related docs*/  

                list<ContentDocument> cdList = [SELECT Id, Title, FileExtension, FileType FROM ContentDocument WHERE Id = :conDocumentIdVsLinkedEntityIdMap.keySet()];  
                Map<Id,ContentDocument> cdMap = new Map<Id,ContentDocument>();
                if(!cdList.isEmpty()){
                    for(ContentDocument cd : cdList){
                        cdMap.put(cd.Id, cd);
                    }
                }
                
                list<ContentDocument> toDeleteCdList = new list<ContentDocument>();

                for(ContentVersion cv : [SELECT Is_Masked__c, ContentDocument.title, ContentDocumentId, ContentLocation, ContentSize, ContentUrl, Description,
                                         FileExtension, FileType, Id, PathOnClient, Title, VersionData, VersionDataUrl
                                         FROM ContentVersion WHERE ContentDocumentId =: cdMap.keySet()]) {

                    String lnkdEntityId = conDocumentIdVsLinkedEntityIdMap.get(cv.ContentDocumentId);
                    /*Added by Akash for configurable date last date LCPS-296*/
                                             
                                             system.debug('inside data4');

                    String caseNum = csIdCaseMap.containsKey(lnkdEntityId) ? csIdCaseMap.get(lnkdEntityId)?.CaseNumber  : 
                    genericsObjectDataMap.containsKey(lnkdEntityId) && String.valueOf(genericsObjectDataMap.get(lnkdEntityId).getsobjecttype())?.equalsIgnoreCase(CRM_Constants.VAR_TASK)?
                        ((Departmental_Task__c)genericsObjectDataMap.get(lnkdEntityId)).CRM_CaseId__r?.CaseNumber: '';  
                    
                     String prodCode = csIdCaseMap.containsKey(lnkdEntityId) ? csIdCaseMap.get(lnkdEntityId).CRM_App_Id__r?.CRM_Product__c :
                     genericsObjectDataMap.containsKey(lnkdEntityId) && String.valueOf(genericsObjectDataMap.get(lnkdEntityId).getsobjecttype()).equalsIgnoreCase(CRM_Constants.VAR_TASK) ? 
                        ((Departmental_Task__c)genericsObjectDataMap.get(lnkdEntityId)).CRM_CaseId__r?.CRM_App_Id__r?.CRM_Product__c: ''; 

                    /*Ended by Akash for configurable date last date LCPS-296*/


                    /*Added by Akash for LCPS-751 Sync emailMessage related docs*/
                    if(String.isBlank(caseNum) && 
                       genericsObjectDataMap.containsKey(lnkdEntityId) &&
                        String.valueOf(genericsObjectDataMap.get(lnkdEntityId).getsobjecttype()).equalsIgnoreCase(CRM_Constants.VAR_EMAILMESSAGE)){
                        caseNum = ((EmailMessage)genericsObjectDataMap.get(lnkdEntityId)).Parent?.CaseNumber;
                    }
                    if(String.isBlank(prodCode) && 
                       genericsObjectDataMap.containsKey(lnkdEntityId) &&
                        String.valueOf(genericsObjectDataMap.get(lnkdEntityId).getsobjecttype()).equalsIgnoreCase(CRM_Constants.VAR_EMAILMESSAGE)){
                        prodCode = ((EmailMessage)genericsObjectDataMap.get(lnkdEntityId)).Parent?.CRM_App_Id__r?.CRM_Product__c;
                    }
                    /*Ended by Akash for LCPS-751 Sync emailMessage related docs*/

                    String cred;
                    String filename;
                    //Added by Akash for configurable date last date LCPS-296 due to special characters creating issues
                    cv.title = (cv.title).replaceAll('[^a-zA-Z0-9\\s+]', '');
                    cv.title = (cv.title).replaceAll('[-+.^:,]','');
                                             
                    if(genericsObjectDataMap != null && genericsObjectDataMap.containsKey(lnkdEntityId) && 
                       String.valueOf(genericsObjectDataMap.get(lnkdEntityId).getsobjecttype()).equalsIgnoreCase(CRM_Constants.VAR_TASK)){
                        //To avoid open task deault bucket change preview issues
                         cred = !String.isblank(prodCode) && CRM_ProductVsNamedCredMapping__mdt.getinstance(prodCode) != null
                                ? CRM_ProductVsNamedCredMapping__mdt.getinstance(prodCode).CRM_NamedCredential__c
                                : ((Departmental_Task__c)genericsObjectDataMap.get(lnkdEntityId)).CreatedDate >= (DateTime)JSON.deserialize('"' + LABEL.CRM_Old_S3_Bucket_Sync_Date + '"', DateTime.class) ?
                                    LABEL.CRM_DefaultS3Bucket : LABEL.CRM_Default_UCL_Bucket;
                        
                        if(String.isNotBlank(((Departmental_Task__c)genericsObjectDataMap.get(lnkdEntityId)).CRM_Migration_Id__c)){
                            filename = CRM_Constants.VAR_TASKS+((Departmental_Task__c)genericsObjectDataMap.get(lnkdEntityId)).CRM_Migration_Id__c+'/'+cv.Title+'/'+cv.Title+'.'+cv.FileExtension;
                        }else{
                            filename = CRM_Constants.VAR_TASKS+((Departmental_Task__c)genericsObjectDataMap.get(lnkdEntityId)).Id+'/'+cv.Title+'/'+cv.Title+'.'+cv.FileExtension;
                        }
                    }
                    
                    /*Added by Akash for LCPS-751 Sync emailMessage related docs*/
                    else if(genericsObjectDataMap != null && 
                            genericsObjectDataMap.containsKey(lnkdEntityId) && 
                            String.valueOf(genericsObjectDataMap.get(lnkdEntityId).getsobjecttype()).equalsIgnoreCase(CRM_Constants.VAR_EMAILMESSAGE)){


                        cred = !String.isblank(prodCode) && CRM_ProductVsNamedCredMapping__mdt.getinstance(prodCode) != null
                        ? CRM_ProductVsNamedCredMapping__mdt.getinstance(prodCode).CRM_NamedCredential__c
                        : String.isBlank(((EmailMessage)genericsObjectDataMap.get(lnkdEntityId)).CRM_Migration_Id__c) ?
                        LABEL.CRM_DefaultS3Bucket : LABEL.CRM_Default_UCL_Bucket;   
                        
                        
                        if(String.isNotBlank(((EmailMessage)genericsObjectDataMap.get(lnkdEntityId)).CRM_Migration_Id__c)){
                            filename = CRM_Constants.VAR_EMAILMESSAGES+((EmailMessage)genericsObjectDataMap.get(lnkdEntityId)).CRM_Migration_Id__c+'/'+cv.Title+'/'+cv.Title+'.'+cv.FileExtension;
                        }else{
                            filename = CRM_Constants.VAR_EMAILMESSAGES+((EmailMessage)genericsObjectDataMap.get(lnkdEntityId)).Id+'/'+cv.Title+'/'+cv.Title+'.'+cv.FileExtension;   
                        }
                    }
                    /*Ended by Akash for LCPS-751 Sync emailMessage related docs*/

                    else{
                        /* Added by Akash for LCPS-296*/
                        //To avoid open Cases deault bucket change preview issues
                        cred = !String.isblank(prodCode) && CRM_ProductVsNamedCredMapping__mdt.getinstance(prodCode) != null
                                    ? CRM_ProductVsNamedCredMapping__mdt.getinstance(prodCode).CRM_NamedCredential__c
                                    : ((Case)csIdCaseMap.get(lnkdEntityId))?.CreatedDate >= (DateTime)JSON.deserialize('"' + LABEL.CRM_Old_S3_Bucket_Sync_Date + '"', DateTime.class) ?
                                        LABEL.CRM_DefaultS3Bucket : LABEL.CRM_Default_UCL_Bucket;

                        if((String.isNotBlank(csIdCaseMap?.get(lnkdEntityId)?.CRM_Old_Case_Number__c)
                            && String.isNotBlank(csIdCaseMap?.get(lnkdEntityId)?.CRM_Migration_Id__c))){
                                
                                if(cred == LABEL.CRM_DefaultS3Bucket){
                                    filename = CRM_Constants.VAR_CASES+csIdCaseMap.get(lnkdEntityId).CRM_Old_Case_Number__c+'/'+cv.Title+'/'+cv.Title+'.'+cv.FileExtension;  
                                }else{
                                    filename = CRM_Constants.VAR_CASE1+csIdCaseMap.get(lnkdEntityId).CRM_Old_Case_Number__c+'/'+cv.Title+'/'+cv.Title+'.'+cv.FileExtension;    
                                } 
                            }else{
                            filename = CRM_Constants.VAR_CASE1+caseNum+'/'+cv.Title+'/'+cv.Title+'.'+cv.FileExtension;
                        }
                        /* Ended by Akash for LCPS-296*/
                    }
                   
                    //Code changes ended by Akash for Departmental Tasks file S3 Sync
                    String downloadFileName = cv.Title+'.'+cv.FileExtension;                         
                    if(filename.containsWhitespace()){
                        filename = filename.replace(' ','%20');
                    }
                    String fileType = CRM_AadharMasking.ContentType(cv.FileType);
                    Blob fileBlob = cv.VersionData;   //Binary of the File.
                    //Current Date and Time formatted in different ways.
                    String longDate = Datetime.now().formatGMT(CRM_Constants.VAR_YRMDHS);                         
                    String shortDate = Datetime.now().formatGMT(CRM_Constants.VAR_DTFORMT);
                    String formattedDateString = Datetime.now().formatGMT(CRM_Constants.VAR_EDMYHMS);
                    //Variables User in the Signiture Process
                    String algorithmName = CRM_Constants.VAR_ALGO;
                    String algorithmUsed = CRM_Constants.VAR_AWSSHA;
                    String headersInSigniture = CRM_Constants.VAR_DTHSTAMZ;
                    
                    CRM_AWS_Credential__mdt aws = CRM_AWS_Credential__mdt.getInstance(cred);                                             
                    //User Variables
                    String key = aws.CRM_Access_Key__c;           
                    String secret = aws.CRM_Secret_Key__c;    
                    String method = CRM_Constants.VAR_PUT; 
                    String region = aws.CRM_Bucket_Region__c;//Your AWS region name.
                    String service = CRM_Constants.VAR_S3;//S3 is the Aws Service You are using.
                    String host = aws.CRM_Bucket_Name__c+'.'+service+'.'+region+ CRM_Constants.VAR_AMZCOM;  //Where you are posting the object.
                    
                                             //Calculated Variables
                    String url = CRM_Constants.VAR_HTTPS + aws.CRM_Bucket_Name__c + '.' + service + '.' + region + CRM_Constants.VAR_AMZCOM + '/' + filename;                        
                    Blob paylodHashing = Crypto.generateDigest(CRM_Constants.VAR_SHA, fileBlob);
                    String hashedPaylod = EncodingUtil.convertToHex(paylodHashing);
                    String credential = key +'/'+ shortDate +'/'+ region +'/'+ service +'/'+CRM_Constants.VAR_AWS4REQ;                                             
                    //Create Canonical Request String, Hash it, then convert to hex.
                    String canonicalRequest  =  method + CRM_Constants.VAR_LINE_BREAK + 
                        '/'+ filename + CRM_Constants.VAR_LINE_BREAK + 
                        CRM_Constants.VAR_LINE_BREAK +      //If you want to add a Path do so here, just like the filename (this will need to be Uri Encoded)
                        CRM_Constants.VAR_DT+ formattedDateString + CRM_Constants.VAR_LINE_BREAK +
                        CRM_Constants.VAR_HOSTSEMC+ host + CRM_Constants.VAR_LINE_BREAK +
                        CRM_Constants.VAR_XAMZCON+ hashedPaylod + CRM_Constants.VAR_LINE_BREAK+
                        CRM_Constants.VAR_AMXDT+ longDate + CRM_Constants.VAR_LINE_BREAK+
                        CRM_Constants.VAR_LINE_BREAK + 
                        headersInSigniture + CRM_Constants.VAR_LINE_BREAK + 
                        hashedPaylod;
                    Blob canonicalHash = Crypto.generateDigest(CRM_Constants.VAR_SHA, Blob.valueof(canonicalRequest));
                    String canonicalHashString = EncodingUtil.convertToHex(canonicalHash);                                             
                    
                    //Create String To Sign String, Hash it, then convert to hex.
                    String stringToSign =   algorithmUsed + CRM_Constants.VAR_LINE_BREAK + 
                        longDate + CRM_Constants.VAR_LINE_BREAK + 
                        shortDate +'/'+ region +'/'+ service +'/' +CRM_Constants.VAR_AWS4REQ + CRM_Constants.VAR_LINE_BREAK +
                        canonicalHashString;
                    
                    //Create Signing Key by Hashing, then convert to hex.
                    Blob KDate = Crypto.generateMac(algorithmName, Blob.valueof(shortDate), Blob.valueof(CRM_Constants.VAR_AWS4+ secret));
                    Blob kRegion = Crypto.generateMac(algorithmName, Blob.valueof(region), KDate);
                    Blob kService = Crypto.generateMac(algorithmName, Blob.valueof(service), kRegion);
                    Blob signingKey = Crypto.generateMac(algorithmName, Blob.valueof(CRM_Constants.VAR_AWS4REQ), kService);                                             
                    
                    //Create the signature by Hashing the String To Sign and Signing Key together.
                    Blob blobSignature = Crypto.generateMac(algorithmName, Blob.valueof(stringToSign), signingKey);
                    String signature = EncodingUtil.convertToHex(blobSignature);
                    //Create the Http Request.
                    HttpRequest req = new HttpRequest();
                    req.setMethod(method);
                    req.setEndpoint(url);
                    req.setHeader(CRM_Constants.VAR_HEADER_AUTHORIZATION, algorithmUsed + CRM_Constants.VAR_CRED 
                                + credential + CRM_Constants.VAR_SIGHED +   headersInSigniture + CRM_Constants.VAR_SIGN+ signature);
                    req.setHeader(CRM_Constants.VAR_DATE, formattedDateString);
                    req.setHeader(CRM_Constants.VAR_HOST, host);
                    req.setHeader(CRM_Constants.VAR_XAMZ, hashedPaylod);
                    req.setHeader('x-amz-date', longDate);
                    req.setHeader('content-type', fileType);
                    if(cv.FileExtension == 'png' || cv.FileExtension == 'jpeg' || cv.FileExtension == 'jpg'){
                        req.setHeader('mime-type', fileType);//Added by Akash for configurable date last date LCPS-296
                        req.setHeader('Content-Disposition', 'inline; filename='+downloadFileName);    
                    }else{
                        req.setHeader('Content-Disposition', 'attachment; filename='+downloadFileName);//Added by AKASH for lcps 296
                    }
                    req.setBodyAsBlob(fileBlob);
                    //Submit the Request.
                    Http http = new Http();
                    HTTPResponse res;
                    if(!Test.isRunningTest()){
                        res = CRM_CalloutUtil.apiCallout(null, '', req);
                    }
                    else{
                        res = CRM_CalloutUtil.apiCallout(CRM_Utility.getWebServiceDetails(CRM_Constants.VAR_ADHARCARDMASKING), '', req);
                    }
                    //Changes added by Akash for LCPS-296 Safety check in old code by Birlasoft
                    //Added by AKASH FOR LCPS-240
                    if (res.getStatusCode() == Integer.valueOf(CRM_Constants.VAR_201)
                        || res.getStatusCode() == Integer.valueOf(CRM_Constants.VAR_202)
                        || res.getStatusCode() == Integer.valueOf(CRM_Constants.VAR_203)
                        || res.getStatusCode() == Integer.valueOf(CRM_Constants.VAR_204)
                        || res.getStatusCode() == Integer.valueOf(CRM_Constants.VAR_200)){
                            if(addressChangeReqMap.containsKey(lnkdEntityId) && CV.Is_Masked__c == TRUE){
                                s3FilePathUpdateMap.put(lnkdEntityId, new Case(id = lnkdEntityId, CRM_S3_Aadhar_File_Path__c = url));
                            }
                            //Ended by AKASH FOR LCPS-240
                            toDeleteCdList.add(cdMap.get(cv.ContentDocumentId));
                        }else{
                            CRM_WebService__mdt adharMskDtl = CRM_Utility.getWebServiceDetails(CRM_Constants.VAR_ADHARCARDMASKING);
                            adharMskDtl.CRM_ServiceEndPoint__c = url;
                            adharMskDtl.CRM_RequestType__c = method;
                            /* MODIFIED by Akash since it was throwing exception of char length and when fixed giving DML uncommited work pending,old code was not bulk parameterized and was running for per record*/
                            CRM_Integration_Log__c intLog = new CRM_Integration_Log__c(CRM_Flow_Name__c = CRM_Constants.VAR_S3_SYNC_CALL, CRM_Status_Code__c = res.getStatusCode(),
                                                                                    CRM_Description__c = res.getBody() != null && res.getBody().length() > 32000 ? res.getBody().substring(0, 31999):res.getBody());
                            /*Code changes added by Akash for Departmental Tasks file S3  Sync*/
                            String objectName = csIdCaseMap.containsKey(lnkdEntityId) ? 
                                Id.valueOf(csIdCaseMap.get(lnkdEntityId).id).getSObjectType().getDescribe().getName() :
                            genericsObjectDataMap.containsKey(lnkdEntityId)?
                                Id.valueOf(genericsObjectDataMap.get(lnkdEntityId).id).getSObjectType().getDescribe().getName(): '';
                            /*Code changes ended by Akash for Departmental Tasks file S3  Sync*/
                            if(objectName == CRM_Constants.VAR_OPPORTUNITY)
                                intLog.CRM_Loan_App__c = csIdCaseMap.get(lnkdEntityId).id;
                            if(objectName == CRM_Constants.VAR_CAPCASE)
                                intLog.CRM_Case__c = csIdCaseMap.get(lnkdEntityId).id;
                            if(objectName == CRM_Constants.VAR_DEP_TASK)
                                intLog.CRM_Departmental_Task__c = genericsObjectDataMap.get(lnkdEntityId).id;
                            integrationLogList.add(intLog);
                            /* Ended by Akash*/
                        }                          
                } 
                //Added by AKASH FOR LCPS-240
                if(s3FilePathUpdateMap != null && s3FilePathUpdateMap.values() != null){
                    Database.Update(s3FilePathUpdateMap.values(), false);
                }
                if(integrationLogList != null && integrationLogList.size() > 0){
                    Database.Insert(integrationLogList, false);  
                }
                //Ended by AKASH FOR LCPS-240
                if(!toDeleteCdList.isempty()){
                    delete toDeleteCdList;
                }
            }
      /*  } catch(Exception e) {
            System.debug('ERROR LINE => ' + e.getLineNumber());
    		System.debug('ERROR STACK => ' + e.getStackTraceString());
            //CRM_Integration_Log__c intLog = new CRM_Integration_Log__c(CRM_Flow_Name__c = CRM_Constants.VAR_DOCSYNCFLOWNAME, CRM_Description__c = e.getMessage()!=null && e.getMessage().length()> 32000 ? e.getMessage().substring(0, 31999):e.getMessage());
            //Insert intLog;
            String errorDesc = e.getMessage()!=null && e.getMessage().length()>32000
                                ? e.getMessage().substring(0,31999)
                                : e.getMessage();

                    errorDesc += '\nLine Number: ' + e.getLineNumber();
                    errorDesc += '\nStack Trace: ' + e.getStackTraceString();

            CRM_Integration_Log__c intLog = new CRM_Integration_Log__c(
                CRM_Flow_Name__c = CRM_Constants.VAR_DOCSYNCFLOWNAME,
                CRM_Description__c = errorDesc
            );

    insert intLog;
        }    */   
    }   
    
    global void finish(Database.BatchableContext BC) {
        //Added by AKASH FOR LCPS-240
        CRM_CKYCApiSync runCKYCBatch = new CRM_CKYCApiSync();
        Id batchJobId = Database.executeBatch(runCKYCBatch, Integer.ValueOf(Label.CRM_CKYC_Batch_Size));
        //Ended by AKASH FOR LCPS-240
    }
}
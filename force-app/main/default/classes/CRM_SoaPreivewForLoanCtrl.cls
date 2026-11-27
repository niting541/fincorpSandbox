/*
Class Name          :   CRM_SoaPreivewForLoanCtrl
Created By          :   Birlasoft
Creation date       :   1/10/2023
Description         :   
*/
public without sharing  class CRM_SoaPreivewForLoanCtrl {
    //public static integer soaApiResponse;//added byLCPS-979
    public static Map<Id, String> oppIdToSoaResponse = new Map<Id, String>();//added by pavan LCPS-979
    @AuraEnabled
    public static Map<ID, String> getRelatedFilesByRecordId(String recordId) {
        List<ContentDocumentLink> files = [SELECT Id,ContentDocumentId,ContentDocument.CreatedDate FROM ContentDocumentLink 
                                           WHERE LinkedEntityId = :recordId order by ContentDocument.CreatedDate desc];
        List<ID> fileIDs = new List<ID>();
        for (ContentDocumentLink docLink : files) {
            fileIDs.add(docLink.ContentDocumentId);
        }
        
        // Filter PDF files 
        List<ContentVersion> docs = [SELECT ContentDocumentId, FileExtension, Title 
                                     FROM ContentVersion WHERE ContentDocumentId IN : fileIDs AND FileExtension='pdf' 
                                     order by ContentDocument.CreatedDate desc LIMIT 1];
        Map<ID, String> mapIdTitle = new Map<ID, String>();
        for (ContentVersion docLink : docs) {
            mapIdTitle.put(docLink.ContentDocumentId, docLink.Title);
        }
        system.debug('mapIdTitle==>'+mapIdTitle);
        return mapIdTitle;
        
    }   
    /*@AuraEnabled
public static String generateSOAFromLoanId(String LoanId,String startDt, String endDt) {
List< Opportunity > oppList = [SELECT Id,Account.Name, Account.PersonBirthdate , Account.Phone, Account.RecordType.Name, CRM_LMS_ApplicationId__c, CRM_LAN_Loan_Account_No__c, CRM_Product__c,
} */
    
    
    
    public class SOARequestWrapper {
        @AuraEnabled public String loanId {get; set;}
        @AuraEnabled public String startDate {get; set;}
        @AuraEnabled public String endDate {get; set;}
        @AuraEnabled public String subQuery {get; set;} 
    }
    
    @AuraEnabled
    public static String generateSOAFromLoanId(SOARequestWrapper request) {
        
        
        String loanId   = request.loanId;
        String startDt  = request.startDate;
        String endDt    = request.endDate;
        String subQuery = request.subQuery;
        
        System.debug('LoanId: ' + loanId);
        System.debug('Start Date: ' + startDt);
        System.debug('End Date: ' + endDt);
        System.debug('SubQuery: ' + subQuery);
        
        List<Opportunity> oppList = [
            SELECT Id, Account.Name, Account.PersonBirthdate, Account.Phone,
            Account.RecordType.Name, CRM_LMS_ApplicationId__c,
            CRM_LAN_Loan_Account_No__c, CRM_Product__c,
            CRM_Product_External_ID__c, CRM_Purgingflag__c,
            Account.CRM_Customer_ID__c
            FROM Opportunity
            WHERE Id = :loanId
        ];
        
        if(oppList.size()>0){ 
            
            Opportunity opp = oppList[0];
            Boolean isRetail = false;//ADDED BY PAVAN LCPS-998
            if(opp?.Account?.RecordType?.Name.equalsIgnoreCase(CRM_Constants.VAR_RETAIL_VALUE)){//ADDED BY PAVAN LCPS-998
                isRetail = true;
            }
            List < CRM_Integration_Mapping__mdt > JsonDynamic = CRM_Utility.getInteMappParmDetails(CRM_Constants.VAR_SOA_ASYNC_API);
            // Date startDate = startDt;
            // Date endDate = endDt;
            //Added By Jilan for Bug Fix Date-1
            List<String> soaODProductList = String.isNotBlank(Label.CRM_RPS_OD_Product) ? Label.CRM_RPS_OD_Product.split(',') : null;//LCPS-923 Added by Jyothsna
            Date startDate = null;
            System.debug('startDt==>'+startDt);
            System.debug('endDt==>'+endDt);
            if (startDt != null && startDt != '')
                startDate = Date.valueOf(startDt);
            
            Date endDate = null;
            if (endDt != null && endDt != '')
                endDate = Date.valueOf(endDt);
            //End By Jilan for Bug Fix Date-1
            System.debug('startDatebefore format==>'+startDate);
            System.debug('endDatebefore format==>'+endDate);
            Datetime inputDateTimeStartDate = Datetime.newInstance(startDate.year() , startDate.month() , startDate.day() );
            Datetime inputDateTimeEndDate = Datetime.newInstance(endDate.year() , endDate.month() , endDate.day() );
            String requestId; 
            String webServiceDetails;
            Map<String,String> mapSOA= new Map<String,String>();
            //LCPS-923 Added by Jyothsna -- Start
            if (String.isNotBlank(oppList[0]?.CRM_Product__c ) && soaODProductList.contains(oppList[0]?.CRM_Product__c?.toUppercase()) ) {
                String startDateODSOA =  inputDateTimeStartDate.format(CRM_Constants.VAR_DEFAULT_DATE_FORMAT1);//LCPS-923
                String endDateODSOA =  inputDateTimeEndDate.format(CRM_Constants.VAR_DEFAULT_DATE_FORMAT1);//LCPS-923
                System.debug('startDateODSOA==>'+startDateODSOA);
                System.debug('endDateODSOA==>'+endDateODSOA);
                requestId = CRM_Utility.generateRequestId();
                System.debug('requestId========='+requestId);
                String clientNumber = String.isNotBlank(opp.Account.CRM_Customer_ID__c) ? opp.Account.CRM_Customer_ID__c : '';
                mapSOA.put(CRM_Constants.VAR_StartDate_SOA_OD_Product, startDateODSOA);
                mapSOA.put(CRM_Constants.VAR_EndDate_SOA_OD_Product, endDateODSOA);
                mapSOA.put(CRM_Constants.VAR_REQUESTID, requestId);
                mapSOA.put(CRM_Constants.VAR_SOA_CLIENT_NUMBER, clientNumber);
                System.debug('mapSOA==>'+mapSOA);
                webServiceDetails = CRM_Constants.VAR_SOA_FOR_OD_Product_API;
            }////LCPS-923 Added by Jyothsna--end
            else{ 
                String startDateSOA=inputDateTimeStartDate.format(CRM_Constants.VAR_DEFAULT_DATE_FORMAT); 
                String endDateSOA=inputDateTimeEndDate.format(CRM_Constants.VAR_DEFAULT_DATE_FORMAT);
                if(JsonDynamic.size()>0){
                    mapSOA = CRM_Utility.generateJSON(opp,JsonDynamic,mapSOA);
                }
                requestId = CRM_Utility.generateRequestId();
                mapSOA.put(CRM_Constants.VAR_FROMDATE, startDateSOA); 
                mapSOA.put(CRM_Constants.VAR_TODATE, endDateSOA);
                mapSOA.put(CRM_Constants.VAR_REQUESTID, requestId);
                System.debug('mapSOA==>'+mapSOA);
                webServiceDetails = CRM_Constants.VAR_SOA_ASYNC_API;
            }
            if(mapSOA.size()>0){
                HttpResponse response;
                if(!Test.isRunningTest()){
                    CRM_CalloutUtil.CRM_ResponseWrapper docWrap = CRM_CalloutUtil.getAsyncSOAResponse(mapSOA,webServiceDetails);
                    response = docWrap.response;
                    if(subQuery == CRM_Constants.VAR_PRC_REFUND && response.getStatusCode() != Integer.valueOf(Label.CRM_SOA_Success_Response)){
                        
                        insert new CRM_Integration_Log__c(
                            CRM_Flow_Name__c = CRM_Constants.VAR_PENNYDROPSOAAPI,
                            CRM_Loan_App__c = loanId,
                            CRM_Description__c = CRM_Constants.VAR_SOAAPIFAILED + response.getStatusCode()
                        );
                    }
                    if(subQuery == CRM_GenerateDoc_Constants.VAR_EMI_HOLD_REQUEST && response.getStatusCode() != Integer.valueOf(Label.CRM_SOA_Success_Response)){
                        
                        insert new CRM_Integration_Log__c(
                            CRM_Flow_Name__c = CRM_GenerateDoc_Constants.VAR_EMI_HOLD_SOA_API,
                            CRM_Loan_App__c = loanId,
                            CRM_Description__c = CRM_Constants.VAR_SOAAPIFAILED + response.getStatusCode()
                        );
                    }
                    system.debug('responceee-->'+response.getBody());
                }
                else{
                    if (String.isNotBlank(oppList[0]?.CRM_Product__c ) && soaODProductList.contains(oppList[0]?.CRM_Product__c?.toUppercase()) ) {
                        CRM_WebService__mdt apiDetails = [select Id,Label, CRM_Mock_Response__c from CRM_WebService__mdt where label =: webServiceDetails];
                        HttpResponse responsemock = new HttpResponse();
                        responsemock.setStatusCode(200);
                        responsemock.setBody(apiDetails.CRM_Mock_Response__c);
                        system.debug('Mock response in test-->'+apiDetails.CRM_Mock_Response__c);
                        response = responsemock;
                        system.debug('responceee in test-->'+response.getBody());
                    }
                    else{
                        CRM_WebService__mdt apiDetails = CRM_WebService__mdt.getInstance(webServiceDetails);
                        HttpResponse responsemock = new HttpResponse();
                        responsemock.setStatusCode(200);
                        responsemock.setBody(apiDetails.CRM_Mock_Response__c);
                        system.debug('Mock response in test-->'+apiDetails.CRM_Mock_Response__c);
                        response = responsemock;
                        system.debug('responceee in test-->'+response.getBody());
                    }
                }
                //LCPS-923 Added by Jyothsna--Start
                Blob pdfBlob;
                if (String.isNotBlank(oppList[0]?.CRM_Product__c ) && soaODProductList.contains(oppList[0]?.CRM_Product__c?.toUppercase()) ) {
                    System.debug('pdfBlob------->'+pdfBlob);
                    if (response.getStatusCode() >= Integer.valueOf(CRM_Constants.VAR_200) && response.getStatusCode() <= Integer.valueOf(CRM_Constants.VAR_204)) {
                        System.debug('response==>'+response);
                        System.debug('response==>'+response.getBody());
                        
                        Map<String, Object> root = (Map<String, Object>) JSON.deserializeUntyped(response.getBody());
                        Map<String, Object> details = (Map<String, Object>) root.get(CRM_Constants.VAR_SOA_Report_Details);
                        List<Object> responses = (List<Object>) details.get(CRM_Constants.VAR_RESPONSEMESSAGE);
                        String responseLine = (String) responses[0];
                        System.debug('responseLine------->'+responseLine);
                        String base64Str = responseLine.replace(CRM_Constants.VAR_SOAENCODED_64_PDF, '').trim();
                        pdfBlob = EncodingUtil.base64Decode(base64Str);
                        
                        //ADDED BY PAVAN LCPS-998
                        Map<String, Object> inputMap = new Map<String, Object>();
                        inputMap.put(CRM_Constants.VAR_FILEBLOB , pdfBlob);
                        inputMap.put(CRM_Constants.VAR_IS_RETAIL , isRetail);
                        inputMap.put(CRM_Constants.VAR_DOC_FILENAME , CRM_Constants.VAR_DOC_TYPE_STATEMENTOFACCOUNT);
                        inputMap.put(CRM_GenerateDoC_Constants.VAR_OPPRECORD , opp);
                        // pdfBlob = CRM_DocGenCtrl.passwordProtectCtrl(inputMap);
                        createContentVersionSOA(pdfBlob,loanId);
                    } 
                    System.debug('Status Code:--->' + response.getStatusCode());
                    System.debug('Response Body:-->' + response.getBody());
                    
                }//LCPS-923 Added by Jyothsna--end
                else{
                    if (SubQuery != CRM_GenerateDoc_Constants.VAR_EMI_HOLD_REQUEST){ // to avoid uncomitted work pending error when performing retry for EMI hold cases due to dml
                    opp.CRM_Request_Id__c =  requestId;
                    opp.CRM_Response__c = response.getBody();                    
                    update opp;
                    updateRefundCaseResponse(opp.Id, response.getBody());//added by pavan LCPS-979
                    }                    
                }
                return 'Success';
            }
        }
        return 'error';
    }
    
   /*@AuraEnabled
public static String getProtectedSOABase64(Id loanId) {

    ContentVersion version = [
        SELECT VersionData
        FROM ContentVersion
        WHERE ContentDocumentId IN (
            SELECT ContentDocumentId
            FROM ContentDocumentLink
            WHERE LinkedEntityId = :loanId
        )
        ORDER BY CreatedDate DESC
        LIMIT 1
    ];

    Opportunity opp = [
        SELECT Id, Account.Name, Account.PersonBirthdate,
               Account.Phone, Account.RecordType.Name
        FROM Opportunity
        WHERE Id = :loanId
        LIMIT 1
    ];

    Boolean isRetail = 
        opp.Account.RecordType.Name == CRM_Constants.VAR_RETAIL_VALUE;

    Map<String,Object> inputMap = new Map<String,Object>{
        CRM_Constants.VAR_FILEBLOB => version.VersionData,
        CRM_Constants.VAR_IS_RETAIL => isRetail,
        CRM_GenerateDoC_Constants.VAR_OPPRECORD => opp
    };

    Blob protectedBlob = CRM_DocGenCtrl.passwordProtectCtrl(inputMap);

    return EncodingUtil.base64Encode(protectedBlob);
}*/
    //Added by pavan LCPS-979
    private static void updateRefundCaseResponse(Id opportunityId, String responseBody) {
        if (String.isBlank(responseBody) || opportunityId == null) {
            return;
        }
        
        /* List<Case> caseList = [SELECT Id, CRM_Response__c FROM Case
WHERE CRM_App_Id__c = :opportunityId AND CRM_Sub_Query_Descriptions__c = :CRM_Constants.VAR_PRC_REFUND AND Status = :CRM_Constants.VAR_CASE_STATUS_WORKING AND CRM_Digi_KYC_URL__c = NULL AND CRM_Initiate_KYC_Date__c = NULL ORDER BY CreatedDate DESC LIMIT 1];

*/
        List<Case> caseList = new List<Case>();
        List<Case> refundCases = [SELECT Id, CRM_Response__c FROM Case
                                  WHERE CRM_App_Id__c = :opportunityId AND CRM_Sub_Query_Descriptions__c = :CRM_Constants.VAR_PRC_REFUND AND Status = :CRM_Constants.VAR_CASE_STATUS_WORKING AND CRM_Digi_KYC_URL__c = NULL AND CRM_Initiate_KYC_Date__c = NULL ORDER BY CreatedDate DESC LIMIT 1];
        
        if (!refundCases.isEmpty() && refundCases.size()>0) {
            caseList.add(refundCases[0]);
        }
        List<Case> emiHoldCases = [SELECT Id, CRM_Response__c FROM Case  WHERE  CRM_App_Id__c = :opportunityId
                                   AND CRM_Sub_Query_Descriptions__c = :CRM_GenerateDoc_Constants.VAR_EMI_HOLD_REQUEST AND Status = :CRM_Constants.VAR_CASE_STATUS_WORKING AND CRM_Query_Type__c = :CRM_Constants.VAR_Case_STATUS_REQUEST AND CRM_Digi_KYC_URL__c = NULL ORDER BY CreatedDate DESC limit 1];
        if (!emiHoldCases.isEmpty() && emiHoldCases.size()>0) {
            caseList.add(emiHoldCases[0]);
        }
        if (!caseList.isEmpty()) {
            Case refundCase = caseList[0];
            refundCase.CRM_Response__c = responseBody;
            update refundCase;
        }
    }
    
    @AuraEnabled// added by pavan LCPS-979
    public static integer  getLastSoaApiStatusCode(String LoanId ,String subQuery) {
        if (String.isBlank(loanId) || String.isBlank(subQuery)) {
            return 200;
        }
        
        Integer thresholdMinutes = Math.abs(Integer.valueOf(Label.CRM_PennyDropThresholdDays));
        Datetime thresholdTime = System.now().addMinutes(-thresholdMinutes);
        
        String flowName;
        if (subQuery == CRM_Constants.VAR_PRC_REFUND) {
            flowName = CRM_Constants.VAR_PENNYDROPSOAAPI;
        } else if (subQuery == CRM_GenerateDoc_Constants.VAR_EMI_HOLD_REQUEST) {
            flowName = CRM_GenerateDoc_Constants.VAR_EMI_HOLD_SOA_API;
        } else {
            return 200;
        }
        
        // Fetch latest log
        List<CRM_Integration_Log__c> logs = [SELECT CRM_Description__c FROM CRM_Integration_Log__c
                                             WHERE CRM_Flow_Name__c = :flowName
                                             AND CRM_Loan_App__c  = :loanId
                                             AND CreatedDate     >= :thresholdTime
                                             ORDER BY CreatedDate DESC LIMIT 1];
        
        if (logs.isEmpty()) {
            return 200;
        }
        
        String Description = logs[0].CRM_Description__c;
        
        if (String.isBlank(Description) ||
            !Description.contains(CRM_Constants.VAR_SOASTATUSCODE)) {
                return -1;
            }
        
        String statusStr = Description.substringAfter(CRM_Constants.VAR_SOASTATUSCODE).trim();
        
        if (statusStr.equalsIgnoreCase('null')) {
            return -1;
        }
        
        try {
            return Integer.valueOf(statusStr);
        } catch (Exception e) {
            return -1;
        }
    }
    
    
    
    @future(callout=true)
    public static void updateSOAAsyncLoan(String requestId, String conVerId){
        //Added by Khuldeep LCPS:481
        List<String> corporateProductList = String.isNotBlank(Label.CRM_Corp_Loan_Products_Enable_SOA) ? Label.CRM_Corp_Loan_Products_Enable_SOA.split(',') : null;
        //Added by Khuldeep LCPS:481
        List<Opportunity>  oppList = [Select Id ,CRM_Product__c, Name, Account.Name, Account.PersonBirthdate , Account.Phone, Account.RecordType.Name, CRM_Request_Id__c from Opportunity Where CRM_Request_Id__c =: requestId];//LCPS 998
        Blob b;
        if(oppList.size()>0){
            String loanId =  oppList[0].Id;
            if (Test.IsRunningTest()){
                b=Blob.valueOf(CRM_Constants.VAR_BLOB_TESTING);
            } else{
                //LCPS 481 Start -SOA Generation for corporate products
                if (String.isNotBlank(oppList[0]?.CRM_Product__c ) && corporateProductList.contains(oppList[0]?.CRM_Product__c?.toUppercase()) ) {              
                    PageReference pdfgenerationRef = Page.CRM_GenerateStatementofAccountAsyncCorp;
                    pdfgenerationRef.getParameters().put(CRM_Constants.VAR_CVID,conVerId);
                    b = pdfgenerationRef.getContentAsPDF();  
                    //LCPS 481 End    
                }else{
                    PageReference pdfgenerationRef = Page.CRM_GenerateStatementofAccountAsync;
                    pdfgenerationRef.getParameters().put(CRM_Constants.VAR_CVID,conVerId);
                    b = pdfgenerationRef.getContentAsPDF();      
                }      
            }//added by pavan 998
            Opportunity oppRecord = oppList[0];
            Boolean isRetail = false;
            if(oppRecord?.Account?.RecordType?.Name.equalsIgnoreCase(CRM_Constants.VAR_RETAIL_VALUE)){
                isRetail = true;
            }
            Map<String, Object> inputMap = new Map<String, Object>();
            inputMap.put(CRM_Constants.VAR_FILEBLOB, b);
            inputMap.put(CRM_Constants.VAR_IS_RETAIL , isRetail);
            inputMap.put(CRM_Constants.VAR_DOC_FILENAME , CRM_Constants.VAR_DOC_TYPE_STATEMENTOFACCOUNT);
            inputMap.put(CRM_GenerateDoC_Constants.VAR_OPPRECORD , oppRecord);
           //  b = CRM_DocGenCtrl.passwordProtectCtrl(inputMap);
            createContentVersionSOA(b, loanId);
        }
    } 
    
    public static void createContentVersionSOA(Blob b, String loanId){
        if(b.size()>1000){
            List<ContentDocumentLink> linkList = [SELECT Id, ContentDocumentId FROM ContentDocumentLink WHERE LinkedEntityId =:loanId];
            if(linkList.size()>0){
                try{
                    ContentDocument c =new  ContentDocument();
                    c.id=linkList[0].ContentDocumentId;
                    delete c;
                }catch(Exception e){
                    System.debug('Error--'+e.getMessage());
                }
            }
            System.debug('loanId in createContentVersionSOA--'+loanId);
            ContentVersion contentVersionRecord = new ContentVersion();
            contentVersionRecord.VersionData = b;
            contentVersionRecord.Title=CRM_Constants.VAR_SOA;
            contentVersionRecord.PathOnClient=loanId+'_'+CRM_Constants.VAR_DOC_NAME_GENERATION;            
            insert contentVersionRecord; 
            
            ContentVersion contentVersionRecordForDist = [Select Id, ContentDocumentId from ContentVersion WHERE Id =: contentVersionRecord.Id];
            
            ContentDocumentLink link = new ContentDocumentLink();
            link.LinkedEntityId = loanId;
            System.debug('link.LinkedEntityId====>'+link.LinkedEntityId);
            link.ContentDocumentId = contentVersionRecordForDist.ContentDocumentId;
            link.ShareType = CRM_Constants.VAR_CONTENTDOC_I_SHARETYPE;
            link.Visibility = CRM_Constants.VAR_CONTENTDOC_VISIBILITY;
            insert link;
        }
    }
    
    
    @AuraEnabled
    public static Opportunity generateSOAFromLoanIdBulk(SOARequestWrapper request) {
        String loanId   = request.loanId;
        String startDt  = request.startDate;
        String endDt    = request.endDate;
        String subQuery = request.subQuery;
        List< Opportunity > oppList = [SELECT Id, CRM_LMS_ApplicationId__c, CRM_LAN_Loan_Account_No__c, CRM_Product__c,
                                       CRM_Product_External_ID__c, CRM_Purgingflag__c,Account.CRM_Customer_ID__c FROM Opportunity WHERE Id=:LoanId]; 
        if(oppList.size()>0){ 
            
            Opportunity opp = oppList[0];
            List < CRM_Integration_Mapping__mdt > JsonDynamic = CRM_Utility.getInteMappParmDetails(CRM_Constants.VAR_SOA_ASYNC_API);
            List<String> soaODProductList = String.isNotBlank(Label.CRM_RPS_OD_Product) ? Label.CRM_RPS_OD_Product.split(',') : null;//LCPS-923 Added by Jyothsna
            
            Date startDate = null;
            System.debug('startDt==>'+startDt);
            System.debug('endDt==>'+endDt);
            if (startDt != null && startDt != '')
                startDate = Date.valueOf(startDt);
            
            Date endDate = null;
            if (endDt != null && endDt != '')
                endDate = Date.valueOf(endDt);
            //End By Jilan for Bug Fix Date-1
            System.debug('startDatebefore format==>'+startDate);
            System.debug('endDatebefore format==>'+endDate);
            Datetime inputDateTimeStartDate = Datetime.newInstance(startDate.year() , startDate.month() , startDate.day() );
            Datetime inputDateTimeEndDate = Datetime.newInstance(endDate.year() , endDate.month() , endDate.day() );
            String requestId; 
            String webServiceDetails;
            Map<String,String> mapSOA= new Map<String,String>();
            //LCPS-923 Added by Jyothsna -- Start
            if (String.isNotBlank(oppList[0]?.CRM_Product__c ) && soaODProductList.contains(oppList[0]?.CRM_Product__c?.toUppercase()) ) {
                String startDateODSOA =  inputDateTimeStartDate.format(CRM_Constants.VAR_DEFAULT_DATE_FORMAT1);//LCPS-923
                String endDateODSOA =  inputDateTimeEndDate.format(CRM_Constants.VAR_DEFAULT_DATE_FORMAT1);//LCPS-923
                System.debug('startDateODSOA==>'+startDateODSOA);
                System.debug('endDateODSOA==>'+endDateODSOA);
                requestId = CRM_Utility.generateRequestId();
                System.debug('requestId========='+requestId);
                String clientNumber = String.isNotBlank(opp.Account.CRM_Customer_ID__c) ? opp.Account.CRM_Customer_ID__c : '';
                mapSOA.put(CRM_Constants.VAR_StartDate_SOA_OD_Product, startDateODSOA);
                mapSOA.put(CRM_Constants.VAR_EndDate_SOA_OD_Product, endDateODSOA);
                mapSOA.put(CRM_Constants.VAR_REQUESTID, requestId);
                mapSOA.put(CRM_Constants.VAR_SOA_CLIENT_NUMBER, clientNumber);
                System.debug('mapSOA==>'+mapSOA);
                webServiceDetails = CRM_Constants.VAR_SOA_FOR_OD_Product_API;
            }////LCPS-923 Added by Jyothsna--end
            else{ 
                String startDateSOA=inputDateTimeStartDate.format(CRM_Constants.VAR_DEFAULT_DATE_FORMAT); 
                String endDateSOA=inputDateTimeEndDate.format(CRM_Constants.VAR_DEFAULT_DATE_FORMAT);
                if(JsonDynamic.size()>0){
                    mapSOA = CRM_Utility.generateJSON(opp,JsonDynamic,mapSOA);
                }
                requestId = CRM_Utility.generateRequestId();
                mapSOA.put(CRM_Constants.VAR_FROMDATE, startDateSOA); 
                mapSOA.put(CRM_Constants.VAR_TODATE, endDateSOA);
                mapSOA.put(CRM_Constants.VAR_REQUESTID, requestId);
                System.debug('mapSOA==>'+mapSOA);
                webServiceDetails = CRM_Constants.VAR_SOA_ASYNC_API;
            }
            if(mapSOA.size()>0){
                HttpResponse response;
                if(!Test.isRunningTest()){
                    CRM_CalloutUtil.CRM_ResponseWrapper docWrap = CRM_CalloutUtil.getAsyncSOAResponse(mapSOA,webServiceDetails);
                    response = docWrap.response;
                    system.debug('responceee-->'+response.getBody());
                }
                else{
                    if (String.isNotBlank(oppList[0]?.CRM_Product__c ) && soaODProductList.contains(oppList[0]?.CRM_Product__c?.toUppercase()) ) {
                        CRM_WebService__mdt apiDetails = [select Id,Label, CRM_Mock_Response__c from CRM_WebService__mdt where label =: webServiceDetails];
                        HttpResponse responsemock = new HttpResponse();
                        responsemock.setStatusCode(200);
                        responsemock.setBody(apiDetails.CRM_Mock_Response__c);
                        system.debug('Mock response in test-->'+apiDetails.CRM_Mock_Response__c);
                        response = responsemock;
                        system.debug('responceee in test-->'+response.getBody());
                    }
                    else{
                        CRM_WebService__mdt apiDetails = CRM_WebService__mdt.getInstance(webServiceDetails);
                        HttpResponse responsemock = new HttpResponse();
                        responsemock.setStatusCode(200);
                        responsemock.setBody(apiDetails.CRM_Mock_Response__c);
                        system.debug('Mock response in test-->'+apiDetails.CRM_Mock_Response__c);
                        response = responsemock;
                        system.debug('responceee in test-->'+response.getBody());
                    }
                }
                //LCPS-923 Added by Jyothsna--Start
                Blob pdfBlob;
                if (String.isNotBlank(oppList[0]?.CRM_Product__c ) && soaODProductList.contains(oppList[0]?.CRM_Product__c?.toUppercase()) ) {
                    System.debug('pdfBlob------->'+pdfBlob);
                    if (response.getStatusCode() >= Integer.valueOf(CRM_Constants.VAR_200) && response.getStatusCode() <= Integer.valueOf(CRM_Constants.VAR_204)) {
                        System.debug('response==>'+response);
                        System.debug('response==>'+response.getBody());
                        Map<String, Object> root = (Map<String, Object>) JSON.deserializeUntyped(response.getBody());
                        Map<String, Object> details = (Map<String, Object>) root.get(CRM_Constants.VAR_SOA_Report_Details);
                        List<Object> responses = (List<Object>) details.get(CRM_Constants.VAR_RESPONSEMESSAGE);
                        String responseLine = (String) responses[0];
                        System.debug('responseLine------->'+responseLine);
                        String base64Str = responseLine.replace(CRM_Constants.VAR_SOAENCODED_64_PDF, '').trim();
                        pdfBlob = EncodingUtil.base64Decode(base64Str);
                        createContentVersionSOA(pdfBlob,loanId);
                    } 
                    System.debug('Status Code:--->' + response.getStatusCode());
                    System.debug('Response Body:-->' + response.getBody());
                    
                }//LCPS-923 Added by Jyothsna--end
                
                else{
                    opp.CRM_Request_Id__c =  requestId;
                    opp.CRM_Response__c = response.getBody();
                    oppIdToSoaResponse.put(opp.Id, response.getBody());
                    //updateRefundCaseResponse(opp.Id, response.getBody());//added by pavan LCPS-979
                    return opp;                   
                    
                }
                return opp;
            }
        }
        return null;
    }
    
}
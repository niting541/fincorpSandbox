/*
Class Name          :   CRM_SaveAsySOA
Created By          :   Rajesh      
Creation date       :   25/04/2023
Description         :   This Class is used to create document for the SOA, and its call by the other System
*/
@RestResource(urlMapping='/AsySOA/*')
global with sharing class CRM_SaveAsySOA {
    
    /*
Method Name         :   getSignedURL
Created By          :   Birlasoft(Rajesh)
Description         :   This Mthod is used for save json which ever received from the third system and generate SOA dcoument.
*/ 
    
    @HttpPost
    global static void doPost() {
        system.debug('IN CRM_SaveAsySOA ');
        Map<String,String> mapHeader = RestContext.request.Headers;
        system.debug('mapheader--->'+mapHeader);
        String taskId = mapHeader.get(CRM_Constants.VAR_REQUESTID);
        String requestBody =  RestContext.request.requestBody.toString();
        system.debug('requestBody---soa'+requestBody);
        
        // ---------------------- NET RECEIVABLES EXTRACTION + UPDATE OPPORTUNITY ----------------------
        System.debug('Extracting Net Receivables from SOA callback...');
        
        Map<String, Object> jsonMap;
        try {
            jsonMap = (Map<String, Object>) JSON.deserializeUntyped(requestBody);
            System.debug(' jsonMap==='+ jsonMap);
        } catch (Exception e) {
            System.debug('JSON parsing failed: ' + e.getMessage());
            jsonMap = new Map<String, Object>();
        }
       // processNetReceivablesAndUpdateRefundCase(jsonMap);//Updated by pavan LCPS-987
        
        System.debug('Extracting Net Receivables from SOA callback...');
        

        String caseId =mapHeader.get('caseId');
        RestResponse response = RestContext.response;
        
        system.debug('res---'+response);
        
        if(String.isNotBlank(taskId) && String.isNotBlank(requestBody)){
            String title = CRM_Constants.VAR_ASY_FILENAME+'_'+taskId;
            string searchKeyword= '%'+title+'%'; 
            String myIdPrefix = String.valueOf(taskId).substring(0,3);
            Map<String, Schema.SObjectType> m  = Schema.getGlobalDescribe() ;
            Schema.SObjectType s = m.get('Departmental_Task__c') ;
            Schema.DescribeSObjectResult r = s.getDescribe() ;
            system.debug('***describe object***'+r);
            String taskPrefix = r.getKeyPrefix();
            List<ContentVersion> existContVerFile = new List<ContentVersion> ();
            Boolean isTask =false;
            if(taskPrefix.equals(myIdPrefix)){
                isTask=true;
                existContVerFile =[SELECT Id, PathOnClient,ContentDocumentId  from ContentVersion Where PathOnClient Like :searchKeyword]; 
            }
            if(existContVerFile.size()==0){
                ContentVersion ContVerFile = new ContentVersion();
                ContVerFile.VersionData = Blob.valueOf(requestBody);
                ContVerFile.Title = title; 
                ContVerFile.ContentLocation= 's';
                ContVerFile.PathOnClient=title+'.txt';
                // ContVerFile.FirstPublishLocationId = userinfo.getUserid(); 
                ContVerFile.FirstPublishLocationId = caseId; 
                insert ContVerFile;
                system.debug('***ContVerFile.id***'+ContVerFile.id);
                if(isTask){
                    //LCPS-923 Added by Jyothsna--Start
                    Map<String, Object> soaInputMap = new Map<String, Object>{
                        CRM_Constants.VAR_Task_Id => taskId,
                            CRM_Constants.VAR_ConVerId => ContVerFile.Id,
                            CRM_Constants.VAR_BlobData => ''};
                                String jsonPayload = JSON.serialize(soaInputMap);
                    CRM_AsyncFutureHandler.updateSOAAsyncTask(jsonPayload);
                    //LCPS-923 Added by Jyothsna--End
                    //CRM_AsyncFutureHandler.updateSOAAsyncTask(inputMap);
                    // CRM_AsyncFutureHandler.updateSOAAsyncTask(taskId, ''+ContVerFile.Id);
                }else{
                    CRM_SoaPreivewForLoanCtrl.updateSOAAsyncLoan(taskId, ''+ContVerFile.Id);
                }                
                response.statusCode = 201;
                system.debug('***ContVerFile***'+ContVerFile);
                response.responseBody = Blob.valueOf(ContVerFile.Id);
                system.debug('***response.responseBody***'+response.responseBody);
            }else if(existContVerFile.size() > 0 ){
                try {
                    List<ContentDocument> contentDocsList =new  List<ContentDocument>();
                    for(ContentVersion cv:existContVerFile){
                        ContentDocument c=new ContentDocument();
                        c.id=cv.ContentDocumentId;
                        contentDocsList.add(c);
                    }
                    if(contentDocsList.size()>0){
                        delete contentDocsList;
                    }
                } catch(Exception e) {
                    System.debug('An exception occurred: ' + e.getMessage());
                }
                ContentVersion ContVerFile = new ContentVersion();
                ContVerFile.VersionData = Blob.valueOf(requestBody);
                ContVerFile.Title = title; 
                ContVerFile.ContentLocation= 's';
                ContVerFile.PathOnClient=title+'.txt';
                // ContVerFile.FirstPublishLocationId = userinfo.getUserid(); 
                ContVerFile.FirstPublishLocationId = caseId; 
                insert ContVerFile;
                
                if(isTask){
                    //LCPS-923 Added by Jyothsna--Start
                    Map<String, Object> soaInputMap = new Map<String, Object>{
                        CRM_Constants.VAR_Task_Id => taskId,
                            CRM_Constants.VAR_ConVerId => ContVerFile.Id,
                            CRM_Constants.VAR_BlobData => ''};
                                String jsonPayload = JSON.serialize(soaInputMap);
                    CRM_AsyncFutureHandler.updateSOAAsyncTask(jsonPayload);
                    //LCPS-923 Added by Jyothsna--End
                    //CRM_AsyncFutureHandler.updateSOAAsyncTask(inputMap);
                    // CRM_AsyncFutureHandler.updateSOAAsyncTask(taskId, ''+ContVerFile.Id);
                }else{
                    CRM_SoaPreivewForLoanCtrl.updateSOAAsyncLoan(taskId, ''+ContVerFile.Id);
                }  
                response.statusCode = 202;
                system.debug('***ContVerFile***'+ContVerFile);
                response.responseBody = Blob.valueOf(ContVerFile.Id);
                system.debug('***response.responseBody***'+response.responseBody);
            }else{
                String error = CRM_Constants.VAR_ERROR_AYS_API;
                response.statusCode = 410;
                response.responseBody = Blob.valueOf(error);
            }
        }else{
            String error = CRM_Constants.VAR_ERROR_REQUESTId_API;
            response.statusCode = 412;
            response.responseBody = Blob.valueOf(error);
        }
        
    }
    
    //  LCPS-979
    public static void processNetReceivablesAndUpdateRefundCase(Map<String, Object> jsonMap) {
        System.debug('Extracting Net Receivables from SOA callback...');
        
        String netReceivablesValue = '';
        String agreementNo = '';
        
        // Ensure the outer key exists: CRM_Constants.VAR_SOAACCOUNTHEADERBEAN
        if (jsonMap != null && jsonMap.containsKey(CRM_Constants.VAR_SOAACCOUNTHEADERBEAN)) {
            Map<String, Object> headerBean = (Map<String, Object>) jsonMap.get(CRM_Constants.VAR_SOAACCOUNTHEADERBEAN);
            System.debug('headerBean extracted = ' + headerBean);
            
            if (headerBean != null) {
                if (headerBean.containsKey(CRM_Constants.VAR_SOANETRECEIVABLE)) {
                    netReceivablesValue = String.valueOf(headerBean.get(CRM_Constants.VAR_SOANETRECEIVABLE));
                }
                if (headerBean.containsKey(CRM_Constants.VAR_APPNUMBER)) {
                    agreementNo = String.valueOf(headerBean.get(CRM_Constants.VAR_APPNUMBER));
                }
            }
        }
        
        System.debug('Net Receivables extracted = ' + netReceivablesValue);
        System.debug('applicationNo extracted = ' + agreementNo);
        
        // Update Case if both values are present
        if (String.isNotBlank(netReceivablesValue) && String.isNotBlank(agreementNo)) {
            System.debug('=== DEBUG START ===');
    System.debug('VAR_PRC_REFUND = "' + CRM_Constants.VAR_PRC_REFUND + '"');
    System.debug('VAR_CASE_STATUS_WORKING = "' + CRM_Constants.VAR_CASE_STATUS_WORKING + '"');
    System.debug('agreementNo = "' + agreementNo + '"');
            List<String> excludedProducts = System.Label.CRM_EMI_Hold_Request_Exclude_Products.split(',');//LCPS-987 added by pavan
            try {
                List<Case> casesToUpdate = new List<Case>();//LCPS-987 added by pavan
               
                List<Case> refundCases = [
                    SELECT Id, CRM_Digi_KYC_URL__c, CRM_Loan_ID__c, CRM_Sub_Query_Descriptions__c, Status
                    FROM Case
                    WHERE CRM_Loan_ID__c = :agreementNo
                    AND CRM_Sub_Query_Descriptions__c = :CRM_Constants.VAR_PRC_REFUND
                    AND Status = :CRM_Constants.VAR_CASE_STATUS_WORKING
                     ORDER BY CreatedDate DESC
                ];
               // System.debug('Status = ' + refundCases.Status);
                //System.debug('CRM_Loan_ID__c = ' + refundCases.CRM_Loan_ID__c);
                System.debug('refundCases = ' + refundCases);
                
                if (!refundCases.isEmpty() && refundCases.size()>0) {
                    refundCases[0].CRM_Digi_KYC_URL__c = netReceivablesValue;
                    casesToUpdate.add(refundCases[0]);
                }
                //LCPS-987 added by pavan
                List<Case> emiHoldCases = [SELECT Id, CRM_Digi_KYC_URL__c, CRM_Loan_ID__c, CRM_Sub_Query_Descriptions__c, Status, CRM_Query_Type__c FROM Case  WHERE CRM_Loan_ID__c = :agreementNo 
                                           AND CRM_Sub_Query_Descriptions__c = :CRM_GenerateDoc_Constants.VAR_EMI_HOLD_REQUEST
                                           AND Status = :CRM_Constants.VAR_CASE_STATUS_WORKING
                                           AND CRM_Query_Type__c = :CRM_Constants.VAR_Case_STATUS_REQUEST
                                           AND CRM_Digi_KYC_URL__c = NULL
                                           ORDER BY CreatedDate DESC
                                          ];
                System.debug('emiHoldCases = ' + emiHoldCases.size());
                
                if (!emiHoldCases.isEmpty() && emiHoldCases.size()>0) {
                    emiHoldCases[0].CRM_Digi_KYC_URL__c = netReceivablesValue;
                    System.debug('Before = ' + emiHoldCases[0].CRM_Digi_KYC_URL__c);
                    casesToUpdate.add(emiHoldCases[0]);
                }
                // ---------- 4. Single DML ----------
                if (!casesToUpdate.isEmpty() && casesToUpdate.size()>0) {
                    update casesToUpdate;
                     System.debug('casesToUpdate = ' + casesToUpdate);
                    System.debug('Updated ' + casesToUpdate.size() +' case(s) for LoanId = ' + agreementNo);
                }
            }
            catch (Exception e) {
                System.debug('Error while updating refund case: ' + e.getMessage());
            }
        }
        else {
            insert new CRM_Integration_Log__c(
                    CRM_Flow_Name__c = CRM_GenerateDoc_Constants.VAR_NET_RECEVABLE_FLOW_NAME,
                    CRM_Description__c = CRM_GenerateDoc_Constants.VAR_NET_RECEVABLE_DESC1 + netReceivablesValue + CRM_GenerateDoc_Constants.VAR_AGREEMENT_NO + agreementNo
                );
            System.debug('Required values missing. Skipping Case update. ' + 'netReceivablesValue=' + netReceivablesValue + ', applicationNo=' + agreementNo);
        }
    }
    
    
}
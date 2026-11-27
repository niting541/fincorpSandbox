/*
Class Name    		:	CRM_CaseCreationFromWebsite
Created By    		:	Birlasoft(Shubham)
Creation date 		:	4/11/2023
Description   		: 	Create case from website 
Change details		:
*/
public with sharing class CRM_CaseCreationFromWebsite {
    
    @auraEnabled
    public static String CreateWebCase(String request) {
        CRM_CaseRequest caseReq = (CRM_CaseRequest) System.JSON.deserialize(request, CRM_CaseRequest.class);
        string error = '';
        if (caseReq != null) {
            
            System.debug('caseReq**'+caseReq);
            List <Opportunity> op = [Select Id, AccountId, CRM_Product__c, Account.RecordType.Id,Account.RecordType.Name from Opportunity where CRM_APP_ID__c =: caseReq.appId];
            if (op.size() <= 0) {
                error = CRM_Constants.VAR_ERROR_MESSAGE_LOANWITHAPPID + caseReq.appId + CRM_Constants.VAR_ERROR_MESSAGE_NOTFOUND;
                return error;
            }
            Case newCase = new Case();
            newCase.Origin = CRM_Constants.VAR_CASE_ORIGIN_WEBSITE;
            newCase.CRM_Source__c = CRM_Constants.VAR_SOURCE_TYPE_CUSTOMER;
            newCase.CRM_App_Id__c = op[0].Id;
            newCase.AccountId = op[0].AccountId;
            newCase.CRM_Call_back_no__c = caseReq.mobileNumber;
            newCase.SuppliedEmail = caseReq.emailId;
            newCase.CRM_Query_Descriptions__c = caseReq.queryDescription;
            newCase.CRM_Problem_Description__c = caseReq.problemDescription;
            newCase.CRM_Sub_Query_Descriptions__c = caseReq.querySubDescription;
            newCase.CRM_Resolution_Type__c = CRM_Constants.VAR_RESOLUTION_TYPE_NONFTR;
            newCase.CRM_Query_Type__c = CRM_Constants.VAR_QUERY_TYPE_REQUEST;
            Group requestQueue = [select Id from Group where Type =: CRM_Constants.VAR_QUEUE AND DeveloperName =: System.Label.CRM_QRUQueueName limit 1];
            newCase.OwnerId = requestQueue.Id;
            Id recordTypeId ;
            if(op[0].Account?.RecordType?.Name?.toLowerCase() == CRM_Constants.VAR_CORPORATE_VALUE)
            {
                recordTypeId =
                    Schema.SObjectType.Case.getRecordTypeInfosByName()
                    .get(CRM_Constants.VAR_CORPORATE_RECORD_TYPE_VALUE).getRecordTypeId(); 
                
            }
            else 
            {
                recordTypeId =
                    Schema.SObjectType.Case.getRecordTypeInfosByName()
                    .get(CRM_Constants.VAR_RETAIL_VALUE).getRecordTypeId(); 
            }
            
            newCase.RecordTypeId = recordTypeId;
            
            
            if (newCase.CRM_Problem_Description__c != null && newCase.CRM_Problem_Description__c.toLowerCase().contains(CRM_Constants.VAR_COMPLAINT)) {
                newCase.CRM_Query_Type__c = CRM_Constants.VAR_QUERY_TYPE_COMPLAINT;
                Group gpRecord = [select Id from Group where Type =: CRM_Constants.VAR_QUEUE AND DeveloperName =: System.Label.CRM_Complaint_Queue_Name limit 1];
                if (gpRecord != null) {
                    newCase.OwnerId = gpRecord.Id;
                }
                
            }
            try {
                insert newCase;
                // to upload file in case
                if(caseReq.base64 != null && caseReq.filename != null && newCase.Id != null){
                CRM_FileUploaderClass.uploadFile(caseReq.base64,caseReq.filename,newCase.Id);
                }
            } catch (Exception e) {
                return e.getMessage();
            }
            
        }
        
        return error;
    }
    
    // method is created to get oppurtunity data from its app Id .
    @auraEnabled
    public static String GetOppurtunityData(String appId) {
        CRM_LoanResponse response = new CRM_LoanResponse();
        if (appId != null) {
            List < Opportunity > op = [Select id, Account.Name, CRM_Product__c from Opportunity where CRM_APP_ID__c =: appId];
            if (op.isEmpty()) {
                response.error = CRM_Constants.VAR_ERROR_MESSAGE_LOANWITHAPPID + appId + CRM_Constants.VAR_ERROR_MESSAGE_NOTFOUND;
                return System.JSON.serialize(response);
            }
            response.product = op[0].CRM_Product__c;
            response.customerName = op[0].Account.Name;
        }
        return System.JSON.serialize(response);
    }
    
    public class CRM_CaseRequest {
        
          public String base64 {
            get;
            set;
        }
        public String appId {
            get;
            set;
        }
        public String product {
            get;
            set;
        }
        public String customerName {
            get;
            set;
        }
        public String mobileNumber {
            get;
            set;
        }
        public String emailId {
            get;
            set;
        }
        public String queryDescription {
            get;
            set;
        }
        public String querySubDescription {
            get;
            set;
        }
        public String problemDescription {
            get;
            set;
        }
        public String fileName {
            get;
            set;
        }
        public String fileData {
            get;
            set;
        }
        
    }
    
    public class CRM_LoanResponse {
        String product;
        String customerName;
        String error;
    }
}
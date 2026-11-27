/*****************************************************
* Class Name: CRM_FieldSetController
* Author     : 
* Description: This class is used to as a controller for createCaseComponent Lwc
* Created Date: 14/02/2023
* Related Component : 
*****************************************************/
public without sharing class CRM_FieldSetController {
    /*****************************************************
* Method Name: getForm
* Author     : 
* Description: This method is used to get Field Set Name from Metadata
* Created Date: 14/02/2023
* Related Component : 
*****************************************************/
    @AuraEnabled(cacheable=false)
    public static CRM_FieldSetForm getForm(String query, String subQuery) {
        CRM_FieldSetForm form = new CRM_FieldSetForm();
        List<Case_Flow_Manager__mdt> flowManager = [SELECT CRM_Field_Set_Name__c FROM Case_Flow_Manager__mdt Where CRM_Sub_Query_Description__c =:subQuery
                                                    AND CRM_Query_Descriptions__c =: query LIMIT 1];
        if(flowManager.size()>0 && flowManager[0].CRM_Field_Set_Name__c != null){      
            form.Fields = getFields(flowManager[0].CRM_Field_Set_Name__c);
        } else {
            form.Fields = getFields(System.Label.CRM_Default_FieldSet_Name);   
        }
        return form;
    }
    
    /*****************************************************
* Method Name: getNonServicableStatus
* Author     : 
* Description: This method is used to get NonServicable Field value
* Created Date: 14/02/2023
* Related Component : 
*****************************************************/
    
    @AuraEnabled(cacheable=false)
    public static Boolean getNonServicableStatus(Id oppId) {
        /*
try{
if (oppId != null) {
opportunity oppRecord = [SELECT CRM_Non_Serviceable__c FROM Opportunity WHERE Id = :oppId LIMIT 1];
system.debug('CRM_Non_Serviceable__c -- >'+oppRecord.CRM_Non_Serviceable__c);
return oppRecord.CRM_Non_Serviceable__c;
}else {
return null;
}
}
catch(exception error){
throw new AuraHandledException(error.getMessage()+' '+error.getLineNumber());
}*/
        
        if (oppId == null) {
            return false; // never return null to LWC
        }
        
        List<Opportunity> oppList = [
            SELECT CRM_Non_Serviceable__c
            FROM Opportunity
            WHERE Id = :oppId
            LIMIT 1
        ];
        
        if (oppList.isEmpty()) {
            return false;
        }
        
        return oppList[0].CRM_Non_Serviceable__c == true;
    }
    
    /*****************************************************
* Method Name: getNotLoggedID
* Author     : 
* Description: This method is used to get NonServicable Field value
* Created Date: 14/02/2023
* Related Component : 
*****************************************************/
    
    @AuraEnabled(cacheable=false)
    public static String getNotLoggedID(Id caseId) {
        try{
            if (caseId != null) {
                Case C = [SELECT recordType.Name FROM Case WHERE Id = :caseId LIMIT 1];
                return C.recordType.Name;
            }else{
                return null;
            }
        }
        catch(exception error){
            throw new AuraHandledException(error.getMessage()+' '+error.getLineNumber());
        }
    }
    
    /*****************************************************
* Method Name: getAccountEmailFromCase
* Author     : 
* Description: This method is used to get Person Email and Record Type from Account
* Created Date: 24/03/2025
* Related Component : 
*****************************************************/
    @AuraEnabled(cacheable=false)
    public static Account getAccountEmailFromCase(Id accountId) {
        try{
            if(accountId != null){
                Account acc = [SELECT PersonEmail,RecordType.Name FROM Account WHERE Id = :accountId LIMIT 1];
                system.debug('here 1 apex');
                return acc;
            }else{
                system.debug('here 2 apex');
                return null;
            }
        }
        catch(exception error){
            system.debug('here 3 apex');
            throw new AuraHandledException(error.getMessage()+' '+error.getLineNumber());
        }  
    }
    /*****************************************************
* Method Name: getAccountId
* Author     : 
* Description: This method is used to get NonServicable Field value
* Created Date: 14/02/2023
* Related Component : 
*****************************************************/
    
    @AuraEnabled(cacheable=false)
    public static String getAccountId(String oppId) {
        system.debug('check opp id-->'+oppId);
        try{
            if (oppId != null) {
                Opportunity opp = [SELECT AccountId FROM Opportunity  WHERE Id = :oppId LIMIT 1];
                return opp.AccountId;
            }
            else {
                return null;
            }
        }
        catch(exception error){
            system.debug('error-->'+error.getMessage());
            throw new AuraHandledException(error.getMessage()+' '+error.getLineNumber());
        }
    }
    
    /*****************************************************
* Method Name: getLoanStatus
* Author     : 
* Description: This method is used to get Loan Status
* Created Date: 14/02/2023
* Related Component : 
*****************************************************/
    @AuraEnabled(cacheable=false)
    public static String getLoanStatus(String loanId) {
        String status;
        Opportunity opp = [SELECT CRM_Loan_Status__c FROM opportunity WHERE Id =:loanId LIMIT 1];
        if(!String.isEmpty(opp.CRM_Loan_Status__c)){
            status = opp.CRM_Loan_Status__c;
        }
        return status;
    }
    /*****************************************************
* Method Name: getLoanProduct
* Author     : 
* Description: This method is used to get Loan Product
* Created Date: 02/02/2026
* Related Component : 
*****************************************************/
    @AuraEnabled(cacheable=false)
    public static String getLoanProduct(String loanId) {
        String product;
        Opportunity opp = [SELECT CRM_Product__c FROM opportunity WHERE Id =:loanId LIMIT 1];
        if(!String.isEmpty(opp.CRM_Product__c)){
            product = opp.CRM_Product__c;
        }
        return product;
    }
    /*****************************************************
* Method Name: getLoanFirstEMIDate
* Author     : 
* Description: This method is used to get Loan First EMI Date
* Created Date: 14/02/2023
* Related Component : 
*****************************************************/
    @AuraEnabled(cacheable=false)
    public static Date getLoanFirstEMIDate(String loanId) {
        Date emiDate;
        Opportunity opp = [SELECT CRM_First_EMI_Due_Date__c FROM opportunity WHERE Id =:loanId LIMIT 1];
        if(opp.CRM_First_EMI_Due_Date__c != null){
            emiDate = opp.CRM_First_EMI_Due_Date__c;
        }
        return emiDate;
    }
    /*****************************************************
* Method Name: getdisbursementdate
* Author     : pavan(868)
* Description: This method is used to get Loan disbursement Date
* Created Date: 04/03/2025
* Related Component : 
*****************************************************/
    @AuraEnabled(cacheable=false)
    public static Date getDisbursementDate(String loanId) {
        Date disbursementDate;
        Opportunity opp = [SELECT CRM_Disbursal_Date__c FROM opportunity WHERE Account.RecordType.Name =: system.label.CRM_Retail_NOC_RectypeName AND Id =:loanId LIMIT 1];        
        if(opp.CRM_Disbursal_Date__c != null){
            disbursementDate = opp.CRM_Disbursal_Date__c;
        }
        return disbursementDate;
    }
    /*****************************************************
* Method Name: getAllowedSources
* Author     : pavan
* Description: This method is used to get Duplicate allowed sources
* Created Date: 03/07/2025
* Related Component : 
*****************************************************/
    public static Set<String> getAllowedSources() {
        Set<String> allowedSources = new Set<String>();
        if (Label.CRM_Allowed_Complaint_sources != null) {
            for (String source : Label.CRM_Allowed_Complaint_sources.split(',')) {
                allowedSources.add(source.trim());
            }
        }
        return allowedSources;
    } 
    /*****************************************************
* Method Name: fetchOpportunityByAppId
* Author     : pavan
* Description: This method is used to get Opportunity record
* Created Date: 30/03/2026
* Related Component : CRM_Retail_Unregistered_Email
*****************************************************/
    @AuraEnabled(cacheable=false)
    public static Map<String, Object>  fetchOpportunityByAppId(String appId) {
        
        if (String.isBlank(appId)) {
            throw new AuraHandledException(CRM_GenerateDoc_Constants.ERR_APP_REQUIRED);
        }
        
        List<Opportunity> oppList = [SELECT Id, CRM_APP_ID__c, CRM_LMS_ApplicationId__c, Account.PersonEmail, Account.Phone, Account.Id FROM Opportunity
                                     WHERE CRM_LMS_ApplicationId__c = :appId  and Account.RecordType.Name =: label.CRM_Retail_User_Type LIMIT 1];
        system.debug('oppListappId==> '+appId);
        system.debug('oppList==> '+oppList);
        
        if (oppList.isEmpty()) {
            throw new AuraHandledException(CRM_GenerateDoc_Constants.ERR_ENTER_VALID);
        }
        Opportunity opp = oppList[0];
        if (opp?.Account == null || String.isBlank(opp?.Account?.Phone)) {
            throw new AuraHandledException(CRM_GenerateDoc_Constants.ERR_PHONE_BLANK);
        }
        integer threemonths = integer.valueOf(CRM_GenerateDoc_Constants.THREE_NBR);
        List<Case> existingCases = [SELECT Id FROM Case WHERE CRM_App_Id__c =: opp.id AND CRM_Sub_Query_Descriptions__c = :CRM_GenerateDoc_Constants.VAR_UNREGISTER_SUB_QUERY AND CreatedDate >= :System.now().addMonths(-threemonths) LIMIT 1];
        if (!existingCases.isEmpty()) {
            throw new AuraHandledException(CRM_GenerateDoc_Constants.ERR_REQ_ALREADY_RAISED);
        }
        
        Map<String, Object> response = new Map<String, Object>();
        response.put('opportunity', opp);
        
        return response;
    }
    /*****************************************************
* Method Name: createUnregisteredEmailUpdateCase
* Author     : pavan
* Description: This method is used to create case record
* Created Date: 30/03/2026
* Related Component : CRM_Retail_Unregistered_Email
*****************************************************/
    @AuraEnabled
    public static String createUnregisteredEmailUpdateCase(
        String accountId,
        String loanId,
        String newEmail,
        String phone
    ){
        try{
            /*List<Case> existingCases = [SELECT Id, CaseNumber, CreatedDate FROM Case
WHERE CRM_App_Id__c = :loanId AND CRM_Sub_Query_Descriptions__c =: CRM_GenerateDoc_Constants.VAR_UNREGISTER_SUB_QUERY AND CreatedDate >= :System.now().addMonths(-3) LIMIT 1];

if (!existingCases.isEmpty()) {
throw new AuraHandledException('A request for this loan was already submitted recently. Please contact support');
}*/
            
            Case unregistercase = new Case();
            
            unregistercase.AccountId = accountId;
            unregistercase.CRM_TAT__c = String.valueOf(label.CRM_FromDate_LitmusFeedback);
            unregistercase.CRM_Case_Action__c = CRM_Constants.VAR_CASE_ACTION_CREATE_TASK;
            unregistercase.CRM_Activity_Type__c = CRM_GenerateDoc_Constants.VAR_ACTIVITY_TYPE;
            unregistercase.CRM_Auto_Closure__c = true;
            unregistercase.Description = CRM_GenerateDoc_Constants.VAR_DESC;
            unregistercase.EntitlementId = Label.CRM_Entitlement_recordId;
            unregistercase.CRM_App_Id__c = loanId;
            unregistercase.Origin = CRM_Constants.VAR_EMAIL;
            unregistercase.Reason = CRM_Constants.VAR_Case_STATUS_REQUEST;
            unregistercase.CRM_Resolution_Type__c = CRM_Constants.VAR_RESOLUTION_TYPE_NONFTR;
            unregistercase.CRM_Source__c = CRM_Constants.VAR_SOURCE_TYPE_CUSTOMER;
            unregistercase.Status = CRM_Constants.VAR_CASE_STATUS_WORKING;
            unregistercase.Type = CRM_GenerateDoc_Constants.VAR_TYPE;
            unregistercase.CRM_Query_Descriptions__c = CRM_Constants.VAR_QUERY_DESCRIPTION_CONTACT_DETAILS_UPDATE;
            unregistercase.CRM_Sub_Query_Descriptions__c = CRM_GenerateDoc_Constants.VAR_UNREGISTER_SUB_QUERY;
            unregistercase.Subject = CRM_GenerateDoc_Constants.VAR_DESC;
            unregistercase.CRM_Query_Type__c = CRM_Constants.VAR_Case_STATUS_REQUEST;
            unregistercase.RecordTypeId = Label.CRM_Retail_Record_Id;
            unregistercase.CRM_Call_Back_No__c = phone;
            unregistercase.CRM_Problem_Description__c = CRM_GenerateDoc_Constants.VAR_DESC;
            unregistercase.CRM_New_Email_Id__c = newEmail;
            unregistercase.CRM_Email_Verifed__c = true;
            
            insert unregistercase;
            if (unregistercase== null || unregistercase.Id == null) {
                throw new AuraHandledException(CRM_GenerateDoc_Constants.ERR_CASE_FAILED);
            }
            
            return unregistercase.Id;
            
        } 
        catch (AuraHandledException ex) {
            throw ex;
        }
        catch(Exception ex){
            throw new AuraHandledException(CRM_GenerateDoc_Constants.ERR_WRONG_TRY_AGAIN);
        }
    }
    
    
    /*****************************************************
* Method Name: customDuplicateValidation
* Author     : 
* Description: This method is used to check Duplication in case
* Created Date: 14/02/2023
* Related Component : 
*****************************************************/
    
    @Auraenabled(cacheable=false)
    public static String customDuplicateValidation(List < Case > dupliCaseList) {
        Map < String, Case > duplicateRecord = CRM_CaseTriggerExecution.checkDuplicates(dupliCaseList);
        Set<String> allowedSources = CRM_FieldSetController.getAllowedSources(); // Added By Pavan LCPS-920
        for (Case newCaseRec: dupliCaseList) {
            String recordTypeDevName = Schema.SObjectType.Case.getRecordTypeInfosById().get(newCaseRec.RecordTypeId).getDeveloperName();
            if (!recordTypeDevName.equalsIgnoreCase(CRM_Constants.VAR_CORPORATE_VALUE)) { // Added By Sadanand LCPS-242
                String compReqCaseSourecKey = newCaseRec.CRM_Query_Type__c?.equalsIgnoreCase(CRM_Constants.VAR_QUERY_TYPE_COMPLAINT) ? CRM_CaseTriggerExecution.caseDuplicateKeyPrepare(newCaseRec, 'complaintSoureKey') : CRM_CaseTriggerExecution.caseDuplicateKeyPrepare(newCaseRec, 'requestKey'); // Updated By Sadanand LCPS-242
                String compReqCaseOriginKey = newCaseRec.CRM_Query_Type__c?.equalsIgnoreCase(CRM_Constants.VAR_QUERY_TYPE_COMPLAINT) ? CRM_CaseTriggerExecution.caseDuplicateKeyPrepare(newCaseRec, 'complaintOriginKey') : CRM_CaseTriggerExecution.caseDuplicateKeyPrepare(newCaseRec, 'requestKey'); // Added By Sadanand LCPS-242
                if ((duplicateRecord.containskey(compReqCaseSourecKey) && (duplicateRecord.get(compReqCaseSourecKey).CRM_Query_Type__c == newCaseRec.CRM_Query_Type__c || duplicateRecord.get(compReqCaseSourecKey).CRM_Query_Type__c == CRM_Constants.VAR_QUERY_TYPE_COMPLAINT)) 
                    || (duplicateRecord.containskey(compReqCaseOriginKey) && (duplicateRecord.get(compReqCaseOriginKey).CRM_Query_Type__c == newCaseRec.CRM_Query_Type__c || duplicateRecord.get(compReqCaseOriginKey).CRM_Query_Type__c == CRM_Constants.VAR_QUERY_TYPE_COMPLAINT))) {
                        // Started By Pavan LCPS-920
                        if (newCaseRec.CRM_Query_Type__c == CRM_Constants.VAR_QUERY_TYPE_COMPLAINT && allowedSources.contains(newCaseRec.CRM_Source__c)) {
                            continue;
                        }
                        // ended By Pavan LCPS-920
                        if ((newCaseRec.CRM_Query_Type__c.equalsIgnoreCase(CRM_Constants.VAR_QUERY_TYPE_COMPLAINT) && !duplicateRecord.containsKey(compReqCaseSourecKey) && !duplicateRecord.containsKey(compReqCaseOriginKey)) || newCaseRec.CRM_Query_Type__c == CRM_Constants.VAR_QUERY_TYPE_ENQUIRY || (!duplicateRecord.containsKey(compReqCaseSourecKey) && newCaseRec.CRM_Source__c.equalsIgnoreCase(System.label.CRM_Soruce_Nodal_officer))) { // Added By Sadanand LCPS-242
                            //If a complaint is raised (With any Source and Origin), No request should be allowed. Enquiries should be allowed. Users can also raise a Complaint with different source and Origin but not the same source and Origin as Previous complaint
                            //Allow enquery cases
                            //Allow 2 Requests if the Source for 2nd Request is Nodal Officer
                        }else{
                            return duplicateRecord.containskey(compReqCaseSourecKey) ? duplicateRecord.get(compReqCaseSourecKey).CaseNumber : duplicateRecord.get(compReqCaseOriginKey).CaseNumber;
                        }
                    }
            }
        }
        return null;
        /*ResponseData responseData = CRM_CaseTriggerExecution.checkDuplicates(dupliCaseList);
return responseData.caseNumber;*/
    }
    
    /*****************************************************
* Class Name: ResponseData
* Author     : Birlasoft
* Description: Wrapper class used to get response in proper format
* Created Date: 19/04/2023
* Related Component : 
*****************************************************/    
    public class ResponseData {
        @Auraenabled
        public String caseNumber;
        @Auraenabled
        public String queryDescription;
        @Auraenabled
        public String appId;
        @Auraenabled
        public string subQuery;
    }
    
    /*****************************************************
* Method Name: getForm
* Author     : 
* Description: This method is used to get Field Set Name from Metadata
* Created Date: 14/02/2023
* Related Component : 
*****************************************************/
    @AuraEnabled(cacheable=false)
    public static CRM_FieldSetForm getFieldSetValue(String query, String subQuery) {
        CRM_FieldSetForm form = new CRM_FieldSetForm();
        String fieldSetName = System.Label.CRM_Enquiry_Without_LAN_Mandatory;
        // Added by Sadanand for Corporate CRM_Customer_Type__c,CRM_Sub_Query_Description__c,CRM_Field_Set_Name__c 
        List<Case_Flow_Manager__mdt> flowManager = [SELECT CRM_LAN_Number_Mandatory__c,CRM_Customer_Type__c,CRM_Sub_Query_Description__c,CRM_Field_Set_Name__c   FROM Case_Flow_Manager__mdt Where CRM_Sub_Query_Description__c =:subQuery
                                                    AND CRM_Query_Descriptions__c =: query LIMIT 1];
        // Added by Sadanand for Corporate
        if(flowManager.size() > 0 && flowManager[0].CRM_Customer_Type__c == 'Corporate'){
            fieldSetName = System.Label.CRM_Corp_Non_Mandate_AppId_FieldSet;
        }
        // Ended by Sadanand for Corporate
        else if(subQuery == System.Label.CRM_NOC_For_Wrong_Hypothecation){
            fieldSetName = System.Label.CRM_Enquiry_NOC_For_Wrong_Hypothecation;
        } 
        else if(flowManager.size() > 0 && flowManager[0].CRM_LAN_Number_Mandatory__c == true){
            fieldSetName = System.Label.CRM_Enquiry_With_LAN_Mandatory;
        }
        form.Fields = getFields(fieldSetName);   
        return form;
    }
    
    /*****************************************************
* Method Name: getFields
* Author     : 
* Description: This method is used to get field data from field set
* Created Date: 14/02/2023
* Related Component : 
*****************************************************/
    private static List<CRM_FormField> getFields(String fieldSetName) {
        Schema.SObjectType objectType = Schema.getGlobalDescribe().get(System.Label.CRM_sObjectCase_Name);
        Schema.DescribeSObjectResult objectDescribe = objectType.getDescribe();
        Map<String, Schema.FieldSet> fieldSetMap = objectDescribe.fieldSets.getMap();
        Schema.FieldSet fieldSet = fieldSetMap.get(fieldSetName);
        List<Schema.FieldSetMember> fieldSetMembers = fieldSet.getFields();
        
        List<CRM_FormField> fields = new List<CRM_FormField>();
        for (Schema.FieldSetMember fsm : fieldSetMembers) {
            CRM_FormField f = new CRM_FormField(fsm);
            fields.add(f);
        }
        
        return fields;
    }
    
    /*****************************************************
* Method Name: createFile
* Author     : 
* Description: This method is used to create file Uploaded by user
* Created Date: 14/02/2023
* Related Component : 
*****************************************************/
    @InvocableMethod(label = 'Create ContentVersion')
    public static void createFile(CRM_FlowInput[] inputs) { 
        ContentVersion[] createfiles= new ContentVersion[]{};
            for(CRM_FlowInput input : inputs) {
                ContentVersion file = new ContentVersion();
                file.Title = input.Title;
                file.PathOnClient = input.Title;
                file.VersionData = EncodingUtil.base64Decode(input.VersionData);
                if(String.isNotEmpty(input.FirstPublishLocationId)) {
                    file.FirstPublishLocationId = input.FirstPublishLocationId;
                }
                createfiles.add(file);
            }
        insert createfiles;
    }
    
    /*****************************************************
* Method Name: FlowInput
* Author     : 
* Description: This wrapper is used to take input from flow
* Created Date: 14/02/2023
* Related Component : 
*****************************************************/ 
    public class CRM_FlowInput {
        @InvocableVariable
        public String Title;
        @InvocableVariable
        public String VersionData;
        @InvocableVariable
        public String FirstPublishLocationId;
    }
    /*****************************************************
* Class Name: FieldSetForm
* Author     : 
* Description: Wrapper to store field set data
* Created Date: 14/02/2023
* Related Component : 
*****************************************************/
    public class CRM_FieldSetForm {
        @AuraEnabled
        public List<CRM_FormField> Fields { get; set; }
        
        public CRM_FieldSetForm() {
            Fields = new List<CRM_FormField>();
        }
    }
    /*****************************************************
* Method Name: getPDDObjectData
* Author     : Sadanand
*****************************************************/
    public static Boolean getPDDDetails(String loanId ,String EngineNo,String ChasisNo,String VehicleRegistrationNo){
        List<CRM_PDD__c> pddObj = [select Id ,CRM_Engine_No__c,CRM_Chassis_No__c,CRM_Vehicle_Registration_No__c FROM CRM_PDD__c where CRM_Loan_Opportunity__c=: loanId AND CRM_Engine_No__c =:EngineNo AND CRM_Chassis_No__c =:ChasisNo AND CRM_Vehicle_Registration_No__c =:VehicleRegistrationNo LIMIT 1];
        if(pddObj != null && pddObj.size()>0){
            return true ;
        }else{
            return false;
        }
    }
    /*****************************************************
* Method Name: getLoanRelatedData
* Author     : Akash Sharma
* Description: This method is used to get Loan Data and utilize in validation in LWC flow
* Created Date: 27/06/2023
* Related JIRA : LCPS-119,LCPS-120,LCPS-121,LCPS-127,LCPS-139,LCPS-225
*****************************************************/
    @AuraEnabled(cacheable=false)
    public static LoanDetailsWrapper getLoanData(String recordTypeId,String loanId,String EngineNo,String ChasisNo,String VehicleRegistrationNo) {
        LoanDetailsWrapper ldObj = new LoanDetailsWrapper();
        
        //Added by Sadanand for LCPS-225
        if(String.isNotBlank(recordTypeId)){
            ldObj.userType = Schema.getGlobalDescribe().get('Case').getDescribe().getRecordTypeInfosById().get(recordTypeId).getName();
        }
        //Ended by Sadanand for LCPS-225
        
        List<String> loanProductList = System.Label.CRM_Loan_Case_Validation_Product.split(',');
        Opportunity opp = [SELECT CRM_Loan_Maturity_Date__c,CRM_Product__c,CRM_Loan_Status__c FROM opportunity WHERE Id =:loanId LIMIT 1]; // added by sadanand CRM_Loan_Status__c
        
        //Added by Sadanand for LCPS-127,LCPS-139
        if(opp != null && String.isNotBlank(opp.CRM_Loan_Status__c) && opp.CRM_Loan_Status__c == System.label.CRM_Active  && loanProductList!=null && loanProductList.size()>0 && opp.CRM_Product__c != null && !loanProductList.contains(opp.CRM_Product__c.toUpperCase())){
            ldObj.isAllowClosureLetter = false;
            ldObj.isAllowPDD = false;
            ldObj.errorMessage =  System.label.CRM_ClosureLetterNonWheeledValidation;
        }else if(opp != null && String.isNotBlank(opp.CRM_Loan_Status__c) && opp.CRM_Loan_Status__c != System.label.CRM_Active  && loanProductList!=null && loanProductList.size()>0 && opp.CRM_Product__c != null && loanProductList.contains(opp.CRM_Product__c.toUpperCase())){
            ldObj.isAllowPDD = false;
        }else if(opp != null &&  String.isNotBlank(opp.CRM_Loan_Status__c) && loanProductList!=null && opp.CRM_Product__c!=null && loanProductList.size()>0 && (opp.CRM_Loan_Status__c == System.label.CRM_Active || (opp.CRM_Loan_Status__c == System.label.CRM_Closed_Loan_Status && loanProductList.contains(opp.CRM_Product__c.toUpperCase())))){ // CRM_Closed_Loan_Status  and CRM_Active and ! Added by Sadanand LCPS-274    
            ldObj.isAllowClosureLetter = false;
            ldObj.errorMessage =  System.label.CRM_DocGeneClosureValidation;
        } 
        ldObj.isPDDExist = getPDDDetails(loanId ,EngineNo,ChasisNo,VehicleRegistrationNo);
        //Ended by Sadanand for LCPS-127,LCPS-139
        
        if(String.isNotBlank(opp.CRM_Product__c) && loanProductList!=null && loanProductList.size()>0 && loanProductList.contains(opp.CRM_Product__c.toUpperCase())){
            ldObj.loanProduct= true;
        }
        if(opp.CRM_Loan_Maturity_Date__c!= null && opp.CRM_Loan_Maturity_Date__c<system.today()){
            ldObj.loanMatured= true;
        }
        //Added by Akash to check if loan is closed
        if(String.isNotBlank(opp.CRM_Loan_Status__c) && opp.CRM_Loan_Status__c.EqualsIgnoreCase(System.Label.CRM_Closed_Loan_Status)){
            system.debug('inside crm loan status match = closed');
            ldObj.loanStatusClosed=true;
        }
        //Ended by Akash to check if loan is closed
        
        return ldObj;
    }
    
    /**************************************************
* Method Name: evaluateCase
* Author     : Barla Keerthana
* Description: This method is used to get previous created case and check for repeat and conversion tagging in LWC flow
* Created Date: 08/06/2026
* Related JIRA : LCPS-1041
* *****************************************************/
   /* public class CaseRepeatRequestWrapper {
    @AuraEnabled public String opportunityId {get; set;}
    @AuraEnabled public String phoneNumber {get; set;}
    @AuraEnabled public String emailId {get; set;}
    @AuraEnabled public String subQuery {get; set;}
    @AuraEnabled public String queryType {get; set;}
    @AuraEnabled public String origin {get; set;}
}
    public class CaseRepeatWrapper {
        @AuraEnabled public Boolean isRepeat;
        @AuraEnabled public Boolean isConversion;
        @AuraEnabled public Integer daysGap;
        @AuraEnabled public String previousCaseNumber;
        @AuraEnabled public Integer repeatCount;
        @AuraEnabled public String customerIdentifier;
        @AuraEnabled public String caseOriginType;
        @AuraEnabled public Datetime repeatFlagDate;
    }
    
      
    @AuraEnabled
    public static CaseRepeatWrapper evaluateCase(CaseRepeatRequestWrapper request) {

        CaseRepeatWrapper result = new CaseRepeatWrapper();
        String identifier;
        String identifierType;
        try{
            String opportunityId = request.opportunityId;
        	String phoneNumber  = request.phoneNumber;
        	String emailId      = request.emailId;
       	    String subQuery     = request.subQuery;
        	String queryType    = request.queryType;
        	String origin       = request.origin;
            
            Opportunity opp = [SELECT CRM_LAN_Loan_Account_No__c FROM Opportunity WHERE Id = :opportunityId LIMIT 1];
            String lanNumber = String.isNotBlank(opp.CRM_LAN_Loan_Account_No__c) ? opp.CRM_LAN_Loan_Account_No__c : '';
            
            System.debug('LAN====>'+lanNumber);
            System.debug('phoneNumber====>'+phoneNumber);
            System.debug('emailId====>'+emailId);
            
            if(String.isNotBlank(lanNumber)){
                identifier = lanNumber;
                identifierType = CRM_GenerateDoc_Constants.IDENTIFIER_TYPE_LAN;
            }
            else if(String.isNotBlank(phoneNumber)){
                identifier = phoneNumber;
                identifierType = CRM_GenerateDoc_Constants.IDENTIFIER_TYPE_PHONE;
            }
            else if(String.isNotBlank(emailId)){
                identifier = emailId;
                identifierType = CRM_GenerateDoc_Constants.IDENTIFIER_TYPE_EMAIL;
            }
            
            result.customerIdentifier = identifier;
            
            if(String.isBlank(identifier)){
                return result;
            }
            
            List<Case> previousCases;
            
            if(identifierType == CRM_GenerateDoc_Constants.IDENTIFIER_TYPE_LAN){
                previousCases = [SELECT Id,CaseNumber,CRM_Query_Type__c,CreatedDate,CRM_Repeat_Count__c FROM Case WHERE CRM_LAN_No__c = :identifier AND CRM_Sub_Query_Descriptions__c = :subQuery AND STATUS ='Closed' ORDER BY ClosedDate DESC LIMIT 1];
                
            }
            else if(identifierType == CRM_GenerateDoc_Constants.IDENTIFIER_TYPE_PHONE){
                previousCases = [
                    SELECT Id,CaseNumber,CRM_Query_Type__c, CreatedDate,CRM_Repeat_Count__c FROM Case WHERE CRM_Call_Back_No__c = :identifier AND CRM_Sub_Query_Descriptions__c = :subQuery AND STATUS ='Closed' ORDER BY ClosedDate DESC LIMIT 1];
            }
            else{
                previousCases = [
                    SELECT Id,CaseNumber,CRM_Query_Type__c,CreatedDate,CRM_Repeat_Count__c FROM Case WHERE SuppliedEmail = :identifier AND CRM_Sub_Query_Descriptions__c = :subQuery AND STATUS ='Closed' ORDER BY ClosedDate DESC LIMIT 1];
            }
            
            if(previousCases.isEmpty()){
                setOriginType(result, origin);
                return result;
            }
            
            Case previousCase = previousCases[0];
            
            Integer gapBetweenCases = previousCase.CreatedDate.date().daysBetween(Date.today());
            
            result.daysGap = gapBetweenCases;
            result.previousCaseNumber = previousCase.CaseNumber;
               
            if(gapBetweenCases <= Integer.valueOf(System.Label.CRM_Days_Gap_For_Next_Case_Creation)){
                
                result.isRepeat = true;
                result.repeatFlagDate = System.now();
                result.repeatCount =
                    previousCase.CRM_Repeat_Count__c == null ? 1: Integer.valueOf(previousCase.CRM_Repeat_Count__c) + 1;
                
                if((previousCase.CRM_Query_Type__c == CRM_Constants.VAR_QUERY_TYPE_REQUEST|| previousCase.CRM_Query_Type__c == CRM_Constants.VAR_QUERY_TYPE_ENQUIRY) && queryType == CRM_Constants.VAR_QUERY_TYPE_COMPLAINT){
                    result.isConversion = true;
                }
            }
            
            setOriginType(result, origin);
        }
        catch(Exception ex){
            Map<String, Object> fieldsToInsertIntLog = new Map<String, Object>{
                CRM_Constants.VAR_CRM_FLOW_NAME   => CRM_GenerateDoc_Constants.VAR_REPEAT_CONVERSION,
                    CRM_Constants.VAR_CRM_DESCRITPION   => ex.getMessage()
                    };
                        
                        CRM_CalloutUtil.logIntegrationError(fieldsToInsertIntLog);
            
        }
        return result;
        
    }
    
    private static  void setOriginType(CaseRepeatWrapper result,String origin){
        
        Set<String> digitalOrigins = new Set<String>{
            'Mobile app',
                'WhatsApp',
                'IVR',
                'GenAI'
                };
                    
                    result.caseOriginType = digitalOrigins.contains(origin)? 'Digital': 'Non-Digital';
    }
    
    
    //Ended for LCPS-1041 */
    
    
    /*****************************************************
* Class Name: FormField
* Author     : 
* Description: Wrapper to store field set data
* Created Date: 14/02/2023
* Related Component : 
*****************************************************/
    public class CRM_FormField {
        
        public CRM_FormField(Schema.FieldSetMember f) {
            this.IsRequired = f.DBRequired;
            this.APIName = f.fieldPath;
            this.Label = f.label;
            this.Required = f.required;
            this.Type = String.valueOf(f.getType());
        }
        
        public CRM_FormField(Boolean required) {
            this.IsRequired = required;
        }
        
        @AuraEnabled
        public Boolean IsRequired { get;set; }    
        @AuraEnabled
        public String APIName { get;set; }    
        @AuraEnabled
        public String Label { get;set; }    
        @AuraEnabled
        public Boolean Required { get;set; } 
        @AuraEnabled
        public String Type { get; set; }
    }
    
    /* Added by Akash - This wrapper class is used to get Loan Data and utilize in validation in LWC flow */
    public class LoanDetailsWrapper{
        @AuraEnabled
        public String errorMessage {get;set;} //Added by Sadanand for LCPS-127 
        @AuraEnabled
        public String userType {get;set;} //Added by Sadanand for LCPS-225
        @AuraEnabled
        public Boolean isAllowClosureLetter {get;set;} //Added by Sadanand for LCPS-127 
        @AuraEnabled
        public Boolean isPDDExist{get;set;} //Added by Sadanand for LCPS-139
        @AuraEnabled
        public Boolean isAllowPDD{get;set;} //Added by Sadanand for LCPS-139
        @AuraEnabled 
        public Boolean loanMatured{get;set;}
        @AuraEnabled
        public Boolean loanProduct{get;set;}
        @AuraEnabled
        public Boolean loanStatusClosed{get;set;}//Added by Akash to check if loan is closed
        
        public LoanDetailsWrapper() {
            this.loanMatured = false;
            this.isAllowClosureLetter = true; //Added by Sadanand for LCPS-127
            this.isAllowPDD = true; //Added by Sadanand for LCPS-139
            this.isPDDExist = true; //Added by Sadanand for LCPS-139
            this.loanProduct = false;
            this.loanStatusClosed=false;//Added by Akash to check if loan is closed
        }
        
        
    }
    /* Ended by Akash */
}
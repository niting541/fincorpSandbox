/*
Class Name          :   CRM_InstrumentDetailsController
Created By          :   Birlasoft
Creation date       :   03/30/2023
Description         :   Will handle callouts for PDC
Change details      :
*/
public with sharing class CRM_InstrumentDetailsController {
    
    @AuraEnabled(cacheable = false)
    //Replace string with object
    public static CRM_Instrument_Detail__c InstrumentDetailsCallout(String loanId) {
        DateTime currentDateTime = DateTime.now();
        Boolean apiCallInterval = false;
        List < CRM_Instrument_Detail__c > InstrumentDetailList = [Select Id, CRM_Bank__c, CRM_Bank_Desc__c, CRM_Ifsc_Code__c, CRM_Bank_Branch__c, CRM_CustomerAcNo__c,CreatedDate,LastModifiedDate from CRM_Instrument_Detail__c where CRM_Loan_Opportunity__c =: loanId ORDER BY CreatedDate DESC limit 1];
        if(InstrumentDetailList.size() > 0){
 		Long dt1Long = DateTime.now().getTime();
		Long dt2Long = InstrumentDetailList[0].LastModifiedDate.getTime();
		Long milliseconds =dt1Long-dt2Long;
		Long seconds = milliseconds / 1000;
		Long minutes = seconds / 60;
		Long hours = minutes / 60;
        system.debug('hours '+hours);
        Long validatedValue = Long.valueOf(System.Label.CRM_Time_Interval);   
            if(hours > validatedValue){
                apiCallInterval = true;
            }
            else 
            {
                return InstrumentDetailList[0];
            }
        }  
        CRM_Instrument_Detail__c InstrumentDetailId;

        if(InstrumentDetailList.size() == 0 || apiCallInterval)
        {
        CRM_WebService__mdt InstrumentDetails = CRM_Utility.getWebServiceDetails(CRM_Constants.VAR_INSTRUMENT_DETAILS);
        String AgreementId = '';
        List < Opportunity > op = [SELECT Id, CRM_LAN_Loan_Account_No__c,CRM_LMS_ApplicationId__c FROM Opportunity where Id =: loanId];
        if (op.size() > 0) {
            AgreementId = op[0].CRM_LMS_ApplicationId__c;
        }
        
        HttpResponse response;
        string ServiceEndPoint = InstrumentDetails.CRM_ServiceEndPoint__c;
        if(string.isNotEmpty(ServiceEndPoint)){
            InstrumentDetails.CRM_ServiceEndPoint__c=ServiceEndPoint.replace(CRM_Constants.VAR_LOANIDREQUEST,AgreementId);
            system.debug('InstrumentDetails.CRM_ServiceEndPoint__c----->'+InstrumentDetails.CRM_ServiceEndPoint__c);
        }
        try{
            HttpRequest request = null;
            String emptyString = '';
            system.debug('InstrumentDetails----->'+InstrumentDetails);
            response = CRM_CalloutUtil.apiCallout(InstrumentDetails,emptyString,request);
            system.debug('res----->'+response);
        }   
        catch (Exception ex) {
            system.debug('hereex----->');
            return getLastInstrumentDetail(loanId);
        }
        Integer statusCode = response.getStatusCode();
        if (statusCode == 200) {
            String ackNo = '';
            List < Map < String, String >> responseMap = (List < Map < String, String >> ) JSON.deserialize(response.getBody(), List < Map < String, String >> .Class); // for ackno.
            
            if (responseMap[0].containsKey(CRM_Constants.VAR_CUSTOMERACNO)) {
                ackNo = responseMap[0].get(CRM_Constants.VAR_CUSTOMERACNO);
            }
            List < CRM_InstrumentDetailResponse > InstrumentDetailResponse = (List < CRM_InstrumentDetailResponse > ) System.JSON.deserialize(response.getBody(), List < CRM_InstrumentDetailResponse > .class);
            if (InstrumentDetailResponse.size() > 0) {
                InstrumentDetailId = SaveInstrumentDetails(InstrumentDetailResponse, ackNo, loanId);
            }
        } else {
            savelog(response,loanId,InstrumentDetails);
            return getLastInstrumentDetail(loanId);
        }
        
    }
        return InstrumentDetailId;
    }
    public static CRM_Instrument_Detail__c getLastInstrumentDetail(String loanId) {
        CRM_Instrument_Detail__c instrumentDetailObj;
        List < CRM_Instrument_Detail__c > instrumentDetail = [Select Id, CRM_Bank__c, CRM_Bank_Desc__c, CRM_Ifsc_Code__c, CRM_Bank_Branch__c, CRM_CustomerAcNo__c from CRM_Instrument_Detail__c where CRM_Loan_Opportunity__c =: loanId ORDER BY CreatedDate DESC limit 1];
        if (instrumentDetail.size() > 0) {
            instrumentDetailObj = instrumentDetail[0];
            return instrumentDetailObj;
        } else {
            return instrumentDetailObj;
        }
        
    }
    public static void savelog(HttpResponse response, string loanId, CRM_WebService__mdt InstrumentDetails ){
        CRM_LoggerUtil.CRM_ApiParameterModel obj = new CRM_LoggerUtil.CRM_ApiParameterModel();
        obj.response = response;
        obj.apiDetails = InstrumentDetails;
        obj.loanId = loanId;
        CRM_LoggerUtil.apiIntegrationLog(obj,true);
        
    } 
    
    public static CRM_Instrument_Detail__c SaveInstrumentDetails(List < CRM_InstrumentDetailResponse > InstrumentDetailResponse, String ackNo, String loanId) {
        List < CRM_Instrument_Detail__c > InstrumentDetailList = [Select Id, CRM_Bank__c, CRM_Bank_Desc__c, CRM_Ifsc_Code__c, CRM_Bank_Branch__c, CRM_CustomerAcNo__c from CRM_Instrument_Detail__c where CRM_Loan_Opportunity__c =: loanId ORDER BY CreatedDate DESC limit 1];
        CRM_Instrument_Detail__c InstrumentDetail;
        if (InstrumentDetailList.size() == 0) {
            InstrumentDetail = new CRM_Instrument_Detail__c();
        } else {
            InstrumentDetail = InstrumentDetailList[0];
        }
        Map < String, String > mappingMap = new Map < String, String > ();
        for (CRM_Integration_Mapping__mdt integrataion: [Select CRM_Mapping_Key__c, CRM_Mapping_Value__c FROM CRM_Integration_Mapping__mdt WHERE CRM_Integration_Type__c =: CRM_Constants.VAR_CRM_INSTRUMENTDETAIL]) {
            mappingMap.put(integrataion.CRM_Mapping_Key__c, integrataion.CRM_Mapping_Value__c);
        }
        Map < String, Object > insMap = (map < string, Object > ) JSON.deserializeUntyped(JSON.serialize(InstrumentDetailResponse[0]));
        InstrumentDetail.CRM_Loan_Opportunity__c = loanId;
        for (String str: mappingMap.keySet()) {
            if (insMap.containsKey(str)) {
                InstrumentDetail.put(mappingMap.get(str), insMap.get(str));
            }
        }
        InstrumentDetail.CRM_CustomerAcNo__c = ackNo;
        try {
            upsert InstrumentDetail;
            return InstrumentDetail;
        } catch (Exception ex) {
            return InstrumentDetail;
        }
    }
    
    public class CRM_InstrumentDetailResponse {
        public String reason;
        public String city;
        public String pdcBy;
        public String employeeCode;
        public String downloadedToPDCMS;
        public String bankBranchDesc;
        public String dateAndTimeOfValidation;
        public String pdcByName;
        public String accountValidate;
        public String bankDesc;
        public String instrumentTypeDesc;
        public String bank;
        public String destBankAcType;
        public String destBankAcHolder;
        public Integer lanId;
        public String cityDesc;
        public String ifscCode;
        public String micr;
        public String bankBranch;
        public String instrumentType;
        public String aCHolderName;
    }
}
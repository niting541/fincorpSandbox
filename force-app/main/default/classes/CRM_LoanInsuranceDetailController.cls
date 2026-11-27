/*
Class Name          :   CRM_LoanInsuranceDetailController
Created By          :   Birlasoft
Creation date       :   03/30/2023
Description         :   Will handle callouts for Insurance
Change details      :
*/
public with sharing class CRM_LoanInsuranceDetailController {
  
    @AuraEnabled(cacheable=false)
    public static void InsuranceDetailsCallout(String loanId){
        DateTime currentDateTime = DateTime.now();
        Boolean apiCallInterval = false;
        List<CRM_Loan_Insurance_Details__c> loanInsuranceDetailList = [Select Id, LastModifiedDate from CRM_Loan_Insurance_Details__c  where CRM_Loan__c = :loanId];
        if(loanInsuranceDetailList.size() > 0){
 		Long dt1Long = DateTime.now().getTime();
		Long dt2Long = loanInsuranceDetailList[0].LastModifiedDate.getTime();
		Long milliseconds =dt1Long-dt2Long;
		Long seconds = milliseconds / 1000;
		Long minutes = seconds / 60;
		Long hours = minutes / 60;
        Long validatedValue = Long.valueOf(System.Label.CRM_Time_Interval);  
	    if(true){
                apiCallInterval = true;
            }
        }  
        if(loanInsuranceDetailList.size()==0 || apiCallInterval)
        {
        CRM_WebService__mdt InsuranceDetails = CRM_Utility.getWebServiceDetails(CRM_Constants.VAR_LOAN_INSURANCE_DETAIL);
        String AgreementId= '';
        List<Opportunity> op = [SELECT Id, CRM_LAN_Loan_Account_No__c,CRM_LMS_ApplicationId__c FROM Opportunity where Id = :loanId];
        if(op.size() > 0)
        {
            AgreementId = op[0].CRM_LMS_ApplicationId__c;
        }
         HttpResponse response;
             string ServiceEndPoint = InsuranceDetails.CRM_ServiceEndPoint__c;
            if(string.isNotEmpty(ServiceEndPoint)){
               InsuranceDetails.CRM_ServiceEndPoint__c=ServiceEndPoint.replace(CRM_Constants.VAR_LOANIDREQUEST,AgreementId);
            }
            try{
                HttpRequest request = null;
               String emptyString = '';
               response = CRM_CalloutUtil.apiCallout(InsuranceDetails,emptyString,request);

            }
            catch(Exception ex){
                system.debug('exception' +ex.getMessage());
            }
            Integer statusCode = response?.getStatusCode();
            if(statusCode == 200)  {
                try{
                    List<CRM_InsuranceDetailResponse> InsuranceDetailResponse = (List<CRM_InsuranceDetailResponse>) System.JSON.deserialize(response.getBody(),List<CRM_InsuranceDetailResponse>.class);
                    if(InsuranceDetailResponse.size() > 0){
                        SaveLoanInsuranceDetails(InsuranceDetailResponse,loanId);
                    }
                }
                catch(Exception ex){
                    System.debug('Exception'+ex.getMessage());
                }
            }
            
        else{
            savelog(response,loanId,InsuranceDetails);
     }
        }
    }
    public static void savelog(HttpResponse response, string loanId, CRM_WebService__mdt InsuranceDetails ){
            CRM_LoggerUtil.CRM_ApiParameterModel obj = new CRM_LoggerUtil.CRM_ApiParameterModel();
            obj.response = response;
            obj.apiDetails = InsuranceDetails;
            obj.loanId = loanId;
            CRM_LoggerUtil.apiIntegrationLog(obj,true);
        
    } 
    
    public static void SaveLoanInsuranceDetails(List<CRM_InsuranceDetailResponse> InsuranceDetail, String loanId)
    {   
        List<CRM_Loan_Insurance_Details__c> loanInsuranceDetailList = [Select Id from CRM_Loan_Insurance_Details__c  where CRM_Loan__c = :loanId];
        try{
            if(loanInsuranceDetailList.size() > 0){
                delete loanInsuranceDetailList;
            }
            loanInsuranceDetailList = new List<CRM_Loan_Insurance_Details__c>();
            Map<String, String> mappingMap = new Map<String, String>();
            for(CRM_Integration_Mapping__mdt integrataion : [Select CRM_Mapping_Key__c , CRM_Mapping_Value__c FROM CRM_Integration_Mapping__mdt WHERE CRM_Integration_Type__c = :CRM_Constants.VAR_CRM_INSURANCE]){
                mappingMap.put(integrataion.CRM_Mapping_Key__c, integrataion.CRM_Mapping_Value__c);
            }
            for(CRM_InsuranceDetailResponse Insurance : InsuranceDetail){
               Map<String,Object> insMap = (map<string,Object>) JSON.deserializeUntyped(JSON.serialize(Insurance));
                CRM_Loan_Insurance_Details__c ins = new CRM_Loan_Insurance_Details__c();
                ins.CRM_Loan__c = loanId;
                for(String str : mappingMap.keySet()){
                    if( insMap.containsKey(str) ){
                    ins.put(mappingMap.get(str), insMap.get(str));
                    }
                }
               
                loanInsuranceDetailList.add(ins);
            }
            insert loanInsuranceDetailList;
        }
        catch(Exception ex){
            system.debug('GetMessage' +ex.getMessage());
        }           
    }
    
    public class CRM_InsuranceDetailResponse {
        public String nomineeName;  
        public String nomineeContactNumber;
        public String lanId; 
        public String relationWithBorrower; 
        public String typeOfInsurance;  
        public String customerIssuerName; 
        public String nomineeGender;   
        public Integer insurancePremiumAmount;  
        public String insuranceCompanyName;

    }
    
    
}
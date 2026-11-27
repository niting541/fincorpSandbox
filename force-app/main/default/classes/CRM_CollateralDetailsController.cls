/*
Class Name          :   CRM_CollateralDetailsController
Created By          :   Birlasoft
Creation date       :   03/30/2023
Description         :   Will handle callouts for Collateral
Change details      :
*/
public with sharing class CRM_CollateralDetailsController {
    @AuraEnabled(cacheable=false)
    public static String CollateralDetailsCallout(String loanId){
        
        DateTime currentDateTime = DateTime.now();
        Boolean apiCallInterval = false;
        List<CRM_Collateral_Detail__c> loanCollateral = [Select Id,LastModifiedDate from CRM_Collateral_Detail__c  where CRM_Collateral_Loan__c = :loanId ORDER BY CreatedDate DESC limit 1];
        if(loanCollateral.size() > 0){
 		Long dt1Long = DateTime.now().getTime();
		Long dt2Long = loanCollateral[0].LastModifiedDate.getTime();
		Long milliseconds =dt1Long-dt2Long;
		Long seconds = milliseconds / 1000;
		Long minutes = seconds / 60;
		Long hours = minutes / 60;
        Long validatedValue = Long.valueOf(System.Label.CRM_Time_Interval);   
            if(hours > validatedValue){
                apiCallInterval = true;
            }
            else 
            {
                return loanCollateral[0].Id;
            }
        }  
        String CollateralDetailId= '';
        if(loanCollateral.size()==0 || apiCallInterval){
        CRM_WebService__mdt CollateralDetails = CRM_Utility.getWebServiceDetails(CRM_Constants.VAR_COLLATERAL_DETAILS);
        String AgreementId= '';
        List<Opportunity> op = [SELECT Id, CRM_LAN_Loan_Account_No__c,CRM_LMS_ApplicationId__c FROM Opportunity where Id = :loanId];
        if(op.size() > 0)
        {
            AgreementId = op[0].CRM_LMS_ApplicationId__c;
        }
        HttpResponse response;
        string ServiceEndPoint = CollateralDetails.CRM_ServiceEndPoint__c;
        if(string.isNotEmpty(ServiceEndPoint)){
            CollateralDetails.CRM_ServiceEndPoint__c=ServiceEndPoint.replace(CRM_Constants.VAR_LOANIDREQUEST,AgreementId);
        }
        try{
            HttpRequest request = null;
            String emptyString = '';
            response = CRM_CalloutUtil.apiCallout(CollateralDetails,emptyString,request);
        }
        catch(Exception ex){
            return getLastCollateralDetail(loanId);
        }
        Integer statusCode = response?.getStatusCode();
        
        if(statusCode == 200)  {
            CRM_CollateralDetailResponse collateralDetailResponse = (CRM_CollateralDetailResponse) System.JSON.deserialize( response?.getBody(),CRM_CollateralDetailResponse.class);
            if(collateralDetailResponse != null){
                CollateralDetailId=SaveCollateralDetails(collateralDetailResponse,loanId);
            }
        }
        else {
            savelog(response,loanId,CollateralDetails);
            return getLastCollateralDetail(loanId);
        }
        }
                return CollateralDetailId;

    }
    
    public static String  getLastCollateralDetail(String loanId)
    {
        List<CRM_Collateral_Detail__c> loanCollateral = [Select Id from CRM_Collateral_Detail__c  where CRM_Collateral_Loan__c = :loanId ORDER BY CreatedDate DESC limit 1];
        if(loanCollateral.size() > 0){
            return loanCollateral[0].Id;  
        }
        else {
            return CRM_Constants.VAR_ERROR; 
        }
        
    }
    public static void savelog(HttpResponse response, string loanId, CRM_WebService__mdt CollateralDetails ){
            CRM_LoggerUtil.CRM_ApiParameterModel obj = new CRM_LoggerUtil.CRM_ApiParameterModel();
            obj.response = response;
            obj.apiDetails = CollateralDetails;
            obj.loanId = loanId;
            CRM_LoggerUtil.apiIntegrationLog(obj,true);
        
    } 
    
    public static string SaveCollateralDetails(CRM_CollateralDetailResponse collateralDetailResponse ,  String loanId)
    {   
        
        List<CRM_Collateral_Detail__c> CollateralDetailList = [SELECT Id,Name, CRM_Collateral_Description__c, CRM_Collateral_Loan__c FROM CRM_Collateral_Detail__c where CRM_Collateral_Loan__c = :loanId ORDER BY CreatedDate DESC limit 1];
        CRM_Collateral_Detail__c collateralDetail;
        if(CollateralDetailList.size() == 0){
            collateralDetail  = new CRM_Collateral_Detail__c();
        }
        else {
            collateralDetail = CollateralDetailList[0];
        }
        Map<String, String> mappingMap = new Map<String, String>();
        for(CRM_Integration_Mapping__mdt integrataion : [Select CRM_Mapping_Key__c , CRM_Mapping_Value__c FROM CRM_Integration_Mapping__mdt WHERE CRM_Integration_Type__c =: CRM_Constants.VAR_CRM_COLLATERAL]){
            mappingMap.put(integrataion.CRM_Mapping_Key__c, integrataion.CRM_Mapping_Value__c);
        }
        Map<String,Object> insMap = (map<string,Object>) JSON.deserializeUntyped(JSON.serialize(collateralDetailResponse.collateralResponse));
        collateralDetail.CRM_Collateral_Loan__c = loanId;
        for(String str : mappingMap.keySet()){
            if( insMap.containsKey(str) ){
                collateralDetail.put(mappingMap.get(str), insMap.get(str));
            }
        }
        collateralDetail.CRM_Collateral_Loan__c = loanId;
        try{  
            upsert collateralDetail;
            return collateralDetail.id;
        }
        catch(Exception ex){
            return CRM_Constants.VAR_ERROR;
        }
        
    }
    
    public class CRM_CollateralDetailResponse{
        public String status;   
        public String requestReferenceNumber;   
        public CRM_Cls_CollateralResponse collateralResponse;  
    }
    
    public class CRM_Cls_CollateralResponse {
        public String referenceNumber;
        public String globalCollateralNumber;   
        public String description;
        public String collateralReferenceNumber;
    }
}
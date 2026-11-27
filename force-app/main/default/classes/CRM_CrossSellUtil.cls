/*
* @description :  CRM_CrossSellUtil - This apex class is called from the cross sell batch to upsert the cross sell records based on LMS App Id.
*/
public without sharing class CRM_CrossSellUtil{

    public static CRM_Cross_Sell__c prepareDataMapping(Map<String,Object> objectToMap, Opportunity opp){
        Map<String,Object> lmsAppMap = new Map<String,Object>();
        if(String.isNotBlank((String)objectToMap.get('LoanID__c')) && objectToMap.containsKey('LoanID__r') && objectToMap.get('LoanID__r') != null){
            lmsAppMap = (Map<String,Object>)objectToMap.get('LoanID__r');
        }
        return new CRM_Cross_Sell__c(CRM_Loan_Opportunity__c = opp.Id,
        CRM_App_ID__c = (String)lmsAppMap.get('LMSApplicationID__c'),
        CRM_LPL_Mobile_App_Priority__c = objectToMap.get('MobileAppPriority__c') != null &&  objectToMap.get('MobileAppPriority__c') == true ? true : false,
        //CRM_ExternalId__c = (String)lmsAppMap.get('LMSApplicationID__c'),
        CRM_Agency__c = String.valueOf(objectToMap.get('Agency__c')), 
        CRM_Agreement_ID__c = (String)objectToMap.get('Agreement_ID__c'),
        CRM_Assigned_back_to_caller__c = (Boolean)objectToMap.get('Assigned_back_to_caller__c'),
        CRM_Branch_Name__c = (String)objectToMap.get('Branch_Name__c'),
        CRM_Calling_date__c = objectToMap.get('Calling_date__c')!= null ? Date.valueOf((String)objectToMap.get('Calling_date__c')) : null,
        CRM_Is_Customer_Contacted__c = objectToMap.get('Calling_date__c') != null ? 'Yes': 'No',
        CRM_City_of_Purchase__c = String.valueof(objectToMap.get('City_of_Purchase__c')),
        CRM_Contact__c = (String)objectToMap.get('Contact__c'),
        CRM_LPL_Cross_Sell_ID__c = (String)objectToMap.get('Id'),
        CRM_Customer_Name__c = (String)objectToMap.get('Customer_Name__c'),
        CRM_Dealer_Code__c = (String)objectToMap.get('Dealer_Code__c'),
        CRM_Dealer_Name__c = (String)objectToMap.get('Dealer_Name__c'),
        CRM_Disbursal_Date__c = objectToMap.get('Disbursal_Date__c') != null ? Date.valueOf((String)objectToMap.get('Disbursal_Date__c')) : null,
        CRM_Cross_Sell_LPL_Status__c = (String)objectToMap.get('Disposition__c'),
        CRM_Eligible_for_Cross_PL__c = (String)objectToMap.get('Eligible_for_Cross_PL__c'),
        CRM_Customer__c = opp.AccountId,
        CRM_Expiry_Date__c = objectToMap.get('Expiration_Date__c') != null ? Date.valueOf((String)objectToMap.get('Expiration_Date__c')) : null,
        CRM_Extraction_Date__c = objectToMap.get('Extraction_Date__c') != null ? Date.valueOf((String)objectToMap.get('Extraction_Date__c')) : null,
        CRM_Location__c = (String)objectToMap.get('Location__c'),
        CRM_LPL_Loan__c = String.valueOf(objectToMap.get('New_Oppprtunity__c')),
        CRM_LPL_Loan_Status__c = String.valueOf(objectToMap.get('LPL_LoanStatus__c')),
        CRM_LPL_MaturityDate__c = objectToMap.get('LPL_MaturityDate__c')!= null ? Date.valueOf((String)objectToMap.get('LPL_MaturityDate__c')) : null,
        CRM_LPL_Stage__c = String.valueOf(objectToMap.get('LPL_Stage__c')),
        CRM_Minimum_Loan_Amount__c = (Decimal)objectToMap.get('Minimum_Loan_Amount__c'),
        CRM_Tenure__c = (Decimal)objectToMap.get('Tenure__c'),
        CRM_Tenure_12_Months__c = (Decimal)objectToMap.get('Tenure_12_Months__c'),
        CRM_Tenure_24_Months__c = (Decimal)objectToMap.get('Tenure_24_Months__c'),
        CRM_Tenure_30_Months__c = (Decimal)objectToMap.get('Tenure_30_Months__c'),
        CRM_Tenure_36_Months__c = (Decimal)objectToMap.get('Tenure_36_Months__c'),
        CRM_Tenure_48_Months__c = (Decimal)objectToMap.get('Tenure_48_Months__c'));
    }

    public static void updateErrorData(Database.UpsertResult[] crossSellDataToUpsert, List<CRM_Cross_Sell__c> crossSellList){
        List<CRM_Integration_Log__c> errorLogList = new List<CRM_Integration_Log__c>();
        for(Integer index = 0; index < crossSellDataToUpsert.size(); index++){
            System.debug('error loop');
            if (!crossSellDataToUpsert.get(index).isSuccess()){
                Database.Error err = crossSellDataToUpsert.get(index).getErrors().get(0);
                errorLogList.add(new CRM_Integration_Log__c(CRM_Description__c = err.getMessage(),
                                                            CRM_Flow_Name__c = CRM_Constants.VAR_CROSS_SELL_SYNC_WITH_LPL,
                                                            CRM_API_Parameters__c = String.ValueOf(err.getFields()),
                                                            CRM_Loan_App__c = (String) crossSellList[index].get('CRM_Loan_Opportunity__c')));
            }
        }
        System.debug('errrorlist is here@@'+errorLogList.size());
        if(errorLogList?.size()>0)
            Database.Insert(errorLogList, false);
        
    }

    public static List<Object> saveCrossSellData(String jsonBody){
        Map<String, Object> crossSellJSONParentMap = (Map<String, Object>) JSON.deserializeUntyped(jsonBody);
        if(Integer.valueOf(crossSellJSONParentMap.get('totalSize')) > 0){
            List<Object> recordList = (List<Object>)crossSellJSONParentMap.get('records');
            return recordList;
        }
        else{
            return new List<Object>();
        }    
    }

    public class productwrapper{
        public String lastRecId;
        public CRM_WebService__mdt crossSellDataConfig;
        public String getAllActiveCrossSell;
        public productwrapper(String lastRecId, CRM_WebService__mdt crossSellDataConfig, String getAllActiveCrossSell){
            this.lastRecId = lastRecId;
            this.crossSellDataConfig = crossSellDataConfig;
            this.getAllActiveCrossSell = getAllActiveCrossSell;
        }
    }
    
    public class crossSellStatusWrapper{
        @AuraEnabled
        public String caseRecId {get; set;}
        @AuraEnabled
        public String crossSellRecId {get; set;}
    }

    public class crossSellInitWrapper{
        @AuraEnabled
        public String status {get; set;}
        @AuraEnabled
        public CRM_Cross_Sell__c crossSellRec {get; set;}
        @AuraEnabled
        public Map<String,CRM_Cross_Sell_Config__mdt> crossSellMetadataMap {get; set;}
    }
    
    //Added by Akash for LCPS-754 Sync Data to ELM
    public class elmSyncWrapper{
        public String ucicId{get;set;}
        public String crmInboundHotLead{get;set;}
        public String crmRemarks{get;set;}
        public String crmCaseNumber{get;set;}
        public DateTime crmPitchingTime{get;set;}
        public String crmStatus{get;set;}
    }
    //Ended by Akash for LCPS- 754 Sync Data to ELM

}
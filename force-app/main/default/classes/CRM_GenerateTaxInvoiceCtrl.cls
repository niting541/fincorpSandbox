/*
Class Name    		:	CRM_GenerateTaxInvoiceCtrl
Created By    		:	Birlasoft
Creation date 		:	12/06/2023
Description   		: 	
*/

public with sharing class CRM_GenerateTaxInvoiceCtrl {
    public String blobData {get;set;}
    public Boolean checkException {get;set;}
    
    
    public CRM_GenerateTaxInvoiceCtrl() {}
    public PageReference callAPI() {
        checkException = false;
        Map < String, String > mapWL = new Map < String, String > ();
        
        String loanId = ApexPages.currentPage().getParameters().get(CRM_Constants.VAR_LOANID);
        String startDateGet = ApexPages.currentPage().getParameters().get(CRM_Constants.VAR_STARTDATE);
        String endDateget = ApexPages.currentPage().getParameters().get(CRM_Constants.VAR_ENDDATE);
        Date startDate;
        if (startDateGet != null) {
            startDate = Date.valueOf(String.escapeSingleQuotes(startDateGet.escapeHtml4()));
        }
        Date endDate;
        if (endDateget != null) {
            endDate = Date.valueOf(String.escapeSingleQuotes(endDateget.escapeHtml4()));
        }
        List < Opportunity > loanRecordList = [SELECT Id,CRM_Product__c, CRM_Product_External_ID__c, CRM_LMS_ApplicationId__c, CRM_LAN_Loan_Account_No__c, 
                                               Account.CRM_Customer_ID__c, Account.CRM_Customer_Id_Formatted__c FROM Opportunity WHERE Id =: loanId];
        
        if (loanRecordList.size() > 0) {
            Opportunity loanRecord = loanRecordList.get(0);
            List < CRM_Integration_Mapping__mdt > JsonDynamic = CRM_Utility.getInteMappParmDetails(CRM_Constants.VAR_APIPAR_DOC_TaxInvoice);
            if (JsonDynamic.size() > 0) 
                mapWL = CRM_Utility.generateJSON(loanRecord, JsonDynamic, mapWL);
            
            Datetime inputDateTimeStartDate = Datetime.newInstance(startDate.year() , startDate.month() , startDate.day() ); 
            String startDateSOA=inputDateTimeStartDate.format(CRM_Constants.VAR_DEFAULT_DATE_FORMAT1);
            Datetime inputDateTimeEndDate = Datetime.newInstance(endDate.year() , endDate.month() , endDate.day() ); 
            String endDateSOA=inputDateTimeEndDate.format(CRM_Constants.VAR_DEFAULT_DATE_FORMAT1);
            mapWL.put(CRM_Constants.VAR_DateFrom, startDateSOA); 
            mapWL.put(CRM_Constants.VAR_DateTo, endDateSOA);
            
            Map<String,Map<String,String>> tempMap =new Map<String,Map<String,String>>();
            tempMap.put(CRM_Constants.VAR_TAXINVOICEGENERATION,mapWL);
            List<Map<String,Map<String,String>>> tempList = new List<Map<String,Map<String,String>>>{tempMap};
            String requestbody =  JSON.serialize(tempList);
            
            CRM_CalloutUtil.CRM_ResponseWrapper docWrap = CRM_CalloutUtil.getTaxInvoice(requestbody);
            HttpResponse response = docWrap.response;
            try {
                String jsonWL = response.getBody();
                CRM_TaxInvoiceModel parseWL = (CRM_TaxInvoiceModel) JSON.deserialize(jsonWL, CRM_TaxInvoiceModel.class);
                String str= String.valueof(parseWL.ResponseMessage);
                String str2= CRM_Constants.VAR_ENCODED_64_PDF;
                String s2 = str.remove(str2);
                String s1 =s2.substring(0,s2.length()-1);
                if (parseWL.statusCode == CRM_Constants.VAR_0 || (response.getStatusCode() != 200 && response.getStatusCode() != 201)) {
                    checkException = true;
                    ApexPages.Message msg = new ApexPages.Message(ApexPages.Severity.Error, response.getBody());
                    ApexPages.addMessage(msg);
                }    
                blobData = s1;
            } catch (Exception e) {
                System.debug(CRM_Constants.VAR_EXCEPTION + e.getStackTraceString());
            }
        } else {
            ApexPages.Message msg = new ApexPages.Message(ApexPages.Severity.Error, CRM_Constants.VAR_LOAN_RECORD_NOT_FOUND);
            ApexPages.addMessage(msg);
        }
        return null;
    }
}
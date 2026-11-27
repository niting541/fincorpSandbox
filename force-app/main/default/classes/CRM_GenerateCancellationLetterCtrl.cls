/*
Class Name    		:	CRM_GenerateCancellationLetterCtrl
Created By    		:	Jilan
Creation date 		:	Jan/10/2024
Description   		: 	
*/

public with sharing class CRM_GenerateCancellationLetterCtrl {
    public String blobData {get;set;}
    public Boolean checkException {get;set;}

    public CRM_GenerateCancellationLetterCtrl() {}
    public PageReference callAPI() {
        checkException = false;
        Map < String, String > mapCNL = new Map < String, String > ();
		List < CRM_Integration_Mapping__mdt > JsonDynamic = new List < CRM_Integration_Mapping__mdt >();
        String loanId = ApexPages.currentPage().getParameters().get(CRM_Constants.VAR_LOANID);
        List < Opportunity > loanRecordList = [SELECT Id, CRM_Disbursal_Date__c, CRM_Cancellation_Date__c, CRM_State__c, CRM_Product__c, CRM_Product_External_ID__c, CRM_LMS_ApplicationId__c, CRM_LAN_Loan_Account_No__c, Account.Name, AccountId, Account.Phone,Account.PersonBirthdate, 
                                                Account.CRM_Is_Permanent_Address_Mailing__c, Account.CRM_Permanent_Address_Line_1__c, Account.CRM_Permanent_Address_Line_2__c, Account.CRM_Permanent_Address_Line_3__c, Account.BillingCity, Account.BillingState, Account.BillingPostalCode, 
                                                Account.CRM_Is_Office_Address_Mailing__c, Account.CRM_Office_Address_Line_1__c, Account.CRM_Office_Address_Line_2__c, Account.CRM_Office_Address_Line_3__c, Account.PersonMailingCity, Account.PersonMailingPostalCode, Account.PersonMailingState, 
                                                Account.CRM_Is_Residential_Address_Mailing__c, Account.CRM_Residential_Address_Line_1__c, Account.CRM_Residential_Address_Line_2__c, Account.CRM_Residential_Address_Line_3__c, Account.ShippingCity, Account.ShippingPostalCode, Account.ShippingState,
                                                Account.RecordType.Name,CRM_Loan_Status__c,Account.PersonEmail
                                                FROM Opportunity WHERE Id =: loanId];//updated by pavan LCPS-998

        if (loanRecordList.size() > 0) {
            Opportunity loanRecord = loanRecordList.get(0);
             /*Boolean isRetail = false;//ADDED BY PAVAN LCPS-998 commented due to not get protect in preview section
            if(loanRecord?.Account?.RecordType?.Name.equalsIgnoreCase(CRM_Constants.VAR_RETAIL_VALUE)){//ADDED BY PAVAN LCPS-998
                 isRetail = true;
            }*/

            String productExternalID = loanRecord.CRM_Product__c;
            if(loanRecord?.Account?.RecordType?.Name.equalsIgnoreCase(CRM_Constants.VAR_RETAIL_VALUE)){
                JsonDynamic = CRM_Utility.getInteMappParmDetails(CRM_Constants.VAR_TEMPLATE_NAME_CANCELLATION_LETTER);
            }
            else if(loanRecord?.Account?.RecordType?.Name.equalsIgnoreCase(CRM_Constants.VAR_CORPORATE_VALUE)){
               JsonDynamic = CRM_Utility.getInteMappParmDetails(CRM_Constants.VAR_TEMPLATE_NAME_CANCELLATION_LETTER_CORP); 
            }
            
            
            if (JsonDynamic.size() > 0) 
                mapCNL = CRM_Utility.generateJSON(loanRecord, JsonDynamic, mapCNL);
            
            //Template code mapping
            String Ref_No = '';
            String templateCode = '';
            Datetime inputDateTimeEndDate = (loanRecord.CRM_Cancellation_Date__c != null) ? Datetime.newInstance(loanRecord.CRM_Cancellation_Date__c.year(), loanRecord.CRM_Cancellation_Date__c.month(), loanRecord.CRM_Cancellation_Date__c.day()) : null;
            String endDate = (inputDateTimeEndDate != null) ? inputDateTimeEndDate.format(CRM_Constants.VAR_DEFAULT_MONTH_FORMAT).toUpperCase() : null;
            string monthNYear = loanRecord.CRM_Cancellation_Date__c != null ? string.valueOf(loanRecord.CRM_Cancellation_Date__c.month())+'-'+ string.valueOf(loanRecord.CRM_Cancellation_Date__c.Year()) : '';
            String lanNo = loanRecord.CRM_LAN_Loan_Account_No__c;	
            if (String.isNotBlank(productExternalID) && CRM_Template_Mapping__mdt.getInstance(productExternalID) != null) {
                CRM_Template_Mapping__mdt template = CRM_Template_Mapping__mdt.getInstance(productExternalID);
                templateCode = template.CRM_Template_Code__c;
            }
            if(loanRecord.Account.RecordType.Name != null && loanRecord.Account.RecordType.Name.toLowerCase() != CRM_Constants.VAR_CORPORATE_VALUE.toLowerCase()){
            mapCNL.put(CRM_Constants.VAR_TEMP_CD, templateCode);
            }
            
            if(String.isNotBlank(productExternalID) && endDate != null && lanNo != null && loanRecord.Account.RecordType.Name.equalsIgnoreCase(CRM_Constants.VAR_CORPORATE_VALUE)){
      	   	Ref_No = CRM_Constants.VAR_CNL+'/'+productExternalID+'/'+endDate+'/'+lanNo;
      		mapCNL.put(CRM_Constants.VAR_REF_NO, Ref_No);
    		}
            
             //LCPS 606 - Populate Mailing Address based on the mailing flag  
             //
             System.debug('mapCNL====?'+mapCNL); 
            mapCNL.putAll(prepareAddressRequestMap(loanRecord));
			String webServiceDetails = loanRecord.Account?.RecordType?.Name.equalsIgnoreCase(CRM_Constants.VAR_RETAIL_VALUE)?CRM_Constants.VAR_CANCELLATION_LETTER:CRM_Constants.VAR_CANCELLATION_LETTER_CORP;
            CRM_CalloutUtil.CRM_ResponseWrapper docWrap = CRM_CalloutUtil.getCancellationLetterResponse(mapCNL,webServiceDetails);
            HttpResponse response = docWrap.response;
            try {
                String jsonWL = response.getBody();
                system.debug('jsonWL--->'+jsonWL);
                CRM_CancellationLetterModel parseWL = (CRM_CancellationLetterModel) JSON.deserialize(jsonWL, CRM_CancellationLetterModel.class);
                System.debug('parseWL-->'+parseWL);
                System.debug('parseWL.errorcode-->'+parseWL.errorcode);
                 System.debug('response.getStatusCode()-->'+response.getStatusCode());

                if (parseWL.errorcode != '' || response.getStatusCode() != 200) {
                    checkException = true;

                    ApexPages.Message msg = new ApexPages.Message(ApexPages.Severity.Error, response.getBody());
                    ApexPages.addMessage(msg);
                }
                /*// STEP 1: Base64 → Blob added by pavan 998 commented due to not get protect in preview section
                Blob originalPdfBlob = EncodingUtil.base64Decode(parseWL.fileContent);
                
                // STEP 2: Password protect
                Map<String, Object> inputMap = new Map<String, Object>{
                    CRM_Constants.VAR_FILEBLOB => originalPdfBlob,
                         CRM_GenerateDoC_Constants.VAR_OPPRECORD => loanRecord,
                          CRM_Constants.VAR_IS_RETAIL => isRetail,
                        CRM_Constants.VAR_DOC_FILENAME => CRM_Constants.VAR_DOC_TYPE_CANCEL
                        };
                            
                 Blob protectedPdfBlob = CRM_DocGenCtrl.passwordProtectCtrl(inputMap);
                
                // STEP 3: Blob → Base64
               // blobData = EncodingUtil.base64Encode(protectedPdfBlob);*/
                blobData = parseWL.fileContent;   
                
            } catch (Exception e) {
                System.debug(CRM_Constants.VAR_EXCEPTION + e.getStackTraceString());
            }
        } else {
            ApexPages.Message msg = new ApexPages.Message(ApexPages.Severity.Error, Label.CRM_Loan_Not_Found);
            ApexPages.addMessage(msg);
        }
        return null;
    }
    /*
Method Name    		:	prepareAddressRequestMap
JIRA                :   LCPS 606
Description   		: 	This Method is used to generate dynamic request parameter for the CancellationLetter document generation
*/
private static Map < String, String > prepareAddressRequestMap(Opportunity oppRecord){
    Map < String, String > apiParameters = new Map < String, String > ();
    Account accRecord = oppRecord.Account;
	Boolean corpCheck = accRecord.RecordType.Name.equals(Label.CRM_Corporate_RecType_Name) ? true : false;
    if(accRecord.CRM_Is_Residential_Address_Mailing__c){
        apiParameters.put((corpCheck?Label.CRM_Address1.toUpperCase() : Label.CRM_Address1),accRecord.CRM_Residential_Address_Line_1__c != null ?(corpCheck?accRecord.CRM_Residential_Address_Line_1__c.toUpperCase() : accRecord.CRM_Residential_Address_Line_1__c) : '');
        apiParameters.put((corpCheck?Label.CRM_Address2.toUpperCase() : Label.CRM_Address2),accRecord.CRM_Residential_Address_Line_2__c != null ?(corpCheck?accRecord.CRM_Residential_Address_Line_2__c.toUpperCase() : accRecord.CRM_Residential_Address_Line_2__c) : '');
        apiParameters.put((corpCheck?Label.CRM_Address3.toUpperCase() : Label.CRM_Address3),accRecord.CRM_Residential_Address_Line_3__c != null ?(corpCheck?accRecord.CRM_Residential_Address_Line_3__c.toUpperCase() : accRecord.CRM_Residential_Address_Line_3__c) : '');
        apiParameters.put((corpCheck?Label.CRM_City.toUpperCase() : Label.CRM_City),accRecord.ShippingCity != null ?(corpCheck?accRecord.ShippingCity.toUpperCase() : accRecord.ShippingCity) : '');
        apiParameters.put((corpCheck?Label.CRM_State.toUpperCase() : Label.CRM_State),accRecord.ShippingState != null ?(corpCheck?accRecord.ShippingState.toUpperCase() : accRecord.ShippingState) : '');
        apiParameters.put((corpCheck?Label.CRM_Pincode.toUpperCase() : Label.CRM_Pincode),accRecord.ShippingPostalCode != null ?(corpCheck?accRecord.ShippingPostalCode.toUpperCase() : accRecord.ShippingPostalCode) : '');
    }
    else if(accRecord.CRM_Is_Office_Address_Mailing__c){
        apiParameters.put((corpCheck?Label.CRM_Address1.toUpperCase() : Label.CRM_Address1),accRecord.CRM_Office_Address_Line_1__c != null ?(corpCheck?accRecord.CRM_Office_Address_Line_1__c.toUpperCase() : accRecord.CRM_Office_Address_Line_1__c) : '');
        apiParameters.put((corpCheck?Label.CRM_Address2.toUpperCase() : Label.CRM_Address2),accRecord.CRM_Office_Address_Line_2__c != null ?(corpCheck?accRecord.CRM_Office_Address_Line_2__c.toUpperCase() : accRecord.CRM_Office_Address_Line_2__c) : '');
        apiParameters.put((corpCheck?Label.CRM_Address3.toUpperCase() : Label.CRM_Address3),accRecord.CRM_Office_Address_Line_3__c != null ?(corpCheck?accRecord.CRM_Office_Address_Line_3__c.toUpperCase() : accRecord.CRM_Office_Address_Line_3__c) : '');
        apiParameters.put((corpCheck?Label.CRM_City.toUpperCase() : Label.CRM_City),accRecord.PersonMailingCity != null ?(corpCheck?accRecord.PersonMailingCity.toUpperCase() : accRecord.PersonMailingCity) : '');
        apiParameters.put((corpCheck?Label.CRM_State.toUpperCase() : Label.CRM_State),accRecord.PersonMailingState != null ?(corpCheck?accRecord.PersonMailingState.toUpperCase() : accRecord.PersonMailingState) : '');
        apiParameters.put((corpCheck?Label.CRM_Pincode.toUpperCase() : Label.CRM_Pincode),accRecord.PersonMailingPostalCode != null ?(corpCheck?accRecord.PersonMailingPostalCode.toUpperCase() : accRecord.PersonMailingPostalCode) : '');
    }
    else if(accRecord.CRM_Is_Permanent_Address_Mailing__c){
        apiParameters.put((corpCheck?Label.CRM_Address1.toUpperCase() : Label.CRM_Address1),accRecord.CRM_Permanent_Address_Line_1__c != null ?(corpCheck?accRecord.CRM_Permanent_Address_Line_1__c.toUpperCase() : accRecord.CRM_Permanent_Address_Line_1__c) : '');
        apiParameters.put((corpCheck?Label.CRM_Address2.toUpperCase() : Label.CRM_Address2),accRecord.CRM_Permanent_Address_Line_2__c != null ?(corpCheck?accRecord.CRM_Permanent_Address_Line_2__c.toUpperCase() : accRecord.CRM_Permanent_Address_Line_2__c) : '');
        apiParameters.put((corpCheck?Label.CRM_Address3.toUpperCase() : Label.CRM_Address3),accRecord.CRM_Permanent_Address_Line_3__c != null ?(corpCheck?accRecord.CRM_Permanent_Address_Line_3__c.toUpperCase() : accRecord.CRM_Permanent_Address_Line_3__c) : '');
        apiParameters.put((corpCheck?Label.CRM_City.toUpperCase() : Label.CRM_City),accRecord.BillingCity != null ?(corpCheck?accRecord.BillingCity.toUpperCase() : accRecord.BillingCity) : '');
        apiParameters.put((corpCheck?Label.CRM_State.toUpperCase() : Label.CRM_State),accRecord.BillingState != null ?(corpCheck?accRecord.BillingState.toUpperCase() : accRecord.BillingState) : '');
        apiParameters.put((corpCheck?Label.CRM_Pincode.toUpperCase() : Label.CRM_Pincode),accRecord.BillingPostalCode != null ?(corpCheck?accRecord.BillingPostalCode.toUpperCase() : accRecord.BillingPostalCode) : '');
    }
    return apiParameters;
        
}
}
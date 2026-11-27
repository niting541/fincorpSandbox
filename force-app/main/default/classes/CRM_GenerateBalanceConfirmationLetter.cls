public without sharing class CRM_GenerateBalanceConfirmationLetter {
    public String address1VF{get;set;}
    public String address2{get;set;}
    public String address3{get;set;}
    public String address4{get;set;}
    public String city{get;set;}
    public String stateDesc{get;set;}
    public String zipCode{get;set;}
    public Double loanAmountVF{get;set;}
    public String loanAmount{get;set;}
    public String LoanAccountNumber{get;set;}
    public Double principalOutStandingVF{get;set;}
    public Double emiOverdueVF{get;set;}
    public String principalOutStanding{get;set;}
    public String emiOverdue{get;set;}
    public String dateStr{get;set;}
    public String NameofConact{get;set;}
    public Boolean checkException{get;set;}
    public string errorMsgVF{get;set;}
    public CRM_InterestCertificateModel interestCertificateResponseWrapper;
    
    public String heroFinCorpLtd{get;set;}
    public String heroFinCorpServiceNo{get;set;}
    public String heroFinCorpPANNo{get;set;}
    public String heroFinCorpGSTNo{get;set;}
    public String heroFinCorpMohanEstateAddress{get;set;}
    public String heroFinCorpMohanEstateCINNo{get;set;}
    public String heroFinCorpMohanEstatePhoneNo{get;set;}
    public String noSignatureRequired{get;set;}
    public String errorWhileCallingAPI{get;set;}
    public String customerGreetings{get;set;}
    
    public String subjectLine{get;set;}
    public String warmRegards{get;set;}
    public String detailsLine{get;set;}
    public String loanAccountNumberHeader{get;set;}
    public String loanAmountHeader{get;set;}
    public String principalOutstandingHeader{get;set;}
    public String emiOverdueHeader{get;set;}
    public String selectedEndDate{get;set;}
    public String note1{get;set;}
    public String note{get;set;}
    public String phoneNumber{get;set;}
    public String loanAmountINR{get;set;}
    
    public Map<String,CRM_Interest_Certificate_Setting__mdt> interestCertificateMdt;
    public CRM_GenerateBalanceConfirmationLetter(){
        try{
            List<CRM_Interest_Certificate_Setting__mdt> crmICSmetadataList = [SELECT Id, DeveloperName, Value__c FROM CRM_Interest_Certificate_Setting__mdt];
            Map<String, String> interestCertificateMdtMap = new Map<String, String>();
            for (CRM_Interest_Certificate_Setting__mdt data : crmICSmetadataList) {
                interestCertificateMdtMap.put(data.DeveloperName, data.Value__c);
            }
            heroFinCorpLtd = interestCertificateMdtMap.get(CRM_GenerateDoc_Constants.VAR_CRM_Hero_Fin_Corp_Ltd);
            heroFinCorpServiceNo = interestCertificateMdtMap.get(CRM_GenerateDoc_Constants.VAR_CRM_Hero_Fin_Corp_ServiceNo);
            heroFinCorpPANNo = interestCertificateMdtMap.get(CRM_GenerateDoc_Constants.VAR_CRM_Hero_Fin_Corp_PANNo);
            heroFinCorpGSTNo = interestCertificateMdtMap.get(CRM_GenerateDoc_Constants.VAR_CRM_Hero_Fin_Corp_GSTNo);
            heroFinCorpMohanEstateAddress = interestCertificateMdtMap.get(CRM_GenerateDoc_Constants.VAR_CRM_Hero_Fin_Corp_Mohan_State_Address);
            heroFinCorpMohanEstateCINNo = interestCertificateMdtMap.get(CRM_GenerateDoc_Constants.VAR_CRM_Hero_Fin_Corp_Mohan_State_CIN_No);
            heroFinCorpMohanEstatePhoneNo = interestCertificateMdtMap.get(CRM_GenerateDoc_Constants.VAR_CRM_Hero_Fin_Corp_Mohan_State_PH_FAX_No);
            noSignatureRequired = interestCertificateMdtMap.get(CRM_GenerateDoc_Constants.VAR_CRM_No_Signature_Required);
            customerGreetings = interestCertificateMdtMap.get(CRM_GenerateDoc_Constants.VAR_CRM_Page_Greetings);
            
            subjectLine = interestCertificateMdtMap.get(CRM_GenerateDoc_Constants.VAR_CRM_Balance_Confirmation_Subject_Line);
            warmRegards = interestCertificateMdtMap.get(CRM_GenerateDoc_Constants.VAR_CRM_Warm_Regards);
            detailsLine = interestCertificateMdtMap.get(CRM_GenerateDoc_Constants.VAR_CRM_Balance_Confirmation_Details_Line);
            loanAccountNumberHeader = interestCertificateMdtMap.get(CRM_GenerateDoc_Constants.VAR_CRM_Loan_Account_Number);
            loanAmountHeader = interestCertificateMdtMap.get(CRM_GenerateDoc_Constants.VAR_CRM_Loan_Amount);
            principalOutstandingHeader = interestCertificateMdtMap.get(CRM_GenerateDoc_Constants.VAR_CRM_Principal_OutStanding);
            emiOverdueHeader = interestCertificateMdtMap.get(CRM_GenerateDoc_Constants.VAR_CRM_EMI_Overdue);
            note1 = interestCertificateMdtMap.get(CRM_GenerateDoc_Constants.VAR_CRM_Balance_Confirmation_Note);
            note = interestCertificateMdtMap.get(CRM_GenerateDoc_Constants.VAR_CRM_Note);
        }catch(Exception e){
            checkException = true;
        }
    }
    public PageReference callAPI(){
        checkException = false;
        String lstStr;
        String LoanIdRequest;
        Integer statusCode;
        String EMIOverdue;
        String PrincipalOutStanding;
        String loanId = ApexPages.currentPage().getParameters().get(CRM_Constants.VAR_LOANID);
        Date endDate = Date.valueOf(ApexPages.currentPage().getParameters().get(CRM_Constants.VAR_ENDDATE));
        errorWhileCallingAPI = CRM_GenerateDoc_Constants.VAR_ERROR;
        Date businessDate = System.Today() - Integer.valueOf(System.Label.CRM_InterestCertificate_BusinessDate); 
        
        if(endDate == null){
            String str = system.now().format(CRM_Constants.VAR_DATE_FORMAT3);
            endDate = Date.valueOf(str);
        } 
        
        Datetime inputDateTimeEndDate = Datetime.newInstance(endDate.year() , endDate.month() , endDate.day() ); 
        String endDateITP = inputDateTimeEndDate.format(CRM_Constants.VAR_DATE_FORMAT3);  
        selectedEndDate = inputDateTimeEndDate.format(CRM_Constants.VAR_DEFAULT_DATE_FORMAT);
        Map<String,String> mapBCL = new Map<String,String>();
        List<Opportunity> loanRecordList = new List<Opportunity>();
        if(String.isNotBlank(loanId)){
            loanRecordList = [SELECT Id, CRM_LMS_ApplicationId__c, Account.Name, CRM_LAN_Loan_Account_No__c, CRM_Product__c, CRM_Disbursal_Amount__c from opportunity where Id =: loanId];                                              
        }
        DateTime d = Date.Today();
        dateStr =  d.format(CRM_Constants.VAR_DATE_FORMAT4);
        if(loanRecordList.size() > 0 && loanRecordList != null){
            Opportunity loanRecord = loanRecordList.get(0);
            NameofConact = (loanRecord.Account.Name).toUpperCase();
            mapBCL.put(CRM_Constants.VAR_TODATE , endDateITP);
            mapBCL.put(CRM_Constants.VAR_AGREEMENTID , loanRecord.CRM_LMS_ApplicationId__c);
           CRM_WebService__mdt balanceConfirmationLetterMetadata = CRM_Utility.getWebServiceDetails(CRM_GenerateDoc_Constants.VAR_CRM_Balance_Confirmation_Letter);
        	LoanIdRequest = loanRecord.CRM_LMS_ApplicationId__c;
            String dt = endDateITP;
            HttpResponse response;
             string ServiceEndPoint = balanceConfirmationLetterMetadata.CRM_ServiceEndPoint__c;
            if(string.isNotEmpty(ServiceEndPoint)){
               balanceConfirmationLetterMetadata.CRM_ServiceEndPoint__c = ServiceEndPoint.replace(CRM_Constants.VAR_LOANIDREQUEST,LoanIdRequest).replace(CRM_Constants.VAR_ENDDATE,dt);
            }
            try{
                HttpRequest request = null;
               String emptyString = '';
               response = CRM_CalloutUtil.balanceConfirmationLetterApi(balanceConfirmationLetterMetadata,emptyString,request);

            }
            catch(Exception ex){
                system.debug('exception' + ex.getMessage());
                errorMsgVF = ex.getMessage();
            }
            
            if(response != null && String.isNotBlank(response.getBody())){
            lstStr = response.getBody();
            system.debug('Response==>' + response.getBody());
            }
        }
        else{
            lstStr = ApexPages.currentPage().getParameters().get(CRM_Constants.VAR_PROCESSRESPONSE); 
        }
         try{
			system.debug('lstStr==>' + lstStr);
			system.debug('loanId==>' + loanId);             
            parseJson(lstStr,loanId);
        }catch(Exception e){
            checkException = true;
            System.debug(CRM_Constants.VAR_EXCEPTION+e.getStackTraceString());
        } 
        return null;   
    }
    
    public void parseJson(String lstStr, String loanId){
        Map<String,String> mapAddress = new Map<String,String>();
        List<Opportunity> loanRecordList = new List<Opportunity>();
        JSONParser parser = JSON.createParser(lstStr);
        String LoanIdRequest;
        String responseEMIOverdue;
        String responsePrincipalOutStanding;
        while (parser.nextToken() != null) {
            if (parser.getCurrentName() == CRM_GenerateDoc_Constants.VAR_CRM_loan_agreement_no) {
                LoanIdRequest = parser.getText();
            }
            if (parser.getCurrentName() == CRM_GenerateDoc_Constants.VAR_CRM_Response_EMI_Overdue) {
                responseEMIOverdue = parser.getText();
            }
            if (parser.getCurrentName() == CRM_GenerateDoc_Constants.VAR_CRM_Response_Principal_OutStanding) {
                responsePrincipalOutStanding = parser.getText();
            }
        }
        emiOverdueVF = String.isNotBlank(responseEMIOverdue) ? Double.valueOf(responseEMIOverdue): 0;
        principalOutStandingVF = String.isNotBlank(responsePrincipalOutStanding) ? Double.valueOf(responsePrincipalOutStanding): 0;
        emiOverdue = getNumberFormat(emiOverdueVF);
        principalOutStanding = getNumberFormat(principalOutStandingVF);
        if(String.isNotBlank(LoanIdRequest) || String.isNotBlank(loanId)){
        	loanRecordList = [SELECT Id, CRM_LMS_ApplicationId__c, Account.Name,Amount, CRM_LAN_Loan_Account_No__c, CRM_Product__c, CRM_Disbursal_Amount__c,Account.Phone,
                              Account.CRM_Is_Permanent_Address_Mailing__c, Account.CRM_Permanent_Address_Line_1__c, Account.CRM_Permanent_Address_Line_2__c, Account.CRM_Permanent_Address_Line_3__c,Account.CRM_Permanent_Address_Line_4__c, Account.BillingCity, Account.BillingState, Account.BillingPostalCode, 
                              Account.CRM_Is_Office_Address_Mailing__c, Account.CRM_Office_Address_Line_1__c, Account.CRM_Office_Address_Line_2__c, Account.CRM_Office_Address_Line_3__c, Account.CRM_Office_Address_Line_4__c, Account.PersonMailingCity, Account.PersonMailingPostalCode, Account.PersonMailingState, 
                              Account.CRM_Is_Residential_Address_Mailing__c, Account.CRM_Residential_Address_Line_1__c, Account.CRM_Residential_Address_Line_2__c, Account.CRM_Residential_Address_Line_3__c, Account.CRM_Residential_Address_Line_4__c, Account.ShippingCity, Account.ShippingPostalCode, Account.ShippingState, 
                              CRM_Principal_Outstanding__c, CRM_EMI_Overdue__c from opportunity where (Id =: loanId OR CRM_LAN_Loan_Account_No__c =: LoanIdRequest)];
        }
        if(loanRecordList != null && loanRecordList.size()>0){
            Opportunity loanRecord = loanRecordList.get(0);
            system.debug('loanRecord==>' + loanRecord);
            mapAddress.putAll(CRM_Utility.prepareAddressRequestMap(loanRecord)); 
            system.debug('mapAddress==>' + mapAddress);
            address1VF = (mapAddress.get(Label.CRM_Address1)).toUpperCase();
            address2 = (mapAddress.get(Label.CRM_Address2)).toUpperCase();
            address3 = (mapAddress.get(Label.CRM_Address3)).toUpperCase();
            address4 = (mapAddress.get(Label.CRM_Address4)).toUpperCase();
            city = (mapAddress.get(Label.CRM_City)).toUpperCase();
            stateDesc = (mapAddress.get(Label.CRM_State)).toUpperCase();
            zipCode = mapAddress.get(Label.CRM_Pincode);
            phoneNumber = loanRecord.Account.Phone;
            LoanAccountNumber = loanRecord.CRM_LAN_Loan_Account_No__c;
            loanAmountVF = loanRecord.Amount != NULL ? loanRecord.Amount : 0;
            loanAmount = getNumberFormat(loanAmountVF);
        }
        
    }
    
    public String getNumberFormat(Double originalAmount){
        String originalAmountConvertedString = String.valueOf(originalAmount);
        String convertedAmount = '.';
        if(originalAmountConvertedString.contains(',')) convertedAmount = ',';
        originalAmountConvertedString = originalAmountConvertedString.substring(0, originalAmountConvertedString.indexOf(convertedAmount));
        if(originalAmount - Decimal.valueOf(originalAmountConvertedString) == 0)
            return String.valueOf(originalAmount.format()) + convertedAmount + '00';
        else return String.valueOf(originalAmount.format());
    }
}
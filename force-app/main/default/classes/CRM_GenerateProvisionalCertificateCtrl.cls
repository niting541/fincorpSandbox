public without sharing class CRM_GenerateProvisionalCertificateCtrl {
    
    public String address1VF{get;set;} 
    public String address2{get;set;}
    public String address3{get;set;}
    public String address4{get;set;}
    public String city{get;set;}
    public String stateDesc{get;set;}
    public String zipCode{get;set;}
    public Double loanAmountVF{get;set;}
    public Double interestPayableVF{get;set;}
    public String LoanAccountNumber{get;set;}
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
    public String financialYear{get;set;}
    public String detailsLine{get;set;}
    public String loanAccountNumberHeader{get;set;}
    public String loanAmountHeader{get;set;}
    public String interstPayableHeader{get;set;}
    public String selectedStartDate{get;set;}
    public String selectedEndDate{get;set;}
    public String fromKey{get;set;}
    public String toKey{get;set;}
    public String note1{get;set;}
    public String note2{get;set;}
    public String phoneNumber{get;set;}

    public Map<String,CRM_Interest_Certificate_Setting__mdt> interestCertificateMdt;  

    public CRM_GenerateProvisionalCertificateCtrl(){
        try{
            interestCertificateMdt  = CRM_Interest_Certificate_Setting__mdt.getAll();
            heroFinCorpLtd = interestCertificateMdt.get('CRM_Hero_Fin_Corp_Ltd').Value__c;
            heroFinCorpServiceNo = interestCertificateMdt.get('CRM_Hero_Fin_Corp_ServiceNo').Value__c;
            heroFinCorpPANNo = interestCertificateMdt.get('CRM_Hero_Fin_Corp_PANNo').Value__c;
            heroFinCorpGSTNo = interestCertificateMdt.get('CRM_Hero_Fin_Corp_GSTNo').Value__c;
            heroFinCorpMohanEstateAddress = interestCertificateMdt.get('CRM_Hero_Fin_Corp_Mohan_State_Address').Value__c;
            heroFinCorpMohanEstateCINNo = interestCertificateMdt.get('CRM_Hero_Fin_Corp_Mohan_State_CIN_No').Value__c;
            heroFinCorpMohanEstatePhoneNo = interestCertificateMdt.get('CRM_Hero_Fin_Corp_Mohan_State_PH_FAX_No').Value__c;
            noSignatureRequired = interestCertificateMdt.get('CRM_No_Signature_Required').Value__c;
            errorWhileCallingAPI = interestCertificateMdt.get('CRM_Page_Error').Value__c;
            customerGreetings = interestCertificateMdt.get('CRM_Page_Greetings').Value__c;

            subjectLine = interestCertificateMdt.get('CRM_Provisional_Subject_Note').Value__c;
            financialYear = interestCertificateMdt.get('CRM_Provisional_Financial_Year').Value__c;
            detailsLine = interestCertificateMdt.get('CRM_Provisional_Details_Note').Value__c;
            loanAccountNumberHeader = interestCertificateMdt.get('CRM_Loan_Account_Number').Value__c;
            loanAmountHeader = interestCertificateMdt.get('CRM_Loan_Amount').Value__c;
            interstPayableHeader = interestCertificateMdt.get('CRM_Interest_Payable').Value__c;
            note1 = interestCertificateMdt.get('CRM_Provisional_Certificate_Note1').Value__c;
            note2 = interestCertificateMdt.get('CRM_Provisional_Certificate_Note2').Value__c;
            note2 = note2 + interestCertificateMdt.get('CRM_Provisional_Certificate_Note3').Value__c;
        }catch(Exception e){
            checkException = true;
            errorMsgVF = e.getMessage();
        }
    }
    
    public PageReference callAPI(){
        checkException = false;
        HttpResponse response;
        String lstStr;
        String loanId = ApexPages.currentPage().getParameters().get(CRM_Constants.VAR_LOANID);
        Date startDate = Date.valueOf(ApexPages.currentPage().getParameters().get(CRM_Constants.VAR_STARTDATE));
		Date endDate = Date.valueOf(ApexPages.currentPage().getParameters().get(CRM_Constants.VAR_ENDDATE));

        Date businessDate = System.Today() - Integer.valueOf(System.Label.CRM_InterestCertificate_BusinessDate); 

        if(startDate == null){
            String str = String.valueOf(System.label.CRM_Doc_GEN_STARTDate);
            startDate = Date.valueOf(str);
        }
        if(endDate == null){
            String str = system.now().format(CRM_Constants.VAR_DATE_FORMAT3);
            endDate = Date.valueOf(str);
        }
        Datetime inputDateTimeStartDate = Datetime.newInstance(startDate.year() , startDate.month() , startDate.day() ); 
        String startDateITP = inputDateTimeStartDate.format(CRM_Constants.VAR_DEFAULT_DATE_FORMAT);
        Datetime inputDateTimeEndDate = Datetime.newInstance(endDate.year() , endDate.month() , endDate.day() ); 
        String endDateITP = inputDateTimeEndDate.format(CRM_Constants.VAR_DEFAULT_DATE_FORMAT);  
        Datetime inputDateTimeBusinessDate = Datetime.newInstance(businessDate.year() , businessDate.month() , businessDate.day() ); 
        String businessDateITP = inputDateTimeBusinessDate.format(CRM_Constants.VAR_DEFAULT_DATE_FORMAT);

        selectedStartDate = startDateITP.substringAfter(CRM_GenerateDoc_Constants.VAR_SPECIAL_HYPHEN);
        selectedEndDate = endDateITP.substringAfter(CRM_GenerateDoc_Constants.VAR_SPECIAL_HYPHEN);
        fromKey = CRM_GenerateDoc_Constants.VAR_FROM;
        toKey = CRM_GenerateDoc_Constants.VAR_TO;

        Map<String,String> mapITP = new Map<String,String>();
        List<Opportunity> loanRecordList = new List<Opportunity>();
        if(String.isNotBlank(loanId)){
         loanRecordList = [SELECT Id, CRM_LMS_ApplicationId__c, Account.Name, CRM_LAN_Loan_Account_No__c, CRM_Product__c, CRM_Disbursal_Amount__c from opportunity where Id =: loanId];                                              
        }
        
        if(loanRecordList.size()>0){
            Opportunity loanRecord = loanRecordList.get(0);

            DateTime d = Date.Today() ;
            dateStr =  d.format(CRM_Constants.VAR_DATE_FORMAT2) ;
            NameofConact = (loanRecord.Account.Name).toUpperCase();
            
            
            List < CRM_Integration_Mapping__mdt > JsonDynamic = CRM_Utility.getInteMappParmDetails(CRM_GenerateDoc_Constants.VAR_CRM_Provisional_Interest_Certificate);
            if(JsonDynamic.size()>0) 
            mapITP = CRM_Utility.generateJSON(loanRecord,JsonDynamic,mapITP);

            mapITP.put(CRM_Constants.VAR_FROMDATE , startDateITP );
            mapITP.put(CRM_Constants.VAR_TODATE , endDateITP);
            mapITP.put(CRM_GenerateDoc_Constants.VAR_BusinessDate , businessDateITP);      
            system.debug('mapITP--->'+mapITP);

            CRM_CalloutUtil.CRM_ResponseWrapper docWrap = CRM_CalloutUtil.getInterestCertificateResponse(mapITP, CRM_GenerateDoc_Constants.VAR_CRM_Provisional_Interest_Certificate);
            response = docWrap.response;
                           
            if(response.getStatusCode() == Integer.Valueof(CRM_Constants.VAR_200)){
                interestCertificateResponseWrapper = CRM_InterestCertificateModel.parse(response.getBody());
                 system.debug('interestCertificateResponseWrapper--> '+interestCertificateResponseWrapper);
            }
            if( response.getStatusCode() != Integer.Valueof(CRM_Constants.VAR_200) || response.getStatus() != CRM_Constants.VAR_OK ){
                string errorMsg;
                if( response.getStatusCode() != Integer.Valueof(CRM_Constants.VAR_200) )
                    errorMsg = response.getBody();
                else
                    errorMsg = interestCertificateResponseWrapper.status;
                
                checkException = true;
                errorMsgVF = errorMsg;
            }
            lstStr = response.getBody();
        }else{
            lstStr = ApexPages.currentPage().getParameters().get(CRM_Constants.VAR_PROCESSRESPONSE); 
             system.debug('interestCertificateRespon--> ');
        }
        
        try{             
            parseJson(lstStr);
        }catch(Exception e){
            checkException = true;
            System.debug(CRM_Constants.VAR_EXCEPTION+e.getStackTraceString());
        } 
        return null;   
    }
    
    public void parseJson(String lstStr){
        Map<String,String> mapLoanDetail = new Map<String,String>();
        Map<String,String> mapAddress = new Map<String,String>();
        List<Opportunity> loanRecordList = new List<Opportunity>();
        Double interestEmiAmount;
        Double pemiAmount;
        Double pemiManualAdvice;
        Double pemiWaiver;
        JSONParser parser;
        interestCertificateResponseWrapper = CRM_InterestCertificateModel.parse(lstStr);

        if(String.isNotBlank(interestCertificateResponseWrapper.AGREEMENTNO)){
            loanRecordList = [SELECT Id, CRM_LMS_ApplicationId__c, Account.Name, CRM_LAN_Loan_Account_No__c, CRM_Product__c, CRM_Disbursal_Amount__c, Account.Phone,
                                Account.CRM_Is_Permanent_Address_Mailing__c, Account.CRM_Permanent_Address_Line_1__c, Account.CRM_Permanent_Address_Line_2__c, Account.CRM_Permanent_Address_Line_3__c,Account.CRM_Permanent_Address_Line_4__c, Account.BillingCity, Account.BillingState, Account.BillingPostalCode, 
                                Account.CRM_Is_Office_Address_Mailing__c, Account.CRM_Office_Address_Line_1__c, Account.CRM_Office_Address_Line_2__c, Account.CRM_Office_Address_Line_3__c, Account.CRM_Office_Address_Line_4__c, Account.PersonMailingCity, Account.PersonMailingPostalCode, Account.PersonMailingState, 
                                Account.CRM_Is_Residential_Address_Mailing__c, Account.CRM_Residential_Address_Line_1__c, Account.CRM_Residential_Address_Line_2__c, Account.CRM_Residential_Address_Line_3__c, Account.CRM_Residential_Address_Line_4__c, Account.ShippingCity, Account.ShippingPostalCode, Account.ShippingState 
                                from opportunity where CRM_LAN_Loan_Account_No__c =: interestCertificateResponseWrapper.AGREEMENTNO];
        }

        if(loanRecordList != null && loanRecordList.size()>0){
            Opportunity loanRecord = loanRecordList.get(0);
            mapAddress.putAll(CRM_Utility.prepareAddressRequestMap(loanRecord));

            address1VF = (mapAddress.get(Label.CRM_Address1)).toUpperCase();
            address2 = (mapAddress.get(Label.CRM_Address2)).toUpperCase();
            address3 = (mapAddress.get(Label.CRM_Address3)).toUpperCase();
            address4 = (mapAddress.get(Label.CRM_Address4)).toUpperCase();
            city = (mapAddress.get(Label.CRM_City)).toUpperCase();
            stateDesc = (mapAddress.get(Label.CRM_State)).toUpperCase();
            zipCode = mapAddress.get(Label.CRM_Pincode);
            phoneNumber = loanRecord.Account.Phone;
            LoanAccountNumber = loanRecord.CRM_LAN_Loan_Account_No__c;
            loanAmountVF = loanRecord.CRM_Disbursal_Amount__c; 
        }
        if(String.isNotBlank(interestCertificateResponseWrapper.INT_EMI_AMT) || String.isNotEmpty(interestCertificateResponseWrapper.INT_EMI_AMT)){
            interestEmiAmount = decimal.valueOf(interestCertificateResponseWrapper.INT_EMI_AMT);
        }else{
            interestEmiAmount = 0;
        } 

        if(String.isNotBlank(interestCertificateResponseWrapper.PEMI_AMT) || String.isNotEmpty(interestCertificateResponseWrapper.PEMI_AMT)){
            pemiAmount = decimal.valueOf(interestCertificateResponseWrapper.PEMI_AMT);
        }else{
            pemiAmount = 0;
        }
        if(String.isNotBlank(interestCertificateResponseWrapper.PEMI_MANUAL_ADVICE) || String.isNotEmpty(interestCertificateResponseWrapper.PEMI_MANUAL_ADVICE)){
            pemiManualAdvice = decimal.valueOf(interestCertificateResponseWrapper.PEMI_MANUAL_ADVICE);
        }else{
            pemiManualAdvice = 0;
        }
		if(String.isNotBlank(interestCertificateResponseWrapper.PEMI_WAIVER) || String.isNotEmpty(interestCertificateResponseWrapper.PEMI_WAIVER)){
            pemiWaiver = decimal.valueOf(interestCertificateResponseWrapper.PEMI_WAIVER);
        }else{
            pemiWaiver = 0;
        }
        interestPayableVF = (interestEmiAmount + pemiAmount + pemiManualAdvice) - pemiWaiver ;
    }
}
/*
Class Name    		:	CRM_GenerateForeClosureCtrl
Created By    		:	Birlasoft(Rajesh)
Creation date 		:	1/12/2023
Description   		:  	Used  in CRM_GenerateForeClosure(Vf Page)
Change details		:
*/
public with sharing class CRM_GenerateForeClosureCtrl {
    public String address1VF{get;set;}
    public String address2{get;set;}
    public String address3{get;set;}
    public String address4{get;set;}
    public String city{get;set;}
    public String stateDesc{get;set;}
    public String zipCode{get;set;}
    public Double poutstanding{get;set;}
    public Double installments{get;set;}
    public String intOnTerm{get;set;}
    public String fcInterestIncome{get;set;}
    public String currLPI{get;set;}
    public String overDueCharges{get;set;}
    public String bccChargeDue{get;set;}
    public String advices{get;set;}
    public Double refund{get;set;}
    public Double netReceivable{get;set;}
    public String fcValidTill{get;set;}
    public Double currLPIoverDueCharges{get;set;}
    public Double advicesChargeDue{get;set;}
    public Double decimalbccChargeDue{get;set;}
    public Double emiUndPresentationVF{get;set;}
    public CRM_ForeClosureModel loanDetailWrp;
    public String dateStr{get;set;}
    public String NameofConact{get;set;}
    public String LoanAccountNumber{get;set;}
    public Boolean checkException{get;set;}
    public string errorMsgVF{get;set;}
    public Double prePayPenalty{get;set;}
    public Double sumintOnTermfcInterestIncome{get;set;}
    // FC Charges 5% - Added By Jilan LCPS 150
    public String foreclosureCharges{get;set;}
    public String FCClosureDate{get;set;}//LCPS-895
    public String LMSAppID{get;set;}
    public Boolean isNewFormat { get; set; }
    
    public CRM_GenerateForeClosureCtrl(){}
    
    public PageReference callAPI(){
        checkException=false;
        HttpResponse response;
        String lstStr;
        String loanId= ApexPages.currentPage()?.getParameters()?.get(CRM_Constants.VAR_LOANID) != null 
            ? ApexPages.currentPage().getParameters().get(CRM_Constants.VAR_LOANID) : ''; 
        FCClosureDate = ApexPages.currentPage()?.getParameters()?.get(CRM_Constants.VAR_CLOSURE_DATE) != null 
            ? ApexPages.currentPage().getParameters().get(CRM_Constants.VAR_CLOSURE_DATE) : '';//LCPS-895 By Pavan
        List<Opportunity> loanRecordList = [SELECT Name,CRM_Product_External_ID__c,CRM_LMS_ApplicationId__c,
                                            Account.Name,CRM_LAN_Loan_Account_No__c,CRM_Due_Date__c,CRM_Product__c,CRM_Prepay_Penalty__c from opportunity where id=:loanId];
        
        if(loanId!=null && loanRecordList.size()>0){
            Opportunity loanRecord = loanRecordList.get(0);
            // FC Charges 5% - Added by Jilan LCPS 150
            List<String> products = String.isNotBlank(Label.CRM_Foreclosure_With_GST) ? Label.CRM_Foreclosure_With_GST.split(',') : null;
            List<String> oldFormatProducts = String.isNotBlank(Label.CRM_OLD_FORMATS_FORECLOSURE) ? Label.CRM_OLD_FORMATS_FORECLOSURE.split(',') : null;
            
            Boolean prodFlag = String.isNotBlank(loanRecordList[0].CRM_Product__c) ? true : false;//Added by Akash for LCPS - 908
            
            if(prodFlag && oldFormatProducts != null && !oldFormatProducts.contains(loanRecordList[0].CRM_Product__c.toUpperCase())){
               isNewFormat =  true;
            }else{
               isNewFormat =  false; 
            }
            
            if(loanRecord.CRM_LMS_ApplicationId__c != null){
                   LMSAppID = loanRecord.CRM_LMS_ApplicationId__c;
                }
            if(loanRecordList[0].CRM_Prepay_Penalty__c!= null){
                if (loanRecordList[0].CRM_Prepay_Penalty__c == loanRecordList[0].CRM_Prepay_Penalty__c.setScale(0)) {
                    foreclosureCharges = CRM_Constants.VAR_FC_CHARGES_5_PERCENT.replace('@5', '@' + String.valueOf(loanRecordList[0].CRM_Prepay_Penalty__c.setScale(0)));
                } else {
                    foreclosureCharges = CRM_Constants.VAR_FC_CHARGES_5_PERCENT.replace('@5', '@' + String.valueOf(loanRecordList[0].CRM_Prepay_Penalty__c.setScale(2)));
                }
            }
            
            else{
                if(String.isNotBlank(loanRecordList[0].CRM_Product__c) && String.isNotEmpty(loanRecordList[0].CRM_Product__c) && loanRecordList[0].CRM_Product__c.equalsIgnoreCase('PPL')){
                    foreclosureCharges=CRM_Constants.VAR_FC_CHARGES_4_72_PERCENT;
                }
                else if(String.isNotBlank(loanRecordList[0].CRM_Product__c) && String.isNotEmpty(loanRecordList[0].CRM_Product__c) && products != null && products.contains(loanRecordList[0].CRM_Product__c.toUpperCase())){
                    foreclosureCharges=CRM_Constants.VAR_FC_CHARGES_5_PERCENT_WITH_GST;
                }
                //Added by Akash for LCPS - 908
                else if(prodFlag && loanRecordList[0].CRM_Product__c.equalsIgnoreCase(CRM_Constants.VAR_NCLPRODUCT)){
                    foreclosureCharges = CRM_Constants.VAR_FC_CHARGES_6_PERCENT_OT_PRINCIPAL;    
                }
                //Ended by Akash for LCPS - 908
                else{
                    foreclosureCharges=CRM_Constants.VAR_FC_CHARGES_5_PERCENT;
                }
            }
            FCClosureDate = ApexPages.currentPage()?.getParameters()?.get(CRM_Constants.VAR_CLOSURE_DATE);//LCPS-895 By Pavan
            DateTime d = Date.Today() ;
            dateStr =  d.format(CRM_Constants.VAR_DATE_FORMAT2) ;
            NameofConact=loanRecord.Account.Name;
            String dateofFC=system.now().format(CRM_Constants.VAR_DEFAULT_DATE_FORMAT).toUppercase(); 
            Map<String,String> mapFC= new Map<String,String>();
            
            List < CRM_Integration_Mapping__mdt > JsonDynamic = CRM_Utility.getInteMappParmDetails(CRM_Constants.VAR_TEMPLATE_NAME_FORECLOSURE);
            if(JsonDynamic.size()>0) 
                mapFC = CRM_Utility.generateJSON(loanRecord,JsonDynamic,mapFC);
            if(mapFC!=null && mapFC.containsKey(CRM_Constants.VAR_CLOSURE_DATE)) {
                FCClosureDate = String.valueOf(mapFC.get(CRM_Constants.VAR_CLOSURE_DATE));
            }
            
            system.debug('FC mapFC-->'+mapFC);
            //CRM_CalloutUtil.CRM_ResponseWrapper docWrap= CRM_CalloutUtil.getFCResponse(loanRecord.id,null,null,mapFC);
            CRM_CalloutUtil.CRM_ResponseWrapper docWrap= CRM_CalloutUtil.getFCResponse(mapFC);
            response = docWrap.response;
            if(response.getStatusCode()==200){
                loanDetailWrp = CRM_ForeClosureModel.parse(response.getBody());
            }
            if(response.getStatusCode()!=200 || loanDetailWrp.status!=CRM_Constants.VAR_OK){
                string errorMsg;
                if(response.getStatusCode()!=200)
                    errorMsg=response.getBody();
                else
                    errorMsg=  loanDetailWrp.status;
                
                checkException=true;
                errorMsgVF= errorMsg;
            }
            lstStr=response.getBody();
        }else{
            lstStr = ApexPages.currentPage().getParameters().get(CRM_Constants.VAR_PROCESSRESPONSE); 
        }
        
        try{            
            System.debug('before parseJSON');
            parseJson(lstStr);
        }catch(Exception e){
            System.debug('inside exception');
            checkException=true;
            System.debug(CRM_Constants.VAR_EXCEPTION+e.getStackTraceString());
        }
        
        return null;   
    }
    
    public void parseJson(String lstStr){
        Map<String,String> mapLoanDetail = new Map<String,String>();
        JSONParser parser;
        loanDetailWrp = CRM_ForeClosureModel.parse(lstStr);
        System.debug('loanDetailWrapper======'+loanDetailWrp);
        address1VF=loanDetailWrp.Response.address1;
        address2=loanDetailWrp.Response.address2;
        address3=loanDetailWrp.Response.address3;
        address4=loanDetailWrp.Response.address4;
        city=loanDetailWrp.Response.city;
        stateDesc=loanDetailWrp.Response.stateDesc;
        zipCode=loanDetailWrp.Response.zipCode;
        LoanAccountNumber=loanDetailWrp.Response.agreementNo;
        // FC Charges 5% - Added by Jilan LCPS 150
        List<Opportunity> loanRecs=[SELECT Id, CRM_LAN_Loan_Account_No__c,CRM_LMS_ApplicationId__c, CRM_Product__c,CRM_Prepay_Penalty__c FROM Opportunity WHERE CRM_LAN_Loan_Account_No__c =: LoanAccountNumber];
        System.debug('Opportunity record======='+loanRecs);
        List<String> products = String.isNotBlank(Label.CRM_Foreclosure_With_GST) ? Label.CRM_Foreclosure_With_GST.split(',') : null;
        List<String> oldFormatProducts = String.isNotBlank(Label.CRM_OLD_FORMATS_FORECLOSURE) ? Label.CRM_OLD_FORMATS_FORECLOSURE.split(',') : null;
        if(String.isBlank(foreclosureCharges) || String.isEmpty(foreclosureCharges)){
            //  List<Opportunity> loanRecs=[SELECT Id, CRM_LAN_Loan_Account_No__c, CRM_Product__c,CRM_Prepay_Penalty__c FROM Opportunity WHERE CRM_LAN_Loan_Account_No__c =: LoanAccountNumber];
            if(loanRecs!=null && loanRecs.size()>0){
                
                Boolean prodFlag = String.isNotBlank(loanRecs[0].CRM_Product__c) ? true : false;//Added by Akash for LCPS - 908
                
                if(prodFlag && oldFormatProducts != null && !oldFormatProducts.contains(loanRecs[0].CRM_Product__c.toUpperCase())){
                   isNewFormat =  true;
                }else{
                   isNewFormat =  false; 
                }
                
                if(loanRecs[0].CRM_LMS_ApplicationId__c != null){
                   LMSAppID = loanRecs[0].CRM_LMS_ApplicationId__c;
                }
                if(loanRecs[0].CRM_Prepay_Penalty__c!= null){
                    foreclosureCharges = CRM_Constants.VAR_FC_CHARGES_5_PERCENT.replace('@5', '@' + String.valueOf(loanRecs[0].CRM_Prepay_Penalty__c));
                }
                else{ 
                    if(String.isNotBlank(loanRecs[0].CRM_Product__c) && String.isNotEmpty(loanRecs[0].CRM_Product__c) && loanRecs[0].CRM_Product__c.equalsIgnoreCase('PPL')){
                        foreclosureCharges=CRM_Constants.VAR_FC_CHARGES_4_72_PERCENT;
                    }
                    else if(String.isNotBlank(loanRecs[0].CRM_Product__c) && String.isNotEmpty(loanRecs[0].CRM_Product__c) && products != null && products.contains(loanRecs[0].CRM_Product__c.toUpperCase())){
                        foreclosureCharges=CRM_Constants.VAR_FC_CHARGES_5_PERCENT_WITH_GST;
                    }
                    //Added by Akash for LCPS - 908
                    else if(prodFlag && loanRecs[0].CRM_Product__c.equalsIgnoreCase(CRM_Constants.VAR_NCLPRODUCT)){
                        foreclosureCharges = CRM_Constants.VAR_FC_CHARGES_6_PERCENT_OT_PRINCIPAL;
                    }
                    //Ended by Akash for LCPS - 908
                    else{
                        foreclosureCharges=CRM_Constants.VAR_FC_CHARGES_5_PERCENT;
                    }
                }
            }
        }
        if(String.isNotBlank(loanDetailWrp.Response.poutstanding) || String.isNotEmpty(loanDetailWrp.Response.poutstanding)){
            poutstanding  = decimal.valueOf(loanDetailWrp.Response.poutstanding);
        }
        else{
            poutstanding=0;
        } 
        if(String.isNotBlank(loanDetailWrp.Response.installments) || String.isNotEmpty(loanDetailWrp.Response.installments)){
            installments  = decimal.valueOf(loanDetailWrp.Response.installments);
        }else{
            installments=0;
        } 
        intOnTerm=loanDetailWrp.Response.intOnTerm;
        fcInterestIncome=loanDetailWrp.Response.fcInterestIncome;
        currLPI=loanDetailWrp.Response.currLPI;
        
        if(String.isNotBlank(loanDetailWrp.Response.prePayPenalty) || String.isNotEmpty(loanDetailWrp.Response.prePayPenalty)){
            prePayPenalty  = decimal.valueOf(loanDetailWrp.Response.prePayPenalty);
        }else{
            prePayPenalty=0;
        }  
        Double DecimalcurrLPI;
        Double DecimalintOnTerm;
        if(String.isNotBlank(intOnTerm) || String.isNotEmpty(intOnTerm)){
            DecimalintOnTerm  = decimal.valueOf(intOnTerm);
        }else{
            DecimalintOnTerm=0;
        }
        Double DecimalfcInterestIncome;
        if(String.isNotBlank(fcInterestIncome) || String.isNotEmpty(fcInterestIncome)) {
            DecimalfcInterestIncome= decimal.valueOf(fcInterestIncome);
        }else{
            DecimalfcInterestIncome=0;
        } 
        sumintOnTermfcInterestIncome=DecimalintOnTerm+DecimalfcInterestIncome;
        if(String.isNotBlank(currLPI) || String.isNotEmpty(currLPI)){
            DecimalcurrLPI  = decimal.valueOf(currLPI);
        }else{
            DecimalcurrLPI=0;
        }
        overDueCharges=loanDetailWrp.Response.overDueCharges;
        Double DecimaloverDueCharges;
        if(String.isNotBlank(overDueCharges) || String.isNotEmpty(overDueCharges)){
            DecimaloverDueCharges= decimal.valueOf(overDueCharges);
        }else{
            DecimaloverDueCharges=0;
        }
        currLPIoverDueCharges=DecimalcurrLPI+DecimaloverDueCharges;
        bccChargeDue=loanDetailWrp.Response.bccChargeDue;
        
        if(String.isNotBlank(bccChargeDue) || String.isNotEmpty(bccChargeDue)){
            decimalbccChargeDue= decimal.valueOf(bccChargeDue);
        }else{
            decimalbccChargeDue=0;
        }
        advices=loanDetailWrp.Response.advices;
        Double decimalbccadvices;
        if(String.isNotBlank(advices) || String.isNotEmpty(advices)){
            decimalbccadvices = decimal.valueOf(advices);
        }else{
            decimalbccadvices=0;
        }
        advicesChargeDue=decimalbccadvices-decimalbccChargeDue;
        if((String.isBlank(loanDetailWrp.Response.refund) || String.isEmpty(loanDetailWrp.Response.refund)) 
           && (String.isBlank(loanDetailWrp.Response.payAdvices) || String.isEmpty(loanDetailWrp.Response.payAdvices))){
               refund=0;
           }else{
               refund=decimal.valueOf(loanDetailWrp.Response.refund)+ decimal.valueOf(loanDetailWrp.Response.payAdvices);
           }
        
        if(String.isBlank(loanDetailWrp.Response.netReceivable) || String.isEmpty(loanDetailWrp.Response.netReceivable)){
            netReceivable=0;
        }else{
            netReceivable=decimal.valueOf(loanDetailWrp.Response.netReceivable);
        } 
        
        // LCPS-970 Added by Keerthana
       List<Departmental_Task__c> task = [ SELECT Id, CRM_Net_Recivables__c, CRM_CaseId__c, CRM_APP_ID__c, CRM_Loan_Opportunity__c,
           CRM_CaseId__r.CRM_LAN_No__c, CRM_CaseId__r.CRM_Sub_Query_Descriptions__c, CRM_CaseId__r.Status, CRM_CaseId__r.CreatedDate FROM Departmental_Task__c
		   WHERE CRM_Loan_Opportunity__c =: loanRecs AND CRM_Department_Action_On_Activity__c =: CRM_Constants.VAR_DOC_TYPE_FORECLOSURE
           AND CRM_CaseId__r.CRM_LAN_No__c =: LoanAccountNumber
           AND CRM_CaseId__r.CRM_Sub_Query_Descriptions__c =: CRM_Constants.VAR_DOC_TYPE_FORECLOSURE
           AND CRM_CaseId__r.Status != 'Closed' ORDER BY CRM_CaseId__r.CreatedDate DESC LIMIT 1];   
	if (!task.isEmpty()) {
              Departmental_Task__c taskRec = task[0];
                taskRec.CRM_Net_Recivables__c = netReceivable;
                update taskRec;
                System.debug('Updated Task with Net_Receivable__c = ' + netReceivable);
            }      // LCPS-970 Ended
         
        String emiUndPresentation =loanDetailWrp.Response.emiUndPresentation;
        if(String.isBlank(emiUndPresentation) || String.isEmpty(emiUndPresentation)){
            emiUndPresentationVF=0;
        }else{
            emiUndPresentationVF=decimal.valueOf(emiUndPresentation);
        }
        fcValidTill=loanDetailWrp.Response.fcValidTill;
    }
}
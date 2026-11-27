/*
Class Name    		:	CRM_GenerateSOA_AsyncCtrl
Created By    		:	Birlasoft
Creation date 		:	1/12/2023
Description   		:   Used in CRM_GenerateStatementofAccountAsync (Vf page) for generate soa pdf
Change details		:
*/
public class CRM_GenerateSOA_AsyncCtrl{
    
    public String currentDateTime{get; set;}
    public String customerName{get; set;}
    public String addressLine1{get; set;}
    public String addressLine2{get; set;}
    public String addressLine3{get; set;}
    public String addressLine4{get; set;}
    public String cityZipCode{get; set;}
    public String landmarkStateCountry{get; set;}
    public String agreementNo{get; set;}
    public String branch{get; set;}
    public String amountFinanced{get; set;}
    public String product{get; set;}
    public String installmentOverdue{get; set;}
    public String currencySOA{get; set;}
    public String otherOverdue{get; set;}
    public String applicationNo{get; set;}
    public String unadjustedAmt{get; set;}
    public String coApplicantName{get; set;}
    public String netReceivable{get; set;}
    public String propertyAddress{get; set;}
    public String futureInstallments{get; set;}
    public String futurePreEmi{get; set;}
    public String installmentPaid{get; set;}
    public String plr{get; set;}
    public String principalPaid{get; set;}
    public String variance{get; set;}
    public String interestPaid{get; set;}
    public String roi{get; set;}
    public String preEmiPaid{get; set;}
    public String sanctionDate{get; set;}
    public String status{get; set;}
    public String interestRateType{get; set;}
    public String linkedAgreementNo{get; set;}
    public String tenure{get; set;}
    public String installmentPeriod{get; set;}
    public String rest{get; set;}
    public String frequency{get; set;}
    public String registrationNumber{get; set;}
    public String assetDescription{get; set;}
    public String disbursalDate{get; set;}
    public String city{get; set;}
    public String zipCode{get; set;}
    public String state{get; set;}
    public String landmark{get; set;}
    public String country{get; set;}
    public String phone{get; set;}
    public String phone2{get; set;}
    public String mobile{get; set;}
    public String email{get; set;}
    public String stateHL{get; set;}
    public String cityHL{get; set;}
    public String pinCodeHL{get; set;}
    public String maturityDate{get; set;}
    public Boolean checkException{get; set;}
    public boolean render{get;set;}    
    public String error_Code{get; set;}
    public String error_type{get; set;}
    public String error_Message{get; set;}
    public string errorMsgVF{get; set;}   
    public string renderAs{get; set;}
    public String result {get;set;}
    public String lstStr{get; set;}
    public string interestRate{get;set;}  //LCPS-895 Added by Keerthana
    public String digiKYCId{get;set;}	   //LCPS-895 Added by Keerthana
    public string aprValue{get; set;}		//LCPS-895 Added by Keerthana
    public string annualRateOfInterest{get; set;}  //LCPS-895 Added by Keerthana
    public List<CRM_StatementOfAccountModel.StatementOfAccountDetailBean> statementOfAccountDetail{get; set;}
    
    
    public CRM_StatementOfAccountModel StatementOfAccountBeanWrap;
    public String requestLabel;
    Public CRM_GenerateSOA_AsyncCtrl(){}
    
    /*
    Method Name    		:	callAPI
    Created By    		:	Birlasoft(Rajesh)
    Description   		: 	This Method is used Api callout for the SOA vf page
    */   
    public Object callAPI(){
        checkException=false;
        statementOfAccountDetail= new List<CRM_StatementOfAccountModel.StatementOfAccountDetailBean>();
        DateTime currDateTime=System.now();
        currentDateTime=  currDateTime.format(CRM_Constants.VAR_DATETIMEFORMAT) ;
        
        String conVerId = ApexPages.currentPage().getParameters().get('cvId');
        system.debug('content id**'+conVerId);
        if(conVerId!=null){
            ContentVersion cv =	[SELECT ContentBodyId,ContentDocumentId,ContentLocation,Title,VersionData,VersionNumber
                                 FROM ContentVersion WHERE Id =:conVerId];
            system.debug('Content vrsion id'+cv.Id);
            
            if(cv !=null && cv.VersionData !=null ){
                blob b = cv.VersionData;
                String jsonString = b.toString();
                this.processResponse(jsonString);
                deleteContentDocument(String.ValueOf(cv.ContentDocumentId));
            }
        }
        
        return null;
    }
    
     /*
    Method Name    		:	processResponse
    Created By    		:	Birlasoft(Rajesh)
    Description   		: 	This Method is used to process json which received throgh the api callout
    */   
    public Object processResponse(String response) {
        id caseId = ApexPages.currentPage().getParameters().get(CRM_Constants.VAR_CASEID);
        String jsonSOA= response;
        system.debug('resspnse issss'+response);
        String    jsonSOAReplaceAttributes = jsonSOA.replace(CRM_Constants.VAR_DATE, CRM_Constants.VAR_DTOFSOA);
        jsonSOAReplaceAttributes=jsonSOAReplaceAttributes.replace(CRM_Constants.VAR_CURRENCY, CRM_Constants.VAR_CURROFSOA);
        try{
            StatementOfAccountBeanWrap=CRM_StatementOfAccountModel.parse(jsonSOAReplaceAttributes);
            system.debug('statement of account'+StatementOfAccountBeanWrap);
            statementOfAccountDetail=StatementOfAccountBeanWrap?.statementOfAccountDetailBean;
            customerName=StatementOfAccountBeanWrap?.StatementOfAccountHeaderBean?.customerName;
            addressLine1=StatementOfAccountBeanWrap.StatementOfAccountHeaderBean?.addressLine1;
            addressLine2=StatementOfAccountBeanWrap.StatementOfAccountHeaderBean?.addressLine2;
            addressLine3=StatementOfAccountBeanWrap.StatementOfAccountHeaderBean?.addressLine3;
            addressLine4=StatementOfAccountBeanWrap.StatementOfAccountHeaderBean?.addressLine4;
            cityZipCode=StatementOfAccountBeanWrap.StatementOfAccountHeaderBean?.cityZipCode;
            landmarkStateCountry=StatementOfAccountBeanWrap.StatementOfAccountHeaderBean?.landmarkStateCountry;
            agreementNo=StatementOfAccountBeanWrap.StatementOfAccountHeaderBean?.agreementNo;
            branch=StatementOfAccountBeanWrap.StatementOfAccountHeaderBean?.branch;
            amountFinanced=StatementOfAccountBeanWrap.StatementOfAccountHeaderBean?.amountFinanced;
            product=StatementOfAccountBeanWrap.StatementOfAccountHeaderBean?.product;
            installmentOverdue=StatementOfAccountBeanWrap.StatementOfAccountHeaderBean?.installmentOverdue;
            currencySOA=StatementOfAccountBeanWrap.StatementOfAccountHeaderBean?.currencySOA;
            otherOverdue=StatementOfAccountBeanWrap.StatementOfAccountHeaderBean?.otherOverdue;
            applicationNo=StatementOfAccountBeanWrap.StatementOfAccountHeaderBean?.applicationNo;
            unadjustedAmt=StatementOfAccountBeanWrap.StatementOfAccountHeaderBean?.unadjustedAmt;
            coApplicantName=StatementOfAccountBeanWrap.StatementOfAccountHeaderBean?.coApplicantName;
            netReceivable=StatementOfAccountBeanWrap.StatementOfAccountHeaderBean?.netReceivable;
            propertyAddress=StatementOfAccountBeanWrap.StatementOfAccountHeaderBean?.propertyAddress;
            futureInstallments=StatementOfAccountBeanWrap.StatementOfAccountHeaderBean?.futureInstallments;
            futurePreEmi=StatementOfAccountBeanWrap.StatementOfAccountHeaderBean?.futurePreEmi;
            installmentPaid=StatementOfAccountBeanWrap.StatementOfAccountHeaderBean?.installmentPaid;
            plr=StatementOfAccountBeanWrap.StatementOfAccountHeaderBean?.plr;
            principalPaid=StatementOfAccountBeanWrap.StatementOfAccountHeaderBean?.principalPaid;
            variance=StatementOfAccountBeanWrap.StatementOfAccountHeaderBean?.variance;
            interestPaid=StatementOfAccountBeanWrap.StatementOfAccountHeaderBean?.interestPaid;
            roi=StatementOfAccountBeanWrap.StatementOfAccountHeaderBean?.roi;
            preEmiPaid=StatementOfAccountBeanWrap.StatementOfAccountHeaderBean?.preEmiPaid;
            sanctionDate=StatementOfAccountBeanWrap.StatementOfAccountHeaderBean?.sanctionDate;
            status=StatementOfAccountBeanWrap.StatementOfAccountHeaderBean?.status;
            interestRateType=StatementOfAccountBeanWrap.StatementOfAccountHeaderBean?.interestRateType;
            linkedAgreementNo=StatementOfAccountBeanWrap.StatementOfAccountHeaderBean?.linkedAgreementNo;
            tenure=StatementOfAccountBeanWrap.StatementOfAccountHeaderBean?.tenure;
            installmentPeriod=StatementOfAccountBeanWrap.StatementOfAccountHeaderBean?.installmentPeriod;
            rest=StatementOfAccountBeanWrap.StatementOfAccountHeaderBean?.rest;
            frequency=StatementOfAccountBeanWrap.StatementOfAccountHeaderBean?.frequency;
            registrationNumber=StatementOfAccountBeanWrap.StatementOfAccountHeaderBean?.registrationNumber;
            assetDescription=StatementOfAccountBeanWrap.StatementOfAccountHeaderBean?.assetDescription;
            disbursalDate=StatementOfAccountBeanWrap.StatementOfAccountHeaderBean?.disbursalDate;
            city=StatementOfAccountBeanWrap.StatementOfAccountHeaderBean?.city;
            zipCode=StatementOfAccountBeanWrap.StatementOfAccountHeaderBean?.zipCode;
            state=StatementOfAccountBeanWrap.StatementOfAccountHeaderBean?.state;
            landmark=StatementOfAccountBeanWrap.StatementOfAccountHeaderBean?.landmark;
            country=StatementOfAccountBeanWrap.StatementOfAccountHeaderBean?.country;
            phone=StatementOfAccountBeanWrap.StatementOfAccountHeaderBean?.phone;
            phone2=StatementOfAccountBeanWrap.StatementOfAccountHeaderBean?.phone2;
            mobile=StatementOfAccountBeanWrap.StatementOfAccountHeaderBean?.mobile;
            email=StatementOfAccountBeanWrap.StatementOfAccountHeaderBean?.email;
            stateHL=StatementOfAccountBeanWrap.StatementOfAccountHeaderBean?.stateHL;
            cityHL=StatementOfAccountBeanWrap.StatementOfAccountHeaderBean?.cityHL;
            pinCodeHL=StatementOfAccountBeanWrap.StatementOfAccountHeaderBean?.pinCodeHL;
            maturityDate=StatementOfAccountBeanWrap.StatementOfAccountHeaderBean?.maturityDate;
          //LCPS-895 Added by Keerthana
            digiKYCId=StatementOfAccountBeanWrap.StatementOfAccountHeaderBean?.ckycId;
            aprValue = (StatementOfAccountBeanWrap.StatementOfAccountHeaderBean != null //Added changes for 1028
                        && String.isNotBlank(StatementOfAccountBeanWrap.StatementOfAccountHeaderBean.apr) 
                        && StatementOfAccountBeanWrap.StatementOfAccountHeaderBean.apr.trim().toLowerCase() != 'null')
			? StatementOfAccountBeanWrap.StatementOfAccountHeaderBean.apr
			: '';
             
            if(digiKYCId == null){
                digiKYCId ='0';
            }
            //LCPS-995 Added by Keerthana
            interestRate =StatementOfAccountBeanWrap.StatementOfAccountHeaderBean?.roi;
            System.debug('interestRate==roi===>'+interestRate);
             List<Opportunity> loanRecordList = new List<Opportunity>();
            System.debug('agreement number==='+StatementOfAccountBeanWrap.StatementOfAccountHeaderBean.agreementNo);
        //     if(String.isNotBlank(agreementNo)){
                
        //     loanRecordList = [SELECT Id, CRM_LMS_ApplicationId__c,CRM_APR__c,CRM_Flat_Rate_Of_Interest__c, Account.Name, CRM_LAN_Loan_Account_No__c, CRM_Product__c, CRM_Disbursal_Amount__c,CRM_Annualized_Rate_Of_Interest__c, Account.Phone,
        //                         Account.CRM_Is_Permanent_Address_Mailing__c, Account.CRM_Permanent_Address_Line_1__c, Account.CRM_Permanent_Address_Line_2__c, Account.CRM_Permanent_Address_Line_3__c,Account.CRM_Permanent_Address_Line_4__c, Account.BillingCity, Account.BillingState, Account.BillingPostalCode, 
        //                         Account.CRM_Is_Office_Address_Mailing__c, Account.CRM_Office_Address_Line_1__c, Account.CRM_Office_Address_Line_2__c, Account.CRM_Office_Address_Line_3__c, Account.CRM_Office_Address_Line_4__c, Account.PersonMailingCity, Account.PersonMailingPostalCode, Account.PersonMailingState, 
        //                         Account.CRM_Is_Residential_Address_Mailing__c, Account.CRM_Residential_Address_Line_1__c, Account.CRM_Residential_Address_Line_2__c, Account.CRM_Residential_Address_Line_3__c, Account.CRM_Residential_Address_Line_4__c, Account.ShippingCity, Account.ShippingPostalCode, Account.ShippingState 
        //                         from opportunity where CRM_LAN_Loan_Account_No__c =: StatementOfAccountBeanWrap.StatementOfAccountHeaderBean.agreementNo Limit 1];
        //         System.debug('record list loan==='+loanRecordList);
                
        // }
       
            // if(loanRecordList != null && loanRecordList.size()>0){
            //     Opportunity loanRecord = loanRecordList.get(0);
            //     System.debug('apr value=='+loanRecord.CRM_APR__c);
            //     aprValue =loanRecord.CRM_APR__c != null ? string.ValueOf(loanRecord.CRM_APR__c) : '';
            //   //  interestRate = loanRecord.CRM_Flat_Rate_Of_Interest__c != null ? string.ValueOf(loanRecord.CRM_Flat_Rate_Of_Interest__c) : '';
            //     System.debug('interest==='+interestRate);
            // }
			// Ended for LCPS-895 
            render=true;   
        } catch(Exception e){
            System.debug(CRM_Constants.VAR_EXCEPTION+ e);
            checkException=true;
            if(caseId!=null){
                updateDepartmentTask(String.ValueOf(caseId));
            }
        }
        renderAs= CRM_Constants.VAR_PDF;
        return null;        
    }

   @future
    public static void deleteContentDocument(String conDocId){
		try{
			ContentDocument c =new  ContentDocument();
			c.id=conDocId;
			delete c;
		} catch(Exception e) {
			System.debug('An exception occurred: ' + e.getMessage());
		} 
    }
    @future
    public static void updateDepartmentTask(String caseId){
	try{       
		Departmental_Task__c  t=[select Id ,CRM_Status__c  from Departmental_Task__c  where CRM_CaseId__c=:caseId and CRM_Department_Action_on_Activity__c =: CRM_Constants.VAR_DOC_TYPE_STATEMENTOFACCOUNT];
		t.CRM_Status__c = CRM_Constants.VAR_TASK_STATUS_SYSFAILURE;
		update  t;
	} catch(Exception e) {
		System.debug('An exception occurred: ' + e.getMessage());
	}
 
    }
}
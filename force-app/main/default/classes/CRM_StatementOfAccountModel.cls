/*
Class Name    		:	CRM_StatementOfAccountModel
Created By    		:	Birlasoft(Rajesh)
Creation date 		:	1/13/2023
Description   		:   Wrapper Class Used in CRM_GenerateSOACtrl 
Change details		:
*/

public class CRM_StatementOfAccountModel{
    public List<StatementOfAccountDetailBean> statementOfAccountDetailBean;
    public StatementOfAccountHeaderBean statementOfAccountHeaderBean;
    public String errorMsg;
    
    public String error_Code;
    public String error_type;
    public String error_Message;
    
    public static CRM_StatementOfAccountModel parse(String json){
        return (CRM_StatementOfAccountModel) System.JSON.deserialize(json, CRM_StatementOfAccountModel.class);
    }
    
    public class StatementOfAccountHeaderBean{
        public String customerName;
        public String addressLine1;
        public String addressLine2;
        public String addressLine3;
        public String addressLine4;
        public String cityZipCode;
        public String landmarkStateCountry;
        public String agreementNo;
        public String branch;
        public String product;
        public String installmentOverdue;
        public String currencySOA;
        public String otherOverdue;
        public String applicationNo;
        public String unadjustedAmt;
        public String coApplicantName;
        public String netReceivable;
        public String propertyAddress;
        public String futureInstallments;
        public String futurePreEmi;
        public String installmentPaid;
        public String plr;
        public String principalPaid;
       
        public String interestPaid;
         public String amountFinanced;
       
        public String variance;
        public String roi;
        public String preEmiPaid;
        public String sanctionDate;
        public String status;
        public String interestRateType;
        public String linkedAgreementNo;
        public String tenure;
        public String installmentPeriod;
        public String rest;
        public String frequency;
        public String registrationNumber;
        public String assetDescription;
        public String disbursalDate;
        public String city;
        public String zipCode;
        public String state;
        public String landmark;
        public String country;
        public String phone;
        public String phone2;
        public String mobile;
        public String email;
        public String stateHL;
        public String cityHL;
        public String pinCodeHL;
        public String maturityDate;
        public String interestRate;
        public String ckycId;  
        public String apr; // LCPS-1028

        //Corporate Values
        public String custGSTIN{get; set;}
        public String placeOfSupply{get; set;}
        public String hsnCode{get; set;}
        public String disbursedAmount{get; set;}
    }
    
    public class StatementOfAccountDetailBean {
        public String dateOfSOA{get;set;}
        public String valueDate{get;set;}
        public String particulars{get;set;}
        public Double increasedBy{get;set;}
        public Double decreasedBy{get;set;}
        public Double odChargesDue{get;set;}
        public Double odChargesPaid{get;set;}
        public Double bounceChargesDue{get;set;}
        public Double bounceChargesPaid{get;set;}
    }
    
}
/*
Class Name    		:	CRM_ForeClosureModel
Created By    		:	Birlasoft(Rajesh)
Creation date 		:	1/12/2023
Description   		:   Wrapper Class Used in CRM_GenerateForeClosureCtrl 
Change details		:
*/
public class CRM_ForeClosureModel {
    public String status;
    public CRM_Response response;
    
    public class CRM_Response {
        public String agreementNo;
        public String installments;
        public String advices;
        public String prePayPenalty;
        public String intOnTerm;
        public String fcInterestIncome; 
        public String payAdvices;
        public String netReceivable;
        public String address1;
        public String address2;
        public String address3;
        public String address4;
        public String city;
        public String stateDesc;
        public String zipCode;
        public String fcValidTill;
        public String poutstanding;
        
        public String overDueCharges;
        public String currLPI;
        public String refund;
        public String bccChargeDue;
        public String emiUndPresentation; 
    }
    
    public static CRM_ForeClosureModel parse(String json) {
        return (CRM_ForeClosureModel) System.JSON.deserialize(json, CRM_ForeClosureModel.class);
    }
}
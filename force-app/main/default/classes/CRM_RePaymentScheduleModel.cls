/*
Class Name    		:	CRM_RePaymentScheduleModel
Created By    		:	Birlasoft(Rajesh)
Creation date 		:	1/12/2023
Description   		:   Wrapper Class  Used in CRM_GenerateRePaymentScheduleCtrl
Change details		:
*/
public class CRM_RePaymentScheduleModel {
    
    public class CRM_ReportParameterDetailBean {
        public String agreementId{get; set;}
        public String agreementNo{get; set;}
		public String installments{get; set;}
		public String dueDate{get; set;}
		public String openingPrincipal{get; set;}
		public Double installmentAmount{get; set;}
		public Double principal{get; set;}
		public Double roi{get; set;}
        public Double interest{get; set;}
		public String closingPrincipal{get; set;}
		
    }
    
    public List<CRM_ReportParameterDetailBean> reportParameterDetailBean{get;set;}
    public AddressBean addressBean;
    
    public class AddressBean {
       public String customerName;
		public String address1;
        public String address2;
        public String address3;
		public String country;
		public String state;
		public String city;
		public String zipCode;
		public String pinCode;
        public String mobileNumber;
    }
    
    public class RpsResponse {
        public List<CRM_RpsODRecord> response;
    }

    public RpsResponse rpsResponse { get; set; }
    
    public class CRM_RpsODRecord {
        public Integer installmenT_NO { get; set; }
        public String duE_DATE { get; set; }
        public String drawinG_POWER { get; set; }
        public String droP_AMOUNT { get; set; }
        public String ouT_STANDING_PRINCIPAL { get; set; }
        public String interesT_AMOUNT { get; set; }
        public String principaL_RECOVERED { get; set; }
        public String emI_AMOUNT { get; set; }
        public String availablE_AMOUNT { get; set; }
        
        public String openingPrincipalCalc {
            get {
        // Remove commas before parsing
        String outstandingStr = String.isBlank(ouT_STANDING_PRINCIPAL) ? '0' : ouT_STANDING_PRINCIPAL.replace(',', '');
        String recoveredStr = String.isBlank(principaL_RECOVERED) ? '0' : principaL_RECOVERED.replace(',', '');

        Decimal outstanding = Decimal.valueOf(outstandingStr);
        Decimal recovered = Decimal.valueOf(recoveredStr);

        return String.valueOf(outstanding + recovered);
    }
        }
    }
    
    
    public static CRM_RePaymentScheduleModel parse(String json) {
        return (CRM_RePaymentScheduleModel) System.JSON.deserialize(json, CRM_RePaymentScheduleModel.class);
    }
}
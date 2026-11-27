/*
Class Name    		:	CRM_GenerateRePaymentScheduleCtrl
Created By    		:	Birlasoft(Rajesh)
Creation date 		:	1/12/2023
Description   		:   Used in CRM_GenerateRePaymentSchedule(Vf Page)
Change details		:
*/
public without sharing class CRM_GenerateRePaymentScheduleCtrl {
    public String customerName{get;set;}
    public String address1{get;set;}
    public String address2{get;set;}
    public String address3{get;set;}
    public String country{get;set;}
    public String mobileNumber{get;set;}
    public String state{get;set;}
    public String city{get;set;}
    public String zipCode{get;set;}
    public String dateStr{get; set;}
    public Boolean checkException{get; set;}
    public string errorMsgVF{get; set;}
    public Boolean odProduct{get; set;}
    public string lanNumber{get; set;}
    public List<CRM_RePaymentScheduleModel.CRM_ReportParameterDetailBean> RepaymentScheduleDetail{get;set;}
    public CRM_RePaymentScheduleModel rePaymentScheduleBeanWrap;
    public List<CRM_RePaymentScheduleModel.CRM_RpsODRecord> RepaymentScheduleODDetail{get;set;}
    public CRM_RePaymentScheduleModel rePaymentScheduleODWrap;
    
    public CRM_GenerateRePaymentScheduleCtrl(){}
    Map<String, String> addressMap = new Map<String, String>();
    
    public PageReference callAPI(){
        checkException=false;
        HttpResponse response;
        Opportunity loanRecord;
        Departmental_Task__c  taskRecord;
        String taskId = ApexPages.currentPage().getParameters().get(CRM_Constants.VAR_TASKID);
        String loanId=ApexPages.currentPage().getParameters().get(CRM_Constants.VAR_LOANID);
        Map<String,String> mapRS= new Map<String,String>();
        List < CRM_Integration_Mapping__mdt > JsonDynamic = new List<CRM_Integration_Mapping__mdt>();
        List<String> rpsODProductList = String.isNotBlank(Label.CRM_RPS_OD_Product) ? Label.CRM_RPS_OD_Product.split(',') : null;//LCPS-923
        String webServiceDetails;
        odProduct = false;

        if(loanId!=null){ 
            List<Opportunity>loanRecordList =[SELECT Id, Account.Name, CRM_Product_External_ID__c, CRM_Product__c,CRM_Branch__c , CRM_LMS_ApplicationId__c, 
                        					CRM_LAN_Loan_Account_No__c,Account.CRM_Customer_ID__c,
                                            Account.BillingCity, Account.BillingState, Account.BillingPostalCode, Account.CRM_Is_Permanent_Address_Mailing__c, 
											Account.CRM_Permanent_Address_Line_1__c, Account.CRM_Permanent_Address_Line_2__c, Account.CRM_Permanent_Address_Line_3__c,
											Account.CRM_Permanent_Address_Line_4__c, Account.CRM_Permanent_Landmark__c, Account.CRM_Permanent_Phone__c,
											Account.PersonMailingCity, Account.PersonMailingState, Account.PersonMailingPostalCode, Account.CRM_Is_Office_Address_Mailing__c,
											Account.CRM_Office_Address_Line_1__c, Account.CRM_Office_Address_Line_2__c, Account.CRM_Office_Address_Line_3__c, Account.CRM_Office_Address_Line_4__c,
											Account.CRM_Office_Landmark__c, Account.CRM_Office_Phone__c,Account.ShippingCity, Account.ShippingState, 
											Account.ShippingPostalCode, Account.CRM_Is_Residential_Address_Mailing__c, Account.CRM_Residential_Address_Line_1__c, 
											Account.CRM_Residential_Address_Line_2__c, Account.CRM_Residential_Address_Line_3__c, Account.CRM_Residential_Address_Line_4__c,
											Account.CRM_Residential_Landmark__c, Account.CRM_Residential_Phone__c,Account.RecordType.Name,Account.Phone  
                                            FROM opportunity WHERE Id = :loanId];  
            if(loanRecordList.size() > 0){
                loanRecord = loanRecordList.get(0);
            }
            if (String.isNotBlank(loanRecord?.CRM_Product__c ) && rpsODProductList.contains(loanRecord?.CRM_Product__c?.toUppercase()) ) {
				mapRS.put(CRM_Constants.VAR_CLIENT_ACCOUNT,loanRecord.Account.CRM_Customer_ID__c );
                webServiceDetails = CRM_Constants.VAR_RS_OD;
                odProduct = true;
            }else{
                JsonDynamic = CRM_Utility.getInteMappParmDetails(CRM_Constants.VAR_TEMPLATE_NAME_REPAYMENT);
                webServiceDetails = CRM_Constants.VAR_RS;
            }    
            
            if(JsonDynamic.size()>0){ 
                mapRS = CRM_Utility.generateJSON(loanRecord,JsonDynamic,mapRS);
            }
        }
        DateTime d = Date.Today() ;
        dateStr =  d.format(CRM_Constants.VAR_DATE_FORMAT2) ;
        
        if(taskId!=null){
             taskRecord=[SELECT CRM_CaseId__r.CRM_App_Id__C,CRM_CaseId__r.CRM_App_Id__r.CRM_Branch__c,CRM_Branch_Id__c ,CRM_CaseId__r.CRM_App_Id__r.CRM_LMS_ApplicationId__c,
                                              CRM_AccountId__r.Name,CRM_CaseId__r.CRM_App_Id__r.CRM_LAN_Loan_Account_No__c,CRM_AccountId__r.CRM_Customer_ID__c,CRM_CaseId__r.CRM_App_Id__r.CRM_Product__c,
                                              CRM_Loan_Opportunity__r.Account.BillingCity, CRM_Loan_Opportunity__r.Account.BillingState, CRM_Loan_Opportunity__r.Account.BillingPostalCode, CRM_Loan_Opportunity__r.Account.CRM_Is_Permanent_Address_Mailing__c, 
                                              CRM_Loan_Opportunity__r.Account.CRM_Permanent_Address_Line_1__c, CRM_Loan_Opportunity__r.Account.CRM_Permanent_Address_Line_2__c, CRM_Loan_Opportunity__r.Account.CRM_Permanent_Address_Line_3__c,
                                              CRM_Loan_Opportunity__r.Account.CRM_Permanent_Address_Line_4__c, CRM_Loan_Opportunity__r.Account.CRM_Permanent_Landmark__c, CRM_Loan_Opportunity__r.Account.CRM_Permanent_Phone__c,
                                              CRM_Loan_Opportunity__r.Account.PersonMailingCity, CRM_Loan_Opportunity__r.Account.PersonMailingState, CRM_Loan_Opportunity__r.Account.PersonMailingPostalCode, CRM_Loan_Opportunity__r.Account.CRM_Is_Office_Address_Mailing__c,
                                              CRM_Loan_Opportunity__r.Account.CRM_Office_Address_Line_1__c, CRM_Loan_Opportunity__r.Account.CRM_Office_Address_Line_2__c, CRM_Loan_Opportunity__r.Account.CRM_Office_Address_Line_3__c, CRM_Loan_Opportunity__r.Account.CRM_Office_Address_Line_4__c,
                                              CRM_Loan_Opportunity__r.Account.CRM_Office_Landmark__c, CRM_Loan_Opportunity__r.Account.CRM_Office_Phone__c,CRM_Loan_Opportunity__r.Account.ShippingCity, CRM_Loan_Opportunity__r.Account.ShippingState, 
                                              CRM_Loan_Opportunity__r.Account.ShippingPostalCode, CRM_Loan_Opportunity__r.Account.CRM_Is_Residential_Address_Mailing__c, CRM_Loan_Opportunity__r.Account.CRM_Residential_Address_Line_1__c, 
                                              CRM_Loan_Opportunity__r.Account.CRM_Residential_Address_Line_2__c, CRM_Loan_Opportunity__r.Account.CRM_Residential_Address_Line_3__c, CRM_Loan_Opportunity__r.Account.CRM_Residential_Address_Line_4__c,
                                              CRM_Loan_Opportunity__r.Account.CRM_Residential_Landmark__c, CRM_Loan_Opportunity__r.Account.CRM_Residential_Phone__c,
                                              CRM_Loan_Opportunity__r.Account.RecordType.Name,CRM_AccountId__r.Phone
                                              FROM Departmental_Task__c WHERE id=:taskId]; 
            
            if (String.isNotBlank(taskRecord?.CRM_CaseId__r?.CRM_App_Id__r?.CRM_Product__c) && rpsODProductList.contains(taskRecord?.CRM_CaseId__r?.CRM_App_Id__r?.CRM_Product__c.toUppercase()) ) {
				mapRS.put(CRM_Constants.VAR_CLIENT_ACCOUNT,taskRecord.CRM_AccountId__r.CRM_Customer_ID__c );
                webServiceDetails = CRM_Constants.VAR_RS_OD;
                odProduct = true;
            }else{            
                JsonDynamic = CRM_Utility.getInteMappParmDetails(CRM_Constants.VAR_APIPAR_DOC_RepaymentSchedule);
                webServiceDetails = CRM_Constants.VAR_RS;
			}
            
            if(JsonDynamic.size()>0){
                mapRS = CRM_Utility.generateJSON(taskRecord,JsonDynamic,mapRS); 
                System.debug('mapRS===='+mapRS);
            }
            //CRM_CalloutUtil.CRM_ResponseWrapper docWrap = CRM_CalloutUtil.getRSResponse(taskRecord.CRM_CaseId__r.CRM_App_Id__C,null,String.escapeSingleQuotes(taskId.escapeHtml4()),mapRS); 
            CRM_CalloutUtil.CRM_ResponseWrapper docWrap = CRM_CalloutUtil.getRSResponse(mapRS,webServiceDetails);  
            response = docWrap.response;
             System.debug('response in if block if task not null===='+response.getBody());
            if(response.getStatusCode()!=200 && response.getStatusCode()!=201){
                CRM_LoggerUtil.CRM_ApiParameterModel loggerParamModel = new CRM_LoggerUtil.CRM_ApiParameterModel(docWrap.reqBody,CRM_Constants.VAR_DOC_TYPE_REPAYMENT,null,docWrap.response,docWrap.apiDetails, taskRecord.CRM_CaseId__r.CRM_App_Id__c ,taskRecord.CRM_CaseId__c, taskRecord.Id);
                CRM_LoggerUtil.apiIntegrationLog(loggerParamModel,true);     	
            }
        }else{ 
            //CRM_CalloutUtil.CRM_ResponseWrapper docWrap = CRM_CalloutUtil.getRSResponse(loanRecord.id,null,null,mapRS); 
            System.debug('webServiceDetails===='+webServiceDetails);
             CRM_CalloutUtil.CRM_ResponseWrapper docWrap = CRM_CalloutUtil.getRSResponse(mapRS,webServiceDetails); 
            response = docWrap.response;
            System.debug('Response from DocWrap===='+response.getBody());
            if(response.getStatusCode()!=200){ 
                checkException=true;
                errorMsgVF= response.getBody();
                ApexPages.Message msg = new ApexPages.Message(ApexPages.Severity.Error, response.getBody());
                ApexPages.addMessage(msg);
            }
        }
        try{
            if(!odProduct){
            String jsonRS =  response.getBody();
            System.debug('json response in try block===='+jsonRS);
            String    jsonRSReplaceAttributes = jsonRS.replace(CRM_Constants.VAR_DATE, CRM_Constants.VAR_DTOFSOA);
                
            jsonRSReplaceAttributes=jsonRSReplaceAttributes.replace(CRM_Constants.VAR_CURRENCY, CRM_Constants.VAR_CURROFSOA);
            rePaymentScheduleBeanWrap=CRM_RePaymentScheduleModel.parse(jsonRSReplaceAttributes); 
            system.debug('rePaymentScheduleBeanWrap--->'+rePaymentScheduleBeanWrap);
            RepaymentScheduleDetail= new List<CRM_RePaymentScheduleModel.CRM_ReportParameterDetailBean>();
            system.debug('RepaymentScheduleDetail-1--->'+RepaymentScheduleDetail);
            RepaymentScheduleDetail=rePaymentScheduleBeanWrap.reportParameterDetailBean;
            system.debug('RepaymentScheduleDetail-2--->'+RepaymentScheduleDetail);
            customerName= rePaymentScheduleBeanWrap.AddressBean?.customerName;
            address1= rePaymentScheduleBeanWrap.AddressBean?.address1;
            address2= rePaymentScheduleBeanWrap.AddressBean?.address2;
            address3= rePaymentScheduleBeanWrap.AddressBean?.address3;
            country= rePaymentScheduleBeanWrap.AddressBean?.country;
            state= rePaymentScheduleBeanWrap.AddressBean?.state;
            city= rePaymentScheduleBeanWrap.AddressBean?.city;
            zipCode= rePaymentScheduleBeanWrap.AddressBean?.zipCode;   
            mobileNumber= rePaymentScheduleBeanWrap.AddressBean?.mobileNumber; 
            }else{
            String jsonRS =  response.getBody();
            System.debug('json response in try block===='+jsonRS);
            CRM_RePaymentScheduleModel parsedModel = CRM_RePaymentScheduleModel.parse(response.getBody()); 
            system.debug('parsedModel--->'+parsedModel);
            RepaymentScheduleODDetail= new List<CRM_RePaymentScheduleModel.CRM_RpsODRecord>();
            system.debug('RepaymentScheduleODDetail-1--->'+RepaymentScheduleODDetail);
            RepaymentScheduleODDetail=parsedModel.rpsResponse.response;
            system.debug('RepaymentScheduleODDetail-2--->'+RepaymentScheduleODDetail);
            if(taskId!=null){
               addressMap = CRM_DocGenCtrl.prepareAddressRequestMap(taskRecord.CRM_Loan_Opportunity__r);
               customerName = taskRecord.CRM_AccountId__r.Name;
               mobileNumber = taskRecord.CRM_AccountId__r.Phone;
               lanNumber = taskRecord.CRM_CaseId__r.CRM_App_Id__r.CRM_LAN_Loan_Account_No__c;
                
            }else{
               addressMap = CRM_DocGenCtrl.prepareAddressRequestMap(loanRecord);
               customerName = loanRecord.Account.Name;
               mobileNumber = loanRecord.Account.Phone;
               lanNumber = loanRecord.CRM_LAN_Loan_Account_No__c;
            }
            if(addressMap != null && !addressMap.isEmpty()){
               address1 = addressMap.containsKey(Label.CRM_Address1) ? addressMap.get(Label.CRM_Address1) : '';
			   address2 = addressMap.containsKey(Label.CRM_Address2) ? addressMap.get(Label.CRM_Address2) : '';
			   address3 = addressMap.containsKey(Label.CRM_Address3) ? addressMap.get(Label.CRM_Address3) : '';
			   city     = addressMap.containsKey(Label.CRM_City)     ? addressMap.get(Label.CRM_City)     : '';
               state    = addressMap.containsKey(Label.CRM_State)    ? addressMap.get(Label.CRM_State)    : '';
               zipCode  = addressMap.containsKey(Label.CRM_Pincode)  ? addressMap.get(Label.CRM_Pincode)  : '';
                }
               
            }
        } catch(Exception e){
            checkException=true;
            System.debug('json response in catch block===='+checkException);
            System.debug('exception message===='+e);
            if(taskId!=null){
                Departmental_Task__c deptTask =[SELECT Id ,CRM_Status__c FROM Departmental_Task__c WHERE Id =:taskId];
                deptTask.CRM_Description__c =response.getBody();
                deptTask.CRM_Status__c = CRM_Constants.VAR_TASK_STATUS_SYSFAILURE;
                update  deptTask;
            }
        }
        return null; 
    }  
}
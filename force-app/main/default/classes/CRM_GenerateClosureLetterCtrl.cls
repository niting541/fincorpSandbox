/*
Class Name    		:	CRM_GenerateClosureLetterCtrl
Created By    		:	Birlasoft(Rajesh)
Creation date 		:	1/12/2023
Description   		:   Used in CRM_GenerateClosureLetter(Vf Page)
Change details		:
*/
public with sharing class CRM_GenerateClosureLetterCtrl {
    Public String blobData{get;set;}
    public Boolean checkException{get; set;}
    public CRM_GenerateClosureLetterCtrl(){}
    
    public PageReference callAPI(){
        checkException=false;
        Map<String,String> mapCL= new Map<String,String>();
        String loanId=ApexPages.currentPage().getParameters().get(CRM_Constants.VAR_LOANID);
        
        List<Opportunity> loanRecordList =[SELECT Id,CRM_Disbursal_Date__c, CRM_Product__c,Amount, CRM_Vehicle_Registration_No__c, CRM_Engine_No__c,CRM_Product_External_ID__c,
                                CRM_LMS_ApplicationId__c, Account.Name,Account.PersonBirthdate,Account.RecordType.name, Account.CRM_Customer_ID__c,Account.CRM_Customer_Id_Formatted__c, CRM_LAN_Loan_Account_No__c, 
                                Account.BillingCity, Account.BillingState, Account.BillingPostalCode, Account.CRM_Is_Permanent_Address_Mailing__c, 
                                Account.CRM_Permanent_Address_Line_1__c, Account.CRM_Permanent_Address_Line_2__c, Account.CRM_Permanent_Address_Line_3__c,
                                Account.CRM_Permanent_Address_Line_4__c, Account.CRM_Permanent_Landmark__c, Account.CRM_Permanent_Phone__c,
                                Account.PersonMailingCity, Account.PersonMailingState, Account.PersonMailingPostalCode, Account.CRM_Is_Office_Address_Mailing__c,
                                Account.CRM_Office_Address_Line_1__c, Account.CRM_Office_Address_Line_2__c, Account.CRM_Office_Address_Line_3__c, Account.CRM_Office_Address_Line_4__c,
                                Account.CRM_Office_Landmark__c, Account.CRM_Office_Phone__c,Account.ShippingCity, Account.ShippingState, 
                                Account.ShippingPostalCode, Account.CRM_Is_Residential_Address_Mailing__c, Account.CRM_Residential_Address_Line_1__c, 
                                Account.CRM_Residential_Address_Line_2__c, Account.CRM_Residential_Address_Line_3__c, Account.CRM_Residential_Address_Line_4__c,
                                Account.CRM_Residential_Landmark__c, Account.CRM_Residential_Phone__c,Account.Phone,CRM_Loan_Closure_Date__c
                                FROM Opportunity where id=:loanId];   //UPDATED BY PAVAN LCPS-998
        
        if(loanRecordList.size() > 0){            
            Opportunity loanRecord = loanRecordList.get(0);
            /*Boolean isRetail = false;//ADDED BY PAVAN LCPS-998 commented due to not get protect in preview section
            if(loanRecord?.Account?.RecordType?.Name.equalsIgnoreCase(CRM_Constants.VAR_RETAIL_VALUE)){//ADDED BY PAVAN LCPS-998
                 isRetail = true;
            }*/
            
            String MaillingAddressCity; 
            String MaillingAddressZip;
            String NOCIssuanceDate;
            String NOCIssuanceTime ='';
            String NOCNO = '';
            if(System.label.CRM_Is_API_Available == CRM_Constants.VAR_TRUE){
                if(loanRecord.Account.CRM_Is_Permanent_Address_Mailing__c){
                    MaillingAddressCity = loanRecord.Account.BillingCity; 
                    MaillingAddressZip= String.valueOf(loanRecord.Account.BillingPostalCode);
                    List < CRM_Integration_Mapping__mdt > addressJsonDynamic =CRM_Utility.getInteMappParmDetails(CRM_Constants.CRM_Permanent_Address_Mailing);
                    if(addressJsonDynamic.size()>0){
                        mapCL = CRM_Utility.generateJSON(loanRecord,addressJsonDynamic,mapCL); 
                    }
                }else if(loanRecord.Account.CRM_Is_Office_Address_Mailing__c){
                    MaillingAddressCity = loanRecord.Account.PersonMailingCity; 
                    MaillingAddressZip= String.valueOf(loanRecord.Account.PersonMailingPostalCode);
                    List < CRM_Integration_Mapping__mdt > addressJsonDynamic = CRM_Utility.getInteMappParmDetails(CRM_Constants.CRM_Office_Address_Mailing);
                    if(addressJsonDynamic.size()>0){
                        mapCL = CRM_Utility.generateJSON(loanRecord,addressJsonDynamic,mapCL); 
                    }
                }else if(loanRecord.Account.CRM_Is_Residential_Address_Mailing__c){
                    MaillingAddressCity = loanRecord.Account.ShippingCity; 
                    MaillingAddressZip= String.valueOf(loanRecord.Account.ShippingPostalCode);
                    List < CRM_Integration_Mapping__mdt > addressJsonDynamic = CRM_Utility.getInteMappParmDetails(CRM_Constants.CRM_Residential_Address_Mailing);
                    if(addressJsonDynamic.size()>0){ 
                        mapCL = CRM_Utility.generateJSON(loanRecord,addressJsonDynamic,mapCL);
                    }
                }
            }      
            
            list<CRM_Pincode_Master__c > listPincodeMaster = [select CRM_Digitally_Signed_NOC__c from CRM_Pincode_Master__c  where Name =:MaillingAddressZip and CRM_City__c =:MaillingAddressCity];
           
            String  sampleNOCNumber = String.valueOf(System.Today().year())+CRM_Constants.VAR_HYPHEN+String.valueOf(System.Today().year()-1999)+CRM_Constants.VAR_SLASH+loanRecord.CRM_Product__c+CRM_Constants.VAR_SLASH+loanRecord.CRM_LMS_ApplicationId__c;            
            NOCNO += sampleNOCNumber +CRM_Constants.VAR_CL;
            NOCIssuanceDate = String.valueOf(date.today().format());
            DateTime now = DateTime.now();
            Integer hours = now.hour();
            Integer min = now.minute();
             
            NOCIssuanceTime += String.valueOf(hours)+':'+String.valueOf(min);
            List < CRM_Integration_Mapping__mdt > JsonDynamic = CRM_Utility.getInteMappParmDetails(CRM_Constants.VAR_TEMPLATE_NAME_CLOSURE);
            if(JsonDynamic.size()>0){
                mapCL = CRM_Utility.generateJSON(loanRecord,JsonDynamic,mapCL); 
            }
            mapCL.put(CRM_Constants.VAR_NOCISSUANCEDATE,NOCIssuanceDate);
            mapCL.put(CRM_Constants.VAR_NOCISSUANCETIME,NOCIssuanceTime);
            mapCL.put(CRM_Constants.VAR_NOCNO,NOCNO);
            // Add VAR_DISBURSALDATE due to remove time hours in Closure Letter
            mapCL.put(CRM_Constants.VAR_DISBURSALDATE,String.valueof(loanRecord.CRM_Disbursal_Date__c));
            if (listPincodeMaster.size() > 0) {
                if (!listPincodeMaster[0].CRM_Digitally_Signed_NOC__c) {
                    mapCL.put(CRM_Constants.VAR_DIGITALSIGNFLAG, CRM_Constants.VAR_No);
                }
            }
            for(String key: mapCL.keySet()){
                if(mapCL.get(key) == null){                
                    mapCL.put(key, '');
                }   
            }
            System.debug('Loan Closure Date==>'+loanRecord.CRM_Loan_Closure_Date__c);
            
            if(loanRecord.CRM_Loan_Closure_Date__c != null){
                /*Date dateloanClosureDate = loanRecord.CRM_Loan_Closure_Date__c;
                String strloanClosureDate;
                strloanClosureDate = dateloanClosureDate.format();
                mapCL.put('LoanClosureDate', strloanClosureDate);*/
                mapCL.put(CRM_Constants.VAR_LOANCLOSUREDATE,String.valueof(loanRecord.CRM_Loan_Closure_Date__c));
                System.debug('mapCL api Parameters===>'+mapCL.get('LoanClosureDate'));
                System.debug('mapCL api Parameters===>'+mapCL.get(CRM_Constants.VAR_DISBURSALDATE));
            }
            System.debug('mapCL=====>'+mapCL);
            CRM_CalloutUtil.CRM_ResponseWrapper docWrap = CRM_CalloutUtil.getNOCResponse(mapCL);
            HttpResponse response = docWrap.response;
            try{
                String jsonWL   =  response.getBody();
                CRM_WelcomeLetterModel parseWL=(CRM_WelcomeLetterModel)JSON.deserialize(jsonWL, CRM_WelcomeLetterModel.class);
                if(parseWL.error_Code!=CRM_Constants.VAR_0 || response.getStatusCode()!=200){
                    checkException=true;
                    ApexPages.Message msg = new ApexPages.Message(ApexPages.Severity.Error,response.getBody());
                    ApexPages.addMessage(msg);
                }
                System.debug('Blob Response===>'+parseWL);
                /*// STEP 1: Base64 → Blob added by pavan 998 commented due to not get protect in preview section
                Blob originalPdfBlob = EncodingUtil.base64Decode(parseWL.result);
                System.debug('originalPdfBlob--> '+originalPdfBlob);
                
                // STEP 2: Password protect
                Map<String, Object> inputMap = new Map<String, Object>{
                    CRM_Constants.VAR_FILEBLOB => originalPdfBlob,
                         CRM_GenerateDoC_Constants.VAR_OPPRECORD => loanRecord,
                          CRM_Constants.VAR_IS_RETAIL => isRetail,
                        CRM_Constants.VAR_DOC_FILENAME => CRM_Constants.VAR_DOC_TYPE_CLOSURE
                        };
                  System.debug('originalinputMap--> '+inputMap);
                            
                            Blob protectedPdfBlob = CRM_DocGenCtrl.passwordProtectCtrl(inputMap);
                System.debug('originalprotectedPdfBlob--> '+protectedPdfBlob);
                
                // STEP 3: Blob → Base64
                blobData = EncodingUtil.base64Encode(protectedPdfBlob);
                system.debug('originalblobData---->'+blobData);*/
                blobData = parseWL.result;
                System.debug('Blob Response===>'+blobData);
            }catch(Exception e){
                System.debug(CRM_Constants.VAR_EXCEPTION+e.getStackTraceString());
            }
        }else{
            ApexPages.Message msg = new ApexPages.Message(ApexPages.Severity.Error,'Loan Record not found.');
            ApexPages.addMessage(msg);
        }   
        return null;        
    }   
    
}
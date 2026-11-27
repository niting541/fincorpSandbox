/*
Class Name          :   CRM_LoanDetailController
Created By          :   Birlasoft(Manjeet)
Creation date       :   1/11/2023
Description         :   This class is used to acomodate functionality related to API calls and response. 
Change details      :
*/

public without sharing class CRM_LoanDetailController {
    Static Boolean hasCallOutFailed = false;// Added by Akash for LCPS-151
    Static JSONParser parser;
    // Loan Wrapper Class
    public class CRM_LoanData {
        
        @AuraEnabled public List < LoanDetailWrapper > lstwrapper;
        @AuraEnabled public Boolean Error;
        @AuraEnabled public String ErrorMessage;
        @AuraEnabled public Boolean isUpdatedmsg;
        
    }
    
    /*
Method Name         :   LoanCallout
Created By          :   Birlasoft(Manjeet)
Creation date       :   1/11/2023
Description         :   This method is used to call API and pass the response to the lightning component
Change details      :
*/    
    @AuraEnabled
    public static CRM_LoanData LoanCallout(String loanId, String appId, String apiType) {
        
        system.debug('loanId '+loanId);
        system.debug('appId '+loanId);
        system.debug('apiType '+apiType);
        
        
        Boolean apiCallInterval = false;
        List<Opportunity> op = [SELECT Id, CRM_Charge_Api_Response__c, CRM_Charge_Last_Modified_Date__c, CRM_APR__c, CRM_Disbursal_Amount__c, CRM_EMI_Amount__c, CRM_Net_Tenure__c FROM Opportunity WHERE Id= :loanId];//Added by Akash for LCPS - 922
        system.debug('op[0].CRM_Charge_Api_Response__c****'+op[0].CRM_Charge_Api_Response__c);
        system.debug('op[0].CRM_Charge_Last_Modified_Date__c****'+op[0].CRM_Charge_Api_Response__c);
        system.debug('op list *****'+op);
         system.debug('op[0].CRM_Charge_Api_Response__c****'+op[0].CRM_Charge_Api_Response__c);

        if(op.size()>0 && !String.isEmpty(op[0].CRM_Charge_Api_Response__c) && op[0].CRM_Charge_Last_Modified_Date__c != null){
            DateTime currentDateTime = DateTime.now();
            Long dt1Long = DateTime.now().getTime();
            Long dt2Long = op[0].CRM_Charge_Last_Modified_Date__c.getTime();
            Long milliseconds =dt1Long-dt2Long;
            Long seconds = milliseconds / 1000;
            Long minutes = seconds / 60;
            Long hours = minutes / 60;
            Long validatedValue = Long.valueOf(System.Label.CRM_Time_Interval);
          system.debug('last modified date '+op[0].CRM_Charge_Last_Modified_Date__c);
          system.debug('last modified date '+op[0].CRM_Charge_Last_Modified_Date__c.getTime());
          system.debug('hours'+hours);
          system.debug('System.Label.CRM_Time_Interval'+System.Label.CRM_Time_Interval);
          system.debug('validatedValue'+validatedValue);
            //if(hours > validatedValue){//Commented by Akash for continous call out
            if(true){//Added by Akash for continous call out
                system.debug('inside api call true');
                apiCallInterval = true;
            }
            else {
                system.debug('not in api calling section');
                CRM_LoanData LoanData = new CRM_LoanData();
                string replacedValue = op[0].CRM_Charge_Api_Response__c.replaceAll('null,','');
                List <LoanDetailWrapper> lstwrapper =( List <LoanDetailWrapper>) System.JSON.deserialize(replacedValue, List <LoanDetailWrapper>.class);
                if(lstwrapper != null && lstwrapper.size()>0){
                    system.debug('before lstwrapper=====>'+lstwrapper);
                    //assignCurrencyBoolean(lstwrapper);// Added by Akash for LCPS-151
                    system.debug('after Listwrapper=====>'+lstwrapper);
                    LoanData.lstwrapper = lstwrapper;
                    return LoanData;
                }
            }
            
        }
        CRM_LoanData returnLoanData = new CRM_LoanData();        
        if(apiCallInterval || op[0].CRM_Charge_Last_Modified_Date__c==null ||(op.size()>0 && String.isEmpty(op[0].CRM_Charge_Api_Response__c))){//Added by Akash for loan details API to execute callout if last modified date is  null
            Map < String, String > mapLoanDetail = new Map < String, String > ();
            HttpResponse response;
            String jsonData, requestBody;
            String errorMessage;
            boolean hasErrorOccured = false;        
            //Describe call to fetch field labels
            Map < String, Schema.SObjectType > schemaMap = Schema.getGlobalDescribe();
            Schema.SObjectType oppSchema = schemaMap.get('Opportunity');
            Map < String, Schema.SObjectField > fieldMap = oppSchema.getDescribe().fields.getMap();
            system.debug('1****oppSchema*****'+oppSchema);
            system.debug('margin vlaue value'+fieldMap.get('CRM_Margin_Money__c').getDescribe().getLabel());
            system.debug('rto charges value'+fieldMap.get('CRM_RTO_Charges__c').getDescribe().getLabel());

            boolean isCollateralBean = false, isLoanDetailBean = false, isChargesBean = false;
            String chargeAmount, totalAmount = '0';

            //Field Added by Akash for LCPS - 922
            String primaryQuery = 'select id, CRM_LMS_ApplicationId__c, CRM_LAN_Loan_Account_No__c,CRM_EMI_Overdue__c, CRM_DPD__c,CRM_NPA_Stage__c,CRM_LPP_Due__c,CRM_Bounce_Charges_Due__c,CRM_Other_Charges__c,CRM_Loan_Status__c,CRM_Net_Maturity_Date__c,CRM_Loan_Closure_Date__c,CRM_Cancellation_Date__c,CRM_APR__c,CRM_Disbursal_Amount__c,CRM_EMI_Amount__c,CRM_Net_Tenure__c';//Added by Akash 10 fields
            //Query custom metadata for field label pair and prepare a map based on metadata name
            List < CRM_Field_mapping__mdt > lstFldMapping = [SELECT Id, DeveloperName, MasterLabel, CRM_Is_Label__c, CRM_Order__c, CRM_AutoUpdated__c, CRM_FieldNameAPI__c, CRM_UI_Labels__c FROM CRM_Field_mapping__mdt WHERE CRM_API_Type__c =: apiType order by CRM_Order__c LIMIT 500];
            List < LoanDetailWrapper > lstLoanDetailWrp = new List < LoanDetailWrapper > (lstFldMapping.size() + 1);
           // List < LoanDetailWrapper > lstLoanDetailWrp = new List < LoanDetailWrapper >();
            // Added 1 to handle odd number of entries
            Map < String, CRM_Field_mapping__mdt > mapFldMapping = new Map < String, CRM_Field_mapping__mdt > ();
            system.debug('3***List lstFldMapping***'+lstFldMapping);
            //Prepare a map of Name, custom setting record
            for (CRM_Field_mapping__mdt objFld: lstFldMapping) {
                mapFldMapping.put(objFld.DeveloperName, objFld);            
                if (objFld.CRM_AutoUpdated__c && objFld.CRM_FieldNameAPI__c != null) {
                    primaryQuery += ', ' + objFld.CRM_FieldNameAPI__c;
                }
                string tmpFldLabel = objFld.CRM_Is_Label__c ?
                objFld.MasterLabel : (fieldMap.get(objFld.MasterLabel) != null ? fieldMap.get(objFld.MasterLabel).getDescribe().getLabel() : objFld.MasterLabel);
               // system.debug('4 get object label*****'+fieldMap.get(objFld.MasterLabel).getDescribe().getLabel());
                lstLoanDetailWrp.add(Integer.valueOf(objFld.CRM_Order__c),
                                     new LoanDetailWrapper(tmpFldLabel, '', objFld.CRM_Is_Label__c, objFld.CRM_UI_Labels__c));
           
            }
            try {
                String finalQuery = primaryQuery + ' from opportunity where id=:loanId';
                Opportunity oppRecord = Database.query(finalQuery);
                System.debug('LoanCallout | loanId: ' + loanId + ' | apiType: ' + apiType
                    + ' | LMS AppId: ' + String.valueOf(oppRecord.CRM_LMS_ApplicationId__c)
                    + ' | LAN: ' + String.valueOf(oppRecord.CRM_LAN_Loan_Account_No__c));
                Opportunity autoUpdateOpportunity = new Opportunity(id = oppRecord.Id);
                CRM_WebService__mdt loanDetail = CRM_Utility.getWebServiceDetails(System.Label.CRM_Loan_Detail);
                boolean autoUpdateRequired = false;
                String executionTime ;
                if (loanDetail != null) {  
                    String jsonDynamic = loanDetail.CRM_JSONBody__c.replace(System.Label.CRM_AgreementId, oppRecord.CRM_LMS_ApplicationId__c != null ? oppRecord.CRM_LMS_ApplicationId__c : '');
                    JsonDynamic = jsonDynamic.replace(System.Label.CRM_AgreementNo, oppRecord.CRM_LAN_Loan_Account_No__c != null ? oppRecord.CRM_LAN_Loan_Account_No__c : '');
                    requestBody = JsonDynamic;
                    System.debug('LoanCallout | requestBody: ' + requestBody);
                    response = CRM_CalloutUtil.apiCallout(loanDetail, requestBody, null);
                    System.debug('LoanCallout | statusCode: ' + (response != null ? String.valueOf(response.getStatusCode()) : 'null response'));
                    system.debug('response'+response?.getBody());
                    if (response != null) {
                        executionTime = CRM_Utility.getExecutionTimeInfo(response);
                    }
                    parser = String.isNotBlank(response?.getBody()) ? JSON.createParser(response.getBody()) : null;
                    string responsestring = response?.getBody();
                    system.debug('responsestring'+responsestring);
                    system.debug('responsestring '+response?.getBody());
                }
                if (response != null && response.getStatusCode() != 200) {
                    if(response.getStatusCode() == 404)
                        hasErrorOccured = true;
                    errorMessage = System.Label.CRM_Charge_Error;
                    savelog(response,oppRecord.id,loanDetail);               
                } else {
                  system.debug('charge Response'+response?.getBody());  
                CRM_ChargeResponse chargeResponse = String.isNotBlank(response?.getBody()) ? (CRM_ChargeResponse) System.JSON.deserialize( response.getBody(),CRM_ChargeResponse.class) : null;
                    System.debug('LoanCallout | chargeResponse null: ' + (chargeResponse == null)
                        + ' | loanDetailBean null: ' + (chargeResponse?.loanDetailBean == null)
                        + ' | chargesBean null: ' + (chargeResponse?.chargesBean == null));
                    
                    //Added by Akash starts for loan details API
                    if(chargeResponse?.loanDetailBean!= null){
                        system.debug('inside parsing of loan bean details=>'+autoUpdateOpportunity);
                        CRM_LoanDetailBean loanDetailBean = chargeResponse?.loanDetailBean;
                        autoUpdateOpportunity.CRM_EMI_Overdue__c = String.isNotBlank(loanDetailBean.overdueAmountEMI) ? Decimal.valueof(loanDetailBean.overdueAmountEMI) : null;
                        autoUpdateOpportunity.CRM_DPD__c= String.isNotBlank(loanDetailBean.dpd) ? Decimal.valueof(loanDetailBean.dpd) : null;
                        autoUpdateOpportunity.CRM_NPA_Stage__c= loanDetailBean.npaStage;
                        autoUpdateOpportunity.CRM_LPP_Due__c = String.isNotBlank(loanDetailBean.overdueAmountLPP) ? Decimal.valueof(loanDetailBean.overdueAmountLPP) : null;
                        autoUpdateOpportunity.CRM_Bounce_Charges_Due__c=  String.isNotBlank(loanDetailBean.overdueAmountBCC) ? Decimal.valueof(loanDetailBean.overdueAmountBCC) : null;
                        autoUpdateOpportunity.CRM_Other_Charges__c= String.isNotBlank(loanDetailBean.overdueAmountOthers) ? Decimal.valueof(loanDetailBean.overdueAmountOthers) : null;
                        autoUpdateOpportunity.CRM_Net_Maturity_Date__c = String.isNotBlank(loanDetailBean.netMaturityDate) ? Date.parse(loanDetailBean.netMaturityDate) : null;
                        autoUpdateOpportunity.CRM_Loan_Closure_Date__c = String.isNotBlank(loanDetailBean.closureDate) ? Date.parse(loanDetailBean.closureDate) : null;
                        autoUpdateOpportunity.CRM_Cancellation_Date__c = String.isNotBlank(loanDetailBean.cancellationDate) ? Date.parse(loanDetailBean.cancellationDate) : null;
                          //LCPS-953 Added by Keerthana
                        autoUpdateOpportunity.CRM_Due_Date__c =  String.isNotBlank(loanDetailBean.nextEmiDate) ? Date.parse(convertCustomDateString(loanDetailBean.nextEmiDate)): null ;
                        if('A'==loanDetailBean.loanStatus){
                            autoUpdateOpportunity.CRM_Loan_Status__c = CRM_Constants.VAR_LOAN_STATUS_ACTIVE;
                        }
                        else if('C'==loanDetailBean.loanStatus){
                            autoUpdateOpportunity.CRM_Loan_Status__c = CRM_Constants.VAR_LOAN_STATUS_CLOSED;
                        }else if('X'==loanDetailBean.loanStatus){
                            autoUpdateOpportunity.CRM_Loan_Status__c = 'CANCEL';
                        }
                        system.debug('autoUpdateOpportunity==============>'+autoUpdateOpportunity);
                        System.debug('LoanCallout | calling APR | EMI: ' + oppRecord.CRM_EMI_Amount__c + ' | Tenure: ' + oppRecord.CRM_Net_Tenure__c + ' | Disbursal: ' + oppRecord.CRM_Disbursal_Amount__c);
                       // autoUpdateOpportunity.CRM_APR__c = CRM_CalloutUtil.sendAPRRequest(oppRecord);
                        Decimal apr = CRM_CalloutUtil.sendAPRRequest(oppRecord);
if (apr != null) {
    autoUpdateOpportunity.CRM_APR__c = apr;
}
                        System.debug('LoanCallout | APR received: ' + autoUpdateOpportunity.CRM_APR__c);
                        Update autoUpdateOpportunity;
                    }
                    //Added by Akash ends for loan details API

                    while (parser != null && parser.nextToken() != null) {
                        parser.nextValue();
                        string tokenText = parser.getCurrentName();
                        Boolean isNullValue = parser.getCurrentToken() == JSONToken.VALUE_NULL;
                        String text = isNullValue ? null : parser.getText();
                        System.debug('LoanCallout | parse | key: ' + tokenText + ' | isNull: ' + isNullValue + ' | value: ' + text);
                        if (System.Label.CRM_Loan_Detail_Bean == tokenText && !isNullValue) {
                            isLoanDetailBean = true;
                        }
                      
                        if (tokenText != null && tokenText.equals(System.Label.CRM_Charge_Amount)) {
                            chargeAmount = text;
                        }
                        if (apiType.equals(System.Label.CRM_Charge_Info) && tokenText != null && tokenText.equals(System.Label.CRM_Charge_Code) && mapFldMapping.containsKey(tokenText) && text != null) {
                            CRM_Field_mapping__mdt objFldMapping = mapFldMapping.get('TWL_UC_' + text);
                            if (objFldMapping == null) continue;
                            if (text  == CRM_Constants.VAR_52 || text  == CRM_Constants.VAR_100019 || text  == CRM_Constants.VAR_265 || text  == CRM_Constants.VAR_54) {
                                Integer totalVal  = String.isNotBlank(totalAmount)? Integer.valueOf(totalAmount) : 0;
                                Integer chargeVal = String.isNotBlank(chargeAmount) ? Integer.valueOf(chargeAmount) : 0;
                                totalAmount = String.valueOf(totalVal + chargeVal);
                            }
                            lstLoanDetailWrp.set(Integer.valueOf(objFldMapping.CRM_Order__c), new LoanDetailWrapper(objFldMapping.MasterLabel, chargeAmount, true, objFldMapping.CRM_UI_Labels__c));
                        }
                        if (tokenText != null && mapFldMapping.containsKey(tokenText)) {
                            CRM_Field_mapping__mdt objFldMapping = mapFldMapping.get(tokenText);
                            string tmpFldLabel = objFldMapping.CRM_Is_Label__c ? objFldMapping.MasterLabel : (fieldMap.get(objFldMapping.MasterLabel) != null ? fieldMap.get(objFldMapping.MasterLabel).getDescribe().getLabel() : objFldMapping.MasterLabel);
                            string tmpFldValue = text;
                            if (System.Label.CRM_Loanstatus == tmpFldLabel) {
                            /*    if ('A' == tmpFldValue) {
                                    tmpFldValue = CRM_Constants.VAR_LOAN_STATUS_ACTIVE;
                                } else if ('C' == tmpFldValue) {
                                    tmpFldValue = CRM_Constants.VAR_LOAN_STATUS_CLOSED;
                                }
                                if ('X' == tmpFldValue) {
                                    tmpFldValue = CRM_Constants.VAR_LOAN_STATUS_CANCELLED;
                                }          
                              */
                            }   
                            //check if auto updated column is true                        
                            if (objFldMapping.CRM_AutoUpdated__c) {
                                Schema.DisplayType fielddataType = (objFldMapping.CRM_FieldNameAPI__c != null && fieldMap.get(objFldMapping.CRM_FieldNameAPI__c) != null) ? fieldMap.get(objFldMapping.CRM_FieldNameAPI__c).getDescribe().getType() : null;
                                Object recCurVal = null;
                                Object apiValue = null;
                             /*
                                 if (!String.isEmpty(tmpFldValue)) {
                                    if (fielddataType == Schema.DisplayType.Date) {
                                        apiValue = (Object) Date.parse(tmpFldValue);
                                    } else if (fielddataType == Schema.DisplayType.DATETIME) {
                                        apiValue = Datetime.parse(tmpFldValue);
                                    } else {
                                        apiValue = tmpFldValue;
                                    }
                                }
                              */  
                                if (String.isEmpty(tmpFldValue) && objFldMapping.CRM_FieldNameAPI__c == 'CRM_NOCHoldReason__c') {
                                    apiValue = '';
                                }
                                if (objFldMapping.CRM_FieldNameAPI__c == 'CRM_NOCOnHold__c') {
                                    if (tmpFldValue == 'Y') {
                                        apiValue = true;
                                    } else {
                                        apiValue = false;
                                    }
                                }
                                
                                recCurVal = objFldMapping.CRM_FieldNameAPI__c != null ? oppRecord.get(objFldMapping.CRM_FieldNameAPI__c) : null;
                                if (apiValue != null && apiValue != recCurVal) {
                                    autoUpdateRequired = true;
                                    autoUpdateOpportunity.put(objFldMapping.CRM_FieldNameAPI__c, apiValue);
                                }
                            }
                            
                            if (System.Label.CRM_State == tmpFldLabel) {
                                if (isLoanDetailBean) {
                                    lstLoanDetailWrp.set(Integer.valueOf(objFldMapping.CRM_Order__c), new LoanDetailWrapper(tmpFldLabel, tmpFldValue, objFldMapping.CRM_Is_Label__c, objFldMapping.CRM_UI_Labels__c));
                                    isLoanDetailBean = false;
                                }
                            } else {
                                lstLoanDetailWrp.set(Integer.valueOf(objFldMapping.CRM_Order__c), new LoanDetailWrapper(tmpFldLabel, tmpFldValue, objFldMapping.CRM_Is_Label__c, objFldMapping.CRM_UI_Labels__c));
                            }
                            isCollateralBean = false;
                        }
                    }
                    
                    System.debug('LoanCallout | parse loop finished | chargesBean size: ' + (chargeResponse?.chargesBean != null ? String.valueOf(chargeResponse.chargesBean.size()) : 'null'));
                    if (chargeResponse != null && chargeResponse.chargesBean != null && !chargeResponse.chargesBean.isEmpty())
                    {
                       for(CRM_ChargesBean chargeBean : chargeResponse.chargesBean)
                       {
                           if(chargeBean != null && !string.isEmpty(chargeBean.chargeDescription)){
                           lstLoanDetailWrp.add(new LoanDetailWrapper(chargeBean.chargeDescription, chargeBean.chargeAmount, true, ''));
                           System.debug('LoanCallout | charge added: ' + chargeBean.chargeDescription + ' = ' + chargeBean.chargeAmount);
                           }                           
                       }
                    }
                    //Add record for total amount in case of Charge Info API
                    if (apiType.equals(System.Label.CRM_Charge_Info)) {
                     //  lstLoanDetailWrp.set(lstFldMapping.size() - 1, new LoanDetailWrapper(System.Label.CRM_Total, totalAmount, true, System.Label.CRM_Add_Total));
                    }
                   
                }
                if (lstLoanDetailWrp.size() > 0 && Math.mod(lstLoanDetailWrp.size(), 2) != 0) {
                //   lstLoanDetailWrp.set(lstLoanDetailWrp.size() - 1, new LoanDetailWrapper('', '', false, ''));
                }
                
                if (autoUpdateRequired) {
                  /*  try {
                        update autoUpdateOpportunity;
                        returnLoanData.isUpdatedmsg = true;
                    } catch (exception e) {
                        System.debug('In  catch autoUpdateOpportunity exception:' + e);
                    }
*/
                }
           
                DateTime dt = DateTime.now();
                String datevalue = dt.format('dd-MM-YYYY h:mm:ss a');
                lstLoanDetailWrp.add(new LoanDetailWrapper(CRM_Constants.VAR_MODIFIED_DATE,datevalue, true,''));
                system.debug('before lstwrapper=====>'+lstLoanDetailWrp);

                /*Added by Akash for LCPS-151 */
                if(lstLoanDetailWrp!=null){
                    system.debug('size of : '+lstLoanDetailWrp.size());
                    system.debug('list is : '+lstLoanDetailWrp);
                    //assignCurrencyBoolean(lstLoanDetailWrp);
                }
                /*Ended by Akash for LCPS-151 */

                system.debug('after lstwrapper=====>'+lstLoanDetailWrp);
                returnLoanData.lstwrapper = lstLoanDetailWrp;
                returnLoanData.Error = hasErrorOccured;
                returnLoanData.ErrorMessage = errorMessage;  
                system.debug('currentdate***'+datevalue);
                system.debug('dt***'+dt);
                system.debug('list***** '+lstLoanDetailWrp);
                hasCallOutFailed = hasErrorOccured;//Added by Akash for LCPS-151
                if(returnLoanData.lstwrapper != null && returnLoanData.lstwrapper.size()>0){   
                    String saveResponse = System.JSON.serialize(returnLoanData.lstwrapper);
                    String saveLoanData = saveLoanData(saveResponse,loanId,op,dt);
                }
                system.debug('***returnLoanData'+returnLoanData.lstwrapper);

            } catch (Exception e) {
                System.debug('In  catch  exception:' + e);
                System.debug('LoanCallout | exception type: ' + e.getTypeName() + ' | message: ' + e.getMessage() + ' | line: ' + e.getLineNumber());
                System.debug('LoanCallout | stack trace: ' + e.getStackTraceString());
            } 
        }
        return returnLoanData;
    } 
    
    
    public static String saveLoanData(String loanResponse,String loanId,List<Opportunity> op,DateTime dt){        
        if(op.size() >0){            
            op[0].CRM_Charge_Api_Response__c = loanResponse;
            if(!hasCallOutFailed)//Added by Akash for LCPS-151
                op[0].CRM_Charge_Last_Modified_Date__c = dt;
            update op[0];  
        }
        return '';
    }
    @AuraEnabled
    public static String getLastLoanData(String loanId){
        
        List<Opportunity> op = [SELECT Id, CRM_Charge_Api_Response__c FROM Opportunity WHERE Id= :loanId];
        if(op.size()>0 && !String.isEmpty(op[0].CRM_Charge_Api_Response__c)){
            return op[0].CRM_Charge_Api_Response__c;  
        }
        return null;
    }
  
    public class CRM_ChargeResponse{
        public CRM_ChargesBean[] chargesBean;   
        public CRM_LoanDetailBean loanDetailBean;// Added by Akash for Loan Detail api change
    }

    // Added by Akash starts
    public class CRM_LoanDetailBean {
        public String npaStage;
        public String dpd;
        public String overdueAmountEMI;
        public String overdueAmountLPP;
        public String overdueAmountBCC;
        public String overdueAmountOthers;
        public String loanStatus;
        public String netMaturityDate;
        public String cancellationDate;
        public String closureDate;
        public string nextEmiDate;  //LCPS-953 Added by Keerthana
    }
    // Added by Akash ends

    
    public class CRM_ChargesBean {
        public String chargeDescription;    //
        public String chargeAmount; //
        public String chargeType;   //
    }
    
    
    /*
Purpose: Wrapper class used to store information which will shown on the UI
*/
    public class LoanDetailWrapper {
        @AuraEnabled
        public string fldLabel;
        @AuraEnabled
        public string fldValue;
        @AuraEnabled
        public boolean isLabel;
        @AuraEnabled
        public string faceValue;
        
        public LoanDetailWrapper(){}
        
        public LoanDetailWrapper(string fldLabel, string fldValue, Boolean isLabel, string faceValue) {
            this.fldLabel = fldLabel;
            this.fldValue = fldValue;
            this.isLabel = isLabel;
            this.faceValue = faceValue;
        }
    }
    
    /*
Method Name         :   getChargeDetails
Created By          :   Birlasoft(Manjeet)
Creation date       :   27/03/2023
Description         :   This method is used to get ChargeDetails and pass it to the lightning component
Change details      :
*/    
    @AuraEnabled
    public static CRM_LoanData getChargeDetails(String loanId, String appId, String apiType) {
        return CRM_LoanDetailController.LoanCallout(loanId, appId, apiType);
    }
    
    /*
Method Name         :   saveLog
Created By          :   Birlasoft(Manjeet)
Creation date       :   24/05/2023
Description         :   This method is used to insert logger record in case of API Failure.
Change details      :
*/    
    public static void saveLog(HttpResponse response, string recId, CRM_WebService__mdt EmiDetails ){
        CRM_LoggerUtil.CRM_ApiParameterModel obj = new CRM_LoggerUtil.CRM_ApiParameterModel();
        obj.response = response;
        obj.apiDetails = EmiDetails;
        String objectName = Id.valueOf(recId).getSObjectType().getDescribe().getName();
        if(objectName == CRM_Constants.VAR_OPPORTUNITY)
            obj.loanId = recId;
        if(objectName == CRM_Constants.VAR_CAPCASE)
            obj.caseId = recId;
        CRM_LoggerUtil.apiIntegrationLog(obj, true);
        
    }
     //LCPS-953 Added by Keerthana
    public static String convertCustomDateString(String inputDate) {
        if (String.isBlank(inputDate)) return '';
         if (inputDate.contains('/') && inputDate.split('/').size() == 3) {
        return inputDate;
    }
        
        
        Map<String, String> monthMap = new Map<String, String>{
            'JAN' => '01', 'FEB' => '02', 'MAR' => '03', 'APR' => '04',
            'MAY' => '05', 'JUN' => '06', 'JUL' => '07', 'AUG' => '08',
            'SEP' => '09', 'OCT' => '10', 'NOV' => '11', 'DEC' => '12'
        };
        
        List<String> parts = inputDate.split('-');
        if (parts.size() != 3) return '';
        
        String day = parts[0];
        String month = monthMap.get(parts[1].toUpperCase());
        String year = parts[2];
      
        Integer yr = Integer.valueOf(year);
        if (yr < 50) {
            year = '20' + year;
        } 
        
        return day + '/' + month + '/' + year;
    }
    //LCPS-1017 Start
    public class LoanAPRRequestWrapper {
        @InvocableVariable(required=true)
        public Id caseId;
    }
    
    
    @InvocableMethod(label='Get APR Value')
    public static void getAprValue(List<LoanAPRRequestWrapper> requests) {
        //processLoanAPR(requests[0].caseId);
        for (LoanAPRRequestWrapper req : requests) {
    		processLoanAPR(req.caseId);
		}
    }
    
    @future(callout=true)
    public static void processLoanAPR(Id caseId) {
        try {
            String loanId;
            String appId = '';
            String apiType = System.Label.CRM_Charge_Info;
            Case cas = [SELECT Id,caseNumber,CRM_App_Id__c,AccountId,CRM_Query_Descriptions__c,CRM_Sub_Query_Descriptions__c,CRM_Mode_Of_Delivery__c,RecordType.Name,Origin,CreatedDate from Case where Id =: caseId];
            Opportunity loan = [SELECT Id, CRM_APR__c, CRM_Disbursal_Amount__c,CRM_EMI_Amount__c, CRM_Net_Tenure__c,CRM_Due_Date__c FROM Opportunity WHERE Id = :cas.CRM_App_Id__c LIMIT 1];
                if(loan != null && loan.CRM_APR__c == null && cas.CRM_Sub_Query_Descriptions__c == CRM_Constants.VAR_DOC_TYPE_STATEMENTOFACCOUNT) {
                Decimal aprValue = CRM_CalloutUtil.sendAPRRequest(loan);
                loan.CRM_APR__c = aprValue;
                update loan;
            }
            Date oldDueDate;
            if(loan != null && loan.CRM_Due_Date__c != null && loan.CRM_Due_Date__c < cas.CreatedDate && cas.CRM_Sub_Query_Descriptions__c == CRM_Constants.VAR_DOC_TYPE_FORECLOSURE){
                oldDueDate = loan.CRM_Due_Date__c;
                    loanId = loan.Id;
                    CRM_LoanDetailController.LoanCallout(loanId, appId, apiType);
                
                }
            Opportunity updatedloan = [SELECT Id, CRM_APR__c, CRM_Disbursal_Amount__c,CRM_EMI_Amount__c, CRM_Net_Tenure__c,CRM_Due_Date__c FROM Opportunity WHERE Id = :cas.CRM_App_Id__c LIMIT 1];
                if(loan != null && (loan.CRM_APR__c != null && cas.CRM_Sub_Query_Descriptions__c == CRM_Constants.VAR_DOC_TYPE_STATEMENTOFACCOUNT) || 
                   (loan.CRM_Due_Date__c != null && oldDueDate != updatedLoan.CRM_Due_Date__c && cas.CRM_Sub_Query_Descriptions__c == CRM_Constants.VAR_DOC_TYPE_FORECLOSURE)){
                   Case_Flow_Manager__mdt  caseMetadata = [SELECT Id,CRM_Query_Descriptions__c, CRM_Sub_Query_Description__c, CRM_Customer_Type__c,CRM_Task_Creation__c 
                                                          FROM Case_Flow_Manager__mdt WHERE CRM_Query_Descriptions__c =: cas.CRM_Query_Descriptions__c and CRM_Sub_Query_Description__c =: cas.CRM_Sub_Query_Descriptions__c
                                                      AND CRM_Customer_Type__c =: CRM_Constants.VAR_RETAIL_VALUE AND CRM_Task_Creation__c = true]; 
                    Department_Task_Details__mdt taskMetadata = [SELECT Id,Label,CRM_Activity_Name__c, CRM_Department_Queue_Name__c, CRM_Task_Type__c, CRM_Case_Flow_Manager__c  
                       FROM Department_Task_Details__mdt WHERE CRM_Case_Flow_Manager__c =: caseMetadata.Id and CRM_Task_Type__c =: CRM_GenerateDoc_Constants.VAR_AUTO];
                    //Group queuedetails = [select Id,Name, Type  from Group where Name =: taskMetadata.CRM_Department_Queue_Name__c];
                    //System.debug('queuedetails====>' + queuedetails);
                Departmental_Task__c soaTask = new Departmental_Task__c();
                    soaTask.Name = taskMetadata.Label;
                soaTask.CRM_CaseId__c = cas.Id;
                soaTask.CRM_AccountId__c = cas.AccountId;
                    soaTask.CRM_Department_Activity__c = taskMetadata.CRM_Activity_Name__c;
                soaTask.CRM_Loan_Opportunity__c = loan.Id;
                soaTask.CRM_Department_Action_On_Activity__c = cas.CRM_Sub_Query_Descriptions__c;
                soaTask.CRM_Mode_Of_Delivery__c =cas.CRM_Mode_Of_Delivery__c;
                Insert soaTask;
            }
        } catch(Exception error) {
             System.debug('In  catch  exception:' + error);
            String errorMsg = CRM_Constants.VAR_ERROR_DESCRIPTION + '::' + error.getMessage() + '-' + CRM_Constants.VAR_LINE_NO_BREAK + '::' + error.getLineNumber();
            	Map<String, Object> fieldsToInsertIntLog = new Map<String, Object>{
                CRM_Constants.VAR_CRM_FLOW_NAME   => 'APR Issue/No Task Creation',
                    CRM_Constants.VAR_CRM_DESCRITPION   => errorMsg
                    };
                        if (String.isNotBlank(caseId)) {
                            fieldsToInsertIntLog.put(CRM_Constants.VAR_CRM_CASE,caseId);
                        }
            CRM_CalloutUtil.logIntegrationError(fieldsToInsertIntLog);
        }
    }
      
    /*****************************************************
    * Method Name:  getWaiverDetails
    * Author     :  Khuldeep P
    * Description:  Fetches settlement waiver details from middleware API for Opportunity record page.
    *               Chains getMiddlewareAccessToken() + waiver details callout in one transaction.
    * Created Date: 11/08/2026
    * Related Component : crm_WaiverDetails
    * Test class : CRM_LoanDetailController_Test.testGetWaiverDetails
    *****************************************************/
    @AuraEnabled
    public static List<WaiverFieldWrapper> getWaiverDetails(Id recordId) {
        try {
            Opportunity opp = [
                SELECT CRM_LMS_ApplicationId__c
                FROM Opportunity
                WHERE Id = :recordId
                LIMIT 1
            ];

            if (String.isBlank(opp.CRM_LMS_ApplicationId__c)) {
                throw new AuraHandledException('Agreement ID (CRM_LMS_ApplicationId__c) is blank on this Opportunity.');
            }

            String agreementId = opp.CRM_LMS_ApplicationId__c;

            // First callout: get OAuth2 Bearer token (no DML on success path)
            String accessToken = CRM_CalloutUtil.getMiddlewareAccessToken();
            if (String.isBlank(accessToken)) {
                throw new AuraHandledException('Failed to retrieve middleware access token. Check CRM_Middleware_Access_Token_API metadata.');
            }

            // Second callout: settlement waiver details API
            CRM_WebService__mdt apiConfig = CRM_WebService__mdt.getInstance('CRM_WaiverDetails');
            if (apiConfig == null) {
                throw new AuraHandledException('CRM_WaiverDetails custom metadata record not found.');
            }

            HttpRequest req = new HttpRequest();
            req.setEndpoint(apiConfig.CRM_ServiceEndPoint__c + '?agreementId=' + EncodingUtil.urlEncode(agreementId, 'UTF-8'));
            req.setMethod('GET');
            req.setHeader('Content-Type', 'application/json');
            req.setHeader('Authorization', 'Bearer ' + accessToken);
            req.setTimeout(120000);

            Http http = new Http();
            HttpResponse res = http.send(req);

            System.debug('Waiver Details Response Status: ' + res.getStatusCode());
            System.debug('Waiver Details Response Body: ' + res.getBody());

            if (res.getStatusCode() < 200 || res.getStatusCode() > 204) {
                throw new AuraHandledException('Waiver API error: ' + res.getStatusCode() + ' - ' + res.getBody());
            }

            Map<String, Object> responseMap = (Map<String, Object>) JSON.deserializeUntyped(res.getBody());
            List<Object> waiverDetailsList = (List<Object>) responseMap.get('waiverDetails');

            if (waiverDetailsList == null || waiverDetailsList.isEmpty()) {
                return new List<WaiverFieldWrapper>();
            }

            Map<String, Object> details = (Map<String, Object>) waiverDetailsList[0];

            List<WaiverFieldWrapper> result = new List<WaiverFieldWrapper>();
            result.add(new WaiverFieldWrapper('Pre-Payment Penalty',     getWaiverDecimal(details, 'PREPAYPENALTY_WAIVE_OFF')));
            result.add(new WaiverFieldWrapper('Interest On Termination', getWaiverDecimal(details, 'CUR_MONTH_INTEREST_WAIVE_OFF')));
            result.add(new WaiverFieldWrapper('Overdue',                 getWaiverDecimal(details, 'LPP_WAIVE_OFF')));
            result.add(new WaiverFieldWrapper('Cheque Bouncing',         getWaiverDecimal(details, 'BOUNCE_WAIVE_OFF')));
            result.add(new WaiverFieldWrapper('Balance Principal',       getWaiverDecimal(details, 'BAL_PRIN_WAIVE_OFF')));
            result.add(new WaiverFieldWrapper('Installment Principal',   getWaiverDecimal(details, 'INS_PRIN_WAIVE_OFF')));
            result.add(new WaiverFieldWrapper('Installment Interest',    getWaiverDecimal(details, 'INS_INTEREST_WAIVE_OFF')));
            result.add(new WaiverFieldWrapper('Others',                  getWaiverDecimal(details, 'OTHERS_WAIVE_OFF')));
            result.add(new WaiverFieldWrapper('Total Waive Off',         getWaiverDecimal(details, 'TOTAL_WAIVE_OFF')));

            return result;

        } catch (AuraHandledException e) {
            throw e;
        } catch (Exception e) {
            System.debug('CRM_LoanDetailController.getWaiverDetails error: ' + e.getMessage() + ' | Line: ' + e.getLineNumber());
            throw new AuraHandledException(e.getMessage());
        }
    }

    private static Decimal getWaiverDecimal(Map<String, Object> details, String key) {
        Object val = details.get(key);
        if (val == null) return 0;
        try {
            return Decimal.valueOf(String.valueOf(val));
        } catch (Exception e) {
            return 0;
        }
    }

    public class WaiverFieldWrapper {
        @AuraEnabled public String fldLabel;
        @AuraEnabled public String fldValue;

        public WaiverFieldWrapper(String label, Decimal value) {
            this.fldLabel = label;
            this.fldValue = String.valueOf(value);
        }
    }
    
    
}
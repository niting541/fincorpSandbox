public without sharing class CRM_Email_Verification {
    
    @AuraEnabled
    public static UpdateResponse updateRecord(String recordId) {
        UpdateResponse response = new UpdateResponse();
        try {
            if(recordId != null ){
                Case caseToUpdate = [SELECT Id, CreatedDate, CRM_Email_Verifed__c,CRM_Case_Action__c
                                     FROM Case WHERE Id = :recordId LIMIT 1];
                if (caseToUpdate != null) {
                    DateTime now = DateTime.now();
                    DateTime recordCreationTime = caseToUpdate.CreatedDate;
                    Integer millisecondsInMinute = Integer.valueOf(Label.CRM_Milliseconds_In_Minute);
                    Integer thresholdMinutes = Integer.valueOf(Label.CRM_Threshold_Minutes);
                    Integer minutesDifference = (Integer)(now.getTime() - recordCreationTime.getTime()) / millisecondsInMinute;
                    if (minutesDifference > thresholdMinutes) { 
                        response.message = Label.CRM_Link_has_Expired_for_Email_Verification;
                        response.isSuccess = false;
                    } else if(minutesDifference < thresholdMinutes && caseToUpdate.CRM_Email_Verifed__c == false) {
                        string id = caseToUpdate.id;
                        string result = regenerateOTP(id);  
                        response.isSuccess = true;
                        response.message = result;
                    } else if(minutesDifference < thresholdMinutes && caseToUpdate.CRM_Email_Verifed__c == true){
                        response.message = Label.CRM_Link_Is_Already_Verified;
                        response.isSuccess = false;
                    }
                } else {
                    response.message = Label.CRM_Error_Message_for_Verification;
                    response.isSuccess = false;
                }
            }
        } catch(Exception e) {
            response.message = CRM_Constants.VAR_ERROROCCURED + e.getMessage();
            response.isSuccess = false;
        }
        
        return response;
    }
    
    @AuraEnabled
    public static String verifyOTP(String recId, String otpValue){
        try{
            if(String.isNotBlank(recId) && String.isNotBlank(otpValue)){
                //LCPS-997 OTP for Rekyc start
                if(String.isNotBlank(recId) && recId.startsWith(CRM_GenerateDoc_Constants.VAR_ACCOUNTID_001)){
                    system.debug('Here in acclist');
                    List<Account> accountList = [Select id,CRM_Re_Kyc_Verification_OTP__c FROM Account WHERE Id =: recId LIMIT 1];
                    if (accountList.size() > 0 && accountList[0].CRM_Re_Kyc_Verification_OTP__c == otpValue) { 
                        system.debug('OTP is==>'+accountList[0].CRM_Re_Kyc_Verification_OTP__c);  
                        system.debug('Match'); 
                        return Label.CRM_Match;
                    } else { 
                        system.debug('Not Match'); 
                        return Label.CRM_NotMatch;
                    } 
                }
                //LCPS-997 OTP for Rekyc END
                else{
                    system.debug('Here in Case');
                    List<Case> caseList =[Select ID,CRM_Email_Verification_OTP__c,CRM_Case_Action__c FROM Case WHERE Id =: recId AND CRM_Email_Verification_OTP__c =: otpValue LIMIT 1];
                    if (caseList.size() > 0) {
                        Case cas = new Case();
                        cas.Id = caseList[0].Id;
                        cas.CRM_Email_Verifed__c = true;
                        cas.Status = CRM_Constants.VAR_CASE_STATUS_WORKING;
                        cas.CRM_Case_Action__c= CRM_Constants.VAR_CASE_ACTION_CREATE_TASK;
                        update cas;
                        
                        return Label.CRM_Match;
                        
                    } else {
                        return Label.CRM_NotMatch;
                    } 
                }
            }
            return Label.CRM_Please_Enter_The_Otp;
        }
        catch(Exception ex){
         string accountId ;
        if (String.isNotBlank(recId)) {
                     accountId =   ' - AccountId :: ' +recId;
                  }
            String errorMsg = CRM_Constants.VAR_ERROR_DESCRIPTION + '::' + ex.getMessage() + '-' + CRM_Constants.VAR_LINE_NO_BREAK + '::' + ex.getLineNumber() + accountId;
           Map<String, Object> fieldsToInsertIntLog = new Map<String, Object>{
                CRM_Constants.VAR_CRM_FLOW_NAME   => CRM_Constants.VAR_VerifyOTP_Logs,
                    CRM_Constants.VAR_CRM_DESCRITPION   => errorMsg
                    };
            CRM_CalloutUtil.logIntegrationError(fieldsToInsertIntLog);
            return null;
        }
    }
    
    @AuraEnabled
    public static String regenerateOTP(String recId){
          system.debug('Here--> '+recId);
        try{
            String generateOTP = generateOTP();
            //LCPS-997 OTP for Rekyc start
            if(String.isNotBlank(recId) && recId.startsWith(CRM_GenerateDoc_Constants.VAR_ACCOUNTID_001)){	
                system.debug('Here in acclist in regenerate');
                List<Account> accountList = [Select id,CRM_Re_Kyc_Verification_OTP__c,Phone from account where Id =: recId ];
                if (accountList.size() > 0 && accountList[0].Phone != null){
                    system.debug('OTP is==>'+generateOTP); 
                    Account acc = new Account();
                    acc.Id = accountList[0].Id;
                    acc.CRM_Re_Kyc_Verification_OTP__c = generateOTP;
                    update acc;
                    
                    tdc_tsw__Message_Template__c smsTsw = [SELECT Id,Name,tdc_tsw__SMSBodyNew__c from tdc_tsw__Message_Template__c Where Name =: CRM_GenerateDoc_Constants.VAR_OTP_FOR_RE_KYC_PROCESS Limit 1]; 
                    system.debug('smsTswfdv--> '+smsTsw);
                    
                    Map<String, Object> params = new Map<String, Object>();
                    params.put(CRM_Constants.VAR_REC_ID,accountList[0].Id);
                    params.put('templateid', smsTsw.Id);
                    params.put('phoneapi', accountList[0].Phone);  
                    
                    tdc_tsw.GlobalSMSSender.sendSmsAndReturnHistory(params);
                    tdc_tsw.GlobalSMSSender.insertSmsHistory(null);
                   /* tdc_tsw__Scheduled_Sms__c sms = new tdc_tsw__Scheduled_Sms__c();
                    system.debug('smsTswfdv123--> '+smsTsw);
                    sms.Name = accountList[0].Id;
                    sms.tdc_tsw__Channel__c = CRM_Constants.VAR_SMS;
                    sms.tdc_tsw__Phone_Api__c = accountList[0].Phone;
                    sms.tdc_tsw__account__c = accountList[0].Id;
                    sms.tdc_tsw__Related_Object_Id__c = accountList[0].Id;
                    sms.tdc_tsw__SMS_Template__c = smsTsw.Id;
                    sms.tdc_tsw__Sender_Number__c = CRM_Constants.VAR_SMS_SENDER_NUMBER;
                    system.debug('Here2');
                    insert sms;*/
                    system.debug('Label.CRM_Otp_Is_Sent');
                    return Label.CRM_Otp_Is_Sent;
                    
                }
                else{
                    return Label.CRM_Otp_Is_NOT_Sent;
                }
            }
            //LCPS-997 OTP for Rekyc END
            else{
                List<Case> caseList =[Select Id,CreatedDate, CRM_Email_Verifed__c,CRM_Case_Action__c,CRM_Email_Verification_OTP__c,CRM_Call_Back_No__c FROM Case WHERE Id =: recId  LIMIT 1];
                if (caseList.size() > 0 && caseList[0].CRM_Call_Back_No__c != null){
                    Case cas = new Case();
                    cas.Id = caseList[0].Id;
                    cas.CRM_Email_Verification_OTP__c = generateOTP;
                    update cas;
                    
                    tdc_tsw__Message_Template__c smsTsw = [SELECT Id,Name from tdc_tsw__Message_Template__c Where Name = :Label.CRM_OTP_For_Email_Verification_Process_SMS_Template Limit 1]; 
                    tdc_tsw__Scheduled_Sms__c sms = new tdc_tsw__Scheduled_Sms__c();
                    sms.Name = caseList[0].Id;
                    sms.tdc_tsw__Channel__c = 'SMS';
                    sms.tdc_tsw__Phone_Api__c = caseList[0].CRM_Call_Back_No__c;
                    sms.tdc_tsw__Related_Object_Id__c = caseList[0].Id;
                    sms.tdc_tsw__SMS_Template__c = smsTsw.Id;
                    sms.tdc_tsw__Sender_Number__c = 'HEROCS';
                    insert sms;
                    
                    return Label.CRM_Otp_Is_Sent;
                    
                }
                else{
                    return Label.CRM_Otp_Is_NOT_Sent;
                }
            }
            
        }
        catch(Exception ex){
         string accountId ;
        if (String.isNotBlank(recId)) {
                     accountId =   ' - AccountId :: ' +recId;
                  }
            String errorMsg = CRM_Constants.VAR_ERROR_DESCRIPTION + '::' + ex.getMessage() + '-' + CRM_Constants.VAR_LINE_NO_BREAK + '::' + ex.getLineNumber() + accountId;
           Map<String, Object> fieldsToInsertIntLog = new Map<String, Object>{
                CRM_Constants.VAR_CRM_FLOW_NAME   => CRM_Constants.VAR_REGENERATEOTP_Logs,
                    CRM_Constants.VAR_CRM_DESCRITPION   => errorMsg
                    };
            CRM_CalloutUtil.logIntegrationError(fieldsToInsertIntLog);
            return null;
        }
    }
    //created by pavan LCPS-1022
    @AuraEnabled
    public static String generateAndSendEmailOTP(String accId, String email) {
        try {
            if (String.isBlank(email)) {
                throw new AuraHandledException(CRM_GenerateDoc_Constants.ERR_EMAIL_REQ);
            }
            String emailOtp = generateOTP();
            system.debug('emailOtp==>'+emailOtp);
            List<Account> accountList = [SELECT Id,Suffix,Site,PersonEmail FROM Account WHERE Id = :accId];
            if (accountList.size() > 0){
                Account acc = new Account();
                acc.Id = accountList[0].Id;
                acc.Site = emailOtp;
                update acc; 
                system.debug('Account.Site===>'+acc.Site);
                EmailTemplate template = [SELECT Subject, Body FROM EmailTemplate WHERE DeveloperName =:CRM_GenerateDoc_Constants.EMAIL_TEMP_UNREGISTER LIMIT 1];
                system.debug('template===>'+template);
                String body = template.Body;                
                if (body != null) {
                    body = body.replace('{!Account.Site}', emailOtp);
                }
                 CRM_SendEmailThroughAlert.sendEmailAndLog(email, template, body, accountList[0].Id);
                system.debug('Email Message Sent');
                return Label.CRM_Otp_Is_Sent;
                
            }
            else{
                system.debug('OTP not sent');
                return Label.CRM_Otp_Is_NOT_Sent;
            }
            
        }
        
        catch(Exception ex){
         string accountId ;
        if (String.isNotBlank(accId)) {
                     accountId =   ' - AccountId :: ' +accId;
                  }
            String errorMsg = CRM_Constants.VAR_ERROR_DESCRIPTION + '::' + ex.getMessage() + '-' + CRM_Constants.VAR_LINE_NO_BREAK + '::' + ex.getLineNumber() + accountId;
           Map<String, Object> fieldsToInsertIntLog = new Map<String, Object>{
                CRM_Constants.VAR_CRM_FLOW_NAME   => CRM_Constants.VAR_REGENERATEOTP_Logs,
                    CRM_Constants.VAR_CRM_DESCRITPION   => errorMsg
                    };
            CRM_CalloutUtil.logIntegrationError(fieldsToInsertIntLog);
            return null;
        }
    }
    //created by pavan LCPS-1022
    @AuraEnabled
    public static String verifyEmailOTP(String accId, String otpValue) {
        try {
            if(String.isNotBlank(accId) && String.isNotBlank(otpValue)){
                List<Account> accountList  = [SELECT Suffix,Site FROM Account WHERE Id = :accId LIMIT 1];
                
                if (!accountList.isEmpty()) {
                    String storedOtp = String.isNotBlank(accountList[0].Site)  ? accountList[0].Site.trim()  : '';    
                    String enteredOtp = otpValue.trim();
                    if (storedOtp.equalsIgnoreCase(enteredOtp)) {
                        System.debug('Stored OTP: ' + storedOtp);
                        System.debug('Entered OTP: ' + enteredOtp);
                        return Label.CRM_Match;
                    } else {
                        return Label.CRM_NotMatch;
                    }
                }
                
            }
            return Label.CRM_Please_Enter_The_Otp;
            
            
            
        } 
     catch(Exception ex){
         string accountId ;
        if (String.isNotBlank(accId)) {
                     accountId =   ' - AccountId :: ' +accId;
                  }
        String errorMsg = CRM_Constants.VAR_ERROR_DESCRIPTION + '::' + ex.getMessage() + '-' + CRM_Constants.VAR_LINE_NO_BREAK + '::' + ex.getLineNumber()  + accountId;
           Map<String, Object> fieldsToInsertIntLog = new Map<String, Object>{
                CRM_Constants.VAR_CRM_FLOW_NAME   => CRM_Constants.VAR_VerifyOTP_Logs,
                    CRM_Constants.VAR_CRM_DESCRITPION   => errorMsg
                    };
            CRM_CalloutUtil.logIntegrationError(fieldsToInsertIntLog);
        return null;
    }
}

public static String generateOTP() {
    
    return (String.valueof(Math.abs(Crypto.getRandomLong()))).substring(0, 6);
    
}		

public class UpdateResponse {
    @AuraEnabled public String message;
    @AuraEnabled public Boolean isSuccess;
}
}
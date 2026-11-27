public without sharing class CRM_Contact_Updation_OTP_Controller {
    
    @AuraEnabled
    public static String verifyOTP(String recId, String otpValue){
        try{
        if(String.isNotBlank(recId) && String.isNotBlank(otpValue)){
            List<Case> caseList =[Select CRM_Contact_Number_Updation_OTP__c,CRM_Case_Action__c FROM Case WHERE Id =: recId AND CRM_Contact_Number_Updation_OTP__c =: otpValue LIMIT 1];
            if (caseList.size() > 0) {
                Case cas = new Case();
                cas.Id = caseList[0].Id;
                cas.CRM_OTP_Verified__c = true;
                cas.CRM_Case_Action__c= 'Create Task';
                update cas;
                return 'Match';
                
            } else {
                return 'NotMatch';
            } 
        }
        return  'Please Enter The Otp';
        }
        catch(Exception e){
            return null;
        }
    }
    
    @AuraEnabled
    public static String regenerateOTP(String recId){
        try{
        String generateOTP = generateOTP();
        List<Case> caseList =[Select Id,CRM_Contact_Number_Updation_OTP__c,CRM_New_Phone_Number_Of_Customer__c FROM Case WHERE Id =: recId AND CRM_Contact_Number_Updation_OTP__c!=null LIMIT 1];
        if (caseList.size() > 0){
            Case cas = new Case();
            cas.Id = caseList[0].Id;
			cas.CRM_Contact_Number_Updation_OTP__c=generateOTP;
            update cas;
            tdc_tsw__Message_Template__c smsTsw =[SELECT Id,Name from tdc_tsw__Message_Template__c Where Name = 'Re-Generate OTP for Contact Number Updation' Limit 1]; 
            tdc_tsw__Scheduled_Sms__c sms=new tdc_tsw__Scheduled_Sms__c();
            sms.Name=caseList[0].Id;
            sms.tdc_tsw__Channel__c='SMS';
            sms.tdc_tsw__Phone_Api__c=caseList[0].CRM_New_Phone_Number_Of_Customer__c;
            sms.tdc_tsw__Related_Object_Id__c=caseList[0].Id;
            sms.tdc_tsw__SMS_Template__c=smsTsw.Id;
            sms.tdc_tsw__Sender_Number__c='HEROCS';
            insert sms;
            
            return 'Otp Is Sent';
        }
        else{
            return 'Otp Is Not Sent';
        }
        }
        catch(Exception e){
            return null;
        }
    }
    
    public static String generateOTP() {
        system.debug('pavan' +(String.valueof(Math.abs(Crypto.getRandomLong()))).substring(0, 6));
        return (String.valueof(Math.abs(Crypto.getRandomLong()))).substring(0, 6);
        
    }
}
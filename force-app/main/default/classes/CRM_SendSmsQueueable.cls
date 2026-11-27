/*
Class Name    		:	CRM_SendSmsQueueable
Created By    		:	Birlasoft
Creation date 		:	24/04/2023
Description   		: 	This Class used for send Sms 
*/
public class CRM_SendSmsQueueable implements Queueable{
	
    public List<Departmental_Task__c> depTaskList ; 
    public CRM_SendSmsQueueable(List<Departmental_Task__c> depTaskList){
        this.depTaskList = depTaskList ;  
    }
    public void execute(QueueableContext context) {
        //String TemplateId =System.Label.CRM_DocSmsTemplateId;
        //lcps-756 start
        
        Set<String> templateNames = new Set<String>{
            System.Label.CRM_Balance_Confirmation_Letter_SMS_Template,
            System.Label.CRM_NOCREQUIRED_SMS_TEMPLATE  
        };
        
        Map<String, Id> smsTemplateMap = new Map<String, Id>();
        
        for(tdc_tsw__Message_Template__c temp : [
            SELECT Id, Name 
            FROM tdc_tsw__Message_Template__c 
            WHERE Name IN :templateNames
        ]){
            smsTemplateMap.put(temp.Name, temp.Id);
            system.debug('smsTemplateMap-->'+smsTemplateMap);
        }
        system.debug('smsTemplateMap1233-->'+smsTemplateMap);
        //lcps-756 end
         Map<String,String> docTemplateIdMap = new Map<String,String>{CRM_Constants.VAR_DOC_TYPE_WELCOME=>System.Label.CRM_WelcomeLetterSmsTemplateId,
                                                                 CRM_Constants.VAR_DOC_TYPE_CLOSURE => System.Label.CRM_ClosureLetterSmsTemplateId,
                                                                 CRM_Constants.VAR_DOC_TYPE_REPAYMENT => System.Label.CRM_RepaymentScheduleSmsTemplateId,
                                                                 CRM_Constants.VAR_DOC_TYPE_FORECLOSURE=> System.Label.CRM_ForeclosuretatementSmsTemplateId ,
             													 CRM_Constants.VAR_DOC_TYPE_STATEMENTOFACCOUNT=> System.Label.CRM_SOASmsTemplateId,
                                                                 CRM_Constants.VAR_DOC_TYPE_CANCEL => System.Label.CRM_CancellationLetterSmsTemplateId,
                                                                 CRM_GenerateDoc_Constants.VAR_DOC_TYPE_PROVISIONAL => System.Label.CRM_ProvisionalInterestCertificateSmsTemplateId,
                                                                 CRM_GenerateDoc_Constants.VAR_DOC_TYPE_FINAL => System.Label.CRM_FinalInterestCertificateSmsTemplateId,
             													 CRM_Constants.VAR_QUERY_DESCRIPTION_NOCREQUIRED => smsTemplateMap.get(System.Label.CRM_NOCREQUIRED_SMS_TEMPLATE),
                                                                 CRM_GenerateDoc_Constants.VAR_DOC_TYPE_BALANCECONFIRMATION => smsTemplateMap.get(System.Label.CRM_Balance_Confirmation_Letter_SMS_Template)};//lcps-756


        for(Departmental_Task__c depTask: depTaskList){
             system.debug('here inside the for-->');
            if(docTemplateIdMap.containsKey(depTask.CRM_CaseId__r.CRM_Sub_Query_Descriptions__c) && !depTask.CRM_CaseId__r.Origin?.equalsIgnoreCase(CRM_Constants.VAR_ORIGIN_WHTSAPP))
                system.debug('here inside the if-->');
           		 tdc_tsw.GlobalSMSSender.sendSmsWithPhoneAPiAndTemplateId(depTask.CRM_CaseId__r.CRM_Call_Back_No__c , docTemplateIdMap.get(depTask.CRM_CaseId__r.CRM_Sub_Query_Descriptions__c), depTask.CRM_CaseId__c);
        }
    }
}
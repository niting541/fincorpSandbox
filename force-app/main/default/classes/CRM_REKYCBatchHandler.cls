public with sharing class CRM_REKYCBatchHandler {

    public class EmailCountResult {
        public Integer bulkEmailsSent;

        public EmailCountResult(Integer b) {
            bulkEmailsSent   = b;
        }
    }

    /**
     * accountsWithKYC    : all accounts that should receive something
     * accToLoan          : AccountId -> Opportunity
     * remainingBulkCap   : how many bulk emails we are allowed to send (for whole batch)
     */
    public static EmailCountResult sendEmailsForReKYC(
        List<Account> accountsWithKYC,
        Map<Id, Opportunity> accToLoan,
        Integer remainingBulkCap
    ) {
        if (accountsWithKYC.isEmpty() || remainingBulkCap <= 0) {
            return new EmailCountResult(0);
        }

        List<Account> validAccounts = new List<Account>();
        for (Account acc : accountsWithKYC) {
            if (acc.PersonEmail != null && accToLoan.containsKey(acc.Id)) {
                validAccounts.add(acc);
            }
        }
        if (validAccounts.isEmpty()) {
            return new EmailCountResult(0);
        }

        List<Account> bulkEmailTargets   = new List<Account>();
        for (Account acc : validAccounts) {
            if (bulkEmailTargets.size() < remainingBulkCap) {
                bulkEmailTargets.add(acc);
            } else {
                break;
            }
        }

        Integer bulkSent   = 0;

        if (!bulkEmailTargets.isEmpty()) {
            bulkSent = sendAsMassEmails(bulkEmailTargets, accToLoan);
        }

        return new EmailCountResult(bulkSent);
    }

    private static Integer sendAsMassEmails(
        List<Account> accounts,
        Map<Id, Opportunity> accToLoan
    ) {
        if (accounts.isEmpty()) return 0;
        Integer sentCount = 0;

        OrgWideEmailAddress customerCareOWEA = [
            SELECT Id, DisplayName, Address 
            FROM OrgWideEmailAddress 
            WHERE Address = :System.Label.CRM_CustomerCare_OWEA 
            LIMIT 1
        ];

        EmailTemplate emailTemplate = [
            SELECT Id, HtmlValue, Name, Subject
            FROM EmailTemplate
            WHERE DeveloperName =: Label.CRM_Email_Template_For_ReKYC_Address_Update_Mass_Email
            LIMIT 1
        ];

        try {
            Messaging.reserveMassEmailCapacity(accounts.size());
        } catch (Exception e) {
            CRM_CalloutUtil.logIntegrationError(new Map<String, Object>{
                CRM_Constants.VAR_CRM_FLOW_NAME   => CRM_Constants.VAR_REKYC_BATCH_EMAIL_FAILURE,
                CRM_Constants.VAR_CRM_DESCRITPION => 'reserveMassEmailCapacity failed: ' + e.getMessage()
            });
            return 0;
        }

        List<Messaging.MassEmailMessage> chunk = new List<Messaging.MassEmailMessage>();
        List<Account> chunkAccs = new List<Account>();

        List<Contact> lstCon = new List<Contact>();
        
        for (Account acc : accounts) {
            Opportunity opp = accToLoan.get(acc.Id);
            if (opp == null) continue;
            
            String link = Label.CRM_Password_Protect_URL
                .replace(CRM_Constants.VAR_REC_ID, CRM_Constants.VAR_LOAN_ID)
                + opp.Id;
            
            Contact con = new Contact();
            con.Id = acc.PersonContactId;
            con.CRM_LAN_Loan_Account_No__c = opp.CRM_LAN_Loan_Account_No__c;
            con.CRM_ReKYC_URL__c = link;
            lstCon.add(con);
        }
        
        if(!lstCon.isEmpty()){
			update lstCon;
        }
        
        for (Account acc : accounts) {
            Opportunity opp = accToLoan.get(acc.Id);
            if (opp == null) continue;
            
            Messaging.MassEmailMessage m = new Messaging.MassEmailMessage();
            m.setTargetObjectIds(new Id[] {acc.PersonContactId});
            m.setSenderDisplayName(Label.CRM_Salesforce_Mass_Email);
            m.setTemplateId(emailTemplate.Id);
            m.setSaveAsActivity(true);
            m.setWhatIds(new Id[] {opp.Id});

            chunk.add(m);
            chunkAccs.add(acc);
        }

        if (!chunk.isEmpty()) {
            sentCount += processMassChunk(chunk, chunkAccs, accToLoan, emailTemplate.Id);
        }

        return sentCount;
    }

    private static Integer processMassChunk(
        List<Messaging.MassEmailMessage> emails,
        List<Account> chunkAccs,
        Map<Id, Opportunity> accToLoan,
        Id templateId
    ) {
        if (emails.isEmpty()) return 0;

        if (Limits.getEmailInvocations() >= Limits.getLimitEmailInvocations()) {
            CRM_CalloutUtil.logIntegrationError(new Map<String, Object>{
                CRM_Constants.VAR_CRM_FLOW_NAME   => CRM_Constants.VAR_REKYC_BATCH_EMAIL_FAILURE,
                CRM_Constants.VAR_CRM_DESCRITPION => 'Email invocation limit reached for mass emails.'
            });
            return 0;
        }

        Messaging.SendEmailResult[] results = Messaging.sendEmail(emails);
        Integer success = 0;
        Integer i = 0;
		List<account> lstAcc = new List<Account>();
        List<EmailMessage> lstEmailMessage = new List<EmailMessage>();
        for (Messaging.SendEmailResult r : results) {
            Account acc = chunkAccs[i];
            Opportunity opp = accToLoan.get(acc.Id);
            if (r.isSuccess()) {
                success++;

                Messaging.SingleEmailMessage renderResult =
                                Messaging.renderStoredEmailTemplate(
                                    templateId,
                                    acc.PersonContactId,   // WhoId (Contact)
                                    opp.Id                 // WhatId (Opportunity)
                                );    
                if(acc.PersonEmailBouncedReason == null){
                    EmailMessage emailMsg = new EmailMessage();
                    emailMsg.subject = renderResult.getSubject();
                    emailMsg.HtmlBody = renderResult.getHtmlBody();
                    emailMsg.ToAddress = acc.PersonEmail;
                    emailMsg.FromAddress = System.Label.CRM_CustomerCare_OWEA;
                    emailMsg.RelatedToId = opp.Id;
                    emailMsg.CRM_Related_Loan_Opportunity__c = opp.Id;
                    emailMsg.status = '3';
                    emailMsg.MessageDate = System.now();
                    system.debug('CRM_Related_Loan_Opportunity__c: ' + emailMsg.CRM_Related_Loan_Opportunity__c);
                    lstEmailMessage.add(emailMsg);
                }
                
            } else {
                for (Messaging.SendEmailError err : r.getErrors()) {
                    CRM_CalloutUtil.logIntegrationError(new Map<String, Object>{
                        CRM_Constants.VAR_CRM_FLOW_NAME   => CRM_Constants.VAR_REKYC_BATCH_EMAIL_FAILURE,
                        CRM_Constants.VAR_CRM_DESCRITPION => 'Mass email error: ' + err.getMessage(),
                        CRM_Constants.VAR_LOANAPP         => (opp != null ? opp.Id : null)
                    });
                }
            }
            i++;
        }
        if (!lstEmailMessage.isEmpty()) {
            system.debug('--Line 189--');
            insert lstEmailMessage;
        }

        return success;
    }
    
    public static void sendSMS(List<Account> accIds, Map<Id, Opportunity> accToLoan){
        String loanIdToStore = '';
        try{
            if (accIds != null && accIds.size() > 0){
                tdc_tsw__Message_Template__c smsTsw = [SELECT Id, Name 
                                                      FROM tdc_tsw__Message_Template__c 
                                                      WHERE Name = :Label.CRM_Send_SMS_for_Rekyc_Update 
                                                      LIMIT 1];
    
    	 		map<String,object> params = new map<String,object>();
                for(Account acc : accIds){
                    if(acc == null) continue;
                    if(acc.Phone != null && accToLoan != null && accToLoan.containsKey(acc.Id) && accToLoan.get(acc.Id) != null){
                        Opportunity loan = accToLoan.get(acc.Id);
                        loanIdToStore = loan.Id;
    
                        params.put(CRM_Constants.VAR_REC_ID,loan.Id);
                        params.put('templateid',smsTsw.Id);
                        params.put('phoneapi',acc.Phone);
                        tdc_tsw.GlobalSMSSender.sendSmsAndReturnHistory(params);
                    }
                }
                tdc_tsw.GlobalSMSSender.insertSmsHistory(null);
            }
        }
        catch(Exception ex){
            Map<String, Object> fieldsToInsertIntLog = new Map<String, Object>();
            String errorMsg = CRM_Constants.VAR_ERROR_DESCRIPTION + '::' + ex.getMessage() + '-' + CRM_Constants.VAR_LINE_NO_BREAK + '::' + ex.getLineNumber();
            fieldsToInsertIntLog = new Map<String, Object>{
                CRM_Constants.VAR_CRM_FLOW_NAME   => CRM_Constants.VAR_REKYC_BATCH_SMS,
                CRM_Constants.VAR_CRM_DESCRITPION => errorMsg
            };
            if(loanIdToStore != null && loanIdToStore != ''){
                fieldsToInsertIntLog.put(CRM_Constants.VAR_LOANAPP, loanIdToStore);
            }
            CRM_CalloutUtil.logIntegrationError(fieldsToInsertIntLog);
        }
    }

}
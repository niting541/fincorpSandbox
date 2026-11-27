/* 
Author : Hritik Bhardwaj	
Created On :03/02/2023
JIRA US : EC20-75 & EC20-140
Purpose : Invocable class to create EmailMessage record for Auto email 
Dependent Test Class : CRM_CreateEmail_Message_Test
*/
public  without sharing class CRM_CreateEmail_Message {
    @InvocableMethod
    //Creating list to store case id and template id getting from flow.
    public static void SaveEmailData(List<CRM_Request> Reqcase){
        //Checking size of list
        if (Reqcase.size() > 0) {
            //Added by Sadanand LCPS-420, LCPS-377
            Set < String > templateNames = new Set < String > ();
            Set < Id > caseIds = new Set < Id > ();
            Map < String, Id > templateNameVsIdMap = new Map < String, Id > ();
            for (CRM_Request req: Reqcase) {
                if (req.TemplateName != null) {
                    templateNames.add(req.TemplateName);
                }
                if (req.caseid != null) {
                    caseIds.add(req.caseid);
                }
            }
            templateNameVsIdMap = getTemplateData(templateNames);
            Map < Id, Case > IdVsCaseMap = new Map < Id, Case > ([SELECT Id, SuppliedEmail, CRM_RTO_Mail_ID__c, CRM_Case_Source_Email__c, CRM_Action_Status__c, ContactEmail, Account.RecordType.Name, Owner.Name, RecordType.Name, CRM_New_Email_Id__c,CRM_Is_Allow_Email__c,CRM_Sales_User_Email__c FROM Case WHERE Id IN: caseIds]);
            //Added by Sadanand LCPS-420, LCPS-377 Till Here
            
            OrgWideEmailAddress CorporateOrgwd = [SELECT Id, DisplayName, Address FROM OrgWideEmailAddress where DisplayName Like '%corporate%'];
            OrgWideEmailAddress RetailOrgwd = [SELECT Id, DisplayName, Address FROM OrgWideEmailAddress where DisplayName Like '%customer%'];
            Group nodalQueueId = [SELECT Id FROM Group WHERE DeveloperName =: System.Label.CRM_Nodal_Queue LIMIT 1];
            String CorporateAddress = CorporateOrgwd.Address;
            String RetailAddress = RetailOrgwd.Address;
            String fromAddress = RetailAddress; 
            List < EmailMessage > EmailList = new List < EmailMessage > ();
            for (CRM_Request ItrReqCase: Reqcase) {
                //Added by Sadanand LCPS-420, LCPS-377 LCPS:489 SOA CORPORATE
                Case casemail = IdVsCaseMap.get(ItrReqCase.caseid);
                if ((casemail?.RecordType.Name == System.label.CRM_Corp_Not_Logged &&
                        (casemail.Owner.Name == System.label.CRM_Corporatre_Email_Queue ||
                            casemail.Owner.Name == System.label.CRM_Corporate_Complaint_Queue)) ||
                    casemail?.RecordType.Name == CRM_Constants.VAR_CORPORATE_RECORD_TYPE_VALUE ||
                   (casemail?.Account?.RecordType.Name != null && 
                   casemail?.Account?.RecordType?.Name.EqualsIgnoreCase(CRM_Constants.VAR_CORPORATE_VALUE) && 
                   casemail?.RecordType?.Name.EqualsIgnoreCase(CRM_Constants.VAR_QUERY_DESCRIPTION_DOCUMENTGENERATION))) {
                    fromAddress = CorporateAddress;
                }
                
                //Added by Sadanand LCPS-420, LCPS-377 Till Here
                Messaging.SingleEmailMessage mail = Messaging.renderStoredEmailTemplate(templateNameVsIdMap.get(ItrReqCase.TemplateName), null, ItrReqCase.caseid);
                //Creating record under EmailMessage object
                EmailMessage EmailMsgRec = new EmailMessage();
                EmailMsgRec.Subject = mail.getSubject();
                //EmailMsgRec.TextBody = mail.getPlainTextBody();
                if(ItrReqCase.TemplateName != null && 
                   ItrReqCase.TemplateName.contains(CRM_GenerateDoc_Constants.LEAD_TOP_UP_RETAIL_CLOSURE_EMAIL_TEMPLATE)) {
                       
                       if(String.isNotBlank(mail.getHtmlBody())) {
                           EmailMsgRec.HtmlBody = mail.getHtmlBody();
                       } else {
                           EmailMsgRec.TextBody = mail.getPlainTextBody();
                       }
                       
                   } else {
                       EmailMsgRec.TextBody = mail.getPlainTextBody();
                   }
                EmailMsgRec.CRM_Auto_Email__c = true;
               // EmailMsgRec.setInReplyTo(incomingEmails.MessageIdentifier);
               // EmailMsgRec.setReferences(incomingEmails.MessageIdentifier);
                //LCPS 196 Added by Jilan to send communication to SuppliedEmail
                EmailMsgRec.ToAddress = casemail.SuppliedEmail != null ? casemail.SuppliedEmail:casemail.ContactEmail;
				//Added by Aman LCPS 209
                if(casemail.CRM_RTO_Mail_ID__c != null && ItrReqCase.TemplateName != null && (ItrReqCase.TemplateName.contains(Label.CRM_RTO_Auth_NOC_Reject_Email_Template) || ItrReqCase.TemplateName.contains(Label.CRM_RTO_Auth_NOC_Approved_Email_Template))) {
                    EmailMsgRec.ToAddress = casemail.CRM_RTO_Mail_ID__c ;
                    if(casemail.CRM_Sales_User_Email__c != null){
                        EmailMsgRec.ToAddress = casemail.CRM_RTO_Mail_ID__c + CRM_GenerateDoc_Constants.VAR_SPECIAL_COMMA + casemail.CRM_Sales_User_Email__c;
                    }

                }	
               //Ended By Aman LCPS 209
                
                //added by khuldeep LCPS:757 Email Updation Development
                String combinedEmails;
                List<string> toAddress = new List<string>();
                if (casemail.CRM_New_Email_Id__c != null && ItrReqCase.TemplateName.contains(Label.CRM_Email_Template_for_Email_Verification)) {
                    EmailMsgRec.ToAddress = casemail.CRM_New_Email_Id__c;
                }
                if (casemail.CRM_New_Email_Id__c != null && ItrReqCase.TemplateName.contains(Label.CRM_Auto_Acknowledgment_Email_Updation)) {
                    
                    if(casemail.SuppliedEmail != null && casemail.CRM_Is_Allow_Email__c == true){
                        toAddress.add(casemail.SuppliedEmail);
                    }
                     if(casemail.ContactEmail != null && casemail.CRM_Is_Allow_Email__c == true){
                        toAddress.add(casemail.ContactEmail);
                    }
                    	toAddress.add(casemail.CRM_New_Email_Id__c);
                    EmailMsgRec.ToAddress = String.join(toAddress, ',');
                }
                //Ended by khuldeep LCPS:757 Email Updation Development
                if(ItrReqCase.TemplateName != null && 
                   ItrReqCase.TemplateName.contains(CRM_GenerateDoc_Constants.LEAD_TOP_UP_RETAIL_CLOSURE_EMAIL_TEMPLATE)) {
                       if(casemail.SuppliedEmail != null && casemail.CRM_Is_Allow_Email__c == true){
                           toAddress.add(casemail.SuppliedEmail);
                       }
                       if(casemail.ContactEmail != null && casemail.CRM_Is_Allow_Email__c == true){
                           toAddress.add(casemail.ContactEmail);
                       }
                       EmailMsgRec.ToAddress = String.join(toAddress, ',');
                   }
                
                //Added By Khuldeep LCPS-231
                if (String.isNotBlank(casemail.CRM_Case_Source_Email__c)) {
                    if (casemail.CRM_Case_Source_Email__c == System.label.CRM_Nodal_Officer_Email) {
                        fromAddress = casemail.CRM_Case_Source_Email__c;
                    }
                }
                if (casemail.OwnerId == nodalQueueId.id && casemail.RecordType.Name == 'Not Logged' && casemail.CRM_Case_Source_Email__c == null) {
                    fromAddress = System.label.CRM_Nodal_Officer_Email;
                }
                //ENDED BY KHULDEEP LCPS-231
                EmailMsgRec.MessageDate = system.now();
                EmailMsgRec.FromAddress = fromAddress;
                EmailMsgRec.RelatedToId = ItrReqCase.caseid;
                EmailMsgRec.ParentId = ItrReqCase.caseid;
                EmailList.add(EmailMsgRec);
            }
            if (EmailList.size() > 0) {
                try {
                    insert EmailList;
                } catch (Exception ex) {
                    system.debug(ex.getMessage());
                }
            }
        }
    }
    //Created invocable variables to get template name & caseid from flow 
    public class CRM_Request {
        @InvocableVariable(required = true)
        public string caseid;
        @InvocableVariable(required = true)
        public string TemplateName;
        
    }
    
        public static Map < String, Id > getTemplateData(Set < String > templateNames) {
        Map < String, Id > templateNameVsIdMap = new Map < String, Id > ();
        for (EmailTemplate temaplateRecord: [SELECT Id, Name FROM EmailTemplate WHERE Name IN: templateNames]) {
            templateNameVsIdMap.put(temaplateRecord.Name, temaplateRecord.Id);
        }
        return templateNameVsIdMap;
    }
    
}
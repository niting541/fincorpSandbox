/*
Class Name    		:	CRM_SendEmailSMSCtrl
Created By    		:	Birlasoft(Rajesh)
Creation date 		:	10/01/2023
Description   		:   Send Email and sms to Customer with Attachment for All Letter
Change details		: 
*/
public class CRM_SendEmailSMSCtrl {
    
    //Added by khuldeep for LCPS:231
    Public static List<OrgWideEmailAddress> nodalOfficer;
    Public static List<OrgWideEmailAddress> corp;
    //Added by khuldeep for LCPS:231
    
    
    /*
    Method Name    		:	sendEmailSMS
    Created By    		:	Birlasoft(Rajesh)
    Description   		: 	This method is used to send email and sms with the attachment 
    */ 
    public static void sendEmailSMS(List <String> taskid) {
        
        List<Departmental_Task__c> tskList = [
            SELECT
                Id,
                CRM_CaseId__r.CreatedDate,
                CRM_CaseId__r.CRM_App_Id__c,
                CRM_CaseId__r.Origin,
                CRM_CaseId__r.CRM_App_Id__r.CRM_LAN_Loan_Account_No__c,
                CRM_CaseId__r.SuppliedEmail,
                CRM_CaseId__r.CRM_Email_Communication_Language__c,
                CRM_CaseId__r.CRM_Sub_Query_Descriptions__c,
                CRM_CaseId__r.CRM_Query_Descriptions__c,
                CRM_CaseId__r.CaseNumber,
                CRM_CaseId__r.ContactId,
                CRM_CaseId__r.ContactEmail,
                CRM_CaseId__r.CRM_Call_Back_No__c,
                CRM_Mode_of_Delivery__c,
                CRM_CaseId__c,
                CRM_CaseId__r.CRM_Query_Type__c,
                CRM_Status__c,
                CRM_CaseId__r.CRM_Case_Source_Email__c,
                CRM_Department_Activity__c,
                CRM_Loan_Opportunity__c,
                CRM_Loan_Opportunity__r.CRM_Legal_Flagging__c,
                CRM_AccountId__r.RecordType.Name,
                CRM_CaseId__r.CRM_Is_Allow_Email__c,
                CRM_CaseId__r.CRM_Capture_CC_To_Case__c,
                CRM_CaseId__r.Account.PersonEmail,
            	CRM_CaseId__r.CRM_Cross_Sell_Email_Sent__c
            FROM Departmental_Task__c
            WHERE Id = :taskid
            AND CRM_CaseId__r.Status != :CRM_Constants.VAR_CLOSED
        ];
        
        if(tskList.size() > 0) {
            
            List<String> suppliedEmaiList = new List<String>();
            List<String> PFREmailList = new List<String>();
            
            Map<Id, Case> caseMap = new Map<Id, Case>();
            
            Map<String, String> queryDesVsDocNameMap = fillQryDesMap();
            System.debug('queryDesVsDocNameMap===>' + queryDesVsDocNameMap);
            
            //Added by khuldeep for LCPS:231
            List<OrgWideEmailAddress> owea = [
                SELECT Id, DisplayName, Address
                FROM OrgWideEmailAddress
                WHERE DisplayName = :System.label.CRM_Customer_Care
            ];
            
            nodalOfficer = new List<OrgWideEmailAddress>();
            nodalOfficer = [
                SELECT Id
                FROM OrgWideEmailAddress
                WHERE Address = :System.label.CRM_Nodal_Officer_Email
                LIMIT 1
            ];
            
            corp = new List<OrgWideEmailAddress>();
            corp = [
                SELECT Id, DisplayName, Address
                FROM OrgWideEmailAddress
                WHERE DisplayName = :System.label.HFCL_Corporate_Care
            ];
            //Added by khuldeep for LCPS:231
            
            
            /*
             * ============================================================
             * CROSS SELL ELIGIBILITY
             * ============================================================
             *
             * Case.CRM_App_Id__c -> Opportunity
             * CRM_Cross_Sell__c.CRM_Loan_Opportunity__c -> Opportunity
             *
             * Eligible only when status = Not Pitched.
             */
            
            Set<Id> opportunityIds = new Set<Id>();
            
            for(Departmental_Task__c tskRecord : tskList) {
                if(tskRecord.CRM_CaseId__r != null &&
                   tskRecord.CRM_CaseId__r.CRM_App_Id__c != null) {
                    opportunityIds.add(tskRecord.CRM_CaseId__r.CRM_App_Id__c);
                }
            }
            
            Map<Id, CRM_Cross_Sell__c> crossSellByOpportunity =
                new Map<Id, CRM_Cross_Sell__c>();
            
            if(!opportunityIds.isEmpty()) {
                
                for(CRM_Cross_Sell__c crossSell : [
                    SELECT
                        Id,
                        CRM_Loan_Opportunity__c,
                        CRM_Loan_Opportunity__r.Account.FirstName,
                        CRM_Cross_Sell_Status__c,
                        CRM_Eligible_Amount__c,
                        CRM_Tenure_12_Months__c,
                        CRM_Tenure_24_Months__c,
                        CRM_Tenure_30_Months__c,
                        CRM_Tenure_36_Months__c,
                        CRM_Tenure_48_Months__c

                    FROM CRM_Cross_Sell__c
                    WHERE CRM_Loan_Opportunity__c IN :opportunityIds
                    AND CRM_Cross_Sell_Status__c = 'Not Pitched'
                ]) {
                    
                    /*
                     * Keep one eligible Cross Sell record per Opportunity.
                     */
                    if(!crossSellByOpportunity.containsKey(
                        crossSell.CRM_Loan_Opportunity__c
                    )) {
                        crossSellByOpportunity.put(
                            crossSell.CRM_Loan_Opportunity__c,
                            crossSell
                        );
                    }
                }
            }
            
            System.debug(
                'Cross Sell Eligible Opportunities ==> ' +
                crossSellByOpportunity.keySet()
            );
            
            
            Map<String, String> contentDocMap =
                new Map<String, String>();
            
            for(ContentDocumentLink contentDocLink : [
                SELECT
                    Id,
                    ContentDocumentId,
                    LinkedEntityId
                FROM ContentDocumentLink
                WHERE LinkedEntityId = :taskid
            ]) {
                contentDocMap.put(
                    contentDocLink.LinkedEntityId,
                    contentDocLink.ContentDocumentId
                );
            }
            
            
            Map<String, ContentVersion> contentVerMap =
                new Map<String, ContentVersion>();
            
            for(ContentVersion conVer : [
                SELECT
                    Id,
                    ContentDocumentId,
                    VersionData
                FROM ContentVersion
                WHERE ContentDocumentId IN :contentDocMap.values()
            ]) {
                contentVerMap.put(
                    conVer.ContentDocumentId,
                    conVer
                );
            }
            
            
            Map<String, EmailTemplate> emailTemplateMap =
                new Map<String, EmailTemplate>();
            
            
            for(Departmental_Task__c tskRecord : tskList) {
                
                // Updated By Sadanand LCPS-525
                List<String> valueList = new List<String>();
                String corpEmailTemp;
                
                if(queryDesVsDocNameMap.containsKey(
                    tskRecord.CRM_CaseId__r.CRM_Sub_Query_Descriptions__c
                )) {
                    
                    if(
                        tskRecord?.CRM_AccountId__r?.RecordType?.Name
                            .EqualsIgnoreCase(CRM_Constants.VAR_CORPORATE_VALUE)
                        &&
                        tskRecord?.CRM_CaseId__r?.CRM_Query_Descriptions__c
                            .EqualsIgnoreCase(
                                CRM_Constants.VAR_QUERY_DESCRIPTION_CORP_DOCUMENTGENERATION
                            )
                    ) {
                        
                        if(
                            tskRecord?.CRM_CaseId__r?.CRM_Sub_Query_Descriptions__c
                                .EqualsIgnoreCase(
                                    CRM_Constants.VAR_QUERY_DESCRIPTION_STATEMENTOFACCOUNT
                                )
                        ) {
                            
                            corpEmailTemp =
                                CRM_Constants.VAR_TEMPLATE_NAME_STATEMENTOFACCOUNT_CORP;
                            
                            emailTemplateMap.put(
                                corpEmailTemp,
                                null
                            );
                            
                        } else if(
                            tskRecord?.CRM_CaseId__r?.CRM_Sub_Query_Descriptions__c
                                .EqualsIgnoreCase(
                                    CRM_Constants.VAR_QUERY_DESCRIPTION_REPAYMENT
                                )
                        ) {
                            
                            corpEmailTemp =
                                CRM_Constants.VAR_TEMPLATE_NAME_REPAYMENT_CORP;
                            
                            emailTemplateMap.put(
                                corpEmailTemp,
                                null
                            );
                            
                        } else if(
                            tskRecord?.CRM_CaseId__r?.CRM_Sub_Query_Descriptions__c
                                .EqualsIgnoreCase(
                                    CRM_Constants.VAR_QUERY_DESCRIPTION_CANCELLATIONLETTER
                                )
                        ) {
                            
                            corpEmailTemp =
                                CRM_Constants.VAR_TEMPLATE_NAME_CANCELLATION_LETTER_CORP;
                            
                            emailTemplateMap.put(
                                corpEmailTemp,
                                null
                            );
                            
                        } else {
                            
                            valueList =
                                queryDesVsDocNameMap
                                    .get(
                                        tskRecord?.CRM_CaseId__r
                                            ?.CRM_Sub_Query_Descriptions__c
                                    )
                                    ?.split(',');
                            
                            emailTemplateMap.put(
                                valueList[2],
                                null
                            );
                        }
                        
                    } else {
                        
                        valueList =
                            queryDesVsDocNameMap
                                .get(
                                    tskRecord?.CRM_CaseId__r
                                        ?.CRM_Sub_Query_Descriptions__c
                                )
                                ?.split(',');
                        
                        String templateName = valueList[2];
                        
                        if(
                            !String.isBlank(
                                tskRecord.CRM_CaseId__r
                                    .CRM_Email_Communication_Language__c
                            )
                            &&
                            !tskRecord.CRM_CaseId__r
                                .CRM_Email_Communication_Language__c
                                .equalsIgnoreCase(CRM_Constants.VAR_ENG)
                        ) {
                            templateName += '_' +
                                tskRecord.CRM_CaseId__r
                                    .CRM_Email_Communication_Language__c;
                        }
                        
                        emailTemplateMap.put(
                            templateName,
                            null
                        );
                    }
                }
                
                
                // Added By Sadanand LCPS-398
                String emailStr =
                    String.isNotBlank(
                        tskRecord.CRM_CaseId__r.SuppliedEmail
                    )
                    ?
                    tskRecord.CRM_CaseId__r.SuppliedEmail
                    :
                    String.isNotBlank(
                        tskRecord.CRM_CaseId__r.ContactEmail
                    )
                    ?
                    tskRecord.CRM_CaseId__r.ContactEmail
                    :
                    null;
                
                if(emailStr != null) {
                    suppliedEmaiList.add(emailStr);
                }
                // Ended By Sadanand LCPS-398
            }
            
            
            // Added By Sadanand LCPS-398
            if(suppliedEmaiList.size() > 0) {
                
                for(CRM_PFR_Emails__mdt PFREmailsObj : [
                    SELECT
                        Id,
                        Label,
                        CRM_Email__c
                    FROM CRM_PFR_Emails__mdt
                    WHERE Label IN :suppliedEmaiList
                ]) {
                    PFREmailList.add(
                        PFREmailsObj.CRM_Email__c
                    );
                }
            }
            // Ended By Sadanand LCPS-398
            
            
            /*
             * IMPORTANT:
             * Added Body so Plain Text Email Templates are also supported.
             */
            if(emailTemplateMap.size() > 0) {
                
                for(EmailTemplate emailTemp : [
                    SELECT
                        HtmlValue,
                        Body,
                        Id,
                        Subject,
                        Name
                    FROM EmailTemplate
                    WHERE Name IN :emailTemplateMap.keySet()
                ]) {
                    emailTemplateMap.put(
                        emailTemp.Name,
                        emailTemp
                    );
                }
            }
            
            
            List<EmailMessage> emList =
                new List<EmailMessage>();
            
            List<Messaging.SingleEmailMessage> mails =
                new List<Messaging.SingleEmailMessage>();

            // Maintains the Case ID corresponding to each email.
            List<Id> mailCaseIds = new List<Id>();

            // True only when the corresponding email contains Cross Sell content.
            List<Boolean> mailHasCrossSell = new List<Boolean>();
            
            List<Departmental_Task__c> smsTask =
                new List<Departmental_Task__c>();
            
            
            for(Departmental_Task__c tskRecord : tskList) {
                
                Boolean isLegalFlagged =
                    (
                        tskRecord.CRM_Loan_Opportunity__c != null
                        &&
                        tskRecord.CRM_Loan_Opportunity__r != null
                        &&
                        tskRecord.CRM_Loan_Opportunity__r.CRM_Legal_Flagging__c == true
                    );
                
                if(
                    tskRecord.CRM_Department_Activity__c ==
                        CRM_Constants.VAR_NOC_REQUIRED
                    &&
                    isLegalFlagged
                ) {
                    continue;
                }
                
                
                ContentVersion contentVersion =
                    new ContentVersion();
                
                if(
                    contentDocMap.get(tskRecord.Id) != null
                    &&
                    contentVerMap.get(
                        contentDocMap.get(tskRecord.Id)
                    ) != null
                ) {
                    contentVersion =
                        contentVerMap.get(
                            contentDocMap.get(tskRecord.Id)
                        );
                }
                
                
                if(
                    tskRecord.CRM_Mode_of_Delivery__c.contains(
                        CRM_Constants.VAR_SMS
                    )
                    &&
                    String.isNotBlank(
                        tskRecord.CRM_CaseId__r.CRM_Call_Back_No__c
                    )
                    &&
                    tskRecord.CRM_CaseId__r.CRM_Query_Type__c !=
                        CRM_Constants.VAR_QUERY_TYPE_COMPLAINT
                ) {
                    smsTask.add(tskRecord);
                }
                
                
                // LCPS-196
                // LCPS-303
                if(
                    tskRecord.CRM_CaseId__c != null
                    &&
                    tskRecord.CRM_CaseId__r.CRM_Is_Allow_Email__c == true
                    &&
                    tskRecord.CRM_Mode_of_Delivery__c.contains(
                        CRM_Constants.VAR_EMAIL
                    )
                    &&
                    (
                        String.isNotBlank(
                            tskRecord.CRM_CaseId__r.ContactEmail
                        )
                        ||
                        String.isNotBlank(
                            tskRecord.CRM_CaseId__r.SuppliedEmail
                        )
                    )
                ) {
                    
                    String emailStr =
                        String.isNotBlank(
                            tskRecord.CRM_CaseId__r.SuppliedEmail
                        )
                        ?
                        tskRecord.CRM_CaseId__r.SuppliedEmail
                        :
                        String.isNotBlank(
                            tskRecord.CRM_CaseId__r.ContactEmail
                        )
                        ?
                        tskRecord.CRM_CaseId__r.ContactEmail
                        :
                        null;
                    
                    if(
                        PFREmailList.size() == 0
                        ||
                        (
                            PFREmailList.size() > 0
                            &&
                            !PFREmailList.contains(emailStr)
                        )
                    ) {
                        
                        if(
                            tskRecord.CRM_CaseId__r.CRM_Query_Type__c !=
                                CRM_Constants.VAR_QUERY_TYPE_COMPLAINT
                        ) {
                            
                            Messaging.SingleEmailMessage mail =
                                prepareEmail(
                                    tskRecord,
                                    queryDesVsDocNameMap,
                                    contentVersion,
                                    emailTemplateMap,
                                    owea,
                                    crossSellByOpportunity
                                );
                            
                            mails.add(mail);
                            // Keep these lists in the same order as the emails.
                            mailCaseIds.add(tskRecord.CRM_CaseId__c);

                            Boolean containsCrossSell =
                                tskRecord.CRM_CaseId__r.CRM_Cross_Sell_Email_Sent__c != true &&
                                tskRecord.CRM_CaseId__r.CRM_Query_Type__c != CRM_Constants.VAR_QUERY_TYPE_COMPLAINT &&
                                tskRecord.CRM_CaseId__r.CRM_Sub_Query_Descriptions__c != CRM_Constants.VAR_QUERY_DESCRIPTION_NOCREQUIRED && 
            					tskRecord.CRM_CaseId__r.CRM_Sub_Query_Descriptions__c != CRM_Constants.VAR_QUERY_DESCRIPTION_FORECLOSURE &&
                                tskRecord.CRM_CaseId__r.CRM_App_Id__c != null &&
                                crossSellByOpportunity.containsKey(
                                    tskRecord.CRM_CaseId__r.CRM_App_Id__c
                                );

                            mailHasCrossSell.add(containsCrossSell);
                        }
                    }
                }
                
                
                if(
                    !CRM_Constants.VAR_EMI_UPDATE_QUERY_DESCRIPTION.contains(
                        tskRecord.CRM_CaseId__r.CRM_Sub_Query_Descriptions__c
                    )
                    &&
                    !CRM_Constants.VAR_QUERY_DESCRIPTION_NOCREQUIRED.contains(
                        tskRecord.CRM_CaseId__r.CRM_Sub_Query_Descriptions__c
                    )
                ) {
                    
                    System.debug('am not here--->');
                    
                    Case caseRecord = new Case();
                    
                    // Added By KHULDEEP LCPS:222
                    if(
                        (
                            tskRecord.CRM_CaseId__r
                                .CRM_Sub_Query_Descriptions__c !=
                                CRM_Constants.VAR_DOC_TYPE_FORECLOSURE
                            ||
                            tskRecord.CRM_CaseId__r
                                .CRM_Sub_Query_Descriptions__c !=
                                CRM_Constants.VAR_DOC_TYPE_CLOSURE
                        )
                        &&
                        tskRecord.CRM_CaseId__r.CRM_Query_Type__c !=
                            CRM_Constants.VAR_QUERY_TYPE_COMPLAINT
                    ) {
                        
                        caseRecord.Status =
                            CRM_Constants.VAR_CLOSED;
                        
                        caseRecord.CRM_Solution_Details__c =
                            getSoution(
                                tskRecord,
                                queryDesVsDocNameMap
                            );
                    }
                    
                    if(
                        tskRecord.CRM_CaseId__r.CRM_Query_Type__c ==
                            CRM_Constants.VAR_QUERY_TYPE_COMPLAINT
                    ) {
                        caseRecord.CRM_Auto_Closure__c = false;
                    }
                    // Ended By KHULDEEP LCPS:222
                    
                    caseRecord.Id =
                        tskRecord.CRM_CaseId__c;
                    
                    // Added by Akash for email handling with origin as email
                    caseRecord.Origin =
                        tskRecord.CRM_CaseId__r.Origin;
                    
                    caseMap.put(
                        caseRecord.Id,
                        caseRecord
                    );
                }
            }
            
            
            if(smsTask.size() > 0) {
                ID jobID =
                    System.enqueueJob(
                        new CRM_SendSmsQueueable(smsTask)
                    );
            }
            
            
            if(mails.size() > 0) {
                
                // Added by Akash for email handling with origin as email
                 try {
                    Messaging.SendEmailResult[] results =
                        Messaging.sendEmail(mails, false);

                    // Collect successful Cross Sell Case IDs without duplicates.
                    Set<Id> successfulCrossSellCaseIds = new Set<Id>();

                    for (Integer i = 0; i < results.size(); i++) {
                        Messaging.SendEmailResult emailRes = results[i];

                        if (emailRes.isSuccess()) {

                            // Mark only successful Cross Sell emails.
                            if (
                                i < mailHasCrossSell.size() &&
                                mailHasCrossSell[i] == true &&
                                i < mailCaseIds.size() &&
                                mailCaseIds[i] != null
                            ) {
                                successfulCrossSellCaseIds.add(mailCaseIds[i]);
                            }

                        } else {
                            // Preserve your existing email-failure handling.
                            for (Messaging.SendEmailError err : emailRes.getErrors()) {
                                Id failedCaseId = mails.get(i).getWhatId();

                                if (
                                    caseMap.containsKey(failedCaseId) &&
                                    caseMap.get(failedCaseId).Origin != null &&
                                    caseMap.get(failedCaseId).Origin.equalsIgnoreCase('Email')
                                ) {
                                    caseMap.remove(failedCaseId);

                                    System.debug(
                                        'Case removed for email-origin cases: ' +
                                        failedCaseId
                                    );
                                }

                                System.debug(
                                    'Email failed for Case: ' + mailCaseIds[i] +
                                    '. Error: ' + err.getMessage()
                                );
                            }
                        }
                    }

                    // Update the checkbox only after successful email results.
                    if (!successfulCrossSellCaseIds.isEmpty()) {
                        List<Case> casesToUpdate = new List<Case>();

                        for (Id caseId : successfulCrossSellCaseIds) {
                            casesToUpdate.add(new Case(
                                Id = caseId,
                                CRM_Cross_Sell_Email_Sent__c = true
                            ));
                        }

                        //update casesToUpdate;
                    }

                }
                catch(Exception e) {
                    System.debug(
                        'ERROR:' +
                        e.getMessage()
                    );
                }
                // Ended by Akash for email handling with origin as email
            }
            
            
            if(tskList.size() > 0) {
                update tskList;
            }
            
            
            // Added by Akash for case origin as email
            if(
                caseMap != null
                &&
                caseMap.values() != null
                &&
                caseMap.values().size() > 0
            ) {
                UPDATE caseMap.values();
            }
            // Ended by Akash for case origin as email
        }
    }
    
    
    /*
    Method Name    		:	prepareEmail
    Created By    		:	Birlasoft(Rajesh)
    Description   		: 	This method is used for Prepare document email body
    */
    
    /*
     * Existing method retained so any existing caller of prepareEmail()
     * will continue to work.
     */
    public static Messaging.SingleEmailMessage prepareEmail(
        Departmental_Task__c tskRecord,
        Map<String,String> queryDesVsDocNameMap,
        ContentVersion contentVersion,
        Map<String,EmailTemplate> emailTemplateMap,
        List<OrgWideEmailAddress> owea
    ) {
        
        return prepareEmail(
            tskRecord,
            queryDesVsDocNameMap,
            contentVersion,
            emailTemplateMap,
            owea,
            new Map<Id, CRM_Cross_Sell__c>()
        );
    }
    
    
    /*
     * New overloaded method with Cross Sell eligibility map.
     */
    public static Messaging.SingleEmailMessage prepareEmail(
        Departmental_Task__c tskRecord,
        Map<String,String> queryDesVsDocNameMap,
        ContentVersion contentVersion,
        Map<String,EmailTemplate> emailTemplateMap,
        List<OrgWideEmailAddress> owea,
        Map<Id, CRM_Cross_Sell__c> crossSellByOpportunity
    ) {
        
        Messaging.SingleEmailMessage mail =
            new Messaging.SingleEmailMessage();
        
        EmailTemplate emailTemplate =
            new EmailTemplate();
        
        String nameofDocument;
        
        
        if(
            queryDesVsDocNameMap.ContainsKey(
                tskRecord.CRM_CaseId__r.CRM_Sub_Query_Descriptions__c
            )
        ) {
            
            if(
                tskRecord?.CRM_AccountId__r?.RecordType?.Name
                    .EqualsIgnoreCase(
                        CRM_Constants.VAR_CORPORATE_VALUE
                    )
                &&
                tskRecord?.CRM_CaseId__r?.CRM_Query_Descriptions__c
                    .EqualsIgnoreCase(
                        CRM_Constants.VAR_QUERY_DESCRIPTION_CORP_DOCUMENTGENERATION
                    )
            ) {
                
                if(
                    tskRecord?.CRM_CaseId__r?.CRM_Sub_Query_Descriptions__c
                        .EqualsIgnoreCase(
                            CRM_Constants.VAR_QUERY_DESCRIPTION_STATEMENTOFACCOUNT
                        )
                ) {
                    
                    List<String> valueList =
                        queryDesVsDocNameMap
                            .get(
                                tskRecord?.CRM_CaseId__r
                                    ?.CRM_Sub_Query_Descriptions__c
                            )
                            ?.split(',');
                    
                    nameofDocument =
                        valueList[0];
                    
                    emailTemplate =
                        emailTemplateMap.get(
                            CRM_Constants.VAR_TEMPLATE_NAME_STATEMENTOFACCOUNT_CORP
                        );
                    
                }
                else if(
                    tskRecord?.CRM_CaseId__r?.CRM_Sub_Query_Descriptions__c
                        .EqualsIgnoreCase(
                            CRM_Constants.VAR_QUERY_DESCRIPTION_REPAYMENT
                        )
                ) {
                    
                    List<String> valueList =
                        queryDesVsDocNameMap
                            .get(
                                tskRecord?.CRM_CaseId__r
                                    ?.CRM_Sub_Query_Descriptions__c
                            )
                            ?.split(',');
                    
                    nameofDocument =
                        valueList[0];
                    
                    emailTemplate =
                        emailTemplateMap.get(
                            CRM_Constants.VAR_TEMPLATE_NAME_REPAYMENT_CORP
                        );
                }
                else if(
                    tskRecord?.CRM_CaseId__r?.CRM_Sub_Query_Descriptions__c
                        .EqualsIgnoreCase(
                            CRM_Constants.VAR_QUERY_DESCRIPTION_CANCELLATIONLETTER
                        )
                ) {
                    
                    List<String> valueList =
                        queryDesVsDocNameMap
                            .get(
                                tskRecord?.CRM_CaseId__r
                                    ?.CRM_Sub_Query_Descriptions__c
                            )
                            ?.split(',');
                    
                    nameofDocument =
                        valueList[0];
                    
                    emailTemplate =
                        emailTemplateMap.get(
                            CRM_Constants.VAR_TEMPLATE_NAME_CANCELLATION_LETTER_CORP
                        );
                }
                else {
                    
                    List<String> valueList =
                        queryDesVsDocNameMap
                            .get(
                                tskRecord?.CRM_CaseId__r
                                    ?.CRM_Sub_Query_Descriptions__c
                            )
                            ?.split(',');
                    
                    nameofDocument =
                        valueList[0];
                    
                    emailTemplate =
                        emailTemplateMap.get(
                            valueList[2]
                        );
                }
                
            }
            else {
                
                List<String> valueList =
                    queryDesVsDocNameMap
                        .get(
                            tskRecord?.CRM_CaseId__r
                                ?.CRM_Sub_Query_Descriptions__c
                        )
                        ?.split(',');
                
                nameofDocument =
                    valueList[0];
                
                String templateKey =
                    valueList[2];
                
                if(
                    !String.isBlank(
                        tskRecord.CRM_CaseId__r
                            .CRM_Email_Communication_Language__c
                    )
                    &&
                    !tskRecord.CRM_CaseId__r
                        .CRM_Email_Communication_Language__c
                        .equalsIgnoreCase(
                            CRM_Constants.VAR_ENG
                        )
                ) {
                    
                    templateKey += '_' +
                        tskRecord.CRM_CaseId__r
                            .CRM_Email_Communication_Language__c;
                }
                
                emailTemplate =
                    emailTemplateMap.get(
                        templateKey
                    );
            }
            
        }
        else if(
            CRM_Constants.VAR_EMI_UPDATE_QUERY_DESCRIPTION.contains(
                CRM_Constants.VAR_QUERY_DESCRIPTION_STATEMENTOFACCOUNT
            )
        ) {
            
            nameofDocument =
                CRM_Constants.VAR_DOC_NAME_STATEMENTOFACCOUNT;
        }
        
        
        /*
         * ============================================================
         * EMAIL BODY
         * ============================================================
         */
        
        String emailsubject = '';
        String emailbody = '';
        String plainTextBody = '';
        
        
        if(emailTemplate != null) {
            
            emailsubject =
                String.isNotBlank(emailTemplate.Subject)
                ?
                emailTemplate.Subject
                :
                '';
            
            emailbody =
                String.isNotBlank(emailTemplate.HtmlValue)
                ?
                emailTemplate.HtmlValue
                :
                '';
            
            plainTextBody =
                String.isNotBlank(emailTemplate.Body)
                ?
                emailTemplate.Body
                :
                '';
        }
        
        
        /*
         * ============================================================
         * SUBJECT MERGE FIELD REPLACEMENTS
         * ============================================================
         */
        
        emailsubject =
            emailsubject.replace(
                'LANNO#',
                tskRecord.CRM_CaseId__r
                    .CRM_App_Id__r
                    .CRM_LAN_Loan_Account_No__c
            );
        
        emailsubject =
            emailsubject.replace(
                '{!Case.CRM_LAN_No__c}',
                tskRecord.CRM_CaseId__r
                    .CRM_App_Id__r
                    .CRM_LAN_Loan_Account_No__c
            );
        
        emailsubject =
            emailsubject.replace(
                '{!Case.CRM_Sub_Query_Descriptions__c}',
                tskRecord.CRM_CaseId__r
                    .CRM_Sub_Query_Descriptions__c
            );
        
        
        /*
         * ============================================================
         * HTML BODY MERGE FIELD REPLACEMENTS
         * ============================================================
         */
        
        emailbody =
            replaceMergeFields(
                emailbody,
                tskRecord
            );
        
        
        /*
         * ============================================================
         * PLAIN TEXT BODY MERGE FIELD REPLACEMENTS
         * ============================================================
         */
        
        plainTextBody =
            replaceMergeFields(
                plainTextBody,
                tskRecord
            );
        
        
        emailsubject =
            emailsubject.replace(
                'CaseNo',
                tskRecord.CRM_CaseId__r.CaseNumber
            );
        
        emailsubject =
            emailsubject.replace(
                '{!Case.CaseNumber}',
                tskRecord.CRM_CaseId__r.CaseNumber
            );
        
        
        /*
         * ============================================================
         * CROSS SELL
         * ============================================================
         */
        
        CRM_Cross_Sell__c crossSellRecord;
        
        if(
            crossSellByOpportunity != null
            &&
            tskRecord.CRM_CaseId__r.CRM_Query_Type__c != CRM_Constants.VAR_QUERY_TYPE_COMPLAINT 
            && 
            tskRecord.CRM_CaseId__r.CRM_Sub_Query_Descriptions__c != CRM_Constants.VAR_QUERY_DESCRIPTION_NOCREQUIRED 
            && 
            tskRecord.CRM_CaseId__r.CRM_Sub_Query_Descriptions__c != CRM_Constants.VAR_QUERY_DESCRIPTION_FORECLOSURE 
            &&
            tskRecord.CRM_CaseId__r != null
            &&
            tskRecord.CRM_CaseId__r.CRM_App_Id__c != null
            &&
            tskRecord.CRM_CaseId__r.CRM_Cross_Sell_Email_Sent__c  != TRUE
        ) {
            
            crossSellRecord =
                crossSellByOpportunity.get(
                    tskRecord.CRM_CaseId__r.CRM_App_Id__c
                );
        }
        
        
        if(crossSellRecord != null) {
            
            String crossSellHtml =
                buildCrossSellHtml(
                    crossSellRecord
                );
            
            String crossSellPlainText =
                buildCrossSellPlainText(
                    crossSellRecord
                );
            
            
            /*
             * HTML TEMPLATE
             */
            if(String.isNotBlank(emailbody)) {
                
                emailbody =
                    appendCrossSellToHtml(
                        emailbody,
                        crossSellHtml
                    );
            }
            
            
            /*
             * PLAIN TEXT TEMPLATE
             */
            if(String.isNotBlank(plainTextBody)) {
                
                plainTextBody +=
                    '\n\n' +
                    crossSellPlainText;
            }
            
            
            /*
             * If both template bodies are empty,
             * still create the Cross Sell email content.
             */
            if(
                String.isBlank(emailbody)
                &&
                String.isBlank(plainTextBody)
            ) {
                emailbody =
                    crossSellHtml;
            }
        }
        
        
        /*
         * ============================================================
         * ATTACHMENT
         * ============================================================
         */
        
        Messaging.EmailFileAttachment attach =
            new Messaging.EmailFileAttachment();
        
        attach.setContentType(
            CRM_Constants.VAR_ATTACH_CONTENTTYPE
        );
        
        attach.setFileName(
            nameofDocument
        );
        
        attach.setInline(false);
        
        if(contentVersion != null) {
            attach.Body =
                contentVersion.VersionData;
        }
        
        
        String emailErrorReport;
        
        
        // Added by khuldeep for LCPS:231 and LCPS:489 FOR Corporate soa
        
        if(
            tskRecord.CRM_AccountId__r?.RecordType?.Name
                .EqualsIgnoreCase(
                    CRM_Constants.VAR_RETAIL_VALUE
                )
        ) {
            
            if(
                tskRecord.CRM_CaseId__r
                    .CRM_Case_Source_Email__c != null
            ) {
                
                if(
                    tskRecord.CRM_CaseId__r
                        ?.CRM_Case_Source_Email__c
                        ?.EqualsIgnoreCase(
                            System.label.CRM_Customer_care_Email
                        )
                    &&
                    owea != null
                    &&
                    owea.size() > 0
                ) {
                    
                    mail.setOrgWideEmailAddressId(
                        owea[0].Id
                    );
                    
                }
                else if(
                    tskRecord.CRM_CaseId__r
                        ?.CRM_Case_Source_Email__c
                        ?.EqualsIgnoreCase(
                            System.label.CRM_Nodal_Officer_Email
                        )
                    &&
                    nodalOfficer != null
                    &&
                    nodalOfficer.size() > 0
                ) {
                    
                    mail.setOrgWideEmailAddressId(
                        nodalOfficer[0].Id
                    );
                }
            }
            else if(
                tskRecord.CRM_CaseId__r
                    .CRM_Case_Source_Email__c == null
                &&
                owea != null
                &&
                owea.size() > 0
            ) {
                
                mail.setOrgWideEmailAddressId(
                    owea[0].Id
                );
            }
        }
        
        
        if(
            tskRecord.CRM_AccountId__r?.RecordType?.Name
                .EqualsIgnoreCase(
                    CRM_Constants.VAR_CORPORATE_VALUE
                )
            &&
            corp != null
            &&
            corp.size() > 0
        ) {
            
            mail.setOrgWideEmailAddressId(
                corp[0].Id
            );
        }
        
        // Added by khuldeep for LCPS:231
        
        
        mail.setUseSignature(false);
        
        
        // LCPS 196 Added By Jilan to communicate customer on SuppliedEmail
        
        if(
            String.isNotBlank(
                tskRecord.CRM_CaseId__r.SuppliedEmail
            )
        ) {
            
            mail.setToAddresses(
                new String[]{
                    tskRecord.CRM_CaseId__r.SuppliedEmail
                }
            );
            
        }
        else if(
            String.isNotBlank(
                tskRecord.CRM_CaseId__r.Account.PersonEmail
            )
        ) {
            
            mail.setToAddresses(
                new String[]{
                    tskRecord.CRM_CaseId__r.Account.PersonEmail
                }
            );
            
        }
        else {
            
            mail.settargetobjectid(
                tskRecord.CRM_CaseId__r.ContactId
            );
        }
        
        // End LCPS 196
        
        
        /*
         * Existing line retained exactly as existing implementation.
         */
        mail.setToAddresses(
            new String[]{
                tskRecord.CRM_CaseId__r.SuppliedEmail
            }
        );
        
        
        // LCPS-885 Added for CC email
        String cc =
            tskRecord?.CRM_CaseId__r
                ?.CRM_Capture_CC_To_Case__c;
        
        if(String.isNotBlank(cc)) {
            
            mail.setCcAddresses(
                cc.split(',')
            );
        }
        
        
        mail.setSubject(
            emailsubject
        );
        
        
        /*
         * ============================================================
         * SET HTML OR PLAIN TEXT BODY
         * ============================================================
         */
        
        if(String.isNotBlank(emailbody)) {
            
            mail.setHtmlBody(
                emailbody
            );
            
        }
        else {
            
            mail.setPlainTextBody(
                plainTextBody
            );
        }
        
        
        mail.setWhatId(
            tskRecord.CRM_CaseId__c
        );
        
        
        mail.setFileAttachments(
            new Messaging.EmailFileAttachment[]{
                attach
            }
        );
        
        
        return mail;
    }
    
    
    /*
     * ================================================================
     * REPLACE MERGE FIELDS
     * ================================================================
     */
    private static String replaceMergeFields(
        String body,
        Departmental_Task__c tskRecord
    ) {
        
        if(String.isBlank(body)) {
            return body;
        }
        
        body =
            body.replace(
                '{!Case.CRM_LAN_No__c}',
                tskRecord.CRM_CaseId__r
                    .CRM_App_Id__r
                    .CRM_LAN_Loan_Account_No__c
            );
        
        body =
            body.replace(
                '{!Case.CreatedDate}',
                String.valueOf(
                    tskRecord.CRM_CaseId__r
                        .CreatedDate.date()
                )
            );
        
        body =
            body.replace(
                'YYYY',
                tskRecord.CRM_CaseId__r
                    .CRM_App_Id__r
                    .CRM_LAN_Loan_Account_No__c
            );
        
        body =
            body.replace(
                '{!Case.CRM_AppId__c}',
                tskRecord.CRM_CaseId__r
                    .CRM_App_Id__c
            );
        
        body =
            body.replace(
                '{!Case.Id}',
                tskRecord.CRM_CaseId__c
            );
        
        return body;
    }
    
    
    /*
     * ================================================================
     * CROSS SELL HTML
     * ================================================================
     */
    private static String buildCrossSellHtml(
        CRM_Cross_Sell__c crossSell
    ) {
        
        Decimal maximumAmount = 0;
        Integer maximumTenure = 0;
        
        if(
            crossSell.CRM_Tenure_12_Months__c != null &&
            crossSell.CRM_Tenure_12_Months__c > maximumAmount
        ) {
            maximumAmount = crossSell.CRM_Tenure_12_Months__c;
            maximumTenure = 12;
        }
        
        if(
            crossSell.CRM_Tenure_24_Months__c != null &&
            crossSell.CRM_Tenure_24_Months__c > maximumAmount
        ) {
            maximumAmount = crossSell.CRM_Tenure_24_Months__c;
            maximumTenure = 24;
        }
        
        if(
            crossSell.CRM_Tenure_30_Months__c != null &&
            crossSell.CRM_Tenure_30_Months__c > maximumAmount
        ) {
            maximumAmount = crossSell.CRM_Tenure_30_Months__c;
            maximumTenure = 30;
        }
        
        if(
            crossSell.CRM_Tenure_36_Months__c != null &&
            crossSell.CRM_Tenure_36_Months__c > maximumAmount
        ) {
            maximumAmount = crossSell.CRM_Tenure_36_Months__c;
            maximumTenure = 36;
        }
        
        if(
            crossSell.CRM_Tenure_48_Months__c != null &&
            crossSell.CRM_Tenure_48_Months__c > maximumAmount
        ) {
            maximumAmount = crossSell.CRM_Tenure_48_Months__c;
            maximumTenure = 48;
        }
        String firstName = 'Customer';

        if (crossSell.CRM_Loan_Opportunity__r != null &&
            crossSell.CRM_Loan_Opportunity__r.Account != null &&
            String.isNotBlank(crossSell.CRM_Loan_Opportunity__r.Account.FirstName)) {
            firstName = crossSell.CRM_Loan_Opportunity__r.Account.FirstName;
        }

        // Escape dynamic text before placing it inside HTML.
        firstName = firstName.escapeHtml4();
        
        String interestedUrl =
            'https://hfclent--uat.sandbox.my.site.com/protection/s/interested?offerId='
            +
            EncodingUtil.urlEncode(
                String.valueOf(crossSell.Id),
                'UTF-8'
            );
        String safeInterestedUrl = interestedUrl.escapeHtml4();
            // Logo from the Salesforce Static Resource.
        String currentDomain = URL.getCurrentRequestUrl().toExternalForm().substringBefore(URL.getCurrentRequestUrl().getPath());
        String logoUrl = currentDomain + PageReference.forResource('herologo').getUrl();

        String safeLogoUrl = logoUrl.escapeHtml4();
        String amountText = '₹' + maximumAmount.setScale(0).format();
        
        String tenureText =
            maximumTenure > 0
            ?
            'Up to ' + String.valueOf(maximumTenure) + ' Months'
            :
            'Flexible Tenure';
         String termsUrl = 'https://hfcl-website-cms.s3.ap-south-1.amazonaws.com/termsandconditions_1_56b79344e9.pdf';
        
        
        /*
        * Cross Sell section
        * Button is intentionally centered and green.
        */
            String html =

            // Outer container.
            '<table role="presentation" width="100%" cellpadding="0" cellspacing="0" border="0" ' +
            'style="width:100%;background:#EDFFE8;">' +

            '<tr><td align="center" style="padding:24px 8px;">' +

            // Main card.
            '<table role="presentation" width="600" cellpadding="0" cellspacing="0" border="0" ' +
            'style="width:100%;max-width:600px;background:#ffffff;border:1px solid #d5e6d9;border-radius:12px;">' +

           // Centered Hero FinCorp logo.
            '<tr><td align="center" style="padding:20px 28px;' +
            'border-bottom:4px solid #47EE40;text-align:center;">' +

            '<img src="' + safeLogoUrl + '" ' +
            'alt="Hero FinCorp" width="140" ' +
            'style="display:block;width:140px;max-width:140px;' +
            'height:auto;border:0;margin:0 auto;" />' +

            '</td></tr>' +

            // Offer card.
            '<tr><td style="padding:0 20px 24px;">' +

            '<table role="presentation" width="100%" cellpadding="0" cellspacing="0" border="0" ' +
            'style="width:100%;border:1px solid #d5e6d9;border-radius:12px;">' +

            // Dark green title band.
            '<tr><td align="center" bgcolor="#174035" ' +
            'style="background:#174035;padding:24px 16px 22px;border-radius:11px 11px 0 0;">' +

            '<div style="font-family:Calibri,Arial,sans-serif;font-size:12px;' +
            'letter-spacing:2px;color:#47EE40;font-weight:bold;text-transform:uppercase;">' +

            'Pre-approved for you' +

            '</div>' +

            '<div style="font-family:Cambria,Georgia,serif;font-size:25px;' +
            'line-height:32px;color:#ffffff;font-weight:bold;padding-top:8px;">' +

            'Your loan is ready, ' + firstName +

            '</div>' +

            '</td></tr>' +

            // Eligible amount.
            '<tr><td align="center" style="padding:28px 16px 12px;">' +

            '<div style="font-family:Calibri,Arial,sans-serif;font-size:14px;color:#3F6B58;">' +
            'You are eligible for up to' +
            '</div>' +

            '<div style="font-family:Cambria,Georgia,serif;font-size:40px;' +
            'line-height:50px;color:#174035;font-weight:bold;padding-top:4px;">' +

            amountText +

            '</div>' +

            '</td></tr>' +

            // Tenure.
            '<tr><td style="padding:10px 24px 4px;">' +

            '<table role="presentation" width="100%" cellpadding="0" cellspacing="0" border="0">' +

            '<tr><td align="center" bgcolor="#EDFFE8" ' +
            'style="background:#EDFFE8;border-radius:8px;padding:14px 8px;' +
            'font-family:Calibri,Arial,sans-serif;">' +

            '<div style="font-size:12px;color:#3F6B58;' +
            'text-transform:uppercase;letter-spacing:1px;">Tenure</div>' +

            '<div style="font-size:20px;color:#174035;font-weight:bold;padding-top:4px;">' +

            tenureText +

            '</div>' +

            '</td></tr></table></td></tr>' +

            // CTA button.
            '<tr><td align="center" style="padding:26px 16px 8px;">' +

            '<table role="presentation" cellpadding="0" cellspacing="0" border="0" ' +
            'style="margin:0 auto;">' +

            '<tr><td align="center" bgcolor="#174035" ' +
            'style="background:#174035;border-radius:28px;">' +

            '<a href="' + safeInterestedUrl + '" target="_blank" ' +
            'style="display:inline-block;padding:14px 38px;' +
            'font-family:Calibri,Arial,sans-serif;font-size:16px;' +
            'font-weight:bold;color:#ffffff;text-decoration:none;' +
            'border-radius:28px;border:2px solid #47EE40;background:#174035;">' +

            'I&rsquo;m Interested &rarr;' +

            '</a>' +

            '</td></tr></table></td></tr>' +

            // Supporting text.
            '<tr><td align="center" style="padding:8px 20px 24px;' +
            'font-family:Calibri,Arial,sans-serif;font-size:13px;line-height:20px;color:#3F6B58;">' +

            'Takes just a few minutes. No obligation until you accept.' +

            '</td></tr>' +

            // Terms and conditions.
            '<tr><td style="border-top:1px solid #e3eee6;padding:14px 24px 18px;' +
            'font-family:Calibri,Arial,sans-serif;font-size:11px;line-height:16px;color:#6b7f74;">' +

            'Loan amount and tenure are indicative and subject to final credit approval. ' +

            '<a href="' + termsUrl + '" target="_blank" ' +
            'style="color:#174035;font-weight:bold;text-decoration:underline;">' +

            'Terms and Conditions' +

            '</a> apply.' +

            '</td></tr>' +

            '</table>' + // Offer card.

            '</td></tr>' +

            // Footer.
            '<tr><td align="center" bgcolor="#174035" ' +
            'style="background:#174035;padding:18px 20px;' +
            'font-family:Calibri,Arial,sans-serif;font-size:12px;' +
            'line-height:18px;color:#cfe3d6;border-radius:0 0 11px 11px;">' +

            'Hero FinCorp Limited' +

            '</td></tr>' +

            '</table>' + // Main card.

            '</td></tr></table>'; // Outer container.

        return html;
    }
    
    
    /*
     * ================================================================
     * CROSS SELL PLAIN TEXT
     * ================================================================
     */
    private static String buildCrossSellPlainText(
        CRM_Cross_Sell__c crossSell
    ) {
        
        Decimal maximumAmount = 0;
        Integer maximumTenure = 0;
        
        
        if(
            crossSell.CRM_Tenure_12_Months__c != null
            &&
            crossSell.CRM_Tenure_12_Months__c > maximumAmount
        ) {
            maximumAmount =
                crossSell.CRM_Tenure_12_Months__c;
            
            maximumTenure = 12;
        }
        
        if(
            crossSell.CRM_Tenure_24_Months__c != null
            &&
            crossSell.CRM_Tenure_24_Months__c > maximumAmount
        ) {
            maximumAmount =
                crossSell.CRM_Tenure_24_Months__c;
            
            maximumTenure = 24;
        }
        
        if(
            crossSell.CRM_Tenure_30_Months__c != null
            &&
            crossSell.CRM_Tenure_30_Months__c > maximumAmount
        ) {
            maximumAmount =
                crossSell.CRM_Tenure_30_Months__c;
            
            maximumTenure = 30;
        }
        
        if(
            crossSell.CRM_Tenure_36_Months__c != null
            &&
            crossSell.CRM_Tenure_36_Months__c > maximumAmount
        ) {
            maximumAmount =
                crossSell.CRM_Tenure_36_Months__c;
            
            maximumTenure = 36;
        }
        
        if(
            crossSell.CRM_Tenure_48_Months__c != null
            &&
            crossSell.CRM_Tenure_48_Months__c > maximumAmount
        ) {
            maximumAmount =
                crossSell.CRM_Tenure_48_Months__c;
            
            maximumTenure = 48;
        }
        String firstName = 'Customer';

        if (
            crossSell.CRM_Loan_Opportunity__r != null &&
            crossSell.CRM_Loan_Opportunity__r.Account != null &&
            String.isNotBlank(
                crossSell.CRM_Loan_Opportunity__r.Account.FirstName
            )
        ) {
            firstName =
                crossSell.CRM_Loan_Opportunity__r.Account.FirstName;
        }
        
        
        String interestedUrl =
            'https://hfclent--uat.sandbox.my.site.com/protection/s/interested?offerId='
            +
            EncodingUtil.urlEncode(
                String.valueOf(crossSell.Id),
                'UTF-8'
            );
        
        String currentDomain = URL.getCurrentRequestUrl().toExternalForm().substringBefore(URL.getCurrentRequestUrl().getPath());
        String logoUrl = currentDomain + PageReference.forResource('herologo').getUrl();

        String termsUrl = 'https://hfcl-website-cms.s3.ap-south-1.amazonaws.com/termsandconditions_1_56b79344e9.pdf';
         String amountText = '₹' + maximumAmount.setScale(0).format();
        
        
        String tenureText =
            maximumTenure > 0
            ?
            'Up to ' + String.valueOf(maximumTenure) + ' Months'
            :
            'Flexible Tenure';
        
        
       return
        '==================================================\n' +
        '              HERO FINCORP LIMITED\n' +
                        'Logo: ' + logoUrl + '\n\n' +
        '             PRE-APPROVED LOAN OFFER\n' +
        '==================================================\n\n' +

        '--------------------------------------------------\n' +
        'PRE-APPROVED FOR YOU\n' +
        '--------------------------------------------------\n\n' +

        'You are eligible for up to:\n' +
        amountText + '\n\n' +

        'Tenure: ' + tenureText + '\n\n' +

        'I’m Interested:\n' +
        interestedUrl + '\n\n' +

        'Takes just a few minutes. No obligation until you accept.\n\n' +

        'Loan amount and tenure are indicative and subject to ' +
        'final credit approval.\n\n' +

        'Terms and Conditions:\n' +
        termsUrl + '\n\n';
}
    
    
    /*
     * ================================================================
     * APPEND CROSS SELL HTML INSIDE EMAIL BODY
     * ================================================================
     */
    private static String appendCrossSellToHtml(
        String emailBody,
        String crossSellHtml
    ) {
        
        if(String.isBlank(crossSellHtml)) {
            return emailBody;
        }
        
        String lowerBody =
            emailBody.toLowerCase();
        
        
        Integer bodyEnd =
            lowerBody.lastIndexOf('</body>');
        
        if(bodyEnd >= 0) {
            
            return
                emailBody.substring(0, bodyEnd)
                +
                crossSellHtml
                +
                emailBody.substring(bodyEnd);
        }
        
        
        Integer htmlEnd =
            lowerBody.lastIndexOf('</html>');
        
        if(htmlEnd >= 0) {
            
            return
                emailBody.substring(0, htmlEnd)
                +
                crossSellHtml
                +
                emailBody.substring(htmlEnd);
        }
        
        
        return emailBody + crossSellHtml;
    }
    
    
    /*
    Method Name    		:	fillQryDesMap
    Created By    		:	Birlasoft(Rajesh)
    Description   		: 	This method preparing simple static map on the bases of query description which used in email message tempate and solution details
    */ 
    public static Map<String, String> fillQryDesMap(){
        
        Map<String, String> queryDesVsDocNameMap =
            new Map<String, String> {
                
                CRM_Constants.VAR_QUERY_DESCRIPTION_FORECLOSURE =>
                    CRM_Constants.VAR_DOC_NAME_FORECLOSURE + ',' +
                    CRM_Constants.VAR_SOLUTION_FORECLOSURE + ',' +
                    CRM_Constants.VAR_TEMPLATE_NAME_FORECLOSURE,
                
                CRM_Constants.VAR_DOC_TYPE_FORECLOSURE =>
                    CRM_Constants.VAR_DOC_NAME_FORECLOSURE + ',' +
                    CRM_Constants.VAR_SOLUTION_FORECLOSURE + ',' +
                    CRM_Constants.VAR_TEMPLATE_NAME_FORECLOSURE,
                
                CRM_Constants.VAR_QUERY_DESCRIPTION_REPAYMENT =>
                    CRM_Constants.VAR_DOC_NAME_REPAYMENT + ',' +
                    CRM_Constants.VAR_SOLUTION_REPAYMENT + ',' +
                    CRM_Constants.VAR_TEMPLATE_NAME_REPAYMENT,
                
                CRM_Constants.VAR_DOC_TYPE_REPAYMENT =>
                    CRM_Constants.VAR_DOC_NAME_REPAYMENT + ',' +
                    CRM_Constants.VAR_SOLUTION_REPAYMENT + ',' +
                    CRM_Constants.VAR_TEMPLATE_NAME_REPAYMENT,
                
                CRM_Constants.VAR_QUERY_DESCRIPTION_WELCOMELETTER =>
                    CRM_Constants.VAR_DOC_NAME_WELCOMELETTER + ',' +
                    CRM_Constants.VAR_SOLUTION_WELCOME_LETTER + ',' +
                    CRM_Constants.VAR_TEMPLATE_NAME_WELCOME_LETTER,
                
                CRM_Constants.VAR_DOC_TYPE_WELCOME =>
                    CRM_Constants.VAR_DOC_NAME_WELCOMELETTER + ',' +
                    CRM_Constants.VAR_SOLUTION_WELCOME_LETTER + ',' +
                    CRM_Constants.VAR_TEMPLATE_NAME_WELCOME_LETTER,
                
                CRM_Constants.VAR_QUERY_DESCRIPTION_STATEMENTOFACCOUNT =>
                    CRM_Constants.VAR_DOC_NAME_STATEMENTOFACCOUNT + ',' +
                    CRM_Constants.VAR_SOLUTION_STATEMENTOFACCOUNT + ',' +
                    CRM_Constants.VAR_TEMPLATE_NAME_STATEMENTOFACCOUNT,
                
                CRM_Constants.VAR_DOC_TYPE_STATEMENTOFACCOUNT =>
                    CRM_Constants.VAR_DOC_NAME_STATEMENTOFACCOUNT + ',' +
                    CRM_Constants.VAR_SOLUTION_STATEMENTOFACCOUNT + ',' +
                    CRM_Constants.VAR_TEMPLATE_NAME_STATEMENTOFACCOUNT,
                
                CRM_Constants.VAR_QUERY_DESCRIPTION_CLOSURELETTER =>
                    CRM_Constants.VAR_DOC_NAME_CLOSURE + ',' +
                    CRM_Constants.VAR_SOLUTION_CLOSURE + ',' +
                    CRM_Constants.VAR_TEMPLATE_NAME_CLOSURE,
                
                CRM_Constants.VAR_DOC_TYPE_CLOSURE =>
                    CRM_Constants.VAR_DOC_NAME_CLOSURE + ',' +
                    CRM_Constants.VAR_SOLUTION_CLOSURE + ',' +
                    CRM_Constants.VAR_TEMPLATE_NAME_CLOSURE,
                
                CRM_Constants.VAR_DOC_TYPE_TAX_INVOICE =>
                    CRM_Constants.VAR_DOC_NAME_TAXINVOICE + ',' +
                    CRM_Constants.VAR_SOLUTION_TAXINVOICE + ',' +
                    CRM_Constants.VAR_TEMPLATE_NAME_TAXINVOICE,
                
                CRM_Constants.VAR_QUERY_DESCRIPTION_CANCELLATIONLETTER =>
                    CRM_Constants.VAR_DOC_NAME_CANCELLATIONLETTER + ',' +
                    CRM_Constants.VAR_SOLUTION_CANCELLATION_LETTER + ',' +
                    CRM_Constants.VAR_TEMPLATE_NAME_CANCELLATION_LETTER,
                
                CRM_Constants.VAR_DOC_TYPE_CANCEL =>
                    CRM_Constants.VAR_DOC_NAME_CANCELLATIONLETTER + ',' +
                    CRM_Constants.VAR_SOLUTION_CANCELLATION_LETTER + ',' +
                    CRM_Constants.VAR_TEMPLATE_NAME_CANCELLATION_LETTER,
                
                CRM_Constants.VAR_QUERY_DESCRIPTION_NOCREQUIRED =>
                    CRM_Constants.VAR_DOC_NAME_NOC_REQUIRED + ',' +
                    CRM_Constants.VAR_SOLUTION_NOCREQUIRED + ',' +
                    CRM_Constants.VAR_TEMPLATE_NAME_NOCREQUIRED,
                
                CRM_GenerateDoc_Constants.VAR_QUERY_DESCRIPTION_PROVISIONALINTERESTCERTIFICATE =>
                    CRM_GenerateDoc_Constants.VAR_DOC_NAME_PROVISIONALINTERESTCERTIFICATE + ',' +
                    CRM_GenerateDoc_Constants.VAR_SOLUTION_PROVISIONAL_CERTIFICATE + ',' +
                    CRM_GenerateDoc_Constants.VAR_TEMPLATE_NAME_PROVISIONAL_CERTIFICATE,
                
                CRM_GenerateDoc_Constants.VAR_DOC_TYPE_PROVISIONAL =>
                    CRM_GenerateDoc_Constants.VAR_DOC_NAME_PROVISIONALINTERESTCERTIFICATE + ',' +
                    CRM_GenerateDoc_Constants.VAR_SOLUTION_PROVISIONAL_CERTIFICATE + ',' +
                    CRM_GenerateDoc_Constants.VAR_TEMPLATE_NAME_PROVISIONAL_CERTIFICATE,
                
                CRM_GenerateDoc_Constants.VAR_QUERY_DESCRIPTION_FINALINTERESTCERTIFICATE =>
                    CRM_GenerateDoc_Constants.VAR_DOC_NAME_FINALINTERESTCERTIFICATE + ',' +
                    CRM_GenerateDoc_Constants.VAR_SOLUTION_FINAL_CERTIFICATE + ',' +
                    CRM_GenerateDoc_Constants.VAR_TEMPLATE_NAME_FINAL_CERTIFICATE,
                
                CRM_GenerateDoc_Constants.VAR_DOC_TYPE_FINAL =>
                    CRM_GenerateDoc_Constants.VAR_DOC_NAME_FINALINTERESTCERTIFICATE + ',' +
                    CRM_GenerateDoc_Constants.VAR_SOLUTION_FINAL_CERTIFICATE + ',' +
                    CRM_GenerateDoc_Constants.VAR_TEMPLATE_NAME_FINAL_CERTIFICATE,
                
                //CRM_Constants.VAR_NOC_REQUIRED => CRM_Constants.VAR_DOC_NAME_CLOSURE + ',' + CRM_Constants.VAR_SOLUTION_CLOSURE + ',' + CRM_Constants.VAR_TEMPLATE_NAME_CLOSURE,
                
                CRM_Constants.VAR_DOC_TYPE_CLOSURE =>
                    CRM_Constants.VAR_DOC_NAME_CLOSURE + ',' +
                    CRM_Constants.VAR_SOLUTION_CLOSURE + ',' +
                    CRM_Constants.VAR_TEMPLATE_NAME_CLOSURE,
                
                CRM_GenerateDoc_Constants.VAR_QUERY_DESCRIPTION_BALANCECONFIRMATIONLETTER =>
                    CRM_GenerateDoc_Constants.VAR_DOC_NAME_BALANCECONFIRMATIONLETTER + ',' +
                    CRM_GenerateDoc_Constants.VAR_SOLUTION_BALANCE_CONFIRMATION_LETTER + ',' +
                    CRM_GenerateDoc_Constants.VAR_TEMPLATE_NAME_BALANCE_CONFIRMATION_LETTER,
                
                CRM_GenerateDoc_Constants.VAR_DOC_TYPE_BALANCECONFIRMATION =>
                    CRM_GenerateDoc_Constants.VAR_DOC_NAME_BALANCECONFIRMATIONLETTER + ',' +
                    CRM_GenerateDoc_Constants.VAR_SOLUTION_BALANCE_CONFIRMATION_LETTER + ',' +
                    CRM_GenerateDoc_Constants.VAR_TEMPLATE_NAME_BALANCE_CONFIRMATION_LETTER
            };
        
        return queryDesVsDocNameMap;
    }
    
    
    /*
    Method Name    		:	getSoution
    Created By    		:	Birlasoft(Rajesh)
    Description   		: 	This method is used to get solution details on the bases of task query description
    */ 
    public static String getSoution(
        Departmental_Task__c tskRecord,
        Map<String,String> queryDesVsDocNameMap
    ) {
        
        String solutionStr;
        
        if(
            queryDesVsDocNameMap.ContainsKey(
                tskRecord.CRM_CaseId__r
                    .CRM_Sub_Query_Descriptions__c
            )
        ) {
            
            List<String> valueList =
                queryDesVsDocNameMap
                    .get(
                        tskRecord.CRM_CaseId__r
                            .CRM_Sub_Query_Descriptions__c
                    )
                    .split(',');
            
            solutionStr =
                valueList[1];
            
        }
        else if(
            CRM_Constants.VAR_EMI_UPDATE_QUERY_DESCRIPTION.contains(
                CRM_Constants.VAR_QUERY_DESCRIPTION_STATEMENTOFACCOUNT
            )
        ) {
            
            solutionStr =
                CRM_Constants.VAR_SOLUTION_STATEMENTOFACCOUNT;
        }
        
        return solutionStr;
    }
}
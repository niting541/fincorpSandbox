/*
Class Name    		:	CRM_SendEmailThroughAlert  
Created By    		:	Khuldeep P
Creation date 		:	18/09/2025
Description   		:   Class used to send email for Entire CRM
Test Class          :   CRM_Email_Verification_Test
*/
public without sharing class CRM_SendEmailThroughAlert {
    
    @InvocableMethod(label='Send Email Through Apex')
    public static void sendEmailUsingAlert(List<alertWrapper> requests) {

        Map<String, Object> fieldsToInsertIntLog;
        String caseIdForCatchBlock;
        Boolean isInsuranceCase = false;
        List<String> insuranceManagerEmails = new List<String>();

        try {

            // =========================================================
            // INITIAL COLLECTIONS
            // =========================================================

            Set<String> emailTemplateNames = new Set<String>();
            Set<Id> recordIds = new Set<Id>();
            Set<Id> contactIds = new Set<Id>();

            // =========================================================
            // COLLECT REQUEST RECORD IDS
            // =========================================================

            for (alertWrapper req : requests) {

                if (req != null && req.recordId != null) {
                    recordIds.add(req.recordId);
                }
            }

            if (recordIds.isEmpty()) {
                return;
            }

            // =========================================================
            // GET CASES
            // =========================================================

            List<Case> cases = [
                SELECT
                    Id,
                    CRM_Cross_Sell__c,
                    CRM_App_Id__c,
                    ContactEmail,
                    SuppliedEmail,
                    ContactId,
                    CRM_Case_Source_Email__c,
                    OwnerId,
                    CRM_Email_Communication_Language__c,
                    CRM_Sales_User_Email__c,
                    CRM_RTO_Mail_ID__c,
                    CRM_New_Email_Id__c,
                    RecordType.Name,
                    Status,
                    CRM_Query_Type__c,
                    CRM_Cross_Sell_Email_Sent__c
                FROM Case
                WHERE Id IN :recordIds
            ];

            Map<Id, Case> caseMap =
                new Map<Id, Case>(cases);

            // =========================================================
            // CROSS SELL
            //
            // Only Closed Cases
            // AND Cross Sell email not already sent
            // =========================================================

            Set<Id> opportunityIds =
                new Set<Id>();

            Set<Id> caseCrossSellIds =
                new Set<Id>();

            for (Case caseRecord : cases) {

                if (
                    caseRecord.Status == CRM_Constants.VAR_CLOSED
                    &&
                    caseRecord.CRM_Query_Type__c != CRM_Constants.VAR_QUERY_TYPE_COMPLAINT
                    &&
                    caseRecord.CRM_Cross_Sell_Email_Sent__c != true
                ) {

                    if (caseRecord.CRM_App_Id__c != null) {
                        opportunityIds.add(
                            caseRecord.CRM_App_Id__c
                        );
                    }

                    if (caseRecord.CRM_Cross_Sell__c != null) {
                        caseCrossSellIds.add(
                            caseRecord.CRM_Cross_Sell__c
                        );
                    }
                }
            }

            // =========================================================
            // CROSS SELL MAP BY OPPORTUNITY
            // =========================================================

            Map<Id, CRM_Cross_Sell__c>
                opportunityToCrossSellMap =
                new Map<Id, CRM_Cross_Sell__c>();

            // =========================================================
            // CROSS SELL MAP BY CASE CROSS SELL ID
            // =========================================================

            Map<Id, CRM_Cross_Sell__c>
                crossSellIdMap =
                new Map<Id, CRM_Cross_Sell__c>();

            // =========================================================
            // QUERY CROSS SELL RECORDS
            //
            // We query both:
            // 1. By Opportunity
            // 2. By Case.CRM_Cross_Sell__c
            //
            // This makes the lookup more reliable.
            // =========================================================

            if (
                !opportunityIds.isEmpty()
                ||
                !caseCrossSellIds.isEmpty()
            ) {

                for (CRM_Cross_Sell__c crossSellRecord : [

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
                    WHERE
                        (
                            CRM_Loan_Opportunity__c IN :opportunityIds
                            OR
                            Id IN :caseCrossSellIds
                        )
                        AND CRM_Cross_Sell_Status__c = 'Not Pitched'
                ]) {

                    // Map by Cross Sell Id
                    crossSellIdMap.put(
                        crossSellRecord.Id,
                        crossSellRecord
                    );

                    // Map by Opportunity
                    if (
                        crossSellRecord.CRM_Loan_Opportunity__c != null
                        &&
                        !opportunityToCrossSellMap.containsKey(
                            crossSellRecord.CRM_Loan_Opportunity__c
                        )
                    ) {

                        opportunityToCrossSellMap.put(
                            crossSellRecord.CRM_Loan_Opportunity__c,
                            crossSellRecord
                        );
                    }
                }
            }

            // =========================================================
            // PREPARE TEMPLATE NAMES / CONTACT IDS
            // =========================================================

            for (alertWrapper req : requests) {

                if (req == null || req.recordId == null) {
                    continue;
                }

                Case currentCase =
                    caseMap.get(req.recordId);

                if (currentCase == null) {
                    continue;
                }

                // =====================================================
                // LANGUAGE TEMPLATE
                // =====================================================

                if (
                    String.isNotBlank(
                        currentCase.CRM_Email_Communication_Language__c
                    )
                    &&
                    !currentCase.CRM_Email_Communication_Language__c
                        .equalsIgnoreCase(
                            CRM_Constants.VAR_ENG
                        )
                ) {

                    req.templateName =
                        req.templateName
                        +
                        '_'
                        +
                        currentCase.CRM_Email_Communication_Language__c;
                }

                emailTemplateNames.add(
                    req.templateName
                );

                // =====================================================
                // CONTACT
                // =====================================================

                if (currentCase.ContactId != null) {

                    contactIds.add(
                        currentCase.ContactId
                    );
                }

                // =====================================================
                // INSURANCE
                // =====================================================

                if (
                    currentCase.RecordType != null
                    &&
                    currentCase.RecordType.Name == 'Insurance'
                ) {

                    isInsuranceCase = true;
                }
            }

            // =========================================================
            // INSURANCE MANAGER EMAILS
            // =========================================================

            if (isInsuranceCase) {

                for (User u : [

                    SELECT
                        Id,
                        Email
                    FROM User
                    WHERE
                        Profile.Name = 'Insurance Manager'
                        AND IsActive = true
                        AND Email != null

                ]) {

                    insuranceManagerEmails.add(
                        u.Email
                    );
                }
            }

            // =========================================================
            // CONTACT -> ACCOUNT MAP
            // =========================================================

            Map<Id, Account>
                contactIdToAccountMap =
                new Map<Id, Account>();

            if (!contactIds.isEmpty()) {

                for (Account acc : [

                    SELECT
                        Id,
                        PersonEmail,
                        PersonContact.Id,
                        PersonEmailBouncedReason,
                        PersonEmailBouncedDate
                    FROM Account
                    WHERE PersonContact.Id IN :contactIds

                ]) {

                    contactIdToAccountMap.put(
                        acc.PersonContact.Id,
                        acc
                    );
                }
            }

            // =========================================================
            // EMAIL TEMPLATES
            // =========================================================

            List<EmailTemplate> emailTemplates = [

                SELECT
                    Id,
                    DeveloperName,
                    HtmlValue,
                    Name,
                    Subject
                FROM EmailTemplate
                WHERE DeveloperName IN :emailTemplateNames

            ];

            Map<String, Id>
                templateNameToIdMap =
                new Map<String, Id>();

            Map<String, String>
                templateDevNameToLabelMap =
                new Map<String, String>();

            for (EmailTemplate et : emailTemplates) {

                templateNameToIdMap.put(
                    et.DeveloperName,
                    et.Id
                );

                templateDevNameToLabelMap.put(
                    et.DeveloperName,
                    et.Name
                );
            }

            // =========================================================
            // ORG WIDE EMAIL ADDRESS
            // =========================================================

            Map<String, OrgWideEmailAddress>
                owdMap =
                new Map<String, OrgWideEmailAddress>();

            for (OrgWideEmailAddress owea : [

                SELECT
                    Id,
                    DisplayName,
                    Address
                FROM OrgWideEmailAddress
                WHERE
                    Address IN (
                        :System.Label.CRM_CustomerCare_OWEA,
                        :System.Label.CRM_Nodal_Officer_Email,
                        :System.Label.CRM_InsuranceEmail
                    )

            ]) {

                owdMap.put(
                    owea.Address,
                    owea
                );
            }

            // =========================================================
            // EMAIL LISTS
            // =========================================================

            List<Messaging.SingleEmailMessage>
                emailsToSend =
                new List<Messaging.SingleEmailMessage>();

            // Case Id corresponding exactly to emailsToSend index
            List<Id>
                emailCaseIds =
                new List<Id>();

            // Request corresponding exactly to emailsToSend index
            List<alertWrapper>
                emailRequests =
                new List<alertWrapper>();

            // Cases where Cross Sell was actually added
            Set<Id>
                crossSellEmailCaseIds =
                new Set<Id>();

            // =========================================================
            // BUILD EMAILS
            // =========================================================

            for (alertWrapper req : requests) {

                if (req == null || req.recordId == null) {
                    continue;
                }

                caseIdForCatchBlock =
                    req.recordId;

                Id templateId =
                    templateNameToIdMap.get(
                        req.templateName
                    );

                Case currentCase =
                    caseMap.get(
                        req.recordId
                    );

                Boolean suppliedEmailPresent =
                    false;

                // =====================================================
                // TEMPLATE + CASE CHECK
                // =====================================================

                if (
                    templateId != null
                    &&
                    currentCase != null
                ) {

                    List<String>
                        toAddresses =
                        new List<String>();

                    List<String>
                        ccAddresses =
                        new List<String>();

                    // =================================================
                    // RTO EMAIL
                    // =================================================

                    if (
                        req.templateName ==
                        CRM_Constants.VAR_CRM_RTO_AUTH_NOC_APPROVAL_TASK_APPROVED
                        ||
                        req.templateName ==
                        CRM_Constants.VAR_CRM_RTO_AUTH_NOC_APPROVAL_TASK_REJECT
                    ) {

                        if (
                            String.isNotBlank(
                                currentCase.CRM_RTO_Mail_ID__c
                            )
                        ) {

                            toAddresses.add(
                                currentCase.CRM_RTO_Mail_ID__c
                            );
                        }

                        if (
                            String.isNotBlank(
                                currentCase.CRM_Sales_User_Email__c
                            )
                        ) {

                            toAddresses.add(
                                currentCase.CRM_Sales_User_Email__c
                            );
                        }

                    } else {

                        // =============================================
                        // NORMAL CUSTOMER EMAIL
                        // =============================================

                        if (
                            String.isNotBlank(
                                currentCase.SuppliedEmail
                            )
                            &&
                            (
                                String.isBlank(
                                    currentCase.ContactEmail
                                )
                                ||
                                currentCase.SuppliedEmail !=
                                currentCase.ContactEmail
                            )
                        ) {

                            suppliedEmailPresent = true;

                            toAddresses.add(
                                currentCase.SuppliedEmail
                            );

                            if (
                                String.isNotBlank(
                                    currentCase.CRM_New_Email_Id__c
                                )
                            ) {

                                toAddresses.add(
                                    currentCase.CRM_New_Email_Id__c
                                );
                            }

                        } else if (
                            String.isNotBlank(
                                currentCase.ContactEmail
                            )
                        ) {

                            toAddresses.add(
                                currentCase.ContactEmail
                            );

                            if (
                                String.isNotBlank(
                                    currentCase.CRM_New_Email_Id__c
                                )
                            ) {

                                toAddresses.add(
                                    currentCase.CRM_New_Email_Id__c
                                );
                            }

                        } else if (
                            String.isNotBlank(
                                currentCase.CRM_New_Email_Id__c
                            )
                        ) {

                            toAddresses.add(
                                currentCase.CRM_New_Email_Id__c
                            );
                        }
                    }

                    // =================================================
                    // CREATE EMAIL
                    // =================================================

                    if (!toAddresses.isEmpty()) {

                        Id contactIdToUse = null;

                        if (
                            currentCase.ContactId != null
                        ) {

                            Account acc =
                                contactIdToAccountMap.get(
                                    currentCase.ContactId
                                );

                            if (
                                acc != null
                                &&
                                String.isNotBlank(
                                    acc.PersonEmail
                                )
                                &&
                                !suppliedEmailPresent
                            ) {

                                contactIdToUse =
                                    currentCase.ContactId;
                            }
                        }

                        // =================================================
                        // RENDER EMAIL TEMPLATE
                        // =================================================

                        Messaging.SingleEmailMessage mail =
                            Messaging.renderStoredEmailTemplate(
                                (String)templateId,
                                contactIdToUse,
                                (String)currentCase.Id
                            );
                            System.debug('######## CRM_SendEmailThroughAlert EXECUTED ########');
                            System.debug('######## CASE ID = ' + currentCase.Id);
                            System.debug('######## TEMPLATE = ' + req.templateName);
                            System.debug('######## CASE STATUS = ' + currentCase.Status);
                            System.debug('######## APP ID = ' + currentCase.CRM_App_Id__c);
                            System.debug('######## CROSS SELL MAP SIZE = ' + opportunityToCrossSellMap.size());

                        // =================================================
                        // GET HTML BODY
                        // =================================================

                        String htmlBody =
                            mail.getHtmlBody();

                        // =================================================
                        // PLAIN TEXT FALLBACK
                        //
                        // If template has no HTML body,
                        // convert plain text into HTML.
                        // =================================================

                        if (
                            String.isBlank(
                                htmlBody
                            )
                        ) {

                            String textBody =
                                mail.getPlainTextBody();

                            if (
                                String.isNotBlank(
                                    textBody
                                )
                            ) {

                                htmlBody =
                                    textBody
                                        .escapeHtml4()
                                        .replace(
                                            '\r\n',
                                            '<br/>'
                                        )
                                        .replace(
                                            '\n',
                                            '<br/>'
                                        )
                                        .replace(
                                            '\r',
                                            '<br/>'
                                        );

                            } else {

                                htmlBody = '';
                            }
                        }

                        // =================================================
                        // FIND CROSS SELL RECORD
                        //
                        // FIRST:
                        // Case.CRM_Cross_Sell__c
                        //
                        // SECOND:
                        // Case.CRM_App_Id__c -> Opportunity
                        // =================================================

                        CRM_Cross_Sell__c
                            crossSellRecord;

                        if (
                            currentCase.CRM_Cross_Sell__c != null
                        ) {

                            crossSellRecord =
                                crossSellIdMap.get(
                                    currentCase.CRM_Cross_Sell__c
                                );
                        }

                        // =================================================
                        // FALLBACK TO OPPORTUNITY
                        // =================================================

                        if (
                            crossSellRecord == null
                            &&
                            currentCase.CRM_App_Id__c != null
                        ) {

                            crossSellRecord =
                                opportunityToCrossSellMap.get(
                                    currentCase.CRM_App_Id__c
                                );
                        }

                        // =================================================
                        // CROSS SELL
                        // =================================================

                        if (
                            crossSellRecord != null
                            &&
                            currentCase.Status == CRM_Constants.VAR_CLOSED
                            &&
                            currentCase.CRM_Query_Type__c != CRM_Constants.VAR_QUERY_TYPE_COMPLAINT
                            &&
                            currentCase.CRM_Cross_Sell_Email_Sent__c != true
                        ) {

                            crossSellEmailCaseIds.add(
                                currentCase.Id
                            );

                            // =================================================
                            // MAXIMUM OFFER
                            // =================================================

                            Map<String, Object>
                                offerDetails =
                                getMaximumOfferDetails(
                                    crossSellRecord
                                );

                            Decimal maximumAmount =
                                (Decimal)
                                offerDetails.get(
                                    'amount'
                                );

                            Integer maximumTenure =
                                (Integer)
                                offerDetails.get(
                                    'tenure'
                                );

                            // =================================================
                            // INTERESTED URL
                            // =================================================

                            String interestedUrl =
                                'https://hfclent--uat.sandbox.my.site.com/protection/s/interested?offerId='
                                +
                                EncodingUtil.urlEncode(
                                    String.valueOf(
                                        crossSellRecord.Id
                                    ),
                                    'UTF-8'
                                );
                                                    
                            // =========================================================
                            // CROSS SELL HTML - HERO FINCORP DESIGN
                            // Amount, tenure and interested URL are dynamic.
                            // =========================================================

                            String amountText = maximumAmount == null
                                ? '0'
                                : maximumAmount.format();

                            String tenureText = String.valueOf(maximumTenure);

                            String safeInterestedUrl =
                                interestedUrl.escapeHtml4();
                            
                            String firstName = CRM_GenerateDoc_Constants.PENDING_CUSTOMER;

                            if (crossSellRecord.CRM_Loan_Opportunity__r != null &&
                                crossSellRecord.CRM_Loan_Opportunity__r.Account != null &&
                                String.isNotBlank(crossSellRecord.CRM_Loan_Opportunity__r.Account.FirstName)) {
                                firstName = crossSellRecord.CRM_Loan_Opportunity__r.Account.FirstName;
                            }

                            // Escape dynamic text before placing it inside HTML.
                            firstName = firstName.escapeHtml4();

                            // Logo from the Salesforce Static Resource.
                            String currentDomain = URL.getCurrentRequestUrl().toExternalForm().substringBefore(URL.getCurrentRequestUrl().getPath());
                            String logoUrl = currentDomain + PageReference.forResource('herologo').getUrl();

                            String termsUrl = 'https://hfcl-website-cms.s3.ap-south-1.amazonaws.com/termsandconditions_1_56b79344e9.pdf';

                            String crossSellHtml =
                                '<!-- Cross Sell Offer Block -->' +

                                '<table role="presentation" width="100%" cellpadding="0" cellspacing="0" border="0" ' +
                                'style="background:#EDFFE8;">' +

                                '<tr><td align="center" style="padding:20px 12px;">' +

                                // Hero FinCorp logo header
                                '<table role="presentation" width="100%" cellpadding="0" cellspacing="0" border="0" ' +
                                'style="background:#ffffff;border-radius:12px 12px 0 0;">' +

                                '<tr><td align="center" style="padding:20px 28px;border-bottom:4px solid #47EE40;">' +

                                '<img src="' + logoUrl.escapeHtml4() + '" ' +
                                'alt="Hero FinCorp" width="140" ' +
                                'style="display:block;width:140px;max-width:140px;height:auto;border:0;" />' +

                                '</td></tr></table>' +

                                '<table role="presentation" width="560" cellpadding="0" cellspacing="0" border="0" ' +
                                'style="width:100%;max-width:560px;background:#ffffff;border-radius:12px;border:1px solid #d5e6d9;">' +

                                // HEADER BAND
                                '<tr><td align="center" style="background:#174035;padding:26px 24px 22px;">' +

                                '<div style="font-family:Calibri,Arial,sans-serif;font-size:12px;' +
                                'letter-spacing:2px;color:#47EE40;font-weight:bold;text-transform:uppercase;">' +
                                'Pre-approved for you</div>' +

                                '<div style="font-family:Cambria,Georgia,serif;font-size:26px;' +
                                'line-height:32px;color:#ffffff;font-weight:bold;padding-top:8px;">' +
                                'Your loan offer is ready,' +  firstName +
                                '</div>' +

                                '</td></tr>' +

                                // ELIGIBLE AMOUNT
                                '<tr><td align="center" style="padding:28px 24px 8px;">' +

                                '<div style="font-family:Calibri,Arial,sans-serif;font-size:14px;color:#3F6B58;">' +
                                'You are eligible for up to</div>' +

                                '<div style="font-family:Cambria,Georgia,serif;font-size:42px;' +
                                'line-height:52px;color:#174035;font-weight:bold;">' +
                                '&#8377;' + amountText +
                                '</div>' +

                                '</td></tr>' +

                                // TENURE
                                '<tr><td style="padding:12px 24px 4px;">' +

                                '<table role="presentation" width="100%" cellpadding="0" cellspacing="0" border="0">' +

                                '<tr><td width="100%" align="center" ' +
                                'style="background:#EDFFE8;border-radius:8px;padding:14px 8px;' +
                                'font-family:Calibri,Arial,sans-serif;">' +

                                '<div style="font-size:12px;color:#3F6B58;text-transform:uppercase;' +
                                'letter-spacing:1px;">Tenure</div>' +

                                '<div style="font-size:20px;color:#174035;font-weight:bold;padding-top:2px;">' +
                                'Up to ' + tenureText + ' months' +
                                '</div>' +

                                '</td></tr></table></td></tr>' +

                                // INTERESTED BUTTON
                                '<tr><td align="center" style="padding:26px 24px 8px;">' +

                                '<table role="presentation" cellpadding="0" cellspacing="0" border="0">' +

                                '<tr><td align="center" bgcolor="#174035" style="border-radius:28px;">' +

                                '<a href="' + safeInterestedUrl + '" target="_blank" ' +
                                'style="display:inline-block;padding:15px 44px;' +
                                'font-family:Calibri,Arial,sans-serif;font-size:17px;font-weight:bold;' +
                                'color:#ffffff;text-decoration:none;border-radius:28px;border:2px solid #47EE40;">' +

                                'I&rsquo;m Interested &rarr;' +

                                '</a></td></tr></table></td></tr>' +

                                // SUPPORTING TEXT
                                '<tr><td align="center" style="padding:6px 24px 24px;' +
                                'font-family:Calibri,Arial,sans-serif;font-size:13px;color:#3F6B58;">' +

                                'Takes just a few minutes. No obligation until you accept.' +

                                '</td></tr>' +

                                // OFFER DISCLAIMER
                                '<tr><td style="border-top:1px solid #e3eee6;padding:14px 24px 18px;' +
                                'font-family:Calibri,Arial,sans-serif;font-size:11px;line-height:16px;color:#6b7f74;">' +

                                'Loan amount and tenure are indicative and subject to final credit approval. ' +
                                '<a href="' + termsUrl + '" target="_blank" ' +
                                'style="color:#174035;font-weight:bold;text-decoration:underline;">' +

                                'Terms and Conditions' +

                                '</td></tr>' +

                                '</table></td></tr></table>' +

                                '<!-- End Cross Sell Offer Block -->';

                            // Insert the offer block into the existing email HTML.
                            // Do not replace the existing email template.
                            htmlBody = appendCrossSellHtml(htmlBody, crossSellHtml);

                        }

                        // =================================================
                        // SET FINAL HTML BODY
                        // =================================================

                        mail.setHtmlBody(
                            htmlBody
                        );

                        // =================================================
                        // EMAIL SETTINGS
                        // =================================================

                        mail.setWhatId(
                            currentCase.Id
                        );

                        mail.setToAddresses(
                            toAddresses
                        );

                        mail.setSaveAsActivity(
                            true
                        );

                        // =================================================
                        // ORG WIDE EMAIL ADDRESS
                        // =================================================

                        if (
                            currentCase.CRM_Case_Source_Email__c
                            != null
                        ) {

                            if (
                                currentCase.CRM_Case_Source_Email__c
                                    .EqualsIgnoreCase(
                                        System.Label.CRM_Customer_care_Email
                                    )
                            ) {

                                mail.setOrgWideEmailAddressId(
                                    owdMap.get(
                                        System.Label.CRM_CustomerCare_OWEA
                                    ).Id
                                );

                            } else if (
                                currentCase.CRM_Case_Source_Email__c
                                    .EqualsIgnoreCase(
                                        System.Label.CRM_Nodal_Officer_Email
                                    )
                            ) {

                                mail.setOrgWideEmailAddressId(
                                    owdMap.get(
                                        System.Label.CRM_Nodal_Officer_Email
                                    ).Id
                                );

                            } else if (
                                currentCase.CRM_Case_Source_Email__c
                                    .EqualsIgnoreCase(
                                        System.Label.CRM_InsuranceEmail
                                    )
                            ) {

                                mail.setOrgWideEmailAddressId(
                                    owdMap.get(
                                        System.Label.CRM_InsuranceEmail
                                    ).Id
                                );
                            }

                        } else if (
                            currentCase.RecordType != null
                            &&
                            currentCase.RecordType.Name ==
                                'Insurance'
                        ) {

                            mail.setOrgWideEmailAddressId(
                                owdMap.get(
                                    System.Label.CRM_InsuranceEmail
                                ).Id
                            );

                            if (
                                req.templateName.startsWith(
                                    'CRM_Auto_Acknowledgment_Email_On_Case_TAT_Overshoot'
                                )
                                &&
                                !insuranceManagerEmails.isEmpty()
                            ) {

                                mail.setCcAddresses(
                                    insuranceManagerEmails
                                );
                            }

                        } else {

                            mail.setOrgWideEmailAddressId(
                                owdMap.get(
                                    System.Label.CRM_CustomerCare_OWEA
                                ).Id
                            );
                        }

                        // =================================================
                        // IMPORTANT
                        //
                        // Keep these lists synchronized.
                        // =================================================

                        emailsToSend.add(
                            mail
                        );

                        emailCaseIds.add(
                            currentCase.Id
                        );

                        emailRequests.add(
                            req
                        );
                    }

                    caseIdForCatchBlock = null;

                } else {

                    String errorMsg =
                        'Template Id or case record Not found'
                        +
                        ' Email Template ID : '
                        +
                        templateId
                        +
                        ' and CaseId: '
                        +
                        req.recordId;

                    fieldsToInsertIntLog =
                        new Map<String, Object>{
                            CRM_Constants.VAR_CRM_FLOW_NAME =>
                                'Send Email Through Apex',

                            CRM_Constants.VAR_CRM_DESCRITPION =>
                                errorMsg
                        };

                    if (
                        req.recordId != null
                    ) {

                        fieldsToInsertIntLog.put(
                            CRM_Constants.VAR_CRM_CASE,
                            req.recordId
                        );
                    }

                    CRM_CalloutUtil.logIntegrationError(
                        fieldsToInsertIntLog
                    );
                }
            }

            // =========================================================
            // SEND EMAILS
            // =========================================================

            if (!emailsToSend.isEmpty()) {

                Messaging.SendEmailResult[] results =
                    Messaging.sendEmail(
                        emailsToSend,
                        false
                    );

                List<CRM_CreateEmail_Message.CRM_Request>
                    successReqs =
                    new List<CRM_CreateEmail_Message.CRM_Request>();

                List<Case>
                    casesToUpdate =
                    new List<Case>();

                // =====================================================
                // RESULTS MAP EXACTLY TO emailsToSend
                // =====================================================

                for (
                    Integer i = 0;
                    i < results.size();
                    i++
                ) {

                    Messaging.SendEmailResult emailRes =
                        results[i];

                    alertWrapper req =
                        emailRequests[i];

                    // =================================================
                    // EMAIL FAILURE
                    // =================================================

                    if (
                        !emailRes.isSuccess()
                    ) {

                        for (
                            Messaging.SendEmailError err :
                            emailRes.getErrors()
                        ) {

                            String errorMsg =
                                'StatusCode: '
                                +
                                err.getStatusCode()
                                +
                                ', Message: '
                                +
                                err.getMessage()
                                +
                                ', Fields: '
                                +
                                String.valueOf(
                                    err.getFields()
                                );

                            fieldsToInsertIntLog =
                                new Map<String, Object>{
                                    CRM_Constants.VAR_CRM_FLOW_NAME =>
                                        'Send Email Failure',

                                    CRM_Constants.VAR_CRM_DESCRITPION =>
                                        errorMsg
                                };

                            if (
                                req.recordId != null
                            ) {

                                fieldsToInsertIntLog.put(
                                    CRM_Constants.VAR_CRM_CASE,
                                    req.recordId
                                );
                            }

                            CRM_CalloutUtil.logIntegrationError(
                                fieldsToInsertIntLog
                            );
                        }
                    }

                    // =================================================
                    // EMAIL SUCCESS
                    // =================================================

                    if (
                        emailRes.isSuccess()
                    ) {

                        CRM_CreateEmail_Message.CRM_Request
                            crmReq =
                            new CRM_CreateEmail_Message.CRM_Request();

                        crmReq.caseid =
                            String.valueOf(
                                req.recordId
                            );

                        crmReq.TemplateName =
                            templateDevNameToLabelMap.get(
                                req.templateName
                            );

                        successReqs.add(
                            crmReq
                        );

                        // =============================================
                        // CROSS SELL EMAIL SUCCESSFULLY SENT
                        // =============================================

                        Id sentCaseId =
                            emailCaseIds[i];

                        if (
                            crossSellEmailCaseIds.contains(
                                sentCaseId
                            )
                        ) {

                            casesToUpdate.add(
                                new Case(
                                    Id = sentCaseId,
                                    CRM_Cross_Sell_Email_Sent__c = true
                                )
                            );
                        }
                    }
                }

                // =====================================================
                // UPDATE CROSS SELL SENT FLAG
                // =====================================================

                if (
                    !casesToUpdate.isEmpty()
                ) {

                    update casesToUpdate;
                }

                // =====================================================
                // EXISTING LOGIC
                // =====================================================

                if (
                    !successReqs.isEmpty()
                ) {

                    //CRM_CreateEmail_Message.SaveEmailData(successReqs);
                }
            }

        } catch (Exception ex) {

            System.debug(
                'ERROR: ' +
                ex.getMessage()
            );

            String errorMsg =
                CRM_Constants.VAR_ERROR_DESCRIPTION
                +
                '::'
                +
                ex.getMessage()
                +
                '-'
                +
                CRM_Constants.VAR_LINE_NO_BREAK
                +
                '::'
                +
                ex.getLineNumber();

            fieldsToInsertIntLog =
                new Map<String, Object>{
                    CRM_Constants.VAR_CRM_FLOW_NAME =>
                        'Send Email Through Apex Failed',

                    CRM_Constants.VAR_CRM_DESCRITPION =>
                        errorMsg
                };

            if (
                String.isNotBlank(
                    caseIdForCatchBlock
                )
            ) {

                fieldsToInsertIntLog.put(
                    CRM_Constants.VAR_CRM_CASE,
                    caseIdForCatchBlock
                );
            }

            CRM_CalloutUtil.logIntegrationError(
                fieldsToInsertIntLog
            );
        }
    }
    /**
 * Appends Cross Sell HTML to the existing email template.
 *
 * Preserves the original template content, including its logo,
 * terms and conditions, and footer.
 *
 * Inserts the Cross Sell section before the closing body/html tag
 * when available; otherwise, appends it to the end.
 */
    private static String appendCrossSellHtml(
        String existingHtml,
        String crossSellHtml
    ) {
        if (String.isBlank(crossSellHtml)) {
            return existingHtml;
        }

        if (String.isBlank(existingHtml)) {
            return crossSellHtml;
        }

        String lowerHtml = existingHtml.toLowerCase();
        Integer bodyClosingIndex = lowerHtml.lastIndexOf('</body>');

        if (bodyClosingIndex >= 0) {
            return existingHtml.substring(0, bodyClosingIndex)
                + crossSellHtml
                + existingHtml.substring(bodyClosingIndex);
        }

        Integer htmlClosingIndex = lowerHtml.lastIndexOf('</html>');

        if (htmlClosingIndex >= 0) {
            return existingHtml.substring(0, htmlClosingIndex)
                + crossSellHtml
                + existingHtml.substring(htmlClosingIndex);
        }

        return existingHtml + crossSellHtml;
    }
    public static void sendEmailAndLog(
        String toAddress,
        EmailTemplate templateRec,
        String htmlBody,
        Id relatedRecordId) {
            try {
                
                if(String.isBlank(toAddress)){
                    throw new AuraHandledException('Recipient email is required.');
                }
                
                if(templateRec == null){
                    throw new AuraHandledException('Email template not found.');
                }
                
                // Insert EmailMessage record
                EmailMessage emailMsg = new EmailMessage();
                emailMsg.ToAddress   = toAddress;
                emailMsg.Subject     = templateRec.Subject;
                emailMsg.HtmlBody    = htmlBody;
                emailMsg.MessageDate = System.now();
                emailMsg.FromAddress = System.Label.CRM_CustomerCare_OWEA;
                emailMsg.Status      = '3';
                if(relatedRecordId != null){
                    emailMsg.RelatedToId = relatedRecordId;
                    
                    if(String.valueOf(relatedRecordId).startsWith(CRM_GenerateDoc_Constants.VAR_ACCOUNTID_001)){
                        emailMsg.put(CRM_GenerateDoc_Constants.REL_ACCOUNT, relatedRecordId);
                    }
                }
                
                insert emailMsg;
                
                // Org Wide Email Address
                Id oweaId = [SELECT Id FROM OrgWideEmailAddress WHERE Address = :System.Label.CRM_CustomerCare_OWEA LIMIT 1 ].Id;
                
                // Send Email
                Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
                
                mail.setToAddresses(new String[] { toAddress });
                mail.setSubject(templateRec.Subject);
                mail.setHtmlBody(htmlBody);
                mail.setSaveAsActivity(false);
                mail.setOrgWideEmailAddressId(oweaId);
                
                Messaging.SendEmailResult[] results =  Messaging.sendEmail(new Messaging.SingleEmailMessage[] { mail });
                
                if(results == null || !results[0].isSuccess()){
                    
                    String errMsg = CRM_GenerateDoc_Constants.VAR_UNKNOWNERR;
                    
                    if(results != null &&
                       results[0].getErrors() != null &&
                       results[0].getErrors().size() > 0){
                           
                           errMsg = results[0].getErrors()[0].getMessage();
                       }
                    
                    throw new AuraHandledException(CRM_GenerateDoc_Constants.EMAIL_FAILED + errMsg);
                }
                
            } catch(Exception ex){
                throw ex;
            }
        }
        private static Map<String, Object> getMaximumOfferDetails(CRM_Cross_Sell__c crossSellRecord) {

            Decimal maximumAmount = 0;
            Integer maximumTenure = 0;

            if (crossSellRecord.CRM_Tenure_12_Months__c != null &&
                crossSellRecord.CRM_Tenure_12_Months__c > maximumAmount) {

                maximumAmount = crossSellRecord.CRM_Tenure_12_Months__c;
                maximumTenure = 12;
            }

            if (crossSellRecord.CRM_Tenure_24_Months__c != null &&
                crossSellRecord.CRM_Tenure_24_Months__c > maximumAmount) {

                maximumAmount = crossSellRecord.CRM_Tenure_24_Months__c;
                maximumTenure = 24;
            }

            if (crossSellRecord.CRM_Tenure_30_Months__c != null &&
                crossSellRecord.CRM_Tenure_30_Months__c > maximumAmount) {

                maximumAmount = crossSellRecord.CRM_Tenure_30_Months__c;
                maximumTenure = 30;
            }

            if (crossSellRecord.CRM_Tenure_36_Months__c != null &&
                crossSellRecord.CRM_Tenure_36_Months__c > maximumAmount) {

                maximumAmount = crossSellRecord.CRM_Tenure_36_Months__c;
                maximumTenure = 36;
            }

            if (crossSellRecord.CRM_Tenure_48_Months__c != null &&
                crossSellRecord.CRM_Tenure_48_Months__c > maximumAmount) {

                maximumAmount = crossSellRecord.CRM_Tenure_48_Months__c;
                maximumTenure = 48;
            }

            return new Map<String, Object>{
                'amount' => maximumAmount,
                'tenure' => maximumTenure
            };
        }
    public class alertWrapper {
        @InvocableVariable(label = 'TemplateDeveloperName')
        public String templateName;
        @InvocableVariable(label = 'recordId')
        public Id recordId;
        @InvocableVariable(label = 'Language')
        public String language;
    }
}
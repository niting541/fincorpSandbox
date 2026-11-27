public without sharing class CRM_CrossSellEmailQueueable
    implements Queueable {

    private Set<Id> caseIds;


    /*
     * ============================================================
     * CONSTRUCTOR
     * ============================================================
     */
    public CRM_CrossSellEmailQueueable(Set<Id> caseIds) {
        this.caseIds = caseIds;
    }


    /*
     * ============================================================
     * EXECUTE
     * ============================================================
     */
    public void execute(QueueableContext context) {

        if (caseIds == null || caseIds.isEmpty()) {
            return;
        }


        /*
         * ========================================================
         * 1. GET CLOSED CASES
         * ========================================================
         */
        Map<Id, Case> caseMap = new Map<Id, Case>([
            SELECT
                Id,
                Status,
                CRM_App_Id__c,
                CRM_Cross_Sell_Email_Sent__c,
                ContactEmail,
                SuppliedEmail,
                CRM_New_Email_Id__c,
                CRM_Case_Source_Email__c
            FROM Case
            WHERE Id IN :caseIds
            AND Status = :CRM_Constants.VAR_CLOSED
            AND CRM_Cross_Sell_Email_Sent__c = false
            FOR UPDATE
        ]);


        if (caseMap.isEmpty()) {
            return;
        }


        /*
         * ========================================================
         * 2. GET LATEST OUTGOING EMAIL FOR EACH CASE
         * ========================================================
         *
         * The Case was just changed from:
         *
         * OLD STATUS != Closed
         * NEW STATUS = Closed
         *
         * We now verify that an outgoing EmailMessage exists.
         *
         * This prevents sending Cross Sell email if the Case
         * was closed without an email being sent.
         */
        Map<Id, EmailMessage> latestEmailByCase =
            new Map<Id, EmailMessage>();


        for (EmailMessage email : [
            SELECT
                Id,
                ParentId,
                Subject,
                FromAddress,
                ToAddress,
                Incoming,
                MessageDate,
                Status
            FROM EmailMessage
            WHERE ParentId IN :caseMap.keySet()
            AND Incoming = false
            ORDER BY MessageDate DESC
        ]) {

            if (!latestEmailByCase.containsKey(email.ParentId)) {

                latestEmailByCase.put(
                    email.ParentId,
                    email
                );
            }
        }


        /*
         * ========================================================
         * 3. PROCESS EACH CASE
         * ========================================================
         */

        List<Messaging.SingleEmailMessage> emailsToSend =
            new List<Messaging.SingleEmailMessage>();

        List<Case> casesToMarkAsSent =
            new List<Case>();


        for (Id caseId : caseMap.keySet()) {

            Case currentCase = caseMap.get(caseId);


            /*
             * ----------------------------------------------------
             * Confirm outgoing email exists
             * ----------------------------------------------------
             */
            if (!latestEmailByCase.containsKey(caseId)) {
                System.debug(
                    'No outgoing EmailMessage found for Case: ' +
                    caseId
                );

                continue;
            }


            /*
             * ----------------------------------------------------
             * Opportunity must exist
             * ----------------------------------------------------
             */
            if (currentCase.CRM_App_Id__c == null) {
                continue;
            }


            /*
             * ----------------------------------------------------
             * Get eligible Cross Sell
             * ----------------------------------------------------
             */
            List<CRM_Cross_Sell__c> crossSellList = [
                SELECT
                    Id,
                    CRM_Loan_Opportunity__c,
                    CRM_Cross_Sell_Status__c,
                    CRM_Eligible_Amount__c,

                    CRM_Tenure_12_Months__c,
                    CRM_Tenure_24_Months__c,
                    CRM_Tenure_30_Months__c,
                    CRM_Tenure_36_Months__c,
                    CRM_Tenure_48_Months__c,

                    CRM_Loan_Opportunity__r.Account.PersonEmail

                FROM CRM_Cross_Sell__c
                WHERE CRM_Loan_Opportunity__c =
                    :currentCase.CRM_App_Id__c

                AND CRM_Cross_Sell_Status__c = 'Not Pitched'

                LIMIT 1
            ];


            /*
             * ----------------------------------------------------
             * No eligible Cross Sell
             * ----------------------------------------------------
             */
            if (crossSellList.isEmpty()) {
                continue;
            }


            CRM_Cross_Sell__c crossSellRecord =
                crossSellList[0];


            /*
             * ----------------------------------------------------
             * Customer email
             * ----------------------------------------------------
             */
            String customerEmail =
                crossSellRecord
                    .CRM_Loan_Opportunity__r
                    .Account
                    .PersonEmail;


            if (String.isBlank(customerEmail)) {
                continue;
            }


            /*
             * ----------------------------------------------------
             * Calculate maximum offer
             * ----------------------------------------------------
             */
            Map<String, Object> offerDetails =
                getMaximumOfferDetails(
                    crossSellRecord
                );


            Decimal maximumAmount =
                (Decimal) offerDetails.get('amount');

            Integer maximumTenure =
                (Integer) offerDetails.get('tenure');


            /*
             * ----------------------------------------------------
             * Interested URL
             * ----------------------------------------------------
             */
            String interestedUrl =
                'https://hfclent--uat.sandbox.my.site.com/protection/s/interested?offerId='
                +
                EncodingUtil.urlEncode(
                    String.valueOf(
                        crossSellRecord.Id
                    ),
                    'UTF-8'
                );


            /*
             * ====================================================
             * BUILD EMAIL
             * ====================================================
             */
            String htmlBody =

                '<!DOCTYPE html>' +

                '<html>' +

                '<body style="margin:0;padding:0;background-color:#F4FAF7;font-family:Arial,Helvetica,sans-serif;">' +

                '<table role="presentation" width="100%" cellspacing="0" cellpadding="0" border="0">' +

                '<tr>' +

                '<td align="center" style="padding:30px 15px;">' +

                '<table role="presentation" width="600" cellspacing="0" cellpadding="0" border="0" ' +
                'style="max-width:600px;background:#ffffff;border-radius:12px;border:1px solid #DCEBE4;">' +


                /*
                 * Header
                 */
                '<tr>' +

                '<td style="padding:28px 30px;text-align:center;border-bottom:4px solid #00D639;">' +

                '<div style="font-size:24px;font-weight:bold;color:#003B32;">' +
                'Hero FinCorp' +
                '</div>' +

                '</td>' +

                '</tr>' +


                /*
                 * Body
                 */
                '<tr>' +

                '<td style="padding:35px 30px;text-align:center;">' +

                '<div style="font-size:22px;font-weight:bold;color:#003B32;margin-bottom:18px;">' +
                'You are eligible for a pre-approved loan!' +
                '</div>' +

                '<div style="font-size:15px;line-height:1.6;color:#465A54;margin-bottom:22px;">' +
                'Good news! Based on your eligibility, you have a pre-approved loan offer from Hero FinCorp.' +
                '</div>' +


                /*
                 * Offer details
                 */
                '<table role="presentation" width="100%" cellspacing="0" cellpadding="0" border="0" ' +
                'style="background:#F3FAF7;border:1px solid #DCEBE4;border-radius:8px;margin-bottom:25px;">' +

                '<tr>' +

                '<td style="padding:18px;text-align:center;">' +

                '<div style="font-size:13px;color:#71827D;margin-bottom:5px;">' +
                'Eligible Amount' +
                '</div>' +

                '<div style="font-size:22px;font-weight:bold;color:#005B45;">' +
                'Up to ₹' +
                String.valueOf(maximumAmount) +
                '</div>' +

                '</td>' +

                '<td style="padding:18px;text-align:center;">' +

                '<div style="font-size:13px;color:#71827D;margin-bottom:5px;">' +
                'Maximum Tenure' +
                '</div>' +

                '<div style="font-size:22px;font-weight:bold;color:#005B45;">' +
                String.valueOf(maximumTenure) +
                ' Months' +
                '</div>' +

                '</td>' +

                '</tr>' +

                '</table>' +


                '<div style="font-size:15px;color:#465A54;margin-bottom:20px;">' +
                'Click below to proceed with your offer.' +
                '</div>' +


                /*
                 * Interested button
                 */
                '<table role="presentation" cellspacing="0" cellpadding="0" border="0" align="center">' +

                '<tr>' +

                '<td style="border-radius:6px;background:#005B45;">' +

                '<a href="' +
                interestedUrl +
                '"' +

                ' style="display:inline-block;padding:14px 34px;color:#ffffff;' +
                'text-decoration:none;font-size:16px;font-weight:bold;">' +

                'I\'m Interested' +

                '</a>' +

                '</td>' +

                '</tr>' +

                '</table>' +


                '<div style="font-size:13px;line-height:1.6;color:#71827D;margin-top:25px;">' +
                'Our team will contact you within 24 working hours.' +
                '</div>' +

                '</td>' +

                '</tr>' +


                /*
                 * Footer
                 */
                '<tr>' +

                '<td style="padding:18px;text-align:center;background:#F8FBFA;border-top:1px solid #E5EFEB;">' +

                '<div style="font-size:11px;color:#71827D;">' +
                'Hero FinCorp' +
                '</div>' +

                '</td>' +

                '</tr>' +

                '</table>' +

                '</td>' +

                '</tr>' +

                '</table>' +

                '</body>' +

                '</html>';


            /*
             * ====================================================
             * CREATE EMAIL
             * ====================================================
             */
            Messaging.SingleEmailMessage mail =
                new Messaging.SingleEmailMessage();


            mail.setToAddresses(
                new List<String>{
                    customerEmail
                }
            );


            mail.setSubject(
                'You are eligible for a pre-approved loan!'
            );


            mail.setHtmlBody(htmlBody);


            /*
             * Relate email to Case
             */
            mail.setWhatId(currentCase.Id);


            /*
             * Save email as Activity
             */
            mail.setSaveAsActivity(true);


            /*
             * ====================================================
             * ORG WIDE EMAIL ADDRESS
             * ====================================================
             */
            List<OrgWideEmailAddress> oweaList = [
                SELECT
                    Id,
                    Address
                FROM OrgWideEmailAddress
                WHERE Address =
                    :System.Label.CRM_CustomerCare_OWEA
                LIMIT 1
            ];


            if (!oweaList.isEmpty()) {

                mail.setOrgWideEmailAddressId(
                    oweaList[0].Id
                );
            }


            /*
             * Add email to collection
             */
            emailsToSend.add(mail);


            /*
             * Keep Case reference for successful update
             */
            casesToMarkAsSent.add(
                currentCase
            );
        }


        /*
         * ========================================================
         * 4. SEND EMAILS
         * ========================================================
         */
        if (
            emailsToSend.isEmpty()
        ) {
            return;
        }


        Messaging.SendEmailResult[] results =
            Messaging.sendEmail(
                emailsToSend,
                false
            );


        /*
         * ========================================================
         * 5. MARK SUCCESSFUL CASES
         * ========================================================
         */
        List<Case> casesToUpdate =
            new List<Case>();


        for (
            Integer i = 0;
            i < results.size();
            i++
        ) {

            Messaging.SendEmailResult result =
                results[i];


            if (
                result != null &&
                result.isSuccess()
            ) {

                Case caseToUpdate =
                    casesToMarkAsSent[i];


                caseToUpdate.CRM_Cross_Sell_Email_Sent__c =
                    true;


                casesToUpdate.add(
                    caseToUpdate
                );

            }
            else {

                /*
                 * Do not mark as sent if email failed.
                 */
                if (
                    result != null &&
                    result.getErrors() != null
                ) {

                    for (
                        Messaging.SendEmailError err :
                        result.getErrors()
                    ) {

                        System.debug(
                            'Cross Sell Email Failed: ' +
                            err.getMessage()
                        );
                    }
                }
            }
        }


        /*
         * ========================================================
         * 6. UPDATE CASE
         * ========================================================
         */
        if (!casesToUpdate.isEmpty()) {

            update casesToUpdate;
        }
    }


    /*
     * ============================================================
     * MAXIMUM ELIGIBLE AMOUNT + TENURE
     * ============================================================
     */
    private static Map<String, Object> getMaximumOfferDetails(
        CRM_Cross_Sell__c crossSellRecord
    ) {

        Decimal maximumAmount = 0;
        Integer maximumTenure = 0;


        if (
            crossSellRecord.CRM_Tenure_12_Months__c != null &&
            crossSellRecord.CRM_Tenure_12_Months__c > maximumAmount
        ) {

            maximumAmount =
                crossSellRecord.CRM_Tenure_12_Months__c;

            maximumTenure = 12;
        }


        if (
            crossSellRecord.CRM_Tenure_24_Months__c != null &&
            crossSellRecord.CRM_Tenure_24_Months__c > maximumAmount
        ) {

            maximumAmount =
                crossSellRecord.CRM_Tenure_24_Months__c;

            maximumTenure = 24;
        }


        if (
            crossSellRecord.CRM_Tenure_30_Months__c != null &&
            crossSellRecord.CRM_Tenure_30_Months__c > maximumAmount
        ) {

            maximumAmount =
                crossSellRecord.CRM_Tenure_30_Months__c;

            maximumTenure = 30;
        }


        if (
            crossSellRecord.CRM_Tenure_36_Months__c != null &&
            crossSellRecord.CRM_Tenure_36_Months__c > maximumAmount
        ) {

            maximumAmount =
                crossSellRecord.CRM_Tenure_36_Months__c;

            maximumTenure = 36;
        }


        if (
            crossSellRecord.CRM_Tenure_48_Months__c != null &&
            crossSellRecord.CRM_Tenure_48_Months__c > maximumAmount
        ) {

            maximumAmount =
                crossSellRecord.CRM_Tenure_48_Months__c;

            maximumTenure = 48;
        }


        return new Map<String, Object>{
            'amount' => maximumAmount,
            'tenure' => maximumTenure
        };
    }
}
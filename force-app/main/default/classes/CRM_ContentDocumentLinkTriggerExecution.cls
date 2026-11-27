/*
Author : Akash Sharma
Created On :07/10/2024
JIRA US : LCPS - 790
Purpose : Trigger to disable multiple options available for contentDocument
Dependent Test Class : CRM_ContentDocument_Helper_Test
*/
public without sharing class CRM_ContentDocumentLinkTriggerExecution  {

    //Added by khuldeep LCPS:896 To skip If condition when document is getting insereted by public site user
    public static Boolean bypassVisibilityOverride = false;

    // Ensure we enqueue only once per transaction even when multiple links are inserted.
    private static Boolean isBatchEnqueued = false;

    public static void filePermission(List<ContentDocumentLink> newCdlList){

        //Added by khuldeep LCPS:896
         if (bypassVisibilityOverride) return;

        for(ContentDocumentLink cdL: newCdlList){
            String linkedId = String.valueOf(cdL.LinkedEntityId);
            if(!linkedId.startsWith(CRM_Constants.VAR_USERIDPREFIX)){
                cdl.shareType = CRM_Constants.VAR_V;
                cdl.Visibility = CRM_Constants.VAR_INTERNALUSERS;
            }
        }
    }


    /*
     * ============================================================
     * PROCESS NEW FILES
     * ============================================================
     */
    public static void processNewFiles(List<ContentDocumentLink> newLinks ) {

        if (  newLinks == null ||  newLinks.isEmpty() ) {
            return;
        }


        /*
         * --------------------------------------------------------
         * RESOLVE LINKED RECORDS
         * --------------------------------------------------------
         */
        Map<Id, ContentDocumentLink> eligibleLinksById =  new Map<Id, ContentDocumentLink>();


        Set<Id> emailMessageIds = new Set<Id>();


        for ( ContentDocumentLink link : newLinks ) {

            if (link.LinkedEntityId == null || link.ContentDocumentId == null) {
                continue;
            }


            if (link.LinkedEntityId.getSObjectType() == Case.SObjectType ) {

                eligibleLinksById.put(
                    link.Id,
                    link
                );

                continue;
            }


            if (link.LinkedEntityId.getSObjectType() == EmailMessage.SObjectType  ) {

                emailMessageIds.add(link.LinkedEntityId );

                eligibleLinksById.put( link.Id,link );
            }
        }


        Map<Id, Id> caseIdByLinkedEntityId = new Map<Id, Id>();


        for ( ContentDocumentLink link :  eligibleLinksById.values()  ) {

            if ( link.LinkedEntityId.getSObjectType() == Case.SObjectType ) {

                caseIdByLinkedEntityId.put(link.LinkedEntityId,link.LinkedEntityId );
            }
        }


        if (!emailMessageIds.isEmpty()) {

            for (
                EmailMessage emailMessage :
                [
                    SELECT
                        Id,
                        ParentId,
                        RelatedToId
                    FROM EmailMessage
                    WHERE Id IN :emailMessageIds
                ]
            ) {

                Id caseId = null;


                if (
                    emailMessage.ParentId != null &&  emailMessage.ParentId.getSObjectType() == Case.SObjectType ) {

                    caseId =  emailMessage.ParentId;

                } else if (emailMessage.RelatedToId != null && emailMessage.RelatedToId.getSObjectType() == Case.SObjectType) {

                    caseId =  emailMessage.RelatedToId;
                }


                if (caseId != null) {
                    caseIdByLinkedEntityId.put( emailMessage.Id, caseId);
                }
            }
        }


        /*
         * --------------------------------------------------------
         * COLLECT CASE IDs
         * --------------------------------------------------------
         */
        Set<Id> caseIds =
            new Set<Id>();


        Set<Id> contentDocumentIds =
            new Set<Id>();


        for (
            ContentDocumentLink link :
            eligibleLinksById.values()
        ) {

            Id caseId =
                caseIdByLinkedEntityId.get(
                    link.LinkedEntityId
                );


            if (caseId == null) {
                continue;
            }


            caseIds.add(
                caseId
            );


            contentDocumentIds.add(
                link.ContentDocumentId
            );
        }


        if (
            caseIds.isEmpty() ||
            contentDocumentIds.isEmpty()
        ) {
            return;
        }


        /*
         * --------------------------------------------------------
         * EXISTING JOB KEYS
         * --------------------------------------------------------
         */
        Set<String> processingKeys =
            new Set<String>();


        for (
            CRM_FileExtract_AI__c existingJob :
            [
                SELECT
                    Processing_Key__c
                FROM CRM_FileExtract_AI__c
                WHERE
                    Processing_Key__c != null
                    AND Case__c IN :caseIds
                    AND Content_Document_Id__c IN :contentDocumentIds
            ]
        ) {

            processingKeys.add(
                existingJob.Processing_Key__c
            );
        }


        /*
         * --------------------------------------------------------
         * CREATE JOBS
         * --------------------------------------------------------
         */
        List<CRM_FileExtract_AI__c> jobs =
            new List<CRM_FileExtract_AI__c>();


        for (
            ContentDocumentLink link :
            eligibleLinksById.values()
        ) {

            Id caseId =
                caseIdByLinkedEntityId.get(
                    link.LinkedEntityId
                );


            if (caseId == null) {
                continue;
            }


            /*
             * Unique processing key.
             *
             * Case + File + Link
             */
            String processingKey =
                String.valueOf(
                    caseId
                ) +
                ':' +
                String.valueOf(
                    link.ContentDocumentId
                ) +
                ':' +
                String.valueOf(
                    link.Id
                );


            /*
             * Avoid duplicate job creation.
             */
            if (
                processingKeys.contains(
                    processingKey
                )
            ) {
                continue;
            }


            CRM_FileExtract_AI__c job =
                new CRM_FileExtract_AI__c();


            job.Case__c =
                caseId;


            job.Content_Document_Id__c =
                String.valueOf(
                    link.ContentDocumentId
                );


            job.Content_Document_Link_Id__c =
                String.valueOf(
                    link.Id
                );


            job.Status__c =
                CRM_FileExtractJobStatus.QUEUED;


            job.Processing_Attempts__c =
                0;


            job.Processing_Key__c =
                processingKey;


            jobs.add(
                job
            );


            processingKeys.add(
                processingKey
            );
        }


        /*
         * --------------------------------------------------------
         * INSERT JOBS
         * --------------------------------------------------------
         */
        if (
            !jobs.isEmpty()
        ) {

            insert jobs;
        }


        /*
         * --------------------------------------------------------
         * LAUNCH ASYNC PROCESSING
         * --------------------------------------------------------
         *
         * We launch ONE queueable for this trigger transaction.
         */
        if (
            !jobs.isEmpty() &&
            !isBatchEnqueued
        ) {

            isBatchEnqueued = true;

            // Skip if 2 batch jobs are already active; queued jobs will be picked up when they run
            Integer activeBatches = [
                SELECT COUNT()
                FROM AsyncApexJob
                WHERE ApexClass.Name = 'CRM_FileExtractBatch'
                AND Status IN ('Queued', 'Processing', 'Preparing')
            ];

            if (activeBatches < 2) {
                System.enqueueJob(new CRM_FileExtractQueueable(10));
            }
        }
    }
}
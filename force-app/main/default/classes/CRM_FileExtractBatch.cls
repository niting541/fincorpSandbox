global without sharing class CRM_FileExtractBatch
    implements Database.Batchable<SObject> {

    /*
     * ============================================================
     * START
     * ============================================================
     */
    global Database.QueryLocator start(
        Database.BatchableContext context
    ) {

        Set<String> runnableStatuses =
            CRM_FileExtractJobStatus.getBatchRunnableStatuses();

        return Database.getQueryLocator(
            [
                SELECT
                    Id,
                    Case__c,
                    Content_Document_Id__c,
                    Content_Document_Link_Id__c,
                    Status__c,
                    Summary__c,
                    Document_Type__c,
                    Raw_Response__c,
                    Error_Message__c,
                    Processing_Attempts__c,
                    Started_Date__c,
                    Completed_Date__c,
                    Processing_Key__c
                FROM CRM_FileExtract_AI__c
                WHERE Status__c IN :runnableStatuses
                ORDER BY CreatedDate ASC
            ]
        );
    }


    /*
     * ============================================================
     * EXECUTE
     * ============================================================
     */
    global void execute(
        Database.BatchableContext context,
        List<SObject> scope
    ) {
        
        for (SObject record : scope) {
            System.debug('Job ID in Batch ====>'+record.Id);
            CRM_FileExtract_AI__c job = (CRM_FileExtract_AI__c) record;


            CRM_FileExtractJobService.process(
                job
            );
        }
    }


    /*
     * ============================================================
     * FINISH
     * ============================================================
     */
    global void finish(
        Database.BatchableContext context
    ) {

        Integer pendingZipJobs = [
            SELECT COUNT()
            FROM CRM_FileExtract_AI__c
            WHERE Status__c = :CRM_FileExtractJobStatus.PENDING
        ];

        if (pendingZipJobs > 0) {
            Integer activeZipBatches = [
                SELECT COUNT()
                FROM AsyncApexJob
                WHERE ApexClass.Name = 'CRM_ZipExtractionBatch'
                AND Status IN ('Queued', 'Processing', 'Preparing')
            ];

            /*
             * Not chained under test. A test method may only run one batch, and this batch is
             * already that one, so chaining here throws
             * "No more than one executeBatch can be called from within a test method".
             * The activeZipBatches guard above cannot prevent it: AsyncApexJob returns 0 for
             * jobs queued inside the same test transaction.
             */
            if (activeZipBatches < 2 && !Test.isRunningTest()) {
                Database.executeBatch(
                    new CRM_ZipExtractionBatch(),
                    1
                );
            }
        }

        System.debug(
            LoggingLevel.INFO,
            'CRM_FileExtractBatch completed.'
        );
    }
}
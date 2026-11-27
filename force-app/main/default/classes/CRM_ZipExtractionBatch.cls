global without sharing class CRM_ZipExtractionBatch
    implements Database.Batchable<SObject> {

    /*
     * ============================================================
     * START
     * ============================================================
     */
    global Database.QueryLocator start(
        Database.BatchableContext context
    ) {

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
                WHERE Status__c = :CRM_FileExtractJobStatus.PENDING
                AND Content_Document_Id__c != null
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
            CRM_FileExtract_AI__c job =
                (CRM_FileExtract_AI__c) record;

            CRM_FileExtractJobService.processZipOnly(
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

        Integer remainingPending = [
            SELECT COUNT()
            FROM CRM_FileExtract_AI__c
            WHERE Status__c = :CRM_FileExtractJobStatus.PENDING
        ];

        if (remainingPending > 0) {
            Integer activeZipBatches = [
                SELECT COUNT()
                FROM AsyncApexJob
                WHERE ApexClass.Name = 'CRM_ZipExtractionBatch'
                AND Status IN ('Queued', 'Processing', 'Preparing')
            ];

            if (activeZipBatches < 2) {
                Database.executeBatch(
                    new CRM_ZipExtractionBatch(),
                    1
                );
            }
        }
    }
}
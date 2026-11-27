public without sharing class CRM_FileExtractQueueable
    implements Queueable {

    /*
     * ============================================================
     * BATCH SIZE
     * ============================================================
     */
    private Integer batchSize;


    /*
     * ============================================================
     * CONSTRUCTOR
     * ============================================================
     */
    public CRM_FileExtractQueueable() {

        this.batchSize = 10;
    }


    public CRM_FileExtractQueueable(
        Integer batchSize
    ) {

        this.batchSize =
            batchSize == null || batchSize <= 0
                ? 1
                : batchSize;
    }


    /*
     * ============================================================
     * EXECUTE
     * ============================================================
     */
    public void execute(
        QueueableContext context
    ) {

        Database.executeBatch(
            new CRM_FileExtractBatch(),
            batchSize
        );
    }
}
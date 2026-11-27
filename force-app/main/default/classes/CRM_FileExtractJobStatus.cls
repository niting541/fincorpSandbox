public without sharing class CRM_FileExtractJobStatus {

    public static final String QUEUED =
        'Queued';

    public static final String PROCESSING =
        'Processing';

    public static final String COMPLETED =
        'Completed';

    public static final String PENDING =
        'Pending';

    public static final String FAILED =
        'Failed';

    public static final String SKIPPED =
        'Skipped';


    public static Set<String> getBatchRunnableStatuses() {

        return new Set<String>{
            QUEUED
        };
    }
}
public without sharing class CRM_FileExtractJobService {

    private static final String ZIP_SOURCE_SIZE_LIMIT_ERROR =
        'ZIP_SOURCE_SIZE_LIMIT_EXCEEDED';

    private static final String ZIP_BATCH_CAPACITY_MESSAGE =
        'ZIP extraction queued for dedicated batch processing.';

    private static final Integer MAX_ZIP_SOURCE_BYTES = 6 * 1024 * 1024;

    /*
     * ============================================================
     * PROCESS JOB
     * ============================================================
     */
    public static void process(
        CRM_FileExtract_AI__c job
    ) {

        if (job == null) {
            return;
        }


        /*
         * --------------------------------------------------------
         * VALIDATE CASE
         * --------------------------------------------------------
         */
        if (job.Case__c == null) {

            markFailed(
                job,
                'Case__c is required.'
            );

            return;
        }


        /*
         * --------------------------------------------------------
         * VALIDATE CONTENT DOCUMENT
         * --------------------------------------------------------
         */
        if (
            String.isBlank(
                job.Content_Document_Id__c
            )
        ) {

            markFailed(
                job,
                'Content_Document_Id__c is required.'
            );

            return;
        }


        /*
         * --------------------------------------------------------
         * START PROCESSING
         * --------------------------------------------------------
         */
        job.Status__c =
            CRM_FileExtractJobStatus.PROCESSING;

        job.Started_Date__c =
            System.now();


        if (
            job.Processing_Attempts__c == null
        ) {

            job.Processing_Attempts__c =
                0;
        }


        job.Processing_Attempts__c =
            job.Processing_Attempts__c + 1;


        update job;


        String processingStage =
            'initialization';


        try {

            processingStage =
                'convert-content-document-id';

            Id contentDocumentId;

            try {
                contentDocumentId =
                    (Id) job.Content_Document_Id__c;

            } catch (Exception ex) {

                throw new CRM_FileExtractJobException(
                    'Invalid ContentDocument Id: ' +
                    job.Content_Document_Id__c
                );
            }


            processingStage =
                'query-content-document';

            List<ContentDocument> documents = [
                SELECT
                    Id,
                    Title,
                    FileType
                FROM ContentDocument
                WHERE Id = :contentDocumentId
                LIMIT 1
            ];

            if (documents.isEmpty()) {
                throw new CRM_FileExtractJobException(
                    'ContentDocument not found: ' +
                    String.valueOf(contentDocumentId)
                );
            }

            ContentDocument document =
                documents[0];


            /*
             * ----------------------------------------------------
             * ZIP HANDLING
             * ----------------------------------------------------
             */
            if (isZipDocument(document)) {
                processingStage =
                    'enqueue-zip-extraction';

                enqueueZipExtraction(job);

                return;
            }


            /*
             * ----------------------------------------------------
             * INVOKE PROMPT BUILDER
             * ----------------------------------------------------
             */
            processingStage =
                'invoke-prompt-builder';

            String response =
                CRM_FileExtractPromptService.generate(
                    job.Case__c,
                    document.Id
                );


            /*
             * ----------------------------------------------------
             * SAVE RAW RESPONSE
             * ----------------------------------------------------
             */
            job.Raw_Response__c =
                truncate(
                    response,
                    32768
                );


            /*
             * ----------------------------------------------------
             * PARSE RESPONSE
             * ----------------------------------------------------
             */
            processingStage =
                'parse-prompt-response';

            parseResponse(
                response,
                job
            );


            /*
             * ----------------------------------------------------
             * SUCCESS
             * ----------------------------------------------------
             */
            job.Status__c =
                CRM_FileExtractJobStatus.COMPLETED;

            job.Completed_Date__c =
                System.now();

            job.Error_Message__c =
                null;


            update job;


        } catch (Exception ex) {

            System.debug(
                LoggingLevel.ERROR,
                'CRM_FileExtractJobService error: ' +
                ex.getTypeName() +
                ' - ' +
                ex.getMessage()
            );


            markFailed(
                job,
                'stage=' + processingStage + ' | ' +
                ex.getTypeName() + ': ' +
                ex.getMessage() +
                ' | stack=' +
                ex.getStackTraceString()
            );
        }
    }


    /*
     * ============================================================
     * PROCESS ZIP JOB (DEDICATED BATCH)
     * ============================================================
     */
    public static void processZipOnly(
        CRM_FileExtract_AI__c job
    ) {

        if (job == null) {
            return;
        }


        if (job.Case__c == null) {

            markFailed(
                job,
                'Case__c is required.'
            );

            return;
        }


        if (
            String.isBlank(
                job.Content_Document_Id__c
            )
        ) {

            markFailed(
                job,
                'Content_Document_Id__c is required.'
            );

            return;
        }


        job.Status__c =
            CRM_FileExtractJobStatus.PROCESSING;

        job.Started_Date__c =
            System.now();


        if (
            job.Processing_Attempts__c == null
        ) {

            job.Processing_Attempts__c =
                0;
        }


        job.Processing_Attempts__c =
            job.Processing_Attempts__c + 1;


        update job;


        String processingStage =
            'zip-initialization';


        try {

            processingStage =
                'zip-convert-content-document-id';

            Id contentDocumentId;

            try {
                contentDocumentId =
                    (Id) job.Content_Document_Id__c;

            } catch (Exception ex) {

                throw new CRM_FileExtractJobException(
                    'Invalid ContentDocument Id: ' +
                    job.Content_Document_Id__c
                );
            }


            processingStage =
                'zip-query-content-document';

            List<ContentDocument> documents = [
                SELECT
                    Id,
                    Title,
                    FileType
                FROM ContentDocument
                WHERE Id = :contentDocumentId
                LIMIT 1
            ];

            if (documents.isEmpty()) {
                throw new CRM_FileExtractJobException(
                    'ContentDocument not found: ' +
                    String.valueOf(contentDocumentId)
                );
            }

            ContentDocument document =
                documents[0];


            if (!isZipDocument(document)) {
                throw new CRM_FileExtractJobException(
                    'Document is not a ZIP file.'
                );
            }


            processingStage =
                'zip-load-latest-version';

            ContentVersion zipVersion = [
                SELECT Id, VersionData
                FROM ContentVersion
                WHERE ContentDocumentId = :document.Id
                ORDER BY VersionNumber DESC
                LIMIT 1
            ];

            if (zipVersion.VersionData == null) {
                throw new CRM_FileExtractJobException(
                    'ZIP file has no binary data.'
                );
            }

            if (
                zipVersion.VersionData.size() >
                MAX_ZIP_SOURCE_BYTES
            ) {
                throw new CRM_FileExtractJobException(
                    ZIP_SOURCE_SIZE_LIMIT_ERROR + ': ' +
                    'ZIP file is too large for extraction. ' +
                    'Size=' + String.valueOf(
                        zipVersion.VersionData.size()
                    )
                );
            }


            processingStage =
                'zip-extract-and-create-files';

            List<ContentVersion> extracted =
                ZipExtractionUtility.extractAndSaveAsFiles(
                    zipVersion.VersionData,
                    job.Case__c
                );


            job.Document_Type__c =
                'ZIP';

            job.Summary__c =
                'Extracted ' +
                String.valueOf(extracted.size()) +
                ' file(s) from ZIP and attached to Case.';

            job.Status__c =
                CRM_FileExtractJobStatus.COMPLETED;

            job.Completed_Date__c =
                System.now();

            job.Error_Message__c =
                null;


            update job;


        } catch (Exception ex) {

            System.debug(
                LoggingLevel.ERROR,
                'CRM_FileExtractJobService ZIP error: ' +
                ex.getTypeName() +
                ' - ' +
                ex.getMessage()
            );


            markFailed(
                job,
                'stage=' + processingStage + ' | ' +
                ex.getTypeName() + ': ' +
                ex.getMessage() +
                ' | stack=' +
                ex.getStackTraceString()
            );
        }
    }


    /*
     * ============================================================
     * PARSE PROMPT RESPONSE
     * ============================================================
     */
    private static void parseResponse(
        String response,
        CRM_FileExtract_AI__c job
    ) {

        if (String.isBlank(response)) {
            return;
        }


        try {

            String cleanResponse =
                cleanJson(response);


            Map<String, Object> result =
                (Map<String, Object>)
                JSON.deserializeUntyped(
                    cleanResponse
                );


            if (
                result.containsKey('documentType') &&
                result.get('documentType') != null
            ) {

                job.Document_Type__c =
                    truncate(
                        String.valueOf(
                            result.get('documentType')
                        ),
                        255
                    );
            }


            if (
                result.containsKey('summary') &&
                result.get('summary') != null
            ) {

                job.Summary__c =
                    truncate(
                        String.valueOf(
                            result.get('summary')
                        ),
                        32768
                    );
            }


        } catch (Exception ex) {

            System.debug(
                LoggingLevel.WARN,
                'Unable to parse AI JSON response: ' +
                ex.getTypeName() +
                ': ' +
                ex.getMessage()
            );
        }
    }


    /*
     * ============================================================
     * CLEAN JSON RESPONSE
     * ============================================================
     */
    private static String cleanJson(
        String response
    ) {

        String result =
            response.trim();


        if (result.startsWith('```json')) {
            result = result.substring(7).trim();
        }


        if (result.startsWith('```')) {
            result = result.substring(3).trim();
        }


        if (result.endsWith('```')) {
            result = result.substring(
                0,
                result.length() - 3
            ).trim();
        }


        return result;
    }


    /*
     * ============================================================
     * MARK FAILED
     * ============================================================
     */
    private static void markFailed(
        CRM_FileExtract_AI__c job,
        String errorMessage
    ) {

        job.Status__c =
            CRM_FileExtractJobStatus.FAILED;

        job.Error_Message__c =
            truncate(
                errorMessage,
                32768
            );

        job.Summary__c =
            null;

        job.Document_Type__c =
            null;

        job.Completed_Date__c =
            System.now();

        update job;
    }


    /*
     * ============================================================
     * TRUNCATE
     * ============================================================
     */
    private static String truncate(
        String value,
        Integer maxLength
    ) {

        if (value == null) {
            return null;
        }


        if (
            maxLength == null ||
            maxLength <= 0
        ) {

            return '';
        }


        if (value.length() <= maxLength) {
            return value;
        }


        return value.substring(0, maxLength);
    }


    /*
     * ============================================================
     * ZIP FILE CHECK
     * ============================================================
     */
    private static Boolean isZipDocument(
        ContentDocument document
    ) {

        if (document == null) {
            return false;
        }


        if (
            !String.isBlank(document.FileType) &&
            document.FileType.toUpperCase() == 'ZIP'
        ) {

            return true;
        }


        return
            !String.isBlank(document.Title) &&
            document.Title.toLowerCase().endsWith('.zip');
    }


    /*
     * ============================================================
     * ENQUEUE ZIP EXTRACTION BATCH
     * ============================================================
     */
    private static void enqueueZipExtraction(
        CRM_FileExtract_AI__c job
    ) {

        job.Status__c =
            CRM_FileExtractJobStatus.PENDING;

        job.Error_Message__c =
            ZIP_BATCH_CAPACITY_MESSAGE;

        update job;
    }


    /*
     * ============================================================
     * EXCEPTION
     * ============================================================
     */
    public class CRM_FileExtractJobException
        extends Exception {
    }
}
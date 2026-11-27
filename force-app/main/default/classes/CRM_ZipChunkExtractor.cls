public without sharing class CRM_ZipChunkExtractor
    implements Queueable {

    private static final Integer MAX_JOB_ERROR_LENGTH = 32768;

    private Id zipContentDocumentId;
    private Id jobId;
    private Integer currentIndex;


    public CRM_ZipChunkExtractor(
        Id zipContentDocumentId,
        Id jobId,
        Integer currentIndex
    ) {

        this.zipContentDocumentId =
            zipContentDocumentId;

        this.jobId =
            jobId;

        this.currentIndex =
            currentIndex == null || currentIndex < 0
                ? 0
                : currentIndex;
    }


    public void execute(
        QueueableContext context
    ) {

        try {
            processCurrentEntry();

        } catch (Exception ex) {
            markFailed(
                'stage=zip-queueable | ' +
                ex.getTypeName() +
                ': ' +
                ex.getMessage() +
                ' | stack=' +
                ex.getStackTraceString()
            );
        }
    }


    private void processCurrentEntry() {

        if (
            zipContentDocumentId == null ||
            jobId == null
        ) {

            throw new CRM_ZipChunkExtractorException(
                'ZIP ContentDocument Id and Job Id are required.'
            );
        }


        CRM_FileExtract_AI__c job = [
            SELECT
                Id,
                Status__c,
                Error_Message__c,
                Completed_Date__c,
                Summary__c,
                Document_Type__c,
                Case__c
            FROM CRM_FileExtract_AI__c
            WHERE Id = :jobId
            LIMIT 1
        ];


        if (
            job.Status__c == CRM_FileExtractJobStatus.COMPLETED ||
            job.Status__c == CRM_FileExtractJobStatus.FAILED ||
            job.Status__c == CRM_FileExtractJobStatus.SKIPPED
        ) {

            return;
        }


        ContentDocument zipDoc = [
            SELECT
                Id,
                LatestPublishedVersionId
            FROM ContentDocument
            WHERE Id = :zipContentDocumentId
            LIMIT 1
        ];


        if (zipDoc.LatestPublishedVersionId == null) {
            throw new CRM_ZipChunkExtractorException(
                'ZIP document has no latest published version.'
            );
        }


        ContentVersion zipVersion = [
            SELECT
                Id,
                VersionData
            FROM ContentVersion
            WHERE Id = :zipDoc.LatestPublishedVersionId
            LIMIT 1
        ];


        Compression.ZipReader reader =
            new Compression.ZipReader(
                zipVersion.VersionData
            );


        List<Compression.ZipEntry> entries =
            reader.getEntries();


        if (entries == null || entries.isEmpty()) {

            job.Status__c =
                CRM_FileExtractJobStatus.COMPLETED;

            job.Document_Type__c =
                'ZIP';

            job.Summary__c =
                'ZIP contains no file entries.';

            job.Completed_Date__c =
                System.now();

            job.Error_Message__c =
                null;

            update job;
            return;
        }


        Integer nextIndex =
            currentIndex;

        Integer extractedInThisRun = 0;


        while (nextIndex < entries.size()) {

            Compression.ZipEntry entry =
                entries[nextIndex];

            nextIndex = nextIndex + 1;


            if (entry == null) {
                continue;
            }


            String entryName =
                entry.getName();


            if (
                String.isBlank(entryName) ||
                entryName.endsWith('/')
            ) {

                continue;
            }


            Blob extractedBlob =
                reader.extract(entry);


            if (
                extractedBlob == null ||
                extractedBlob.size() == 0
            ) {

                continue;
            }


            ContentVersion extractedVersion =
                new ContentVersion();

            extractedVersion.Title =
                deriveTitle(entryName);

            extractedVersion.PathOnClient =
                normalizePath(entryName);

            extractedVersion.VersionData =
                extractedBlob;

            insert extractedVersion;


            Id contentDocumentId =
                [
                    SELECT ContentDocumentId
                    FROM ContentVersion
                    WHERE Id = :extractedVersion.Id
                    LIMIT 1
                ].ContentDocumentId;


            if (contentDocumentId == null) {
                throw new CRM_ZipChunkExtractorException(
                    'Unable to resolve ContentDocumentId for extracted file.'
                );
            }


            insert new ContentDocumentLink(
                ContentDocumentId = contentDocumentId,
                LinkedEntityId = job.Case__c,
                ShareType = 'V',
                Visibility = 'AllUsers'
            );

            extractedBlob = null;
            extractedInThisRun = extractedInThisRun + 1;

            break;
        }


        if (nextIndex >= entries.size()) {

            job.Status__c =
                CRM_FileExtractJobStatus.COMPLETED;

            job.Document_Type__c =
                'ZIP';

            job.Summary__c =
                'Extracted ZIP files and attached to Case.';

            job.Completed_Date__c =
                System.now();

            job.Error_Message__c =
                null;

            update job;
            return;
        }


        if (extractedInThisRun == 0) {

            // Continue if current slot was a directory/empty entry.
            System.enqueueJob(
                new CRM_ZipChunkExtractor(
                    zipContentDocumentId,
                    jobId,
                    nextIndex
                )
            );

            return;
        }


        if (!Test.isRunningTest()) {
            System.enqueueJob(
                new CRM_ZipChunkExtractor(
                    zipContentDocumentId,
                    jobId,
                    nextIndex
                )
            );
        }
    }


    private void markFailed(
        String message
    ) {

        CRM_FileExtract_AI__c failedJob =
            new CRM_FileExtract_AI__c(
                Id = jobId,
                Status__c = CRM_FileExtractJobStatus.FAILED,
                Error_Message__c = truncate(
                    message,
                    MAX_JOB_ERROR_LENGTH
                ),
                Summary__c = null,
                Document_Type__c = null,
                Completed_Date__c = System.now()
            );

        update failedJob;
    }


    private static String normalizePath(
        String path
    ) {

        String cleaned =
            String.isBlank(path)
                ? 'file.bin'
                : path.trim();

        while (cleaned.startsWith('/')) {
            cleaned = cleaned.substring(1);
        }

        return String.isBlank(cleaned)
            ? 'file.bin'
            : cleaned;
    }


    private static String deriveTitle(
        String path
    ) {

        String normalized =
            normalizePath(path);

        Integer slashIndex =
            normalized.lastIndexOf('/');

        String fileName =
            slashIndex >= 0
                ? normalized.substring(slashIndex + 1)
                : normalized;

        if (String.isBlank(fileName)) {
            return 'file';
        }

        Integer dotIndex =
            fileName.lastIndexOf('.');

        if (dotIndex <= 0) {
            return truncate(fileName, 255);
        }

        return truncate(
            fileName.substring(0, dotIndex),
            255
        );
    }


    private static String truncate(
        String value,
        Integer maxLength
    ) {

        if (value == null) {
            return null;
        }

        if (maxLength == null || maxLength <= 0) {
            return '';
        }

        if (value.length() <= maxLength) {
            return value;
        }

        return value.substring(0, maxLength);
    }


    public class CRM_ZipChunkExtractorException
        extends Exception {
    }
}
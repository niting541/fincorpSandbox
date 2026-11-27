public with sharing class ZipExtractionUtility {

    private static final Integer MAX_ENTRY_COUNT = 50;
    private static final Long MAX_FILE_BYTES = 10L * 1024L * 1024L;
    private static final Long MAX_TOTAL_EXTRACTED_BYTES = 10L * 1024L * 1024L;

    public class ExtractedFile {
        public String fileName { get; public set; }
        public Blob fileData { get; public set; }
        public Long uncompressedSize { get; public set; }

        public ExtractedFile(
            String fileName,
            Blob fileData,
            Long uncompressedSize
        ) {
            this.fileName = fileName;
            this.fileData = fileData;
            this.uncompressedSize = uncompressedSize;
        }
    }

    /*
     * Extracts all files from a ZIP archive Blob.
     */
    public static List<ExtractedFile> extractZip(
        Blob zipBlob
    ) {

        List<ExtractedFile> extractedFiles =
            new List<ExtractedFile>();

        if (zipBlob == null) {
            return extractedFiles;
        }

        Compression.ZipReader reader =
            new Compression.ZipReader(zipBlob);

        List<Compression.ZipEntry> entries =
            reader.getEntries();

        if (entries.size() > MAX_ENTRY_COUNT) {
            throw new ZipExtractionException(
                'ZIP_ENTRY_COUNT_LIMIT_EXCEEDED: entries=' +
                String.valueOf(entries.size()) +
                ', max=' +
                String.valueOf(MAX_ENTRY_COUNT)
            );
        }

        Long totalExtractedBytes = 0;

        for (Compression.ZipEntry entry : entries) {

            if (entry.getName().endsWith('/')) {
                continue;
            }

            Long entrySize = entry.getUncompressedSize();

            if (
                entrySize != null &&
                entrySize > MAX_FILE_BYTES
            ) {
                throw new ZipExtractionException(
                    'ZIP_ENTRY_SIZE_LIMIT_EXCEEDED: file=' +
                    entry.getName() +
                    ', size=' +
                    String.valueOf(entrySize) +
                    ', max=' +
                    String.valueOf(MAX_FILE_BYTES)
                );
            }

            if (entrySize != null) {
                totalExtractedBytes =
                    totalExtractedBytes + entrySize;

                if (
                    totalExtractedBytes >
                    MAX_TOTAL_EXTRACTED_BYTES
                ) {
                    throw new ZipExtractionException(
                        'ZIP_TOTAL_SIZE_LIMIT_EXCEEDED: total=' +
                        String.valueOf(totalExtractedBytes) +
                        ', max=' +
                        String.valueOf(
                            MAX_TOTAL_EXTRACTED_BYTES
                        )
                    );
                }
            }

            Blob content = reader.extract(entry);

            if (
                content != null &&
                content.size() > MAX_FILE_BYTES
            ) {
                throw new ZipExtractionException(
                    'ZIP_ENTRY_SIZE_LIMIT_EXCEEDED: file=' +
                    entry.getName() +
                    ', extractedSize=' +
                    String.valueOf(content.size()) +
                    ', max=' +
                    String.valueOf(MAX_FILE_BYTES)
                );
            }

            extractedFiles.add(
                new ExtractedFile(
                    entry.getName(),
                    content,
                    entry.getUncompressedSize()
                )
            );
        }

        return extractedFiles;
    }

    /*
     * Extracts files from a ZIP and saves them as ContentVersion records,
     * then links them to the given parent record.
     */
    public static List<ContentVersion> extractAndSaveAsFiles(
        Blob zipBlob,
        Id parentId
    ) {

        List<ExtractedFile> extractedFiles =
            extractZip(zipBlob);

        List<ContentVersion> contentVersionsToInsert =
            new List<ContentVersion>();

        for (ExtractedFile file : extractedFiles) {

            String cleanFileName =
                file.fileName.contains('/')
                    ? file.fileName.substringAfterLast('/')
                    : file.fileName;

            cleanFileName = normalizeFileName(
                cleanFileName
            );

            ContentVersion cv = new ContentVersion();
            cv.Title = cleanFileName;
            cv.PathOnClient = cleanFileName;
            cv.VersionData = file.fileData;
            cv.IsMajorVersion = true;
            contentVersionsToInsert.add(cv);
        }

        if (!contentVersionsToInsert.isEmpty()) {

            insert contentVersionsToInsert;

            if (parentId != null) {
                linkFilesToParent(
                    contentVersionsToInsert,
                    parentId
                );
            }
        }

        return contentVersionsToInsert;
    }

    private static void linkFilesToParent(
        List<ContentVersion> cvList,
        Id parentId
    ) {

        Set<Id> cvIds =
            new Map<Id, ContentVersion>(cvList).keySet();

        List<ContentVersion> insertedCVs = [
            SELECT Id, ContentDocumentId
            FROM ContentVersion
            WHERE Id IN :cvIds
        ];

        List<ContentDocumentLink> links =
            new List<ContentDocumentLink>();

        for (ContentVersion cv : insertedCVs) {

            if (cv.ContentDocumentId == null) {
                continue;
            }

            links.add(
                new ContentDocumentLink(
                    ContentDocumentId = cv.ContentDocumentId,
                    LinkedEntityId = parentId,
                    ShareType = 'V',
                    Visibility = CRM_Constants.VAR_INTERNALUSERS
                )
            );
        }

        if (!links.isEmpty()) {
            insert links;
        }
    }


    private static String normalizeFileName(
        String fileName
    ) {

        String resolvedName =
            String.isBlank(fileName)
                ? 'extracted_file'
                : fileName;

        if (resolvedName.length() > 255) {
            resolvedName = resolvedName.substring(
                0,
                255
            );
        }

        return resolvedName;
    }


    public class ZipExtractionException
        extends Exception {
    }
}
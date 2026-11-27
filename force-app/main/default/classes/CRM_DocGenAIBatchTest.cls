/** Covers the DocGenAI batch path: Producer, Processor and Support. */
// ConnectApi.EinsteinLLM cannot be mocked, so mockPromptResponse serves the prompt call.
// mockPromptError is its counterpart: it forces the retry branch without a real outage.
@IsTest
private class CRM_DocGenAIBatchTest {

    private static final String PROMPT_RESPONSE =
        '{"summary":"A Voter ID card for SUDAM CHHURA, issued by the Election Commission.",'
        + '"keyPoints":["Document Type: VOTER_ID","EPIC Number: TIS1672195"],'
        + '"confidence":0.95}';

    private static CRM_DocGenAI_Prompt_Run__c buildRun(String documentId, String status) {
        return new CRM_DocGenAI_Prompt_Run__c(
            CRM_Document_Id__c       = documentId,
            CRM_Document_Name__c     = 'probe.jpg',
            CRM_File_Type__c         = 'jpg',
            CRM_Prompt_Identifier__c = CRM_Constants.VAR_DOCGENAI_BATCH_PROMPT_IDENTIFIER,
            CRM_Execution_Status__c  = status,
            CRM_Retry_Count__c       = 0
        );
    }

    /** A real ContentDocument, so the processor's existence checks pass. */
    private static Id insertFile(String title) {
        ContentVersion contentVersion = new ContentVersion(
            Title        = title,
            PathOnClient = title + '.jpg',
            VersionData  = Blob.valueOf('file-bytes')
        );
        insert contentVersion;
        return [
            SELECT ContentDocumentId FROM ContentVersion WHERE Id = :contentVersion.Id
        ].ContentDocumentId;
    }

    // ------------------------------------------------------------------ config

    @IsTest
    static void supportedFileTypesComesFromTheLabel() {
        Set<String> fileTypes = CRM_DocGenAIBatchSupport.supportedFileTypes();

        System.assert(!fileTypes.isEmpty(), 'The label should yield at least one type.');
        System.assert(fileTypes.contains('jpg'), 'jpg must be allowed.');
        System.assert(fileTypes.contains('pdf'), 'pdf must be allowed.');

        // Einstein cannot ground either, and an ungrounded file makes the model fabricate.
        System.assert(!fileTypes.contains('odt'), 'odt must stay excluded.');
        System.assert(!fileTypes.contains('webp'), 'webp must stay excluded.');

        for (String fileType : fileTypes) {
            System.assert(!fileType.startsWith('.'),
                'Leading dots must be stripped, found: ' + fileType);
            System.assertEquals(fileType.toLowerCase(), fileType, 'Types must be lowercased.');
        }
    }

    @IsTest
    static void maxAttemptsStaysWithinTheAgreedLimit() {
        Integer maxAttempts = CRM_DocGenAIBatchSupport.maxAttempts();

        System.assert(maxAttempts >= 1, 'A cap below 1 would never attempt anything.');
        System.assert(maxAttempts <= CRM_Constants.VAR_DOCGENAI_DEFAULT_MAX_ATTEMPTS,
            'The label may lower the cap but must never raise it past the agreed 3 attempts.');
    }

    @IsTest
    static void maxFileSizeIsReadFromConstants() {
        System.assertEquals(
            (Long) (CRM_Constants.VAR_DOCGENAI_MAX_FILE_SIZE_MB * 1024 * 1024),
            CRM_DocGenAIBatchSupport.maxFileSizeBytes(),
            'Size ceiling should come from the constant, with no metadata query.');
    }

    // ------------------------------------------------------------------ store()

    @IsTest
    static void storeLiftsSummaryConfidenceAndDocumentType() {
        CRM_DocGenAI_Prompt_Run__c promptRun = buildRun(null, null);

        CRM_DocGenAIBatchSupport.store(promptRun, PROMPT_RESPONSE);

        System.assertEquals(PROMPT_RESPONSE, promptRun.CRM_Response_Payload__c);
        System.assertEquals(PROMPT_RESPONSE, promptRun.CRM_Raw_Response__c,
            'Raw_Response must mirror Response_Payload.');
        System.assertEquals(0.95, promptRun.CRM_Confidence_Score__c);
        System.assertEquals('VOTER_ID', promptRun.CRM_Document_Type__c,
            'Document type comes from the "Document Type:" keyPoint.');
        System.assert(promptRun.CRM_AI_Summary_Line__c.startsWith('A Voter ID card'));
        System.assertEquals(CRM_Constants.VAR_DOCGENAI_SOURCE_FIELD,
            promptRun.CRM_Response_Source__c);
        System.assertEquals(false, promptRun.CRM_Is_Response_Stored_As_File__c);
    }

    @IsTest
    static void storeClipsALongSummaryToTheFieldLimit() {
        String longSummary = 'word '.repeat(120).trim();
        CRM_DocGenAI_Prompt_Run__c promptRun = buildRun(null, null);

        CRM_DocGenAIBatchSupport.store(promptRun,
            '{"summary":"' + longSummary + '","confidence":1}');

        System.assert(promptRun.CRM_AI_Summary_Line__c.length() <= 255,
            'AI_Summary_Line is Text(255) and must never overflow.');
    }

    @IsTest
    static void storeFlagsAnOversizedPayloadForFileStorage() {
        CRM_DocGenAI_Prompt_Run__c promptRun = buildRun(null, null);

        CRM_DocGenAIBatchSupport.store(promptRun, 'x'.repeat(131001));

        System.assertEquals(true, promptRun.CRM_Is_Response_Stored_As_File__c);
        System.assertEquals(CRM_Constants.VAR_DOCGENAI_SOURCE_ATTACHMENT,
            promptRun.CRM_Response_Source__c);
        System.assertEquals(null, promptRun.CRM_Response_Payload__c,
            'An oversized payload goes to a file, not the field.');
    }

    @IsTest
    static void storeKeepsANonJsonResponseWithoutThrowing() {
        CRM_DocGenAI_Prompt_Run__c promptRun = buildRun(null, null);

        CRM_DocGenAIBatchSupport.store(promptRun, 'I could not read the document.');

        System.assertEquals('I could not read the document.', promptRun.CRM_Response_Payload__c,
            'Unparseable output must still be stored verbatim.');
        System.assertEquals(null, promptRun.CRM_AI_Summary_Line__c);
    }

    // ------------------------------------------------------------------ processor

    @IsTest
    static void processorCompletesARunAndStoresTheResult() {
        Id contentDocumentId = insertFile('voter-card');
        CRM_DocGenAI_Prompt_Run__c promptRun =
            buildRun(contentDocumentId, CRM_Constants.VAR_DOCGENAI_STATUS_PENDING);
        insert promptRun;

        CRM_DocGenAIBatchSupport.mockPromptResponse = PROMPT_RESPONSE;

        Test.startTest();
        Database.executeBatch(new CRM_DocGenAIBatchProcessor(), 5);
        Test.stopTest();

        CRM_DocGenAI_Prompt_Run__c saved = [
            SELECT CRM_Execution_Status__c, CRM_Confidence_Score__c, CRM_Document_Type__c,
                   CRM_Response_Payload__c, CRM_Raw_Response__c
            FROM CRM_DocGenAI_Prompt_Run__c WHERE Id = :promptRun.Id
        ];

        System.assertEquals(CRM_Constants.VAR_DOCGENAI_STATUS_COMPLETED,
            saved.CRM_Execution_Status__c);
        System.assertEquals(0.95, saved.CRM_Confidence_Score__c);
        System.assertEquals('VOTER_ID', saved.CRM_Document_Type__c);
        System.assertEquals(saved.CRM_Response_Payload__c, saved.CRM_Raw_Response__c);
    }

    @IsTest
    static void processorFailsARunWhoseFileHasBeenDeleted() {
        // A well-formed ContentDocument Id that no longer resolves.
        CRM_DocGenAI_Prompt_Run__c promptRun =
            buildRun('069000000000001AAA', CRM_Constants.VAR_DOCGENAI_STATUS_PENDING);
        insert promptRun;

        CRM_DocGenAIBatchSupport.mockPromptResponse = PROMPT_RESPONSE;

        Test.startTest();
        Database.executeBatch(new CRM_DocGenAIBatchProcessor(), 5);
        Test.stopTest();

        CRM_DocGenAI_Prompt_Run__c saved = [
            SELECT CRM_Execution_Status__c, CRM_Response_Payload__c, CRM_AI_Summary_Line__c,
                   CRM_Raw_Response__c
            FROM CRM_DocGenAI_Prompt_Run__c WHERE Id = :promptRun.Id
        ];

        System.assertEquals(CRM_Constants.VAR_DOCGENAI_STATUS_FAILED,
            saved.CRM_Execution_Status__c,
            'A deleted file must never reach the prompt - an ungrounded call fabricates.');
        System.assert(saved.CRM_Response_Payload__c.contains(
            CRM_Constants.VAR_DOCGENAI_GATE_FILE_DELETED), 'The gate must be named.');
        System.assertEquals(saved.CRM_Response_Payload__c, saved.CRM_Raw_Response__c);
        System.assert(saved.CRM_AI_Summary_Line__c.startsWith(
            CRM_Constants.VAR_DOCGENAI_MSG_NOT_PROCESSED_PREFIX.trim()),
            'The reason must be readable in a related list.');
    }

    @IsTest
    static void processorKeepsARunFailedWhileAttemptsRemain() {
        Id contentDocumentId = insertFile('voter-card');
        CRM_DocGenAI_Prompt_Run__c promptRun =
            buildRun(contentDocumentId, CRM_Constants.VAR_DOCGENAI_STATUS_PENDING);
        insert promptRun;

        CRM_DocGenAIBatchSupport.mockPromptError = 'Read timed out';

        Test.startTest();
        Database.executeBatch(new CRM_DocGenAIBatchProcessor(), 5);
        Test.stopTest();

        CRM_DocGenAI_Prompt_Run__c saved = [
            SELECT CRM_Execution_Status__c, CRM_Retry_Count__c, CRM_AI_Summary_Line__c,
                   CRM_Response_Payload__c, CRM_Raw_Response__c
            FROM CRM_DocGenAI_Prompt_Run__c WHERE Id = :promptRun.Id
        ];

        System.assertEquals(CRM_Constants.VAR_DOCGENAI_STATUS_FAILED,
            saved.CRM_Execution_Status__c,
            'A retry must not rewrite the status: the run stays Failed and start() re-picks it '
            + 'on the retry count alone.');
        System.assertEquals(1, saved.CRM_Retry_Count__c, 'The first attempt must be counted.');
        System.assert(saved.CRM_Response_Payload__c.contains('"willRetry":true'),
            'The payload must record that another attempt is coming.');
        System.assertEquals(saved.CRM_Response_Payload__c, saved.CRM_Raw_Response__c);
        System.assert(saved.CRM_AI_Summary_Line__c.startsWith(String.format(
                CRM_Constants.VAR_DOCGENAI_MSG_RETRY_SCHEDULED,
                new List<String>{
                    '1', String.valueOf(CRM_DocGenAIBatchSupport.maxAttempts())
                })),
            'The summary line must name the attempt, so a Pending row is not mistaken for new work.');
    }

    @IsTest
    static void processorFailsARunOnceTheAttemptsAreSpent() {
        Integer maxAttempts = CRM_DocGenAIBatchSupport.maxAttempts();

        Id contentDocumentId = insertFile('voter-card');
        CRM_DocGenAI_Prompt_Run__c promptRun =
            buildRun(contentDocumentId, CRM_Constants.VAR_DOCGENAI_STATUS_PENDING);
        promptRun.CRM_Retry_Count__c = maxAttempts - 1;
        insert promptRun;

        CRM_DocGenAIBatchSupport.mockPromptError = 'Read timed out';

        Test.startTest();
        Database.executeBatch(new CRM_DocGenAIBatchProcessor(), 5);
        Test.stopTest();

        CRM_DocGenAI_Prompt_Run__c saved = [
            SELECT CRM_Execution_Status__c, CRM_Retry_Count__c, CRM_AI_Summary_Line__c,
                   CRM_Response_Payload__c, CRM_Raw_Response__c
            FROM CRM_DocGenAI_Prompt_Run__c WHERE Id = :promptRun.Id
        ];

        System.assertEquals(CRM_Constants.VAR_DOCGENAI_STATUS_FAILED,
            saved.CRM_Execution_Status__c, 'The last attempt must be terminal, not Pending again.');
        System.assertEquals(maxAttempts, saved.CRM_Retry_Count__c,
            'The counter must stop at the cap.');
        System.assert(saved.CRM_Response_Payload__c.contains('"willRetry":false'));
        System.assertEquals(saved.CRM_Response_Payload__c, saved.CRM_Raw_Response__c);
        System.assert(saved.CRM_AI_Summary_Line__c.startsWith(String.format(
                CRM_Constants.VAR_DOCGENAI_MSG_ATTEMPTS_EXHAUSTED,
                new List<String>{
                    String.valueOf(maxAttempts), String.valueOf(maxAttempts)
                })),
            'An exhausted row must read differently from a gated one.');
    }

    @IsTest
    static void processorSpendsEveryAttemptOnAGatedRun() {
        // A well-formed ContentDocument Id that no longer resolves, so the file gate catches it.
        CRM_DocGenAI_Prompt_Run__c promptRun =
            buildRun('069000000000003AAA', CRM_Constants.VAR_DOCGENAI_STATUS_PENDING);
        insert promptRun;

        // Set deliberately: if the gate let this row through, the error would prove it.
        CRM_DocGenAIBatchSupport.mockPromptError = 'the prompt must not be called for a gate';

        Test.startTest();
        Database.executeBatch(new CRM_DocGenAIBatchProcessor(), 5);
        Test.stopTest();

        CRM_DocGenAI_Prompt_Run__c saved = [
            SELECT CRM_Execution_Status__c, CRM_Retry_Count__c, CRM_Response_Payload__c
            FROM CRM_DocGenAI_Prompt_Run__c WHERE Id = :promptRun.Id
        ];

        System.assertEquals(CRM_Constants.VAR_DOCGENAI_STATUS_FAILED,
            saved.CRM_Execution_Status__c, 'A gate is terminal on sight, never retried.');
        System.assertEquals(CRM_DocGenAIBatchSupport.maxAttempts(), saved.CRM_Retry_Count__c,
            'A gate must spend every attempt, or start() would re-pick it on every link forever.');
        System.assert(saved.CRM_Response_Payload__c.contains(
            CRM_Constants.VAR_DOCGENAI_GATE_FILE_DELETED),
            'The gate must be named, not the prompt error.');
    }

    @IsTest
    static void processorClaimsOnlyItsOwnPromptIdentifier() {
        CRM_DocGenAI_Prompt_Run__c otherPathRun =
            buildRun('069000000000002AAA', CRM_Constants.VAR_DOCGENAI_STATUS_PENDING);
        otherPathRun.CRM_Prompt_Identifier__c = 'CRM_DocGenAIExtraction';
        insert otherPathRun;

        CRM_DocGenAIBatchSupport.mockPromptResponse = PROMPT_RESPONSE;

        Test.startTest();
        Database.executeBatch(new CRM_DocGenAIBatchProcessor(), 5);
        Test.stopTest();

        System.assertEquals(CRM_Constants.VAR_DOCGENAI_STATUS_PENDING,
            [SELECT CRM_Execution_Status__c FROM CRM_DocGenAI_Prompt_Run__c
             WHERE Id = :otherPathRun.Id].CRM_Execution_Status__c,
            'The batch must leave the Queueable path\'s rows untouched.');
    }

    // ------------------------------------------------------------------ producer

    @IsTest
    static void producerGatesAnUnsupportedFileType() {
        Case supportCase = new Case(
            Subject = 'DocGenAI batch probe',
            CRM_Problem_Description__c = 'DocGenAI batch probe');
        insert supportCase;

        ContentVersion unreadableFile = new ContentVersion(
            Title                  = 'notes',
            PathOnClient           = 'notes.odt',
            VersionData            = Blob.valueOf('not-groundable'),
            FirstPublishLocationId = supportCase.Id
        );

        Test.startTest();
        insert unreadableFile;
        Test.stopTest();

        // Filtered to this file: other org automation creates further documents on insert.
        List<CRM_DocGenAI_Prompt_Run__c> runs = [
            SELECT CRM_Execution_Status__c, CRM_File_Type__c, CRM_Response_Payload__c,
                   CRM_Raw_Response__c, CRM_AI_Summary_Line__c
            FROM CRM_DocGenAI_Prompt_Run__c
            WHERE CRM_Prompt_Identifier__c = :CRM_Constants.VAR_DOCGENAI_BATCH_PROMPT_IDENTIFIER
            AND CRM_Content_Version_Id__c = :unreadableFile.Id
        ];

        System.assertEquals(1, runs.size(), 'One visible row for the gated file.');
        System.assertEquals(CRM_Constants.VAR_DOCGENAI_STATUS_FAILED,
            runs[0].CRM_Execution_Status__c);
        System.assertEquals('odt', runs[0].CRM_File_Type__c);
        System.assert(runs[0].CRM_Response_Payload__c.contains(
            CRM_Constants.VAR_DOCGENAI_GATE_FILE_TYPE), 'The gate must be named.');
        System.assertEquals(runs[0].CRM_Response_Payload__c, runs[0].CRM_Raw_Response__c);
        System.assert(String.isNotBlank(runs[0].CRM_AI_Summary_Line__c),
            'A gated row must carry its reason in the summary line.');
    }

    @IsTest
    static void producerCreatesAPendingRunForASupportedType() {
        Case supportCase = new Case(
            Subject = 'DocGenAI batch probe',
            CRM_Problem_Description__c = 'DocGenAI batch probe');
        insert supportCase;

        ContentVersion readableFile = new ContentVersion(
            Title                  = 'voter-card',
            PathOnClient           = 'voter-card.jpg',
            VersionData            = Blob.valueOf('file-bytes'),
            FirstPublishLocationId = supportCase.Id
        );

        Test.startTest();
        insert readableFile;
        Test.stopTest();

        // Filtered to this file, for the same reason as the gated test above.
        List<CRM_DocGenAI_Prompt_Run__c> runs = [
            SELECT CRM_Execution_Status__c, CRM_Case__c, CRM_Document_Id__c,
                   CRM_Content_Version_Id__c, CRM_File_Type__c
            FROM CRM_DocGenAI_Prompt_Run__c
            WHERE CRM_Prompt_Identifier__c = :CRM_Constants.VAR_DOCGENAI_BATCH_PROMPT_IDENTIFIER
            AND CRM_Content_Version_Id__c = :readableFile.Id
        ];

        System.assertEquals(1, runs.size(), 'One Pending row for the uploaded file.');
        System.assertEquals(CRM_Constants.VAR_DOCGENAI_STATUS_PENDING,
            runs[0].CRM_Execution_Status__c);
        System.assertEquals(supportCase.Id, runs[0].CRM_Case__c);
        System.assertEquals('jpg', runs[0].CRM_File_Type__c);
        System.assert(String.isNotBlank(runs[0].CRM_Document_Id__c),
            'The ContentDocument Id is what the prompt grounds.');
    }

    // ------------------------------------------------------------------ logging and schedule

    @IsTest
    static void loggerWritesOneRowPerBufferedFailure() {
        CRM_DocGenAIBatchSupport.BatchLogger logger =
            new CRM_DocGenAIBatchSupport.BatchLogger();

        Test.startTest();
        logger.addFailure('first problem');
        logger.addFailure('second problem');
        logger.flush();
        Test.stopTest();

        System.assertEquals(2, [
            SELECT COUNT() FROM CRM_Integration_Log__c
            WHERE CRM_Flow_Name__c = :CRM_Constants.VAR_DOCGENAI_FLOW_NAME
        ], 'Both buffered entries should be written by the one flush.');
    }

    // CronTrigger is org-visible in a test, so a live link can make the first call return null.
    /** The invariant either way: two links are never scheduled. */
    @IsTest
    static void startChainNeverSchedulesTwoLinks() {
        Test.startTest();
        Id firstLink = CRM_DocGenAIBatchProcessor.startChain();
        Id secondLink = CRM_DocGenAIBatchProcessor.startChain();
        Test.stopTest();

        System.assert(firstLink == null || secondLink == null,
            'The duplicate guard must stop a second chain from racing the first.');
    }
}
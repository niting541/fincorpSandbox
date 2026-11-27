public without sharing class CRM_FileExtractPromptService {

    /*
     * ============================================================
     * CONFIGURATION
     * ============================================================
     */

    private static final String PROMPT_TEMPLATE_API_NAME =
        'Summarize_Case_Attachment';

    private static final String CASE_INPUT_NAME =
        'caseRecord';

    private static final String FILE_INPUT_NAME =
        'inputFile';

    private static final String PRIMARY_APPLICATION_NAME =
        'PromptBuilderPreview';


    /*
     * ============================================================
     * GENERATE PROMPT RESPONSE
     * ============================================================
     */
    public static String generate(
        Id caseId,
        Id contentDocumentId
    ) {

        if (caseId == null) {
            throw new CRM_FileExtractPromptException(
                'Case Id is required.'
            );
        }

        if (contentDocumentId == null) {
            throw new CRM_FileExtractPromptException(
                'ContentDocument Id is required.'
            );
        }


        /*
         * --------------------------------------------------------
         * CASE INPUT
         * --------------------------------------------------------
         */
        Map<String, String> caseInput =
            new Map<String, String>();

        Case caseRecord = [
            SELECT
                Id,
                CaseNumber
            FROM Case
            WHERE Id = :caseId
            LIMIT 1
        ];

        caseInput.put(
            'id',
            String.valueOf(caseRecord.Id)
        );

        caseInput.put(
            'caseNumber',
            String.valueOf(caseRecord.CaseNumber)
        );


        ConnectApi.WrappedValue caseValue =
            new ConnectApi.WrappedValue();

        caseValue.value =
            caseInput;


        /*
         * --------------------------------------------------------
         * CONTENT DOCUMENT INPUT
         * --------------------------------------------------------
         */
        Map<String, String> fileInput =
            new Map<String, String>();

        fileInput.put(
            'id',
            String.valueOf(contentDocumentId)
        );


        ConnectApi.WrappedValue fileValue =
            new ConnectApi.WrappedValue();

        fileValue.value =
            fileInput;


        /*
         * --------------------------------------------------------
         * INPUT PARAMETERS
         * --------------------------------------------------------
         */
        Map<String, ConnectApi.WrappedValue>
            inputParams =
                new Map<String, ConnectApi.WrappedValue>();


        inputParams.put(
            'Input:' + CASE_INPUT_NAME,
            caseValue
        );


        inputParams.put(
            'Input:' + FILE_INPUT_NAME,
            fileValue
        );


        /*
         * --------------------------------------------------------
         * PROMPT INVOCATION CONFIGURATION
         * --------------------------------------------------------
         */
        ConnectApi.EinsteinPromptTemplateGenerationsInput
            executeTemplateInput =
                new ConnectApi.EinsteinPromptTemplateGenerationsInput();


        executeTemplateInput.additionalConfig =
            new ConnectApi.EinsteinLlmAdditionalConfigInput();


        executeTemplateInput.additionalConfig
            .applicationName =
                PRIMARY_APPLICATION_NAME;


        executeTemplateInput.isPreview =
            false;


        executeTemplateInput.inputParams =
            inputParams;


        /*
         * --------------------------------------------------------
         * INVOKE PROMPT BUILDER
         * --------------------------------------------------------
         */
        try {
            System.debug(
                'Invoking Prompt Builder for Case Id: ' +
                caseId +
                ', ContentDocument Id: ' +
                contentDocumentId
            );
            ConnectApi.EinsteinPromptTemplateGenerationsRepresentation
                generationsOutput =
                    ConnectApi.EinsteinLLM.generateMessagesForPromptTemplate(
                        PROMPT_TEMPLATE_API_NAME,
                        executeTemplateInput
                    );


            return extractResponseText(
                generationsOutput
            );


        } catch (
            ConnectApi.ConnectApiException ex
        ) {

            throw new CRM_FileExtractPromptException(
                'Prompt Builder invocation failed: ' +
                ex.getTypeName() +
                ': ' +
                ex.getMessage()
            );


        } catch (
            CRM_FileExtractPromptException ex
        ) {

            throw ex;


        } catch (Exception ex) {

            throw new CRM_FileExtractPromptException(
                'Prompt Builder invocation failed: ' +
                ex.getTypeName() +
                ': ' +
                ex.getMessage()
            );
        }
    }


    private static String extractResponseText(
        ConnectApi.EinsteinPromptTemplateGenerationsRepresentation
            generationsOutput
    ) {

        if (
            generationsOutput == null ||
            generationsOutput.generations == null ||
            generationsOutput.generations.isEmpty()
        ) {

            throw new CRM_FileExtractPromptException(
                'Prompt Builder returned no response.'
            );
        }


        ConnectApi.EinsteinLLMGenerationItemOutput
            response =  generationsOutput.generations[0];


        if (
            response == null ||
            String.isBlank(response.text)
        ) {

            throw new CRM_FileExtractPromptException(
                'Prompt Builder returned an empty response.'
            );
        }


        return response.text;
    }


    /*
     * ============================================================
     * EXCEPTION
     * ============================================================
     */
    public class CRM_FileExtractPromptException
        extends Exception {
    }
}
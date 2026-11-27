/**
 * Executor facade and the providers it resolves.
 *
 * Executor_Type__c on the prompt setting picks the implementation, so swapping Einstein for
 * another provider is a metadata edit. Defaults to the stub so the pipeline runs with no
 * external dependency.
 *
 * Providers live here as inner classes rather than separate files - they are only ever reached
 * through resolve(), never referenced directly.
 */
public with sharing class CRM_DocGenAIExecutor {

    private static final String EXECUTOR_TYPE_PROMPT_BUILDER = CRM_Constants.VAR_DOCGENAI_EXECUTOR_PROMPT_BUILDER;
    private static final String EXECUTOR_TYPE_STUB = CRM_Constants.VAR_DOCGENAI_EXECUTOR_STUB;

    /** Provider seam. Implementations turn resolved slot inputs into generated text. */
    public interface Provider {
        String invoke(String promptIdentifier, Map<String, ConnectApi.WrappedValue> inputParams);
    }

    @TestVisible
    private static Provider mockProvider;

    /*
     * Two-argument overload, commented out 29-Oct-2026: unused by the batch path, and the live
     * path always passes Executor_Type__c. Restore if a caller needs the default.
     *
     * public static String invoke(
     *     String promptIdentifier,
     *     Map<String, ConnectApi.WrappedValue> inputParams
     * ) {
     *     return invoke(promptIdentifier, inputParams, null);
     * }
     */

    public static String invoke(
        String promptIdentifier,
        Map<String, ConnectApi.WrappedValue> inputParams,
        String executorType
    ) {
        return resolve(executorType).invoke(promptIdentifier, inputParams);
    }

    /*
     * Generation-request tags, disabled 21-Oct-2026 while isolating the Prompt Engine network
     * errors. Reinstating means restoring the three-parameter Provider.invoke above, the tags
     * block in PromptBuilderProvider, StubProvider's third parameter, the two
     * VAR_DOCGENAI_TAG_* constants in CRM_Constants, and the four-argument call in
     * CRM_DocGenAIService.executeRuns().
     *
     * NOTE: tags are metadata ABOUT the call (record attribution for the Trust Layer audit trail
     * and Einstein feedback), never prompt input - a tag is not visible to the prompt body.
     *
     * public static String invoke(
     *     String promptIdentifier,
     *     Map<String, ConnectApi.WrappedValue> inputParams,
     *     String executorType,
     *     Map<String, ConnectApi.WrappedValue> requestTags
     * ) {
     *     return resolve(executorType).invoke(promptIdentifier, inputParams, requestTags);
     * }
     *
     * public static Map<String, ConnectApi.WrappedValue> buildRequestTags(
     *     Id recordId,
     *     String contentVersionId
     * ) {
     *     Map<String, ConnectApi.WrappedValue> requestTags =
     *         new Map<String, ConnectApi.WrappedValue>();
     *
     *     if (recordId != null) {
     *         ConnectApi.WrappedValue recordIdTag = new ConnectApi.WrappedValue();
     *         recordIdTag.value = String.valueOf(recordId);
     *         requestTags.put(CRM_Constants.VAR_DOCGENAI_TAG_RECORD_ID, recordIdTag);
     *     }
     *
     *     if (String.isNotBlank(contentVersionId)) {
     *         ConnectApi.WrappedValue contentVersionTag = new ConnectApi.WrappedValue();
     *         contentVersionTag.value = contentVersionId;
     *         requestTags.put(CRM_Constants.VAR_DOCGENAI_TAG_CONTENT_VERSION_ID, contentVersionTag);
     *     }
     *
     *     return requestTags;
     * }
     */

    private static Provider resolve(String executorType) {

        if (mockProvider != null) {
            return mockProvider;
        }

        String executorKey = String.isBlank(executorType) ? EXECUTOR_TYPE_STUB : executorType;

        switch on executorKey {
            when 'PromptBuilder' {
                return new PromptBuilderProvider();
            }
            when 'Stub' {
                return new StubProvider();
            }
            when else {
                // Custom provider: Executor_Type__c holds the class name directly. It must
                // implement CRM_DocGenAIExecutor.Provider.
                Type customProviderType = Type.forName(executorKey);

                /*
                 * Thrown rather than silently falling back to the stub. A named-but-unresolvable
                 * class is a typo in Executor_Type__c, and the stub returns a plausible-looking
                 * JSON envelope - so the run would be marked Completed carrying fake output.
                 * Throwing lets the retry loop in executeRuns() record it against the run and in
                 * CRM_Integration_Log__c. A BLANK Executor_Type__c still defaults to the stub.
                 */
                if (customProviderType == null) {
                    throw new CRM_DocGenAIService.CRM_DocGenAIException(
                        'Executor_Type__c "' + executorKey + '" does not resolve to an Apex class.'
                        + ' Expected PromptBuilder, Stub, or a class implementing'
                        + ' CRM_DocGenAIExecutor.Provider.');
                }
                return (Provider) customProviderType.newInstance();
            }
        }
    }

    @TestVisible
    private static void setMock(Provider provider) {
        mockProvider = provider;
    }

    /**
     * Calls a Prompt Builder Flex template through ConnectApi.EinsteinLLM. Requires Einstein
     * Generative AI enabled and the running user holding prompt-template execution rights -
     * otherwise the callout fails with Insufficient Privileges.
     */
    public class PromptBuilderProvider implements Provider {

        // Must name an AI application registered in the org; an arbitrary value is rejected.
        private final String aiApplicationName = CRM_Constants.VAR_DOCGENAI_AI_APPLICATION;

        public String invoke(
            String promptTemplateDeveloperName,
            Map<String, ConnectApi.WrappedValue> inputParams
        ) {
            ConnectApi.EinsteinPromptTemplateGenerationsInput generationsInput =
                new ConnectApi.EinsteinPromptTemplateGenerationsInput();
            generationsInput.isPreview = false;
            generationsInput.inputParams = inputParams;

            // Disabled 21-Oct-2026 with the rest of the tags change; see the block above.
            // if (requestTags != null && !requestTags.isEmpty()) {
            //     generationsInput.tags = requestTags;
            // }

            ConnectApi.EinsteinLlmAdditionalConfigInput additionalConfig =
                new ConnectApi.EinsteinLlmAdditionalConfigInput();
            additionalConfig.applicationName = aiApplicationName;
            generationsInput.additionalConfig = additionalConfig;

            ConnectApi.EinsteinPromptTemplateGenerationsRepresentation generationsResponse =
                ConnectApi.EinsteinLLM.generateMessagesForPromptTemplate(
                    promptTemplateDeveloperName, generationsInput);

            if (generationsResponse == null
                    || generationsResponse.generations == null
                    || generationsResponse.generations.isEmpty()) {
                throw new CRM_DocGenAIService.CRM_DocGenAIException(
                    'Prompt Builder returned no generations for ' + promptTemplateDeveloperName);
            }

            return generationsResponse.generations[0].text;
        }
    }

    /**
     * Zero-dependency provider used as the safe default and in tests. Returns a deterministic
     * JSON envelope so the queue, retry, storage and confidence parsing all work without Einstein.
     */
    public class StubProvider implements Provider {
        public String invoke(
            String promptIdentifier,
            Map<String, ConnectApi.WrappedValue> inputParams
        ) {
            return '{'
                + '"promptIdentifier":"' + String.escapeSingleQuotes(promptIdentifier) + '",'
                + '"data":{},'
                + '"summary":"[stub response - configure a real Executor_Type__c]",'
                + '"confidence":0.5'
                + '}';
        }
    }
}
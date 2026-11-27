/**
 * Common extraction builder for every supported attachment type. Carries no prompt text - the
 * instruction lives in the CRM_DocGenAIExtraction template, so wording is tunable without a deploy.
 * Slots: Context1 = the file (SOBJECT://ContentDocument), Context2 = file type hint.
 */
public with sharing class CRM_DocGenAIExtractionBuilder implements CRM_DocGenAIService.IContextBuilder {

    public Map<String, ConnectApi.WrappedValue> buildInputParams(
        CRM_DocGenAIService.PromptContext promptContext
    ) {
        return new CRM_DocGenAIInputParams()
            .addFile(CRM_DocGenAIInputParams.CONTEXT_1, promptContext.documentId)
            .addText(CRM_DocGenAIInputParams.CONTEXT_2,
                promptContext.fileType == null ? '' : promptContext.fileType)
            .toMap();
    }
}
/**
 * Summary builder, run as the Order 2 follow-on. Carries no prompt text - the instruction lives in
 * the CRM_DocGenAIEmailSummary template. Slot: Context1 = the extraction JSON, read from the run's
 * Source_Text__c, so the file is never re-read and a re-view costs no prompt call.
 */
public with sharing class CRM_DocGenAIEmailSummaryBuilder implements CRM_DocGenAIService.IContextBuilder {

    public Map<String, ConnectApi.WrappedValue> buildInputParams(
        CRM_DocGenAIService.PromptContext promptContext
    ) {
        String extractedJson = promptContext.text == null ? '' : promptContext.text;

        return new CRM_DocGenAIInputParams()
            .addText(CRM_DocGenAIInputParams.CONTEXT_1, extractedJson)
            .toMap();
    }
}
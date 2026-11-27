/**
 * Body summary builder. Runs for EVERY inbound email — with or without attachments. The email
 * body text is carried on the run's Source_Text__c and arrives as ctx.text.
 * Slot contract:
 *   Context1 = summarize instruction
 *   Context2 = the raw email body
 */
public with sharing class CRM_DocGenAIEmailBodySummaryBuilder implements CRM_DocGenAIService.IContextBuilder {

    private static final String INSTRUCTION =
        'Summarize this inbound customer email for a support agent. Identify the request, urgency, '
        + 'and any action items. Return a JSON object with keys: "summary" (2-4 sentences), '
        + '"intent" (short label), and "confidence" (0.0-1.0). Return ONLY valid JSON.';

    public Map<String, ConnectApi.WrappedValue> buildInputParams(CRM_DocGenAIService.PromptContext ctx) {
        return new CRM_DocGenAIInputParams()
            .addText(CRM_DocGenAIInputParams.CONTEXT_1, INSTRUCTION)
            .addText(CRM_DocGenAIInputParams.CONTEXT_2, ctx.text == null ? '' : ctx.text)
            .toMap();
    }
}
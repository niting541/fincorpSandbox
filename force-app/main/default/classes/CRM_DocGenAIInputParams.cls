/**
 * Builds the input map for a Flex prompt template, one slot at a time.
 */
public class CRM_DocGenAIInputParams {

    public static final String CONTEXT_1 = CRM_Constants.VAR_DOCGENAI_SLOT_CONTEXT_1;
    public static final String CONTEXT_2 = CRM_Constants.VAR_DOCGENAI_SLOT_CONTEXT_2;
    public static final String CONTEXT_3 = CRM_Constants.VAR_DOCGENAI_SLOT_CONTEXT_3;
    public static final String CONTEXT_4 = CRM_Constants.VAR_DOCGENAI_SLOT_CONTEXT_4;
    public static final String CONTEXT_5 = CRM_Constants.VAR_DOCGENAI_SLOT_CONTEXT_5;

    private final Map<String, ConnectApi.WrappedValue> inputParams =
        new Map<String, ConnectApi.WrappedValue>();

    public CRM_DocGenAIInputParams addText(String slot, String textValue) {
        ConnectApi.WrappedValue wrappedValue = new ConnectApi.WrappedValue();
        wrappedValue.value = textValue;
        inputParams.put(slot, wrappedValue);
        return this;
    }

    /**
     * Feeds a file into an sObject-typed slot. Must be the ContentDocument Id wrapped as a map:
     * a bare Id is rejected outright, and a ContentVersion Id is accepted but never grounded,
     * leaving the model to answer that the content is unavailable.
     */
    public CRM_DocGenAIInputParams addFile(String slot, Id contentDocumentId) {
        if (contentDocumentId == null) {
            return this;
        }
        ConnectApi.WrappedValue wrappedValue = new ConnectApi.WrappedValue();
        wrappedValue.value = new Map<String, String>{
            'id' => String.valueOf(contentDocumentId)
        };
        inputParams.put(slot, wrappedValue);
        return this;
    }

    public Map<String, ConnectApi.WrappedValue> toMap() {
        return inputParams;
    }
}
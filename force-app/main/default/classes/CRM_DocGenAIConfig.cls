/**
 * Global tuning for the CRM_DocGenAI dispatcher, backed by CRM_DocGenAI_Config__mdt (record "Default").
 * Falls back to safe defaults when the record is absent (e.g. fresh org).
 */
public with sharing class CRM_DocGenAIConfig {
    public Integer flexQueueSafeLimit;
    public Integer maxItemsPerJob;
    public Integer retryLimit;
    public Decimal defaultMaxFileSizeMb;

    private static CRM_DocGenAIConfig cached;

    public static CRM_DocGenAIConfig get() {
        if (cached != null) {
            return cached;
        }
        CRM_DocGenAI_Config__mdt m = CRM_DocGenAI_Config__mdt.getInstance(
            CRM_Constants.VAR_DOCGENAI_CONFIG_RECORD);
        CRM_DocGenAIConfig c = new CRM_DocGenAIConfig();
        c.flexQueueSafeLimit   = intOr(m == null ? null : m.Flex_Queue_Safe_Limit__c, 90);
        c.maxItemsPerJob       = intOr(m == null ? null : m.Max_Items_Per_Job__c, 10);
        c.retryLimit           = intOr(m == null ? null : m.Retry_Limit__c, 1);
        c.defaultMaxFileSizeMb = (m != null && m.Default_Max_File_Size_MB__c != null)
            ? m.Default_Max_File_Size_MB__c : 10;
        cached = c;
        return cached;
    }

    private static Integer intOr(Decimal value, Integer fallback) {
        return value == null ? fallback : value.intValue();
    }

    @TestVisible
    private static void applyOverride(CRM_DocGenAIConfig c) {
        cached = c;
    }
}
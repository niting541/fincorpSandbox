/**
* Call Log after-update: creates IVR document-generation Cases when Call Tag + Opportunity are present
* (covers 360CTI populating those fields on a later save). Insert does not create Cases.
* Single class: trigger → TriggerDispatcher → this handler (same pattern as Case / Departmental Task).
*
* Call Log links to Opportunity; Case links to the same Opportunity via CRM_App_Id__c. The IVR Case is tied to the
* Call Log only through {@code Case.CRM_IVR_Call_Log__c} (lookup to {@code tdc_360CTI__Call_Log__c}). That field is
* set on Case insert. Each qualifying Call Log update creates a new Case (no open-case reuse).
* FY-only Call Tag changes update CRM_Start_Date__c / CRM_End_Date__c on the linked Case when the first matched
* template is unchanged and the document template includes a statement date range.
* When the Call Tag lists multiple of the five IVR request types (final/provisional certificate, repayment schedule,
* account statement, agent transferred), one Case is created per distinct type (tag order; repeats deduped).
* Call Log {@code Case__c} is set by Flow from the Case with {@code CRM_Case_Primary__c = true}
* (Agent Transferred when present; otherwise the last multi-case type). Other Cases link via
* {@code CRM_IVR_Call_Log__c} only. Re-processing creates only missing types. Product-loan tags stay one Case each.
* A new Case is inserted when the log first qualifies, Opportunity changes, the tag gains new request types, or the first matched template changes.
* Document-generation tags take priority; if none match and the tag contains Agent Transferred, a transfer Case is created instead
* when {@code tdc_360CTI__Answered_Seconds__c} is greater than 1. Agent Transferred Cases are not created at 1 second or below.
* Product-loan tags (last CSV segment only) create a Closed Case with no Account or Opportunity required;
* doc-generation and Agent Transferred tags still require Opportunity (and Account on the loan).
* Case creation runs synchronously in after-update. The primary IVR Case is flagged with
* {@code Case.CRM_Case_Primary__c = true} (Agent Transferred when present; otherwise the last multi-case type).
* Call Log {@code Case__c} is stamped from existing {@code CRM_CaseTrigger} via
* {@code CRM_CaseTriggerExecution.applyCasePrimaryToCallLog} when {@code CRM_Case_Primary__c} is true
* (not by same-object Call Log DML from this handler). CTI Account/Opportunity Related Object fields on the Call Log
* are left as 360 CTI set them (not overwritten). When a Related Task Id exists and Related Object is not a protected
* Account/001 or Opportunity/006 link, that Task {@code WhatId} is repointed to the primary Case (cross-object DML).
* Same-transaction duplicate inserts for the same Call Log Id are avoided via a static guard.
* Statement/certificate CRM_Start/End_Date__c use Indian FY (1 Apr first year – 31 Mar last year) from parsed tag years.
*
* IsDisabled() uses hierarchy custom setting CRM_Trigger_Execution_Handler__c: one row per Profile Id.
* getInstance(UserInfo.getProfileId()) returns that profile's row; Value__c = true means "do not run this trigger"
* for users on that profile (already used project-wide, not new metadata).
*/
public without sharing class CRM_CallLogTriggerHandler implements ITriggerHandler {
    public static Boolean triggerDisabled = false;
    
    /** Prevents duplicate Case inserts if trigger and another caller both run in the same transaction. */
    private static Set<Id> callLogIdsAlreadyUsedForCaseInsert = new Set<Id>();
    
    /** Agent Transferred Cases are created only when answered seconds is strictly greater than this threshold. */
    private static final Decimal AGENT_TRANSFER_ANSWERED_SECONDS_THRESHOLD = 1;
    /** Compiled once: "YYYY To/to/,/- YYYY" on a Call Tag segment. */
    private static final Pattern CALL_TAG_YEAR_RANGE_PATTERN =
        Pattern.compile('(?i)^(\\d{4})\\s*(?:to|,|\\-)\\s*(\\d{4})$');
    /** Compiled once: exact four-digit year token. */
    private static final Pattern CALL_TAG_SINGLE_YEAR_PATTERN = Pattern.compile('^(\\d{4})$');
    
    /** Case → Call Log lookup ({@code CRM_IVR_Call_Log__c}); set on Case insert when the field exists in the org. */
    private static Boolean caseToCallLogFieldMetadataResolved = false;
    private static String caseToCallLogFieldApiName;
    
    
    /** Corporate Not Logged Case Record Type (resolved by label name so Ids stay org-safe). */
    private static final Id CORPORATE_NOT_LOGGED_CASE_RT_ID = Schema.SObjectType.Case.getRecordTypeInfosByName()
        .get(System.Label.CRM_Corp_Not_Logged)
        .getRecordTypeId();
    
    private static final String CORPORATE_EMAIL_QUEUE_DEV_NAME = CRM_Constants.VAR_CORPORATE_EMAIL_QUEUE;
    
    private static Id corporateEmailQueueId;
    private static Boolean corporateEmailQueueIdQueried = false;
    
    private static final Id IVR_ENTITLEMENT_ID = System.Label.IVR_ENTITLEMENT_ID;
    
    /**
* Holds the Case field values for one IVR Call Tag template (document, agent transfer, or product loan).
* Used by {@link #buildTagMap}, {@link #buildCase}, and FY date refresh in {@link #updateLinkedCasesWhenYearRangeChanges}.
*/
    private class DocTemplate {
        public String subQuery;
        public String activityType;
        public String subject;
        public String description;
        public String problemDescription;
        public Integer tatDays;
        public Boolean includeStatementDateRange;
        
        /**
* Constructs a template used when inserting an IVR Case from a matched Call Tag.
* Called from {@link #buildTagMap} and {@link #productLoanTemplate}.
*/
        DocTemplate(
            String subQuery,
            String activityType,
            String subject,
            String description,
            String problemDescription,
            Integer tatDays,
            Boolean includeStatementDateRange
        ) {
            this.subQuery = subQuery;
            this.activityType = activityType;
            this.subject = subject;
            this.description = description;
            this.problemDescription = problemDescription;
            this.tatDays = tatDays;
            this.includeStatementDateRange = includeStatementDateRange;
        }
    }
    
    /** Maps Call Tag template keys to Case field values used by {@code buildCase}. Built once in {@link #buildTagMap}. */
    private static final Map<String, DocTemplate> TAG_KEY_TO_TEMPLATE = buildTagMap();
    
    /** Five IVR request types that may each produce a Case from one Call Tag (product-loan tags excluded). */
    private static final Set<String> IVR_MULTI_CASE_TEMPLATE_KEYS = new Set<String>{
        CRM_Constants.VAR_FINAL_INTEREST_CERTIFICATE,
            CRM_Constants.VAR_PROVISIONAL_INTEREST_CERTIFICATE,
            CRM_Constants.VAR_REPAYMENT_SCHEDULE,
            CRM_Constants.VAR_STATEMENT_OF_ACCOUNT,
            CRM_Constants.VAR_AGENT_TRANSFERRED
            };
    /** Internal map key for the most recently created Case linked to a Call Log. */
    private static final String LATEST_LINKED_CASE_KEY = CRM_Constants.VAR_LATEST_LINKED_CASE_KEY;
                
                /** IVR product-loan segments: Case is inserted as Closed; all other templates stay Working. */
                private static final Set<String> AUTO_CLOSE_TEMPLATE_KEYS = new Set<String>{
                    CRM_Constants.VAR_UNSECURED_BUSINESS_LOAN,
                        CRM_Constants.VAR_LOAN_AGAINST_PROPERTY,
                        CRM_Constants.VAR_TWO_WHEELER,
                        CRM_Constants.VAR_NEW_CAR,
                        CRM_Constants.VAR_USED_CAR,
                        CRM_Constants.VAR_PERSONAL_LOAN
                        };
                            
                            /** Document-generation IVR types: Case Status is Closed on insert. Agent Transferred stays Working. */
                            private static final Set<String> DOCUMENT_AUTO_CLOSE_TEMPLATE_KEYS = new Set<String>{
                                CRM_Constants.VAR_FINAL_INTEREST_CERTIFICATE,
                                    CRM_Constants.VAR_PROVISIONAL_INTEREST_CERTIFICATE,
                                    CRM_Constants.VAR_REPAYMENT_SCHEDULE,
                                    CRM_Constants.VAR_STATEMENT_OF_ACCOUNT
                                    };
                                        
                                        /**
* Builds the static Call Tag key → {@link DocTemplate} map used throughout Case creation and FY date updates.
* Called once when the class loads to initialize {@code TAG_KEY_TO_TEMPLATE}.
*/
                                        private static Map<String, DocTemplate> buildTagMap() {
                                            Map<String, DocTemplate> tagKeyToTemplate = new Map<String, DocTemplate>();
                                            tagKeyToTemplate.put(
                                                CRM_Constants.VAR_FINAL_INTEREST_CERTIFICATE,
                                                new DocTemplate(
                                                    CRM_GenerateDoc_Constants.VAR_DOC_TYPE_FINAL,
                                                    CRM_GenerateDoc_Constants.VAR_DOC_TYPE_FINAL,
                                                    CRM_GenerateDoc_Constants.VAR_DOC_TYPE_FINAL,
                                                    CRM_Constants.VAR_REQUEST_TO_DOWNLOAD_FINAL_IC,
                                                    CRM_Constants.VAR_REQUEST_TO_GENERATE_FINAL_IC_CASE,
                                                    5,
                                                    true
                                                )
                                            );
                                            tagKeyToTemplate.put(
                                                CRM_Constants.VAR_PROVISIONAL_INTEREST_CERTIFICATE,
                                                new DocTemplate(
                                                    CRM_GenerateDoc_Constants.VAR_DOC_TYPE_PROVISIONAL,
                                                    CRM_GenerateDoc_Constants.VAR_DOC_TYPE_PROVISIONAL,
                                                    CRM_GenerateDoc_Constants.VAR_DOC_TYPE_PROVISIONAL,
                                                    CRM_Constants.VAR_REQUEST_TO_DOWNLOAD_PROVISIONAL_IC,
                                                    CRM_Constants.VAR_REQUEST_TO_GENERATE_PROVISIONAL_IC_CASE,
                                                    5,
                                                    true
                                                )
                                            );
                                            tagKeyToTemplate.put(
                                                CRM_Constants.VAR_REPAYMENT_SCHEDULE,
                                                new DocTemplate(
                                                    CRM_Constants.VAR_DOC_TYPE_REPAYMENT,
                                                    CRM_Constants.VAR_DOC_TYPE_REPAYMENT,
                                                    CRM_Constants.VAR_DOC_TYPE_REPAYMENT,
                                                    CRM_Constants.VAR_REQUEST_TO_DOWNLOAD_REPAYMENT,
                                                    CRM_Constants.VAR_REQUEST_TO_GENERATE_REPAYMENT_CASE,
                                                    3,
                                                    false
                                                )
                                            );
                                            tagKeyToTemplate.put(
                                                CRM_Constants.VAR_STATEMENT_OF_ACCOUNT,
                                                new DocTemplate(
                                                    CRM_Constants.VAR_DOC_TYPE_STATEMENTOFACCOUNT,
                                                    CRM_Constants.VAR_DOC_TYPE_STATEMENTOFACCOUNT,
                                                    CRM_Constants.VAR_DOC_TYPE_STATEMENTOFACCOUNT,
                                                    CRM_Constants.VAR_REQUEST_TO_DOWNLOAD_SOA,
                                                    CRM_Constants.VAR_REQUEST_TO_GENERATE_SOA_CASE,
                                                    3,
                                                    true
                                                )
                                            );
                                            tagKeyToTemplate.put(
                                                CRM_Constants.VAR_AGENT_TRANSFERRED,
                                                new DocTemplate(
                                                    CRM_Constants.VAR_TRANSFER_TO_AGENT,
                                                    CRM_Constants.VAR_TRANSFER_TO_AGENT,
                                                    CRM_Constants.VAR_TRANSFER_TO_AGENT,
                                                    CRM_Constants.VAR_TRANSFER_TO_AGENT,
                                                    CRM_Constants.VAR_TRANSFER_TO_AGENT,
                                                    3,
                                                    false
                                                )
                                            );
                                            tagKeyToTemplate.put(
                                                CRM_Constants.VAR_UNSECURED_BUSINESS_LOAN,
                                                productLoanTemplate(CRM_GenerateDoc_Constants.TAG_UBL)
                                            );
                                            tagKeyToTemplate.put(
                                                CRM_Constants.VAR_LOAN_AGAINST_PROPERTY,
                                                productLoanTemplate(CRM_GenerateDoc_Constants.TAG_LAP)
                                            );
                                            tagKeyToTemplate.put(
                                                CRM_Constants.VAR_TWO_WHEELER,
                                                productLoanTemplate(CRM_GenerateDoc_Constants.TAG_TWL)
                                            );
                                            tagKeyToTemplate.put(
                                                CRM_Constants.VAR_NEW_CAR,
                                                productLoanTemplate(CRM_GenerateDoc_Constants.TAG_NCL)
                                            );
                                            tagKeyToTemplate.put(
                                                CRM_Constants.VAR_USED_CAR,
                                                productLoanTemplate(CRM_GenerateDoc_Constants.TAG_UCL)
                                            );
                                            tagKeyToTemplate.put(
                                                CRM_Constants.VAR_PERSONAL_LOAN,
                                                productLoanTemplate(CRM_GenerateDoc_Constants.TAG_PL)
                                            );
                                            return tagKeyToTemplate;
                                        }
    
    /**
* Builds a Closed product-loan {@link DocTemplate} from a product display name.
* Called from {@link #buildTagMap} for UBL, LAP, two-wheeler, new/used car, and personal loan tags.
*/
    private static DocTemplate productLoanTemplate(String productName) {
        return new DocTemplate(
            productName,
            productName,
            productName,
            CRM_Constants.VAR_REQUEST_FOR_PREFIX + productName,
            CRM_Constants.VAR_REQUEST_FOR_LOWER_PREFIX + productName + CRM_Constants.VAR_CASE_SUFFIX,
            3,
            false
        );
    }
    
    /**
* Returns true when this trigger should not run for the current user's profile.
* Called by {@code TriggerDispatcher} before any before/after methods.
* Uses hierarchy custom setting {@code CRM_Trigger_Execution_Handler__c}: {@code Value__c = true} disables the trigger.
*/
    public Boolean isDisabled() {
        String profileId = UserInfo.getProfileId();
        CRM_Trigger_Execution_Handler__c triggerHandlerSetting = CRM_Trigger_Execution_Handler__c.getInstance(profileId);
        return triggerHandlerSetting != null && triggerHandlerSetting.Value__c;
    }
    
    /**
* ITriggerHandler before-insert stub. Call Log Case work runs after update only.
* Called by {@code TriggerDispatcher} from {@code CRM_CallLogTrigger}.
*/
    @TestVisible
    public void beforeInsert(List<SObject> newItems) {
    }
    /**
* ITriggerHandler before-update stub. Call Log Case work runs after update only.
* Called by {@code TriggerDispatcher} from {@code CRM_CallLogTrigger}.
*/
    @TestVisible
    public void beforeUpdate(Map<Id, SObject> newItems, Map<Id, SObject> oldItems) {
    }
    /**
* ITriggerHandler before-delete stub. No Call Log Case logic on delete.
* Called by {@code TriggerDispatcher} from {@code CRM_CallLogTrigger}.
*/
    @TestVisible
    public void beforeDelete(Map<Id, SObject> oldItems) {
    }
    
    /**
* After insert: no Case creation. IVR Cases are created on after update only.
* Called by {@code TriggerDispatcher} from {@code CRM_CallLogTrigger} when after insert is configured.
*/
    public void afterInsert(Map<Id, SObject> newItems) {
    }
    
    /**
* Single entry for after-update Case creation: up to one Case per distinct IVR request type
* in the Call Tag (see class header); product-loan-only tags still yield one Case.
* Called from {@link #afterUpdate} and unit tests.
*
* @return Call Log Ids for which a new Case insert succeeded in this invocation (empty if none).
*/
    public static Set<Id> processCallLogsForCases(List<tdc_360CTI__Call_Log__c> rows) {
        if (triggerDisabled) {
            return new Set<Id>();
        }
        return createCasesFromCallLogs(rows);
    }
    
    /**
* True when the Call Tag last segment (after year tokens) matches a product-loan template.
* Called from {@link #afterUpdate} and {@link #createCasesFromCallLogs}.
*/
    @TestVisible
    private static Boolean isProductLoanCallTag(String callTag) {
        YearRange yearRange = parseYearRangeFromCallTag(callTag);
        String productKey = resolveProductLoanTemplateKey(callTag, yearRange);
        return !String.isBlank(productKey);
    }
    
    /**
* True when {@code templateKey} is one of the six auto-close product-loan keys.
* Called from {@link #createCasesFromCallLogs} when Opportunity is blank.
*/
    @TestVisible
    private static Boolean isProductLoanTemplateKey(String templateKey) {
        return !String.isBlank(templateKey) && AUTO_CLOSE_TEMPLATE_KEYS.contains(templateKey);
    }
    
    /**
* Writes a Call Log Case-flow failure to {@code CRM_Integration_Log__c}.
* Called from Case insert, primary-flag update, FY refresh, and Case field-map paths.
*/
    @TestVisible
    private static void logCallLogIntegrationError(String flowName, String contextPrefix, Exception error) {
        String errorMsg =
            contextPrefix +
            ' Message=' + (error == null ? null : error.getMessage()) +
            ', Type=' + (error == null ? null : error.getTypeName()) +
            ', StackTrace=' + (error == null ? null : error.getStackTraceString());
        CRM_Integration_Log__c log = new CRM_Integration_Log__c(
            CRM_Flow_Name__c = flowName,
            CRM_Description__c = errorMsg.length() > 32000 ? errorMsg.substring(0, 31999) : errorMsg
        );
        insert log;
    }

    /**
* True when CTI Task {@code WhatId} may be repointed to the primary Case.
* Skips when Related Object is Account+001 or Opportunity+006 (same protect rule as the old Case-link path).
* Called from {@link #repointCtiTasksToPrimaryCase}.
*/
    @TestVisible
    private static Boolean shouldRepointCtiTask(tdc_360CTI__Call_Log__c sourceLog) {
        if (sourceLog == null || sourceLog.tdc_360CTI__Related_Task_Id__c == null) {
            return false;
        }
        String relatedObject = sourceLog.tdc_360CTI__Related_Object__c;
        String relatedObjectId = sourceLog.tdc_360CTI__Related_Object_Id__c;
        if (
            CRM_Constants.VAR_ACCOUNT.equalsIgnoreCase(relatedObject) &&
            !String.isBlank(relatedObjectId) &&
            relatedObjectId.startsWith(CRM_GenerateDoc_Constants.VAR_ACCOUNTID_001)
        ) {
            return false;
        }
        if (
            CRM_Constants.VAR_OPPORTUNITY.equalsIgnoreCase(relatedObject) &&
            !String.isBlank(relatedObjectId) &&
            relatedObjectId.startsWith(CRM_Constants.VAR_OPP_ID_PREFIX)
        ) {
            return false;
        }
        return true;
    }

    /**
* Repoints CTI Tasks to the primary Case Id (cross-object). Does not update Call Log Related Object fields.
* Called from {@link #createCasesFromCallLogs}.
*/
    private static void repointCtiTasksToPrimaryCase(
        Map<Id, Id> primaryCaseIdByCallLogId,
        Map<Id, tdc_360CTI__Call_Log__c> sourceLogById
    ) {
        if (
            primaryCaseIdByCallLogId == null ||
            primaryCaseIdByCallLogId.isEmpty() ||
            sourceLogById == null ||
            sourceLogById.isEmpty()
        ) {
            return;
        }
        List<Task> tasksToRepoint = new List<Task>();
        for (Id callLogId : primaryCaseIdByCallLogId.keySet()) {
            Id primaryCaseId = primaryCaseIdByCallLogId.get(callLogId);
            tdc_360CTI__Call_Log__c sourceLog = sourceLogById.get(callLogId);
            if (primaryCaseId == null || !shouldRepointCtiTask(sourceLog)) {
                continue;
            }
            tasksToRepoint.add(
                new Task(
                    Id = sourceLog.tdc_360CTI__Related_Task_Id__c,
                    WhatId = primaryCaseId
                )
            );
        }
        if (!tasksToRepoint.isEmpty()) {
            update tasksToRepoint;
        }
    }

    /**
* Clears stale {@code CRM_Case_Primary__c} on other IVR Cases for the same Call Logs so only one primary remains.
* {@code keepPrimaryCaseIds} are Cases that should stay (or become) primary.
* Called from {@link #createCasesFromCallLogs}.
*/
    private static void clearStalePrimaryFlags(Set<Id> callLogIds, Set<Id> keepPrimaryCaseIds) {
        if (callLogIds == null || callLogIds.isEmpty() || !canResolveLinkedCase()) {
            return;
        }
        ensureCaseToCallLogFieldMetadata();
        if (String.isBlank(caseToCallLogFieldApiName)) {
            return;
        }
        String soql =
            'SELECT Id FROM Case WHERE ' +
            caseToCallLogFieldApiName +
            ' IN :callLogIds AND CRM_Case_Primary__c = true';
        if (keepPrimaryCaseIds != null && !keepPrimaryCaseIds.isEmpty()) {
            soql += ' AND Id NOT IN :keepPrimaryCaseIds';
        }
        List<Case> stalePrimaryCases = Database.query(soql);
        if (stalePrimaryCases.isEmpty()) {
            return;
        }
        List<Case> casesToClear = new List<Case>();
        for (Case stalePrimaryCase : stalePrimaryCases) {
            casesToClear.add(new Case(Id = stalePrimaryCase.Id, CRM_Case_Primary__c = false));
        }
        update casesToClear;
    }

    /**
* Primary multi-case template: Agent Transferred if present; otherwise the last key in tag order.
* Called from {@link #createCasesFromCallLogs}.
*/
    @TestVisible
    private static String resolvePrimaryMultiCaseTemplateKey(List<String> multiCaseKeys) {
        if (multiCaseKeys == null || multiCaseKeys.isEmpty()) {
            return null;
        }
        String primaryTemplateKey = null;
        for (String templateKey : multiCaseKeys) {
            if (String.isBlank(templateKey)) {
                continue;
            }
            if (templateKey == CRM_Constants.VAR_AGENT_TRANSFERRED) {
                return CRM_Constants.VAR_AGENT_TRANSFERRED;
            }
            primaryTemplateKey = templateKey;
        }
        return primaryTemplateKey;
    }
    
    /**
* After update: creates Cases synchronously when Opportunity/Call Tag become qualifying or change,
* sends SMS notifications for tag changes (LCPS-1056), refreshes FY dates, and maps Call Log fields onto the linked Case.
* Called by {@code TriggerDispatcher} from {@code CRM_CallLogTrigger} (after update).
*/
    public void afterUpdate(Map<Id, SObject> newItems, Map<Id, SObject> oldItems) {
        if (
            triggerDisabled ||
            newItems == null ||
            newItems.isEmpty() ||
            oldItems == null ||
            oldItems.isEmpty()
        ) {
            return;
        }
        
        List<tdc_360CTI__Call_Log__c> qualifyingCallLogs = new List<tdc_360CTI__Call_Log__c>();
        List<tdc_360CTI__Call_Log__c> smsQualifyingLogs = new List<tdc_360CTI__Call_Log__c>(); //added by pavan LCPS-1056
        for (Id logId : newItems.keySet()) {
            tdc_360CTI__Call_Log__c newCallLog = (tdc_360CTI__Call_Log__c) newItems.get(logId);
            tdc_360CTI__Call_Log__c oldCallLog = (tdc_360CTI__Call_Log__c) oldItems.get(logId);
            if (newCallLog == null || oldCallLog == null) {
                continue;
            }
            Boolean callTagChanged =
                newCallLog.tdc_360CTI__Call_Tag__c != oldCallLog.tdc_360CTI__Call_Tag__c;
            //Started by pavan LCPS-1056
            Boolean requiredFieldsPresent =
                String.isNotBlank(newCallLog.tdc_360CTI__Call_Tag__c) &&
                String.isNotBlank(newCallLog.tdc_360CTI__Call_From__c) &&
                String.isNotBlank(newCallLog.tdc_360CTI__Key_Pressed__c);
            if (requiredFieldsPresent && callTagChanged) {
                smsQualifyingLogs.add(newCallLog);
            }
            //Ended by pavan LCPS-1056
            if (String.isBlank(newCallLog.tdc_360CTI__Call_Tag__c)) {
                continue;
            }
            if (newCallLog.tdc_360CTI__Opportunity__c == null) {
                if (
                    isProductLoanCallTag(newCallLog.tdc_360CTI__Call_Tag__c) &&
                    (callTagChanged || String.isBlank(oldCallLog.tdc_360CTI__Call_Tag__c))
                ) {
                    qualifyingCallLogs.add(newCallLog);
                }
                continue;
            }
            Boolean previouslyUnqualified =
                oldCallLog.tdc_360CTI__Opportunity__c == null ||
                String.isBlank(oldCallLog.tdc_360CTI__Call_Tag__c);
            Boolean opportunityChanged =
                newCallLog.tdc_360CTI__Opportunity__c != oldCallLog.tdc_360CTI__Opportunity__c;
            YearRange newYearRange = parseYearRangeFromCallTag(newCallLog.tdc_360CTI__Call_Tag__c);
            YearRange oldYearRange = parseYearRangeFromCallTag(oldCallLog.tdc_360CTI__Call_Tag__c);
            String newDocKey = resolveTemplateKey(newCallLog.tdc_360CTI__Call_Tag__c, newYearRange);
            String oldDocKey = resolveTemplateKey(oldCallLog.tdc_360CTI__Call_Tag__c, oldYearRange);
            Boolean documentTypeChanged =
                !String.isBlank(newDocKey) && (String.isBlank(oldDocKey) || !newDocKey.equals(oldDocKey));
            Boolean agentTransferBecameEligibleFromAnsweredSeconds =
                resolveAgentTransferredTemplateKey(newCallLog.tdc_360CTI__Call_Tag__c) != null &&
                !hasQualifyingAnsweredSecondsForAgentTransfer(oldCallLog) &&
                hasQualifyingAnsweredSecondsForAgentTransfer(newCallLog);
            if (
                previouslyUnqualified ||
                opportunityChanged ||
                documentTypeChanged ||
                callTagChanged ||
                agentTransferBecameEligibleFromAnsweredSeconds
            ) {
                qualifyingCallLogs.add(newCallLog);
            }
        }
        //Started by pavan LCPS-1056
        if (!smsQualifyingLogs.isEmpty()) {
            CRM_CTI_CallLogNotificationHandler.processCallLogs(smsQualifyingLogs);
        }
        //Ended by pavan LCPS-1056
        processCallLogsForCases(qualifyingCallLogs);
        updateLinkedCasesWhenYearRangeChanges(newItems, oldItems, new Set<Id>());
        updateCasesFromLinkedCallLogs(newItems, oldItems); //Added by pavan LCPS-1056 will come in phase2
    }
    @TestVisible
    private void updateCasesFromLinkedCallLogs(Map<Id, SObject> newItems,Map<Id, SObject> oldItems){
        Map<Id, tdc_360CTI__Call_Log__c> callLogsByCaseId = new Map<Id, tdc_360CTI__Call_Log__c>();
        
        for (Id logId : newItems.keySet()) {
            
            tdc_360CTI__Call_Log__c newLog = (tdc_360CTI__Call_Log__c) newItems.get(logId);	    
            tdc_360CTI__Call_Log__c oldLog = (tdc_360CTI__Call_Log__c) oldItems.get(logId);
            
            if (newLog == null || oldLog == null || newLog.Case__c == null) {
                continue;
            }
            
            Boolean caseMappingFieldsChanged =
                newLog.tdc_360CTI__Disposition__c != oldLog.tdc_360CTI__Disposition__c ||
                newLog.tdc_360CTI__Comments__c != oldLog.tdc_360CTI__Comments__c ||
                newLog.Query_Descriptions__c != oldLog.Query_Descriptions__c ||
                newLog.Sub_Query_Descriptions__c != oldLog.Sub_Query_Descriptions__c ||
                newLog.Query_Type_CRM__c != oldLog.Query_Type_CRM__c ||
                newLog.Case__c != oldLog.Case__c;
            
            if (!caseMappingFieldsChanged) {
                continue;
            }
            
            callLogsByCaseId.put(newLog.Case__c, newLog);
        }
        
        if (callLogsByCaseId.isEmpty()) {
            return;
        }
        
        Map<Id, Case> casesById = new Map<Id, Case>([
            SELECT Id, CRM_Query_Descriptions__c, CRM_Sub_Query_Descriptions__c, CRM_Query_Type__c,
                CRM_IVR_Comments__c, CRM_IVR_call_disposition__c, CRM_Problem_Description__c
            FROM Case
            WHERE Id IN :callLogsByCaseId.keySet()
        ]);
        List<Case> casesToUpdate = new List<Case>();
        for (Id caseId : callLogsByCaseId.keySet()) {
            Case caseRecord = casesById.get(caseId);
            if (caseRecord == null) {
                continue;
            }
            tdc_360CTI__Call_Log__c callLog = callLogsByCaseId.get(caseId);
            Boolean caseChanged = false;
            if (
                String.isNotBlank(callLog.tdc_360CTI__Disposition__c) &&
                caseRecord.CRM_IVR_call_disposition__c != callLog.tdc_360CTI__Disposition__c
            ) {
                caseRecord.CRM_IVR_call_disposition__c = callLog.tdc_360CTI__Disposition__c;
                caseChanged = true;
            }
            if (
                String.isNotBlank(callLog.tdc_360CTI__Comments__c) &&
                caseRecord.CRM_IVR_Comments__c != callLog.tdc_360CTI__Comments__c
            ) {
                caseRecord.CRM_IVR_Comments__c = callLog.tdc_360CTI__Comments__c;
                caseRecord.CRM_Problem_Description__c = callLog.tdc_360CTI__Comments__c;
                caseChanged = true;
            }
            if (
                String.isNotBlank(callLog.Query_Descriptions__c) &&
                caseRecord.CRM_Query_Descriptions__c != callLog.Query_Descriptions__c
            ) {
                caseRecord.CRM_Query_Descriptions__c = callLog.Query_Descriptions__c;
                caseChanged = true;
            }
            if (
                String.isNotBlank(callLog.Sub_Query_Descriptions__c) &&
                caseRecord.CRM_Sub_Query_Descriptions__c != callLog.Sub_Query_Descriptions__c
            ) {
                caseRecord.CRM_Sub_Query_Descriptions__c = callLog.Sub_Query_Descriptions__c;
                caseChanged = true;
            }
            if (
                String.isNotBlank(callLog.Query_Type_CRM__c) &&
                caseRecord.CRM_Query_Type__c != callLog.Query_Type_CRM__c
            ) {
                caseRecord.CRM_Query_Type__c = callLog.Query_Type_CRM__c;
                caseChanged = true;
            }
            if (caseChanged) {
                casesToUpdate.add(caseRecord);
            }
        }
        
        if (!casesToUpdate.isEmpty()) {
            try {
                update casesToUpdate;
            } catch (Exception error) {
                logCallLogIntegrationError(
                    CRM_Constants.VAR_CRM_CALL_LOG_CASE_FIELD_MAP,
                    CRM_Constants.VAR_CALL_LOG_CASE_FIELD_MAP_FAILED,
                    error
                );
            }
        }
    }
    /**
* ITriggerHandler after-delete stub. No Call Log Case logic on delete.
* Called by {@code TriggerDispatcher} from {@code CRM_CallLogTrigger}.
*/
    @TestVisible
    public void afterDelete(Map<Id, SObject> oldItems) {
    }
    /**
* ITriggerHandler after-undelete stub. No Call Log Case logic on undelete.
* Called by {@code TriggerDispatcher} from {@code CRM_CallLogTrigger}.
*/
    @TestVisible
    public void afterUndelete(Map<Id, SObject> oldItems) {
    }
    
    /**
* Parses start/end years and how many trailing CSV tokens to strip from a Call Tag.
* Supports "YYYY To YYYY" on the last token, two trailing four-digit years, or a single trailing year.
* Called from Case-creation, after-update qualification, FY refresh, product-loan detection, and unit tests.
*/
    @TestVisible
    static YearRange parseYearRangeFromCallTag(String callTag) {
        YearRange yearRange = new YearRange();
        if (String.isBlank(callTag)) {
            return yearRange;
        }
        List<String> parts = splitCsv(callTag);
        if (parts.isEmpty()) {
            return yearRange;
        }
        Integer partCount = parts.size();
        String penultimate = partCount >= 2 ? parts[partCount - 2] : null;
        String last = parts[partCount - 1];
        if (isFourDigitYearToken(penultimate) && isFourDigitYearToken(last)) {
            yearRange.startYear = Integer.valueOf(penultimate);
            yearRange.endYear = Integer.valueOf(last);
            yearRange.trailingTokensToExclude = 2;
            return yearRange;
        }
        if (String.isBlank(last)) {
            return yearRange;
        }
        
        Matcher rangeMatcher = CALL_TAG_YEAR_RANGE_PATTERN.matcher(last);
        if (rangeMatcher.matches()) {
            yearRange.startYear = Integer.valueOf(rangeMatcher.group(1));
            yearRange.endYear = Integer.valueOf(rangeMatcher.group(2));
            yearRange.trailingTokensToExclude = 1;
            return yearRange;
        }
        
        Matcher singleYear = CALL_TAG_SINGLE_YEAR_PATTERN.matcher(last);
        if (singleYear.matches()) {
            yearRange.startYear = Integer.valueOf(singleYear.group(1));
            yearRange.endYear = yearRange.startYear;
            yearRange.trailingTokensToExclude = 1;
            return yearRange;
        }
        
        return yearRange;
    }
    
    /**
* True when the token is exactly four digits (a calendar year).
* Called from {@link #parseYearRangeFromCallTag}.
*/
    private static Boolean isFourDigitYearToken(String yearToken) {
        return !String.isBlank(yearToken) && CALL_TAG_SINGLE_YEAR_PATTERN.matcher(yearToken.trim()).matches();
    }

    /**
* Removes trailing year CSV tokens from a Call Tag parts list (mutates {@code parts}).
* Called from document, multi-case, and product-loan template resolvers.
*/
    private static void stripTrailingYearTokens(List<String> parts, YearRange yearRange) {
        if (parts == null || yearRange == null || yearRange.trailingTokensToExclude <= 0) {
            return;
        }
        for (
            Integer tokenIndex = 0;
            tokenIndex < yearRange.trailingTokensToExclude && !parts.isEmpty();
            tokenIndex++
        ) {
            parts.remove(parts.size() - 1);
        }
    }
    
    /**
* Splits a Call Tag on commas and trims blank segments.
* Called from year parsing and all template-key resolvers; also used by unit tests.
*/
    @TestVisible
    static List<String> splitCsv(String raw) {
        List<String> csvParts = new List<String>();
        if (String.isBlank(raw)) {
            return csvParts;
        }
        for (String csvPart : raw.split(',')) {
            if (!String.isBlank(csvPart)) {
                csvParts.add(csvPart.trim());
            }
        }
        return csvParts;
    }
    
    /**
* One Case per Call Log: use the first comma-separated segment (after year tokens removed)
* that maps to a document template. Extra document names in the same tag are ignored.
* Called from {@link #resolveTemplateKey}, FY fallback in {@link #updateLinkedCasesWhenYearRangeChanges}, and unit tests.
*/
    @TestVisible
    static String resolveFirstMatchedTemplateKey(String callTag, YearRange yearRange) {
        List<String> parts = splitCsv(callTag);
        if (parts.isEmpty()) {
            return null;
        }
        stripTrailingYearTokens(parts, yearRange);
        for (String segment : parts) {
            String templateKey = matchSegmentToTemplateKey(segment);
            if (templateKey != null) {
                return templateKey;
            }
        }
        return null;
    }
    
    /**
* Distinct IVR request template keys in CSV order (five types only). Repeated segments yield one entry each.
* Called from {@link #createCasesFromCallLogs} and unit tests.
*/
    @TestVisible
    static List<String> resolveOrderedUniqueMultiCaseTemplateKeys(String callTag, YearRange yearRange) {
        List<String> orderedTemplateKeys = new List<String>();
        Set<String> seenTemplateKeys = new Set<String>();
        List<String> parts = splitCsv(callTag);
        if (parts.isEmpty()) {
            return orderedTemplateKeys;
        }
        stripTrailingYearTokens(parts, yearRange);
        for (String segment : parts) {
            String docKey = matchSegmentToTemplateKey(segment);
            if (
                docKey != null &&
                IVR_MULTI_CASE_TEMPLATE_KEYS.contains(docKey) &&
                !seenTemplateKeys.contains(docKey)
            ) {
                orderedTemplateKeys.add(docKey);
                seenTemplateKeys.add(docKey);
                continue;
            }
            if (segmentIsAgentTransferred(segment) && !seenTemplateKeys.contains(CRM_Constants.VAR_AGENT_TRANSFERRED)) {
                orderedTemplateKeys.add(CRM_Constants.VAR_AGENT_TRANSFERRED);
                seenTemplateKeys.add(CRM_Constants.VAR_AGENT_TRANSFERRED);
            }
        }
        return orderedTemplateKeys;
    }
    
    /**
* True when Call Log answered seconds is strictly greater than {@link #AGENT_TRANSFER_ANSWERED_SECONDS_THRESHOLD}.
* Required to insert an Agent Transferred Case. Document-generation and product-loan Cases do not use this check.
* Called from {@link #createCasesFromCallLogs} and {@link #afterUpdate}.
*/
    @TestVisible
    private static Boolean hasQualifyingAnsweredSecondsForAgentTransfer(tdc_360CTI__Call_Log__c callLog) {
        if (callLog == null) {
            return false;
        }
        Decimal callLogAnsweredSeconds = callLog.tdc_360CTI__Answered_Seconds__c;
        return callLogAnsweredSeconds != null &&
            callLogAnsweredSeconds > AGENT_TRANSFER_ANSWERED_SECONDS_THRESHOLD;
    }
    
    /**
* Removes {@code AGENT_TRANSFERRED} from template keys when answered seconds is not greater than the threshold.
* Other IVR types are left unchanged. Called from {@link #createCasesFromCallLogs}.
*/
    private static List<String> filterTemplateKeysByAgentTransferAnsweredSeconds(
        List<String> templateKeys,
        tdc_360CTI__Call_Log__c callLog
    ) {
        List<String> templateKeysEligibleForCaseInsert = new List<String>();
        if (templateKeys == null || templateKeys.isEmpty()) {
            return templateKeysEligibleForCaseInsert;
        }
        Boolean hasQualifyingAnsweredSeconds = hasQualifyingAnsweredSecondsForAgentTransfer(callLog);
        for (String templateKey : templateKeys) {
            if (String.isBlank(templateKey)) {
                continue;
            }
            if (templateKey == CRM_Constants.VAR_AGENT_TRANSFERRED && !hasQualifyingAnsweredSeconds) {
                continue;
            }
            templateKeysEligibleForCaseInsert.add(templateKey);
        }
        return templateKeysEligibleForCaseInsert;
    }
    
    /**
* True when a CSV segment is Agent Transferred (including the known "transaferd" typo).
* Called from {@link #resolveOrderedUniqueMultiCaseTemplateKeys}.
*/
    private static Boolean segmentIsAgentTransferred(String segment) {
        if (String.isBlank(segment)) {
            return false;
        }
        String normalizedSegment = segment.toLowerCase();
        return normalizedSegment.contains(CRM_Constants.VAR_AGENT_TRANSFERRED_PHRASE)
            || normalizedSegment.contains(CRM_Constants.VAR_AGENT_TRANSFERED_TYPO);
    }
    
    /**
* Maps one Call Tag segment to a document-generation template key, or null if it is not a doc type.
* Called from {@link #resolveFirstMatchedTemplateKey} and {@link #resolveOrderedUniqueMultiCaseTemplateKeys}.
*/
    private static String matchSegmentToTemplateKey(String segment) {
        if (String.isBlank(segment)) {
            return null;
        }
        String normalizedSegment = segment.toLowerCase();
        if (normalizedSegment.contains(CRM_GenerateDoc_Constants.VAR_DOC_TYPE_FINAL.toLowerCase())) {
            return CRM_Constants.VAR_FINAL_INTEREST_CERTIFICATE;
        }
        if (normalizedSegment.contains(CRM_Constants.VAR_PROVISIONAL_PHRASE)
            && (normalizedSegment.contains(CRM_Constants.VAR_CERTIFICATE_PHRASE)
                || normalizedSegment.contains(CRM_Constants.VAR_INTEREST_PHRASE))) {
            return CRM_Constants.VAR_PROVISIONAL_INTEREST_CERTIFICATE;
        }
        if (normalizedSegment.contains(CRM_Constants.VAR_DOC_TYPE_REPAYMENT.toLowerCase())) {
            return CRM_Constants.VAR_REPAYMENT_SCHEDULE;
        }
        if (normalizedSegment.contains(CRM_Constants.VAR_ACCOUNT_STATEMENT_PHRASE)
            || normalizedSegment.contains(CRM_Constants.VAR_DOC_TYPE_STATEMENTOFACCOUNT.toLowerCase())) {
            return CRM_Constants.VAR_STATEMENT_OF_ACCOUNT;
        }
        return null;
    }
    
    /**
* Document templates first (any segment); then Agent Transferred; then product-loan (last segment only).
* Called from {@link #afterUpdate}, {@link #createCasesFromCallLogs}, and unit tests.
*/
    @TestVisible
    static String resolveTemplateKey(String callTag, YearRange yearRange) {
        String docKey = resolveFirstMatchedTemplateKey(callTag, yearRange);
        if (!String.isBlank(docKey)) {
            return docKey;
        }
        String agentKey = resolveAgentTransferredTemplateKey(callTag);
        if (!String.isBlank(agentKey)) {
            return agentKey;
        }
        return resolveProductLoanTemplateKey(callTag, yearRange);
    }
    
    /**
* Resolves a product-loan template from the last Call Tag segment after year tokens are stripped.
* Called from {@link #resolveTemplateKey}, {@link #isProductLoanCallTag}, and unit tests.
*/
    @TestVisible
    static String resolveProductLoanTemplateKey(String callTag, YearRange yearRange) {
        List<String> parts = splitCsv(callTag);
        if (parts.isEmpty()) {
            return null;
        }
        stripTrailingYearTokens(parts, yearRange);
        if (parts.isEmpty()) {
            return null;
        }
        return matchSegmentToProductLoanKey(parts[parts.size() - 1]);
    }
    
    /**
* Maps the last Call Tag segment to one of the six product-loan template keys.
* Called from {@link #resolveProductLoanTemplateKey}.
*/
    private static String matchSegmentToProductLoanKey(String segment) {
        if (String.isBlank(segment)) {
            return null;
        }
        String normalizedSegment = segment.toLowerCase();
        if (normalizedSegment.contains(CRM_GenerateDoc_Constants.TAG_UBL.toLowerCase())) {
            return CRM_Constants.VAR_UNSECURED_BUSINESS_LOAN;
        }
        if (normalizedSegment.contains(CRM_GenerateDoc_Constants.TAG_LAP.toLowerCase())) {
            return CRM_Constants.VAR_LOAN_AGAINST_PROPERTY;
        }
        if (normalizedSegment.contains(CRM_GenerateDoc_Constants.TAG_TWL.toLowerCase())) {
            return CRM_Constants.VAR_TWO_WHEELER;
        }
        if (normalizedSegment.contains(CRM_GenerateDoc_Constants.TAG_NCL.toLowerCase())) {
            return CRM_Constants.VAR_NEW_CAR;
        }
        if (normalizedSegment.contains(CRM_GenerateDoc_Constants.TAG_UCL.toLowerCase())) {
            return CRM_Constants.VAR_USED_CAR;
        }
        if (normalizedSegment.contains(CRM_GenerateDoc_Constants.TAG_PL.toLowerCase())) {
            return CRM_Constants.VAR_PERSONAL_LOAN;
        }
        return null;
    }
    
    /**
* Returns {@code AGENT_TRANSFERRED} when the full Call Tag contains that phrase (including the known typo).
* Called from {@link #resolveTemplateKey}.
*/
    private static String resolveAgentTransferredTemplateKey(String callTag) {
        return segmentIsAgentTransferred(callTag) ? CRM_Constants.VAR_AGENT_TRANSFERRED : null;
    }
    
    /**
* When Call Tag gains or changes year metadata but the first matched document template stays the same,
* refresh CRM_Start_Date__c / CRM_End_Date__c on the Case referenced from this Call Log only.
* Resolves Case from {@code Case.CRM_IVR_Call_Log__c} pointing at this Call Log.
* Called from {@link #afterUpdate}.
* @param logIdsSkipFyPatchOnLinkedCase Call Log Ids where a new Case was inserted successfully this run — skip FY patch for those logs only.
*/
    @TestVisible
    private static void updateLinkedCasesWhenYearRangeChanges(
        Map<Id, SObject> newItems,
        Map<Id, SObject> oldItems,
        Set<Id> logIdsSkipFyPatchOnLinkedCase
    ) {
        if (
            newItems == null ||
            newItems.isEmpty() ||
            oldItems == null ||
            oldItems.isEmpty() ||
            !canResolveLinkedCase()
        ) {
            return;
        }
        Map<Id, Map<String, Id>> ivrCasesByTemplateKey = loadExistingIvrCaseTemplateKeysByCallLogId(newItems.keySet());
        Set<Id> skipLogIds = logIdsSkipFyPatchOnLinkedCase == null ? new Set<Id>() : logIdsSkipFyPatchOnLinkedCase;
        Map<Id, Case> caseById = new Map<Id, Case>();
        for (Id logId : newItems.keySet()) {
            tdc_360CTI__Call_Log__c newCallLog = (tdc_360CTI__Call_Log__c) newItems.get(logId);
            tdc_360CTI__Call_Log__c oldCallLog = (tdc_360CTI__Call_Log__c) oldItems.get(logId);
            if (newCallLog == null || oldCallLog == null || newCallLog.tdc_360CTI__Opportunity__c == null || String.isBlank(newCallLog.tdc_360CTI__Call_Tag__c) || skipLogIds.contains(logId)) {
                continue;
            }
          
            YearRange newYearRange = parseYearRangeFromCallTag(newCallLog.tdc_360CTI__Call_Tag__c);
            YearRange oldYearRange = parseYearRangeFromCallTag(oldCallLog.tdc_360CTI__Call_Tag__c);
            FyDateBounds newFyBounds = statementFinancialYearBounds(newYearRange);
            FyDateBounds oldFyBounds = statementFinancialYearBounds(oldYearRange);
            if (!fyStatementBoundsChanged(oldFyBounds, newFyBounds)) {
                continue;
            }
            Map<String, Id> casesForLog = ivrCasesByTemplateKey.get(logId);
            if (casesForLog == null || casesForLog.isEmpty()) {
                Id fallbackCaseId = latestIvrCaseIdForCallLog(logId, ivrCasesByTemplateKey);
                if (fallbackCaseId != null) {
                    casesForLog = new Map<String, Id>();
                    casesForLog.put(CRM_Constants.VAR_FALLBACK_CASE_KEY, fallbackCaseId);
                }
            }
            if (casesForLog == null || casesForLog.isEmpty()) {
                continue;
            }
            for (String mapKey : casesForLog.keySet()) {
                Id caseId;
                String templateKey = mapKey;
                if (CRM_Constants.VAR_FALLBACK_CASE_KEY.equals(mapKey)) {
                    String newDocKey = resolveFirstMatchedTemplateKey(newCallLog.tdc_360CTI__Call_Tag__c, newYearRange);
                    String oldDocKey = resolveFirstMatchedTemplateKey(oldCallLog.tdc_360CTI__Call_Tag__c, oldYearRange);
                    if (String.isBlank(newDocKey) || (String.isNotBlank(oldDocKey) && !newDocKey.equals(oldDocKey))) {
                        continue;
                    }
                    templateKey = newDocKey;
                    caseId = casesForLog.get(CRM_Constants.VAR_FALLBACK_CASE_KEY);
                } else {
                    caseId = casesForLog.get(mapKey);
                }
                DocTemplate docTemplate = TAG_KEY_TO_TEMPLATE.get(templateKey);
                if (docTemplate == null || !docTemplate.includeStatementDateRange || caseId == null) {
                    continue;
                }
               
                Case caseToUpdate = new Case(Id = caseId);
                caseToUpdate.CRM_Start_Date__c = newFyBounds.startDate;
                caseToUpdate.CRM_End_Date__c = newFyBounds.endDate;
                caseById.put(caseId, caseToUpdate);
            }
        }
        if (!caseById.isEmpty()) {
            try {
                update caseById.values();
            } catch (Exception error) {
                logCallLogIntegrationError(
                    CRM_Constants.VAR_CRM_CALL_LOG_CASE_FY_UPDATE,
                    CRM_Constants.VAR_CALL_LOG_CASE_FY_UPDATE_FAILED,
                    error
                );
            }
        }
    }
    
    /**
* True when Indian FY start/end dates on the Call Tag changed (or old bounds were missing).
* Called from {@link #updateLinkedCasesWhenYearRangeChanges}.
*/
    @TestVisible
    private static Boolean fyStatementBoundsChanged(FyDateBounds oldBounds, FyDateBounds newBounds) {
        if (newBounds == null || !newBounds.hasDates()) {
            return false;
        }
        if (oldBounds == null || !oldBounds.hasDates()) {
            return true;
        }
        return oldBounds.startDate != newBounds.startDate || oldBounds.endDate != newBounds.endDate;
    }
    
    /**
* Logs full Call Tag in fixed-size chunks. Default VARIABLE_ASSIGNMENT lines truncate long strings;
* search the log for "CRM_CALLLOGTAG" (trace flag must include Apex Code DEBUG or finer).
* Called from {@link #createCasesFromCallLogs}.
*/
    @TestVisible
    private static void debugChunkedCallTag(Id callLogId, String callTag) {
        final String prefix = CRM_Constants.VAR_CALL_LOG_DEBUG_TAG_PREFIX;
        String idStr = callLogId == null
            ? CRM_Constants.VAR_CALL_LOG_DEBUG_NEW_ROW
            : String.valueOf(callLogId);
        if (callTag == null) {
            System.debug(
                LoggingLevel.DEBUG,
                prefix + CRM_Constants.VAR_CALL_LOG_DEBUG_ID_EQ + idStr + CRM_Constants.VAR_CALL_LOG_DEBUG_TAG_NULL
            );
            return;
        }
        Integer len = callTag.length();
        System.debug(
            LoggingLevel.DEBUG,
            prefix + CRM_Constants.VAR_CALL_LOG_DEBUG_ID_EQ + idStr + CRM_Constants.VAR_CALL_LOG_DEBUG_LEN_EQ + len
        );
        final Integer chunkSize = 200;
        for (Integer offset = 0; offset < len; offset += chunkSize) {
            Integer endExclusive = Math.min(offset + chunkSize, len);
            System.debug(
                LoggingLevel.DEBUG,
                prefix +
                CRM_Constants.VAR_CALL_LOG_DEBUG_CHUNK_OPEN +
                offset +
                CRM_Constants.VAR_CALL_LOG_DEBUG_CHUNK_SEP +
                (endExclusive - 1) +
                CRM_Constants.VAR_CALL_LOG_DEBUG_CHUNK_CLOSE +
                idStr +
                CRM_Constants.VAR_CALL_LOG_DEBUG_SPACE +
                callTag.substring(offset, endExclusive)
            );
        }
    }
    
    /** Latest IVR Case Id for this Call Log via {@code Case.CRM_IVR_Call_Log__c} (tests and tooling).
* Called from unit tests; uses {@link #loadLatestCaseIdByIvrCallLogLookup}.
*/
    @TestVisible
    static Id getLinkedCaseIdFromCallLog(SObject logRow) {
        if (logRow == null) {
            return null;
        }
        Id logId = (Id) logRow.get(CRM_Constants.VAR_FIELD_ID);
        if (logId == null) {
            return null;
        }
        Map<Id, Id> latestCaseIdByCallLogId = loadLatestCaseIdByIvrCallLogLookup(new Set<Id>{ logId });
        return latestCaseIdByCallLogId.get(logId);
    }
    
    /**
* Looks up the latest IVR Case Id for one Call Log from a preloaded map.
* Called from {@link #updateLinkedCasesWhenYearRangeChanges}.
*/
    @TestVisible
    private static Id latestIvrCaseIdForCallLog(
        Id callLogId,
        Map<Id, Map<String, Id>> ivrCasesByTemplateKey
    ) {
        if (callLogId == null || ivrCasesByTemplateKey == null) {
            return null;
        }
        Map<String, Id> casesForLog = ivrCasesByTemplateKey.get(callLogId);
        return casesForLog == null ? null : casesForLog.get(LATEST_LINKED_CASE_KEY);
    }

    @TestVisible
    private static Id ivrCaseIdForCallLog(Id callLogId, Map<Id, Id> ivrCaseIdByCallLogId) {
        if (callLogId == null || ivrCaseIdByCallLogId == null) {
            return null;
        }
        return ivrCaseIdByCallLogId.get(callLogId);
    }
    
    /**
* Debug-logs parsed year range fields for a Call Log.
* Called from {@link #createCasesFromCallLogs}.
*/
    @TestVisible
    private static void debugParsedYearRange(Id callLogId, YearRange yearRange) {
        final String prefix = CRM_Constants.VAR_CALL_LOG_DEBUG_YR_PREFIX;
        String idStr = callLogId == null
            ? CRM_Constants.VAR_CALL_LOG_DEBUG_NEW_ROW
            : String.valueOf(callLogId);
        if (yearRange == null) {
            System.debug(
                LoggingLevel.DEBUG,
                prefix + CRM_Constants.VAR_CALL_LOG_DEBUG_ID_EQ + idStr + CRM_Constants.VAR_CALL_LOG_DEBUG_YR_NULL
            );
            return;
        }
        System.debug(
            LoggingLevel.DEBUG,
            prefix +
            CRM_Constants.VAR_CALL_LOG_DEBUG_ID_EQ +
            idStr +
            CRM_Constants.VAR_CALL_LOG_DEBUG_START_YEAR_EQ +
            yearRange.startYear +
            CRM_Constants.VAR_CALL_LOG_DEBUG_END_YEAR_EQ +
            yearRange.endYear +
            CRM_Constants.VAR_CALL_LOG_DEBUG_TRAILING_TOKENS_EQ +
            yearRange.trailingTokensToExclude
        );
    }
    
    /**
* Inserts missing IVR Cases for qualifying Call Logs and flags the primary Case with
* {@code CRM_Case_Primary__c} so Flow can stamp Call Log {@code Case__c}.
* Same-transaction duplicates are skipped via static guards.
* Called from {@link #processCallLogsForCases}.
*/
    @TestVisible
    private static Set<Id> createCasesFromCallLogs(List<tdc_360CTI__Call_Log__c> newRows) {
        Set<Id> insertedCaseForLogIds = new Set<Id>();
        if (newRows == null || newRows.isEmpty()) {
            return insertedCaseForLogIds;
        }

        Set<Id> oppIds = new Set<Id>();
        Boolean hasProductLoanWithoutOpportunity = false;
        for (tdc_360CTI__Call_Log__c row : newRows) {
            if (row == null || String.isBlank(row.tdc_360CTI__Call_Tag__c)) {
                continue;
            }
            if (row.tdc_360CTI__Opportunity__c != null) {
                oppIds.add(row.tdc_360CTI__Opportunity__c);
            } else if (isProductLoanCallTag(row.tdc_360CTI__Call_Tag__c)) {
                hasProductLoanWithoutOpportunity = true;
            }
        }
        if (oppIds.isEmpty() && !hasProductLoanWithoutOpportunity) {
            return insertedCaseForLogIds;
        }
        
        Map<Id, Opportunity> oppById = oppIds.isEmpty()
            ? new Map<Id, Opportunity>()
            : new Map<Id, Opportunity>([SELECT Id, AccountId FROM Opportunity WHERE Id IN :oppIds]);
        
        Set<Id> callLogIdsInBatch = new Set<Id>();
        for (tdc_360CTI__Call_Log__c row : newRows) {
            if (row != null && row.Id != null) {
                callLogIdsInBatch.add(row.Id);
            }
        }
        Map<Id, Map<String, Id>> existingCasesByTemplateKey = canResolveLinkedCase()
            ? loadExistingIvrCaseTemplateKeysByCallLogId(callLogIdsInBatch)
            : new Map<Id, Map<String, Id>>();
        List<Case> toInsert = new List<Case>();
        List<Case> existingCasesToMarkPrimary = new List<Case>();
        Set<Id> callLogIdsQueuedForPrimaryMark = new Set<Id>();
        Map<Id, Id> primaryCaseIdByCallLogId = new Map<Id, Id>();
        Map<Id, tdc_360CTI__Call_Log__c> sourceLogById = new Map<Id, tdc_360CTI__Call_Log__c>();
        for (tdc_360CTI__Call_Log__c sourceRow : newRows) {
            if (sourceRow != null && sourceRow.Id != null) {
                sourceLogById.put(sourceRow.Id, sourceRow);
            }
        }
        for (tdc_360CTI__Call_Log__c row : newRows) {
            if (
                row == null ||
                row.Id == null ||
                callLogIdsAlreadyUsedForCaseInsert.contains(row.Id) ||
                String.isBlank(row.tdc_360CTI__Call_Tag__c)
            ) {
                continue;
            }
            tdc_360CTI__Call_Log__c latestRow = row;
            
            YearRange yearRange = parseYearRangeFromCallTag(latestRow.tdc_360CTI__Call_Tag__c);
            debugChunkedCallTag(row.Id, latestRow.tdc_360CTI__Call_Tag__c);
            debugParsedYearRange(row.Id, yearRange);
            List<String> multiCaseKeys = filterTemplateKeysByAgentTransferAnsweredSeconds(
                resolveOrderedUniqueMultiCaseTemplateKeys(
                    latestRow.tdc_360CTI__Call_Tag__c,
                    yearRange
                ),
                latestRow
            );
            Map<String, Id> existingForLog = existingCasesByTemplateKey.containsKey(row.Id)
                ? existingCasesByTemplateKey.get(row.Id)
                : new Map<String, Id>();
            
            FyDateBounds fyBounds = statementFinancialYearBounds(yearRange);
            Date startDate = fyBounds.startDate;
            Date endDate = fyBounds.endDate;
            
            if (!multiCaseKeys.isEmpty() && latestRow.tdc_360CTI__Opportunity__c != null) {
                Opportunity opp = oppById.get(latestRow.tdc_360CTI__Opportunity__c);
                if (opp == null || opp.AccountId == null) {
                    continue;
                }
                String primaryTemplateKey = resolvePrimaryMultiCaseTemplateKey(multiCaseKeys);
                Id primaryCaseId = existingForLog.get(primaryTemplateKey);
                Boolean queuedInsertForLog = false;
                for (String templateKey : multiCaseKeys) {
                    if (existingForLog.containsKey(templateKey)) {
                        continue;
                    }
                    DocTemplate docTemplate = TAG_KEY_TO_TEMPLATE.get(templateKey);
                    if (docTemplate == null || String.isBlank(docTemplate.subQuery)) {
                        continue;
                    }
                    toInsert.add(
                        buildCase(
                            new CaseBuildRequest(
                                opp,
                                latestRow,
                                docTemplate,
                                startDate,
                                endDate,
                                templateKey,
                                templateKey == primaryTemplateKey
                            )
                        )
                    );
                    queuedInsertForLog = true;
                }
                if (
                    primaryCaseId != null &&
                    !callLogIdsQueuedForPrimaryMark.contains(row.Id)
                ) {
                    existingCasesToMarkPrimary.add(
                        new Case(Id = primaryCaseId, CRM_Case_Primary__c = true)
                    );
                    primaryCaseIdByCallLogId.put(row.Id, primaryCaseId);
                    callLogIdsQueuedForPrimaryMark.add(row.Id);
                }
                if (!queuedInsertForLog) {
                    callLogIdsAlreadyUsedForCaseInsert.add(row.Id);
                }
                continue;
            }
            
            String templateKey = resolveTemplateKey(latestRow.tdc_360CTI__Call_Tag__c, yearRange);
            if (
                String.isBlank(templateKey) ||
                (templateKey == CRM_Constants.VAR_AGENT_TRANSFERRED &&
                    !hasQualifyingAnsweredSecondsForAgentTransfer(latestRow))
            ) {
                continue;
            }
            if (existingForLog.containsKey(templateKey)) {
                Id existingCaseId = existingForLog.get(templateKey);
                callLogIdsAlreadyUsedForCaseInsert.add(row.Id);
                if (
                    existingCaseId != null &&
                    !callLogIdsQueuedForPrimaryMark.contains(row.Id)
                ) {
                    existingCasesToMarkPrimary.add(
                        new Case(Id = existingCaseId, CRM_Case_Primary__c = true)
                    );
                    primaryCaseIdByCallLogId.put(row.Id, existingCaseId);
                    callLogIdsQueuedForPrimaryMark.add(row.Id);
                }
                continue;
            }
            DocTemplate docTemplate = TAG_KEY_TO_TEMPLATE.get(templateKey);
            if (docTemplate == null || String.isBlank(docTemplate.subQuery)) {
                continue;
            }
            
            if (
                latestRow.tdc_360CTI__Opportunity__c == null &&
                !isProductLoanTemplateKey(templateKey)
            ) {
                continue;
            }
            if (latestRow.tdc_360CTI__Opportunity__c == null) {
                toInsert.add(
                    buildCase(
                        new CaseBuildRequest(
                            null,
                            latestRow,
                            docTemplate,
                            startDate,
                            endDate,
                            templateKey,
                            true
                        )
                    )
                );
                continue;
            }
            
            Opportunity opp = oppById.get(latestRow.tdc_360CTI__Opportunity__c);
            if (opp == null || opp.AccountId == null) {
                continue;
            }
            
            toInsert.add(
                buildCase(
                    new CaseBuildRequest(
                        opp,
                        latestRow,
                        docTemplate,
                        startDate,
                        endDate,
                        templateKey,
                        true
                    )
                )
            );
        }
        
        Set<Id> callLogIdsNeedingPrimary = new Set<Id>(callLogIdsQueuedForPrimaryMark);
        Set<Id> keepPrimaryCaseIds = new Set<Id>();
        for (Case existingPrimaryCase : existingCasesToMarkPrimary) {
            if (existingPrimaryCase != null && existingPrimaryCase.Id != null) {
                keepPrimaryCaseIds.add(existingPrimaryCase.Id);
            }
        }
        ensureCaseToCallLogFieldMetadata();
        for (Case caseToCreate : toInsert) {
            if (
                caseToCreate == null ||
                caseToCreate.CRM_Case_Primary__c != true ||
                String.isBlank(caseToCallLogFieldApiName)
            ) {
                continue;
            }
            Id primaryCallLogId = (Id) caseToCreate.get(caseToCallLogFieldApiName);
            if (primaryCallLogId != null) {
                callLogIdsNeedingPrimary.add(primaryCallLogId);
            }
        }
        if (!callLogIdsNeedingPrimary.isEmpty()) {
            try {
                clearStalePrimaryFlags(callLogIdsNeedingPrimary, keepPrimaryCaseIds);
            } catch (Exception error) {
                logCallLogIntegrationError(
                    CRM_Constants.VAR_CRM_CALL_LOG_CASE_LINK,
                    CRM_Constants.VAR_CALL_LOG_CASE_LINK_FAILED,
                    error
                );
                throw error;
            }
        }

        if (!toInsert.isEmpty()) {
            try {
                insert toInsert;
                for (Case createdCase : toInsert) {
                    if (createdCase == null || String.isBlank(caseToCallLogFieldApiName)) {
                        continue;
                    }
                    Id callLogId = (Id) createdCase.get(caseToCallLogFieldApiName);
                    if (callLogId == null) {
                        continue;
                    }
                    callLogIdsAlreadyUsedForCaseInsert.add(callLogId);
                    insertedCaseForLogIds.add(callLogId);
                    if (createdCase.CRM_Case_Primary__c == true) {
                        primaryCaseIdByCallLogId.put(callLogId, createdCase.Id);
                    }
                }
            } catch (Exception error) {
                logCallLogIntegrationError(
                    CRM_Constants.VAR_CRM_CALL_LOG_CASE_INSERT,
                    CRM_Constants.VAR_CALL_LOG_CASE_INSERT_FAILED,
                    error
                );
                throw error;
            }
        }
        if (!existingCasesToMarkPrimary.isEmpty()) {
            try {
                update existingCasesToMarkPrimary;
            } catch (Exception error) {
                logCallLogIntegrationError(
                    CRM_Constants.VAR_CRM_CALL_LOG_CASE_LINK,
                    CRM_Constants.VAR_CALL_LOG_CASE_LINK_FAILED,
                    error
                );
                throw error;
            }
        }
        if (!primaryCaseIdByCallLogId.isEmpty()) {
            try {
                repointCtiTasksToPrimaryCase(primaryCaseIdByCallLogId, sourceLogById);
            } catch (Exception error) {
                logCallLogIntegrationError(
                    CRM_Constants.VAR_CRM_CALL_LOG_CASE_LINK,
                    CRM_Constants.VAR_CALL_LOG_CASE_LINK_FAILED,
                    error
                );
                throw error;
            }
        }
        return insertedCaseForLogIds;
    }
    
    /**
* Indian financial year (April–March) for Case statement/certificate date range from parsed tag years.
* Examples: "2023 To 2024" → 1 Apr 2023 – 31 Mar 2024; trailing "2023,2026" → 1 Apr 2023 – 31 Mar 2026;
* single trailing year Y → FY spanning Y–(Y+1) i.e. 1 Apr Y – 31 Mar Y+1.
* Called from {@link #createCasesFromCallLogs}, {@link #updateLinkedCasesWhenYearRangeChanges}, and unit tests.
*/
    @TestVisible
    private static FyDateBounds statementFinancialYearBounds(YearRange yearRange) {
        FyDateBounds dateBounds = new FyDateBounds();
        if (yearRange == null || yearRange.startYear == null || yearRange.endYear == null) {
            return dateBounds;
        }
        Integer normalizedStartYear = yearRange.startYear;
        Integer normalizedEndYear = yearRange.endYear;
        if (normalizedStartYear > normalizedEndYear) {
            Integer swappedYear = normalizedStartYear;
            normalizedStartYear = normalizedEndYear;
            normalizedEndYear = swappedYear;
        }
        dateBounds.startDate = Date.newInstance(normalizedStartYear, 4, 1);
        dateBounds.endDate = normalizedStartYear == normalizedEndYear
            ? Date.newInstance(normalizedStartYear + 1, 3, 31)
            : Date.newInstance(normalizedEndYear, 3, 31);
        return dateBounds;
    }

    /**
* True when the IVR template should insert Case as Closed (product-loan or document auto-close keys).
* Called from {@link #buildCase}.
*/
    private static Boolean isAutoCloseTemplateKey(String templateKey) {
        return templateKey != null &&
            (AUTO_CLOSE_TEMPLATE_KEYS.contains(templateKey) ||
                DOCUMENT_AUTO_CLOSE_TEMPLATE_KEYS.contains(templateKey));
    }
    
    /**
* True when {@code Case.CRM_IVR_Call_Log__c} exists and is a Call Log lookup.
* Called before querying Cases by Call Log from create/update/FY-refresh paths.
*/
    private static Boolean canResolveLinkedCase() {
        ensureCaseToCallLogFieldMetadata();
        return !String.isBlank(caseToCallLogFieldApiName);
    }
    
    /**
* Loads the latest Case Id per Call Log via {@code CRM_IVR_Call_Log__c} (CreatedDate DESC, first wins).
* Called from {@link #updateLinkedCasesWhenYearRangeChanges} and {@link #getLinkedCaseIdFromCallLog}.
*/
    private static Map<Id, Id> loadLatestCaseIdByIvrCallLogLookup(Set<Id> callLogIds) {
        Map<Id, Id> latestCaseIdByCallLogId = new Map<Id, Id>();
        ensureCaseToCallLogFieldMetadata();
        if (String.isBlank(caseToCallLogFieldApiName) || callLogIds == null || callLogIds.isEmpty()) {
            return latestCaseIdByCallLogId;
        }
        String ivrCallLogFieldApiName = caseToCallLogFieldApiName;
        String soql =
            CRM_Constants.VAR_SOQL_SELECT_ID_COMMA +
            ivrCallLogFieldApiName +
            CRM_Constants.VAR_SOQL_FROM_CASE_WHERE +
            ivrCallLogFieldApiName +
            CRM_Constants.VAR_SOQL_IN_CALLLOGIDS_ORDER_BY_CREATEDDATE_DESC;
        for (SObject caseRecord : Database.query(soql)) {
            Id callLogId = (Id) caseRecord.get(ivrCallLogFieldApiName);
            if (callLogId != null && !latestCaseIdByCallLogId.containsKey(callLogId)) {
                latestCaseIdByCallLogId.put(callLogId, caseRecord.Id);
            }
        }
        return latestCaseIdByCallLogId;
    }
    
    /**
* Maps Case {@code CRM_Sub_Query_Descriptions__c} back to a {@code TAG_KEY_TO_TEMPLATE} key.
* Called from {@link #loadExistingIvrCaseTemplateKeysByCallLogId}.
*/
    private static String templateKeyFromSubQuery(String subQuery) {
        if (String.isBlank(subQuery)) {
            return null;
        }
        for (String key : TAG_KEY_TO_TEMPLATE.keySet()) {
            DocTemplate docTemplate = TAG_KEY_TO_TEMPLATE.get(key);
            if (docTemplate != null && subQuery == docTemplate.subQuery) {
                return key;
            }
        }
        return null;
    }
    
    /**
* Call Log Id → template key → existing IVR Case Id (at most one Case per key per log).
* Called from {@link #createCasesFromCallLogs} and {@link #updateLinkedCasesWhenYearRangeChanges}.
*/
    private static Map<Id, Map<String, Id>> loadExistingIvrCaseTemplateKeysByCallLogId(Set<Id> callLogIds) {
        Map<Id, Map<String, Id>> caseIdByTemplateKeyByCallLogId = new Map<Id, Map<String, Id>>();
        ensureCaseToCallLogFieldMetadata();
        if (String.isBlank(caseToCallLogFieldApiName) || callLogIds == null || callLogIds.isEmpty()) {
            return caseIdByTemplateKeyByCallLogId;
        }
        String ivrCallLogFieldApiName = caseToCallLogFieldApiName;
        String soql =
            CRM_Constants.VAR_SOQL_SELECT_ID_SUBQUERY_COMMA +
            ivrCallLogFieldApiName +
            CRM_Constants.VAR_SOQL_FROM_CASE_WHERE +
            ivrCallLogFieldApiName +
            CRM_Constants.VAR_SOQL_IN_CALLLOGIDS_ORDER_BY_CREATEDDATE_DESC;
        for (SObject caseRecord : Database.query(soql)) {
            Id logId = (Id) caseRecord.get(ivrCallLogFieldApiName);
            if (logId == null) {
                continue;
            }
            if (!caseIdByTemplateKeyByCallLogId.containsKey(logId)) {
                caseIdByTemplateKeyByCallLogId.put(logId, new Map<String, Id>());
            }
            Map<String, Id> caseIdByTemplateKey = caseIdByTemplateKeyByCallLogId.get(logId);
            if (!caseIdByTemplateKey.containsKey(LATEST_LINKED_CASE_KEY)) {
                caseIdByTemplateKey.put(LATEST_LINKED_CASE_KEY, caseRecord.Id);
            }
            String templateKey = templateKeyFromSubQuery(
                (String) caseRecord.get(CRM_Constants.VAR_CRM_SUB_QUERY_DESCRIPTIONS)
            );
            if (String.isBlank(templateKey)) {
                continue;
            }
            if (!caseIdByTemplateKey.containsKey(templateKey)) {
                caseIdByTemplateKey.put(templateKey, caseRecord.Id);
            }
        }
        return caseIdByTemplateKeyByCallLogId;
    }
    
    /**
* Resolves {@code CRM_IVR_Call_Log__c} on Case (map key is lowercase). Sets {@code caseToCallLogFieldMetadataResolved}
* only after resolution completes so an early return cannot strand the transaction with a half-resolved state.
* Called from Case insert, Case-by-Call-Log queries, and {@link #canResolveLinkedCase}.
*/
    private static void ensureCaseToCallLogFieldMetadata() {
        if (caseToCallLogFieldMetadataResolved) {
            return;
        }
        caseToCallLogFieldApiName = null;
        try {
            Map<String, Schema.SObjectField> caseFieldsByApiName = Schema.SObjectType.Case.fields.getMap();
            String keyLower = CRM_Constants.VAR_CRM_IVR_CALL_LOG_FIELD;
            if (!caseFieldsByApiName.containsKey(keyLower)) {
                return;
            }
            Schema.DescribeFieldResult fieldDescribe = caseFieldsByApiName.get(keyLower).getDescribe();
            if (fieldDescribe.getType() != Schema.DisplayType.REFERENCE) {
                return;
            }
            Boolean refCallLog = false;
            for (Schema.SObjectType referencedType : fieldDescribe.getReferenceTo()) {
                if (referencedType == null) {
                    continue;
                }
                String refName = referencedType.getDescribe().getName();
                if (
                    CRM_Constants.VAR_CTI_CALL_LOG_OBJECT.equalsIgnoreCase(refName) ||
                    refName.toLowerCase().contains(CRM_Constants.VAR_CALL_LOG_TOKEN)
                ) {
                    refCallLog = true;
                    break;
                }
            }
            if (!refCallLog) {
                return;
            }
            caseToCallLogFieldApiName = fieldDescribe.getName();
        } finally {
            caseToCallLogFieldMetadataResolved = true;
        }
    }
    
    /**
* Resolves the Corporate Email Queue Id once per transaction for IVR Case owner assignment.
* Called from {@link #buildCase}.
*/
    private static Id getCorporateEmailQueueId() {
        if (!corporateEmailQueueIdQueried) {
            corporateEmailQueueIdQueried = true;
            List<Group> queues = [
                SELECT Id
                FROM Group
                WHERE Type = :CRM_Constants.VAR_QUEUE AND DeveloperName = :CORPORATE_EMAIL_QUEUE_DEV_NAME
                LIMIT 1
            ];
            corporateEmailQueueId = queues.isEmpty() ? null : queues[0].Id;
        }
        return corporateEmailQueueId;
    }
    
    /**
* Bundles inputs for {@link #buildCase} so call sites pass one object instead of a long argument list.
* Built in {@link #createCasesFromCallLogs} for each Case to insert.
*/
    private class CaseBuildRequest {
        public Opportunity opp;
        public tdc_360CTI__Call_Log__c logRow;
        public DocTemplate docTemplate;
        public Date rangeStart;
        public Date rangeEnd;
        public String templateKey;
        public Boolean isPrimary;

        CaseBuildRequest(
            Opportunity opp,
            tdc_360CTI__Call_Log__c logRow,
            DocTemplate docTemplate,
            Date rangeStart,
            Date rangeEnd,
            String templateKey,
            Boolean isPrimary
        ) {
            this.opp = opp;
            this.logRow = logRow;
            this.docTemplate = docTemplate;
            this.rangeStart = rangeStart;
            this.rangeEnd = rangeEnd;
            this.templateKey = templateKey;
            this.isPrimary = isPrimary == true;
        }
    }

    /**
* Builds an IVR document/product/transfer Case from Opportunity (when present), Call Log, and matched template.
* Sets {@code CRM_Case_Primary__c} when this Case is the Call Log primary (Case trigger stamps Call Log {@code Case__c}).
* Called from {@link #createCasesFromCallLogs} for each missing template key.
*/
    private static Case buildCase(CaseBuildRequest request) {
        Case newCase = new Case();
        if (request.opp != null) {
            newCase.AccountId = request.opp.AccountId;
            newCase.CRM_App_Id__c = request.opp.Id;
        }
        newCase.RecordTypeId = CORPORATE_NOT_LOGGED_CASE_RT_ID;
        Id corporateQueueId = getCorporateEmailQueueId();
        if (corporateQueueId != null) {
            newCase.OwnerId = corporateQueueId;
        }
        newCase.Origin = CRM_Constants.VAR_ORIGIN_IVR;
        newCase.Priority = CRM_Constants.VAR_PRIORITY_MEDIUM;
        newCase.Reason = CRM_Constants.VAR_Case_STATUS_REQUEST;
        newCase.Status = isAutoCloseTemplateKey(request.templateKey)
            ? CRM_Constants.VAR_CLOSED
            : CRM_Constants.VAR_CASE_STATUS_WORKING;
        newCase.Type = CRM_GenerateDoc_Constants.VAR_TYPE;
        newCase.CRM_Query_Type__c = CRM_Constants.VAR_QUERY_TYPE_REQUEST;
        newCase.CRM_Resolution_Type__c = CRM_Constants.VAR_RESOLUTION_TYPE_NONFTR;
        newCase.CRM_Source__c = CRM_Constants.VAR_SOURCE_TYPE_CUSTOMER;
        newCase.CRM_Query_Descriptions__c = CRM_Constants.VAR_QUERY_DESCRIPTION_CORP_DOCUMENTGENERATION;
        newCase.CRM_Sub_Query_Descriptions__c = request.docTemplate.subQuery;
        newCase.CRM_Activity_Type__c = request.docTemplate.activityType;
        newCase.Subject = request.docTemplate.subject;
        newCase.Description = request.docTemplate.description;
        newCase.CRM_Problem_Description__c = request.docTemplate.problemDescription;
        if (request.templateKey != CRM_Constants.VAR_AGENT_TRANSFERRED) {
            newCase.CRM_Case_Action__c = CRM_Constants.VAR_CASE_ACTION_CREATE_TASK;
        }
        newCase.CRM_Auto_Closure__c = true;
        newCase.CRM_TAT__c = String.valueOf(request.docTemplate.tatDays);
        newCase.CRM_Mode_of_Delivery__c = CRM_Constants.VAR_SMS;
        newCase.CRM_Case_Primary__c = request.isPrimary;
        if (!String.isBlank(request.logRow.tdc_360CTI__Call_From__c)) {
            newCase.CRM_Call_Back_No__c = request.logRow.tdc_360CTI__Call_From__c;
        }
        newCase.EntitlementId = IVR_ENTITLEMENT_ID;
        
        if (
            request.docTemplate.includeStatementDateRange &&
            request.rangeStart != null &&
            request.rangeEnd != null
        ) {
            newCase.CRM_Start_Date__c = request.rangeStart;
            newCase.CRM_End_Date__c = request.rangeEnd;
        }
        
        if (request.logRow.Id != null) {
            ensureCaseToCallLogFieldMetadata();
            if (!String.isBlank(caseToCallLogFieldApiName)) {
                newCase.put(caseToCallLogFieldApiName, request.logRow.Id);
            }
        }
        
        return newCase;
    }
    
    /**
* Parsed year metadata from a Call Tag: start/end calendar years and how many trailing CSV tokens were years.
* Used by template resolvers and {@link #statementFinancialYearBounds}.
*/
    public class YearRange {
        public Integer startYear;
        public Integer endYear;
        public Integer trailingTokensToExclude = 0;
    }

    /**
* Indian FY start/end dates for Case statement fields. Replaces a 2-element Date list so callers use named fields.
* Built by {@link #statementFinancialYearBounds}.
*/
    public class FyDateBounds {
        public Date startDate;
        public Date endDate;

        public Boolean hasDates() {
            return startDate != null && endDate != null;
        }
    }
}
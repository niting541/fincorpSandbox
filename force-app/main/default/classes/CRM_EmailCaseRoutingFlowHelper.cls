/**
 * Class Name   : CRM_EmailCaseRoutingFlowHelper
 * Description  : Invocable Apex class called by Flows to handle complex email routing logic 
 *                that cannot be done natively in Flow Builder.
 * 
 * Used by Flows:
 *   - CRM_Create_New_Case_After_Reply_Over_Close_Case (main record-triggered flow)
 *   - Create_New_Case_After_Reply_Over_N_W_Case (subflow for non-closed cases)
 * 
 * What this class does:
 *   1. Determines parent case type: Retail, Nodal, or Corporate
 *      - Retail  = RecordType "Not Logged" + Owner is NOT Nodal Queue
 *      - Nodal   = RecordType "Not Logged" + Owner IS Nodal Queue
 *      - Corporate = RecordType contains "Corporate Not Logged" or "Corporate"
 * 
 *   2. Finds sibling cases in the same email thread (for non-closed parent cases)
 *      - Strategy 1: Via CRM_Linking_Parent_CaseId__c (cases created by our code)
 *      - Strategy 2: Via matching Subject + SuppliedEmail (cases created by email-to-case)
 * 
 *   3. Checks if email subject matches parent case subject
 *      - Strips Re:/FW:/Fwd: prefixes before comparing
 *      - Only returns sibling IDs when subjects match (same conversation thread)
 *      - If subjects don't match → returns null so flow creates a new case
 * 
 *   4. Returns Nodal Mailing Queue Rec ID and Not Logged Record Type ID
 *      so flows can create Nodal cases
 */
public with sharing class CRM_EmailCaseRoutingFlowHelper {

    // ======================== INVOCABLE INPUT / OUTPUT ========================

    public class FlowInput {
        @InvocableVariable(required=true label='Parent Case ID' 
            description='The Case ID from EmailMessage.ParentId')
        public Id parentCaseId;

        @InvocableVariable(label='Email Subject' 
            description='The Subject of the incoming email message. Used to check if email is from the same conversation as the parent case.')
        public String emailSubject;

        @InvocableVariable(label='Email Message ID' 
            description='The ID of the current EmailMessage record. Used for duplicate detection after acquiring lock.')
        public Id emailMessageId;
    }

    public class FlowOutput {
        @InvocableVariable(label='Is Parent Retail Case' 
            description='True if parent case is Retail type (RecordType=Not Logged, Owner is NOT Nodal Queue)')
        public Boolean isParentRetailCase;

        @InvocableVariable(label='Is Parent Nodal Case' 
            description='True if parent case is Nodal type (RecordType=Not Logged, Owner IS Nodal Queue)')
        public Boolean isParentNodalCase;

        @InvocableVariable(label='Is Parent Corporate Case' 
            description='True if parent case is Corporate type (RecordType contains Corporate Not Logged or Corporate)')
        public Boolean isParentCorporateCase;

        @InvocableVariable(label='Sibling Retail Case ID' 
            description='ID of an existing open Retail sibling case. Null if no sibling found or email subject does not match parent case subject.')
        public String siblingRetailCaseId;

        @InvocableVariable(label='Sibling Nodal Case ID' 
            description='ID of an existing open Nodal sibling case. Null if no sibling found or email subject does not match parent case subject.')
        public String siblingNodalCaseId;

        @InvocableVariable(label='Nodal Mailing Queue Rec ID' 
            description='Queue ID from CRM_Mailing_Queue__mdt for Nodal Mailing Queue Rec')
        public String nodalMailingQueueRecId;

        @InvocableVariable(label='Not Logged Record Type ID' 
            description='Record Type ID for CRM_Not_Logged (used by both Retail and Nodal cases)')
        public String notLoggedRecordTypeId;

        @InvocableVariable(label='Parent Case Account ID' 
            description='AccountId of the parent case (used to populate AccountId on new Retail/Nodal cases)')
        public String parentCaseAccountId;

        @InvocableVariable(label='Is Duplicate Email' 
            description='True if another EmailMessage with same Subject/From/To/CC was found on the same parent case (created within last 60 seconds). Flow should delete this email and exit.')
        public Boolean isDuplicate;
    }

    // ======================== MAIN INVOCABLE METHOD ========================

    @InvocableMethod(label='Get Parent Case Type and Sibling Info' 
        description='Determines parent case type (Retail/Nodal/Corporate) and finds sibling cases for email routing. Called by email routing flows.')
    public static List<FlowOutput> getParentCaseInfo(List<FlowInput> inputs) {
        List<FlowOutput> outputs = new List<FlowOutput>();

        // Collect all parent case IDs
        Set<Id> caseIds = new Set<Id>();
        for (FlowInput input : inputs) {
            if (input.parentCaseId != null) {
                caseIds.add(input.parentCaseId);
            }
        }

        if (caseIds.isEmpty()) {
            for (Integer i = 0; i < inputs.size(); i++) {
                outputs.add(buildEmptyOutput());
            }
            return outputs;
        }

        // Query parent cases with FOR UPDATE to serialize concurrent email processing.
        // This prevents race conditions where multiple EmailMessages from the same physical email
        // (created by email-to-case for different routing addresses) are processed concurrently.
        Map<Id, Case> caseMap = new Map<Id, Case>([
            SELECT Id, Status, RecordType.Name, RecordType.DeveloperName, AccountId, OwnerId,
                   CRM_Linking_Parent_CaseId__c, Subject, SuppliedEmail
            FROM Case
            WHERE Id IN :caseIds
            FOR UPDATE
        ]);

        // After acquiring lock, check for duplicate EmailMessages.
        // By this point, prior transactions (that held the lock) have committed,
        // so we can see their EmailMessages via SOQL.
        Map<Id, Boolean> duplicateMap = checkDuplicateEmails(inputs, caseIds);

        // Get Nodal Queue ID (from Group where DeveloperName matches CRM_Nodal_Queue label)
        Id nodalQueueId = getNodalQueueId();

        // Get Nodal Mailing Queue Rec ID from Custom Metadata
        String nodalMailingQueueRecId = getNodalMailingQueueRecId();

        // Get Not Logged Record Type ID
        String notLoggedRtId = getNotLoggedRecordTypeId();

        // Find sibling cases for all parent cases
        String closedStatus = System.Label.CRM_Case_Status;
        Map<Id, Map<String, Id>> siblingMap = getSiblingCaseMap(caseMap, nodalQueueId, closedStatus);

        // Process each input and build output
        for (FlowInput input : inputs) {
            FlowOutput output = buildEmptyOutput();
            output.nodalMailingQueueRecId = nodalMailingQueueRecId;
            output.notLoggedRecordTypeId = notLoggedRtId;
            output.isDuplicate = (duplicateMap.containsKey(input.emailMessageId) && duplicateMap.get(input.emailMessageId) == true);

            // If duplicate, return early with isDuplicate=true, no need to compute the rest
            if (output.isDuplicate) {
                outputs.add(output);
                continue;
            }

            Case parentCase = caseMap.get(input.parentCaseId);
            if (parentCase == null) {
                outputs.add(output);
                continue;
            }

            output.parentCaseAccountId = parentCase.AccountId;

            // Determine parent case type
            output.isParentCorporateCase = isCorporateCase(parentCase);
            output.isParentNodalCase = !output.isParentCorporateCase && isNodalCase(parentCase, nodalQueueId);
            output.isParentRetailCase = !output.isParentCorporateCase && !output.isParentNodalCase 
                                        && isRetailCase(parentCase, nodalQueueId);

            // Check subject match — only return siblings when email is from same conversation
            Boolean subjectMatches = isSubjectMatch(input.emailSubject, parentCase.Subject);

            if (subjectMatches && siblingMap.containsKey(parentCase.Id)) {
                Map<String, Id> siblings = siblingMap.get(parentCase.Id);
                if (siblings.containsKey('RETAIL')) {
                    output.siblingRetailCaseId = String.valueOf(siblings.get('RETAIL'));
                }
                if (siblings.containsKey('NODAL')) {
                    output.siblingNodalCaseId = String.valueOf(siblings.get('NODAL'));
                }
            }

            outputs.add(output);
        }

        return outputs;
    }

    // ======================== HELPER: EMPTY OUTPUT ========================

    private static FlowOutput buildEmptyOutput() {
        FlowOutput output = new FlowOutput();
        output.isParentRetailCase = false;
        output.isParentNodalCase = false;
        output.isParentCorporateCase = false;
        output.isDuplicate = false;
        return output;
    }

    // ======================== DUPLICATE DETECTION ========================

    /**
     * After acquiring the FOR UPDATE lock on parent cases, check if the current EmailMessage
     * is a duplicate of another EmailMessage already on the same parent case.
     * A duplicate is an email with the same Subject, FromAddress, ToAddress, CcAddress
     * created within the last 60 seconds on the same parent case.
     * 
     * This catches duplicates that Flow 1's initial check missed due to transaction isolation
     * (i.e., the first email's transaction hadn't committed when the second email's flow checked).
     */
    private static Map<Id, Boolean> checkDuplicateEmails(List<FlowInput> inputs, Set<Id> parentCaseIds) {
        Map<Id, Boolean> result = new Map<Id, Boolean>();

        // Collect email message IDs to check
        Set<Id> emailMessageIds = new Set<Id>();
        for (FlowInput input : inputs) {
            if (input.emailMessageId != null) {
                emailMessageIds.add(input.emailMessageId);
            }
        }

        if (emailMessageIds.isEmpty()) {
            return result;
        }

        // Query the current email messages to get their characteristics
        Map<Id, EmailMessage> currentEmails = new Map<Id, EmailMessage>([
            SELECT Id, Subject, FromAddress, ToAddress, CcAddress, ParentId, CreatedDate
            FROM EmailMessage
            WHERE Id IN :emailMessageIds
        ]);

        // For each email, check if an OLDER email with same characteristics exists on the same parent case
        DateTime cutoff = DateTime.now().addSeconds(-60);
        
        List<EmailMessage> potentialDuplicates = [
            SELECT Id, Subject, FromAddress, ToAddress, CcAddress, ParentId, CreatedDate
            FROM EmailMessage
            WHERE ParentId IN :parentCaseIds
            AND Incoming = true
            AND CreatedDate >= :cutoff
            AND Id NOT IN :emailMessageIds
            AND CRM_Past_Message_Id__c = null
        ];

        // Build lookup: parentId+subject+from+to+cc → oldest EmailMessage
        Map<String, EmailMessage> dedupMap = new Map<String, EmailMessage>();
        for (EmailMessage em : potentialDuplicates) {
            String key = buildDedupKey(em);
            if (!dedupMap.containsKey(key) || em.CreatedDate < dedupMap.get(key).CreatedDate) {
                dedupMap.put(key, em);
            }
        }

        // Check each input email against the dedup map
        for (FlowInput input : inputs) {
            if (input.emailMessageId == null) {
                continue;
            }
            EmailMessage currentEm = currentEmails.get(input.emailMessageId);
            if (currentEm == null) {
                continue;
            }
            String key = buildDedupKey(currentEm);
            if (dedupMap.containsKey(key)) {
                // Another email with same characteristics exists AND was created before this one
                // OR was created at the same time but has a lower ID (consistent tiebreaker)
                EmailMessage existing = dedupMap.get(key);
                if (existing.CreatedDate < currentEm.CreatedDate 
                    || (existing.CreatedDate == currentEm.CreatedDate && String.valueOf(existing.Id) < String.valueOf(currentEm.Id))) {
                    result.put(input.emailMessageId, true);
                }
            }
        }

        return result;
    }

    private static String buildDedupKey(EmailMessage em) {
        return (em.ParentId != null ? String.valueOf(em.ParentId) : '') + '|' +
               (em.Subject != null ? em.Subject : '') + '|' +
               (em.FromAddress != null ? em.FromAddress : '') + '|' +
               (em.ToAddress != null ? em.ToAddress : '') + '|' +
               (em.CcAddress != null ? em.CcAddress : '');
    }

    // ======================== CASE TYPE DETECTION ========================

    private static Boolean isRetailCase(Case c, Id nodalQueueId) {
        // Retail = RecordType "Not Logged" and owner is NOT the Nodal Queue
        if (c.RecordType != null && c.RecordType.DeveloperName == 'CRM_Not_Logged') {
            return nodalQueueId == null || c.OwnerId != nodalQueueId;
        }
        return false;
    }

    private static Boolean isNodalCase(Case c, Id nodalQueueId) {
        // Nodal = RecordType "Not Logged" and owner IS the Nodal Queue
        if (c.RecordType != null && c.RecordType.DeveloperName == 'CRM_Not_Logged') {
            return nodalQueueId != null && c.OwnerId == nodalQueueId;
        }
        return false;
    }

    private static Boolean isCorporateCase(Case c) {
        // Corporate = RecordType name contains "Corporate Not Logged" or "Corporate"
        if (c.RecordType != null && c.RecordType.Name != null) {
            return c.RecordType.Name.containsIgnoreCase(System.Label.CRM_Corp_Not_Logged)
                || c.RecordType.Name.containsIgnoreCase(System.Label.CRM_Corporate_RecType_Name);
        }
        return false;
    }

    // ======================== QUEUE / RECORD TYPE LOOKUPS ========================

    private static Id getNodalQueueId() {
        List<Group> queues = [
            SELECT Id FROM Group
            WHERE Type = 'Queue' AND DeveloperName = :System.Label.CRM_Nodal_Queue
            LIMIT 1
        ];
        return !queues.isEmpty() ? queues[0].Id : null;
    }

    private static String getNodalMailingQueueRecId() {
        for (CRM_Mailing_Queue__mdt mq : [
            SELECT CRM_Email_Queue_ID__c FROM CRM_Mailing_Queue__mdt 
            WHERE Label = 'Nodal Mailing Queue Rec' LIMIT 1
        ]) {
            return mq.CRM_Email_Queue_ID__c;
        }
        return null;
    }

    private static String getNotLoggedRecordTypeId() {
        for (RecordType rt : [
            SELECT Id FROM RecordType 
            WHERE SObjectType = 'Case' AND DeveloperName = 'CRM_Not_Logged' LIMIT 1
        ]) {
            return rt.Id;
        }
        return null;
    }

    // ======================== SIBLING CASE DETECTION ========================
    
    /**
     * Find existing non-closed sibling cases for each parent case.
     * Two search strategies:
     *   1. CRM_Linking_Parent_CaseId__c relationships (cases our code created with linking field)
     *   2. Subject + SuppliedEmail match (cases email-to-case created from same email)
     * Returns: Map<parentCaseId, Map<caseType(RETAIL/NODAL), siblingCaseId>>
     */
    private static Map<Id, Map<String, Id>> getSiblingCaseMap(
        Map<Id, Case> parentCaseMap, Id nodalQueueId, String closedStatus
    ) {
        Map<Id, Map<String, Id>> result = new Map<Id, Map<String, Id>>();

        // Collect search criteria from parent cases
        Set<Id> allRelatedIds = new Set<Id>();
        Set<Id> linkingParentIds = new Set<Id>();
        Set<String> parentSubjects = new Set<String>();
        Set<String> parentSuppliedEmails = new Set<String>();

        for (Case parentCase : parentCaseMap.values()) {
            allRelatedIds.add(parentCase.Id);
            if (parentCase.CRM_Linking_Parent_CaseId__c != null) {
                linkingParentIds.add(parentCase.CRM_Linking_Parent_CaseId__c);
                allRelatedIds.add(parentCase.CRM_Linking_Parent_CaseId__c);
            }
            if (String.isNotBlank(parentCase.Subject)) {
                parentSubjects.add(parentCase.Subject);
            }
            if (String.isNotBlank(parentCase.SuppliedEmail)) {
                parentSuppliedEmails.add(parentCase.SuppliedEmail);
            }
        }

        // Query related cases using both strategies
        List<Case> relatedCases = [
            SELECT Id, Status, RecordType.DeveloperName, OwnerId, 
                   CRM_Linking_Parent_CaseId__c, Subject, SuppliedEmail
            FROM Case
            WHERE Status != :closedStatus
            AND Id NOT IN :parentCaseMap.keySet()
            AND RecordType.DeveloperName = 'CRM_Not_Logged'
            AND (
                CRM_Linking_Parent_CaseId__c IN :allRelatedIds
                OR Id IN :linkingParentIds
                OR (Subject IN :parentSubjects AND SuppliedEmail IN :parentSuppliedEmails)
            )
        ];

        // Build parent→children lookup
        Map<Id, List<Case>> childrenByParent = new Map<Id, List<Case>>();
        Map<Id, Case> caseByIdMap = new Map<Id, Case>();

        for (Case c : relatedCases) {
            caseByIdMap.put(c.Id, c);
            if (c.CRM_Linking_Parent_CaseId__c != null) {
                if (!childrenByParent.containsKey(c.CRM_Linking_Parent_CaseId__c)) {
                    childrenByParent.put(c.CRM_Linking_Parent_CaseId__c, new List<Case>());
                }
                childrenByParent.get(c.CRM_Linking_Parent_CaseId__c).add(c);
            }
        }

        // For each parent case, find and classify sibling cases
        for (Case parentCase : parentCaseMap.values()) {
            Map<String, Id> typeToCaseId = new Map<String, Id>();
            List<Case> allRelated = new List<Case>();

            // Strategy 1a: Children linked to this parent
            if (childrenByParent.containsKey(parentCase.Id)) {
                allRelated.addAll(childrenByParent.get(parentCase.Id));
            }

            // Strategy 1b: If parent has a linking parent, get root and its children
            if (parentCase.CRM_Linking_Parent_CaseId__c != null) {
                if (caseByIdMap.containsKey(parentCase.CRM_Linking_Parent_CaseId__c)) {
                    allRelated.add(caseByIdMap.get(parentCase.CRM_Linking_Parent_CaseId__c));
                }
                if (childrenByParent.containsKey(parentCase.CRM_Linking_Parent_CaseId__c)) {
                    allRelated.addAll(childrenByParent.get(parentCase.CRM_Linking_Parent_CaseId__c));
                }
            }

            // Strategy 2: Cases matching Subject + SuppliedEmail
            if (String.isNotBlank(parentCase.Subject) && String.isNotBlank(parentCase.SuppliedEmail)) {
                for (Case c : relatedCases) {
                    if (c.Id != parentCase.Id
                        && c.Subject == parentCase.Subject
                        && c.SuppliedEmail == parentCase.SuppliedEmail
                        && c.CRM_Linking_Parent_CaseId__c == null) {
                        allRelated.add(c);
                    }
                }
            }

            // Classify each related case as RETAIL or NODAL
            Set<Id> seen = new Set<Id>();
            for (Case related : allRelated) {
                if (related.Id == parentCase.Id || seen.contains(related.Id)) {
                    continue;
                }
                seen.add(related.Id);
                if (related.RecordType != null && related.RecordType.DeveloperName == 'CRM_Not_Logged') {
                    if (nodalQueueId != null && related.OwnerId == nodalQueueId) {
                        if (!typeToCaseId.containsKey('NODAL')) {
                            typeToCaseId.put('NODAL', related.Id);
                        }
                    } else {
                        if (!typeToCaseId.containsKey('RETAIL')) {
                            typeToCaseId.put('RETAIL', related.Id);
                        }
                    }
                }
            }

            if (!typeToCaseId.isEmpty()) {
                result.put(parentCase.Id, typeToCaseId);
            }
        }

        return result;
    }

    // ======================== SUBJECT MATCHING ========================

    /**
     * Check if email subject matches parent case subject after stripping Re:/FW:/Fwd: prefixes.
     * Used to determine if the email is part of the same conversation thread.
     * If subjects don't match, sibling cases should NOT be used (create new case instead).
     */
    private static Boolean isSubjectMatch(String emailSubject, String caseSubject) {
        if (String.isBlank(emailSubject) || String.isBlank(caseSubject)) {
            return false;
        }
        String normalizedEmail = stripSubjectPrefixes(emailSubject).trim().toLowerCase();
        String normalizedCase = stripSubjectPrefixes(caseSubject).trim().toLowerCase();
        return normalizedEmail == normalizedCase;
    }

    private static String stripSubjectPrefixes(String subject) {
        if (String.isBlank(subject)) {
            return subject;
        }
        String result = subject.trim();
        Boolean changed = true;
        while (changed) {
            changed = false;
            if (result.startsWithIgnoreCase('Re:')) {
                result = result.substring(3).trim();
                changed = true;
            } else if (result.startsWithIgnoreCase('Fw:')) {
                result = result.substring(3).trim();
                changed = true;
            } else if (result.startsWithIgnoreCase('Fwd:')) {
                result = result.substring(4).trim();
                changed = true;
            }
        }
        return result;
    }
}
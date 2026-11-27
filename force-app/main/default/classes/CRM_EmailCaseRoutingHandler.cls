/**
 * Class Name   : CRM_EmailCaseRoutingHandler
 * Description  : Handles email-to-case routing logic for Retail, Corporate, and Nodal emails.
 *                When an email message is inserted:
 *                - If parent case is CLOSED: creates new case(s) based on email routing and links email to new case.
 *                - If parent case is NOT CLOSED: creates new case(s) only for "other" email addresses 
 *                  (e.g., if existing case is Retail and Corporate/Nodal email is in To/CC, create Corporate/Nodal cases).
 *                Replaces flows: CRM_Create_New_Case_After_Reply_Over_Close_Case & Create_New_Case_After_Reply_Over_N_W_Case
 * 
 * Email Routing:
 *   - Retail:    sejwalgeetika92@gmail.com → RecordType: Not Logged, Owner: Email Queue (Mailing Queue Rec)
 *   - Corporate: degreecloud.rohit@herofincorp.biz → RecordType: Corporate Not Logged, Owner: Corp Mailing Queue Rec
 *   - Nodal:     khuldeep.p@herofincorp.com → RecordType: Not Logged, Owner: Nodal Queue
 * 
 * Logic:
 *   - Retail & Nodal: If case is closed → new case. If case is NOT closed → email links to existing case (no new case for that type).
 *   - Corporate: ALWAYS creates a new case (regardless of closed/not closed).
 */
public with sharing class CRM_EmailCaseRoutingHandler {

    // Email identifiers from Custom Labels
    private static String retailEmail        = System.Label.CRM_Customer_care_Email;
    private static String retailEmailLong    = System.Label.CRM_Customer_care_Email_Long;
    private static String corporateEmail     = System.Label.CRM_CorporateEmail;
    private static String corporateEmailLong = System.Label.CRM_CorporateEmail_Long;
    private static String nodalEmail         = System.Label.CRM_Nodal_Officer_Email;
    private static String nodalEmailLong     = System.Label.CRM_Nodal_Officer_Email_Long;
    
    // Case Status from Custom Label
    private static String closedStatus = System.Label.CRM_Case_Status; // 'Closed'
    
    // Delay seconds for duplicate check
    private static Integer delaySec = Integer.valueOf(System.Label.Add_Delay_EmailMessage_Deletion);
    
    /**
     * Main entry point - called from AfterInsert trigger context
     * Processes a list of EmailMessage records in bulk
     */
    public static void handleEmailCaseRouting(List<EmailMessage> newEmailMessages) {
        if (newEmailMessages == null || newEmailMessages.isEmpty()) {
            return;
        }

        // Step 1: Filter incoming emails that are related to Cases
        List<EmailMessage> eligibleEmails = new List<EmailMessage>();
        Set<Id> parentCaseIds = new Set<Id>();
        
        for (EmailMessage em : newEmailMessages) {
            if (em.Incoming == true 
                && em.ParentId != null 
                && String.valueOf(em.ParentId).startsWith('500')) {
                eligibleEmails.add(em);
                parentCaseIds.add(em.ParentId);
            }
        }
        
        if (eligibleEmails.isEmpty()) {
            return;
        }

        // Step 2: Query parent cases with status and record type
        Map<Id, Case> parentCaseMap = new Map<Id, Case>([
            SELECT Id, Status, RecordType.Name, RecordType.DeveloperName, AccountId, OwnerId, CreatedDate, 
                   CRM_Linking_Parent_CaseId__c, Subject, SuppliedEmail
            FROM Case 
            WHERE Id IN :parentCaseIds
        ]);

        // Step 2b: Find existing related (sibling) cases in the same email thread
        // so we can link to them instead of creating duplicates
        Map<Id, Map<String, Id>> siblingCaseMap = getSiblingCaseMap(parentCaseMap);

        // Step 3: Check for duplicate email messages (within last N seconds)
        Set<Id> duplicateEmailIds = getDuplicateEmailIds(eligibleEmails);

        // Step 4: Get Record Type IDs
        Map<String, Id> recordTypeMap = getRecordTypeMap();

        // Step 5: Get Queue IDs from Custom Metadata
        Map<String, String> queueIdMap = getQueueIdMap();

        // Step 6: Process each email message
        List<Case> casesToInsert = new List<Case>();
        List<EmailMessage> emailsToDelete = new List<EmailMessage>();
        List<EmailMessage> emailsToUpdateAutoFlag = new List<EmailMessage>();
        // Map to track which email message maps to which cases (for linking after insert)
        Map<Integer, List<Integer>> emailToCaseIndexMap = new Map<Integer, List<Integer>>();
        // Track email index to original email message
        List<EmailMessage> processedEmails = new List<EmailMessage>();
        // Track which processed emails need linking to existing sibling cases
        Map<Integer, List<Id>> emailToSiblingCaseMap = new Map<Integer, List<Id>>();
        // Track which processed email indices need original email deleted from parent
        Set<Integer> closedCaseEmailIndices = new Set<Integer>();

        for (EmailMessage em : eligibleEmails) {
            Case parentCase = parentCaseMap.get(em.ParentId);
            if (parentCase == null) {
                continue;
            }

            // Check recursion: if email created within N seconds of parent case creation
            if (isRecursion(em, parentCase)) {
                continue;
            }

            // Check duplicate
            if (duplicateEmailIds.contains(em.Id)) {
                // Duplicate found - if parent case is closed, delete email (if no attachment)
                if (parentCase.Status == closedStatus && !em.HasAttachment) {
                    emailsToDelete.add(em);
                }
                continue;
            }

            // Determine which email addresses are present in To/CC
            Boolean hasRetail = containsRetailEmail(em.ToAddress, em.CcAddress);
            Boolean hasCorporate = containsCorporateEmail(em.ToAddress, em.CcAddress);
            Boolean hasNodal = containsNodalEmail(em.ToAddress, em.CcAddress);

            // Determine parent case type
            String parentCaseType = getParentCaseType(parentCase);

            if (parentCase.Status == closedStatus) {
                // === PARENT CASE IS CLOSED ===
                // Create new case for each applicable email routing
                List<Integer> caseIndices = new List<Integer>();
                
                if (hasCorporate) {
                    // Corporate: ALWAYS create new case
                    Case newCase = buildCorporateCase(em, parentCase, recordTypeMap, queueIdMap);
                    caseIndices.add(casesToInsert.size());
                    casesToInsert.add(newCase);
                }
                if (hasRetail) {
                    // Retail: Create new case (parent is closed)
                    Case newCase = buildRetailCase(em, parentCase, recordTypeMap, queueIdMap);
                    caseIndices.add(casesToInsert.size());
                    casesToInsert.add(newCase);
                }
                if (hasNodal) {
                    // Nodal: Create new case (parent is closed) - same logic as retail
                    Case newCase = buildNodalCase(em, parentCase, recordTypeMap, queueIdMap);
                    caseIndices.add(casesToInsert.size());
                    casesToInsert.add(newCase);
                }
                
                if (!caseIndices.isEmpty()) {
                    Integer emIdx = processedEmails.size();
                    emailToCaseIndexMap.put(emIdx, caseIndices);
                    closedCaseEmailIndices.add(emIdx);
                    processedEmails.add(em);
                }
            } else {
                // === PARENT CASE IS NOT CLOSED ===
                // Determine if the email still belongs on the parent case
                Boolean emailMatchesParent = false;
                if (isRetailCase(parentCase) && hasRetail) {
                    emailMatchesParent = true;
                } else if (isNodalCase(parentCase) && hasNodal) {
                    emailMatchesParent = true;
                } else if (parentCaseType == 'Corporate' && hasCorporate) {
                    emailMatchesParent = true;
                }
                
                List<Integer> caseIndices = new List<Integer>();
                List<Id> existingSiblingCaseIds = new List<Id>();
                
                // Get sibling cases for this parent case
                // Sibling reuse only applies when email ALSO contains the parent's address
                // (i.e., user sent to multiple addresses at once).
                // If email does NOT contain parent's address, user deliberately redirected
                // the conversation — always create new case(s).
                Map<String, Id> siblings = (emailMatchesParent && siblingCaseMap.containsKey(parentCase.Id))
                    ? siblingCaseMap.get(parentCase.Id) 
                    : new Map<String, Id>();
                
                if (hasCorporate) {
                    // Corporate: ALWAYS create new case regardless of parent status
                    Case newCase = buildCorporateCase(em, parentCase, recordTypeMap, queueIdMap);
                    caseIndices.add(casesToInsert.size());
                    casesToInsert.add(newCase);
                }
                
                if (hasRetail && !isRetailCase(parentCase)) {
                    // Parent is NOT retail
                    if (emailMatchesParent && siblings.containsKey('RETAIL')) {
                        // Email also has parent's address - reuse existing sibling
                        existingSiblingCaseIds.add(siblings.get('RETAIL'));
                    } else {
                        // User redirected OR no existing sibling - create new retail case
                        Case newCase = buildRetailCase(em, parentCase, recordTypeMap, queueIdMap);
                        caseIndices.add(casesToInsert.size());
                        casesToInsert.add(newCase);
                    }
                }
                
                if (hasNodal && !isNodalCase(parentCase)) {
                    // Parent is NOT nodal
                    if (emailMatchesParent && siblings.containsKey('NODAL')) {
                        // Email also has parent's address - reuse existing sibling
                        existingSiblingCaseIds.add(siblings.get('NODAL'));
                    } else {
                        // User redirected OR no existing sibling - create new nodal case
                        Case newCase = buildNodalCase(em, parentCase, recordTypeMap, queueIdMap);
                        caseIndices.add(casesToInsert.size());
                        casesToInsert.add(newCase);
                    }
                }
                
                if (!caseIndices.isEmpty() || !existingSiblingCaseIds.isEmpty()) {
                    Integer emIdx = processedEmails.size();
                    emailToCaseIndexMap.put(emIdx, caseIndices);
                    if (!existingSiblingCaseIds.isEmpty()) {
                        emailToSiblingCaseMap.put(emIdx, existingSiblingCaseIds);
                    }
                    processedEmails.add(em);
                    
                    if (!emailMatchesParent) {
                        // Email doesn't belong on parent case - delete from parent
                        closedCaseEmailIndices.add(emIdx);
                    } else {
                        // Email belongs on parent - mark as auto email
                        emailsToUpdateAutoFlag.add(em);
                    }
                } else {
                    // No new cases or siblings needed - mark as auto email
                    emailsToUpdateAutoFlag.add(em);
                }
            }
        }

        // Step 7: Insert new cases
        if (!casesToInsert.isEmpty()) {
            insert casesToInsert;
        }

        // Step 8: Create new email messages linked to new cases
        List<EmailMessage> emailMessagesToInsert = new List<EmailMessage>();
        for (Integer emailIdx : emailToCaseIndexMap.keySet()) {
            EmailMessage originalEm = processedEmails[emailIdx];
            List<Integer> caseIndices = emailToCaseIndexMap.get(emailIdx);
            
            for (Integer caseIdx : caseIndices) {
                Case newCase = casesToInsert[caseIdx];
                EmailMessage newEm = buildEmailMessage(originalEm, newCase.Id);
                emailMessagesToInsert.add(newEm);
            }
        }

        // Step 8b: Create email messages linked to existing sibling cases
        for (Integer emailIdx : emailToSiblingCaseMap.keySet()) {
            EmailMessage originalEm = processedEmails[emailIdx];
            List<Id> siblingCaseIds = emailToSiblingCaseMap.get(emailIdx);
            
            for (Id siblingCaseId : siblingCaseIds) {
                EmailMessage newEm = buildEmailMessage(originalEm, siblingCaseId);
                emailMessagesToInsert.add(newEm);
            }
        }
        
        if (!emailMessagesToInsert.isEmpty()) {
            insert emailMessagesToInsert;
        }

        // Step 9: Update auto email flag on original emails
        if (!emailsToUpdateAutoFlag.isEmpty()) {
            List<EmailMessage> toUpdate = new List<EmailMessage>();
            for (EmailMessage em : emailsToUpdateAutoFlag) {
                toUpdate.add(new EmailMessage(Id = em.Id, CRM_Auto_Email__c = true));
            }
            update toUpdate;
        }

        // Step 10: Delete original email messages when:
        // - Parent case was CLOSED (email moves to new case)
        // - Email doesn't match parent case type (user redirected to different address)
        // Must create new SObject instances - cannot do DML on trigger.new references
        List<EmailMessage> finalDeleteList = new List<EmailMessage>();
        for (Integer emailIdx : closedCaseEmailIndices) {
            EmailMessage originalEm = processedEmails[emailIdx];
            if (!originalEm.HasAttachment) {
                finalDeleteList.add(new EmailMessage(Id = originalEm.Id));
            }
        }
        // Also add duplicates marked for deletion
        for (EmailMessage em : emailsToDelete) {
            finalDeleteList.add(new EmailMessage(Id = em.Id));
        }
        
        if (!finalDeleteList.isEmpty()) {
            delete finalDeleteList;
        }
    }

    /**
     * Check if email was created within N seconds of parent case creation (recursion guard)
     */
    private static Boolean isRecursion(EmailMessage em, Case parentCase) {
        if (em.CreatedDate == null || parentCase.CreatedDate == null) {
            return false;
        }
        if (em.CreatedDate.date() == parentCase.CreatedDate.date()) {
            DateTime threshold = parentCase.CreatedDate.addSeconds(delaySec);
            return em.CreatedDate <= threshold;
        }
        return false;
    }

    /**
     * Check for duplicate email messages within last N seconds
     */
    private static Set<Id> getDuplicateEmailIds(List<EmailMessage> emails) {
        Set<Id> duplicateIds = new Set<Id>();
        DateTime cutoff = DateTime.now().addSeconds(-delaySec);
        
        // Build filter criteria
        Set<String> subjects = new Set<String>();
        Set<String> fromAddresses = new Set<String>();
        Set<Id> emailIds = new Set<Id>();
        
        for (EmailMessage em : emails) {
            if (em.Subject != null) {
                subjects.add(em.Subject);
            }
            if (em.FromAddress != null) {
                fromAddresses.add(em.FromAddress);
            }
            emailIds.add(em.Id);
        }
        
        if (subjects.isEmpty() || fromAddresses.isEmpty()) {
            return duplicateIds;
        }
        
        List<EmailMessage> existingEmails = [
            SELECT Id, Subject, FromAddress, ToAddress, CcAddress, CreatedDate
            FROM EmailMessage
            WHERE Subject IN :subjects
            AND FromAddress IN :fromAddresses
            AND CreatedDate >= :cutoff
            AND Id NOT IN :emailIds
            AND Incoming = true
        ];
        
        // Build lookup map
        Map<String, EmailMessage> existingMap = new Map<String, EmailMessage>();
        for (EmailMessage existing : existingEmails) {
            String key = (existing.Subject != null ? existing.Subject : '') + '|' + 
                         (existing.FromAddress != null ? existing.FromAddress : '') + '|' + 
                         (existing.ToAddress != null ? existing.ToAddress : '') + '|' + 
                         (existing.CcAddress != null ? existing.CcAddress : '');
            existingMap.put(key, existing);
        }
        
        for (EmailMessage em : emails) {
            String key = (em.Subject != null ? em.Subject : '') + '|' + 
                         (em.FromAddress != null ? em.FromAddress : '') + '|' + 
                         (em.ToAddress != null ? em.ToAddress : '') + '|' + 
                         (em.CcAddress != null ? em.CcAddress : '');
            if (existingMap.containsKey(key)) {
                duplicateIds.add(em.Id);
            }
        }
        
        return duplicateIds;
    }

    /**
     * Get Record Type IDs for Not Logged and Corporate Not Logged
     */
    private static Map<String, Id> getRecordTypeMap() {
        Map<String, Id> rtMap = new Map<String, Id>();
        for (RecordType rt : [
            SELECT Id, DeveloperName, Name 
            FROM RecordType 
            WHERE SObjectType = 'Case' 
            AND (DeveloperName = 'CRM_Not_Logged' OR DeveloperName = 'CRM_Corporate_Not_Logged')
        ]) {
            rtMap.put(rt.DeveloperName, rt.Id);
        }
        return rtMap;
    }

    /**
     * Get Queue IDs from CRM_Mailing_Queue__mdt custom metadata
     * Keys: 'Mailing Queue Rec', 'Corp Mailing Queue Rec', 'Nodal Mailing Queue Rec'
     */
    private static Map<String, String> getQueueIdMap() {
        Map<String, String> queueMap = new Map<String, String>();
        for (CRM_Mailing_Queue__mdt mq : [
            SELECT Label, CRM_Email_Queue_ID__c 
            FROM CRM_Mailing_Queue__mdt
        ]) {
            queueMap.put(mq.Label, mq.CRM_Email_Queue_ID__c);
        }
        return queueMap;
    }

    /**
     * Find existing non-closed sibling cases in the same email thread for each parent case.
     * Two search strategies:
     *   1. CRM_Linking_Parent_CaseId__c relationships (cases created by our code)
     *   2. Subject + SuppliedEmail match (cases created independently by email-to-case)
     * Returns: Map<parentCaseId, Map<caseType(RETAIL/NODAL), siblingCaseId>>
     */
    private static Map<Id, Map<String, Id>> getSiblingCaseMap(Map<Id, Case> parentCaseMap) {
        Map<Id, Map<String, Id>> result = new Map<Id, Map<String, Id>>();
        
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
        
        List<Case> relatedCases = [
            SELECT Id, Status, RecordType.DeveloperName, OwnerId, CRM_Linking_Parent_CaseId__c, Subject, SuppliedEmail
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
        
        Id nodalId = getNodalQueueId();
        
        for (Case parentCase : parentCaseMap.values()) {
            Map<String, Id> typeToCaseId = new Map<String, Id>();
            List<Case> allRelated = new List<Case>();
            
            if (childrenByParent.containsKey(parentCase.Id)) {
                allRelated.addAll(childrenByParent.get(parentCase.Id));
            }
            if (parentCase.CRM_Linking_Parent_CaseId__c != null) {
                if (caseByIdMap.containsKey(parentCase.CRM_Linking_Parent_CaseId__c)) {
                    allRelated.add(caseByIdMap.get(parentCase.CRM_Linking_Parent_CaseId__c));
                }
                if (childrenByParent.containsKey(parentCase.CRM_Linking_Parent_CaseId__c)) {
                    allRelated.addAll(childrenByParent.get(parentCase.CRM_Linking_Parent_CaseId__c));
                }
            }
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
            
            Set<Id> seen = new Set<Id>();
            for (Case related : allRelated) {
                if (related.Id == parentCase.Id || seen.contains(related.Id)) {
                    continue;
                }
                seen.add(related.Id);
                if (related.RecordType != null && related.RecordType.DeveloperName == 'CRM_Not_Logged') {
                    if (nodalId != null && related.OwnerId == nodalId) {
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

    // ======================== EMAIL CHECK HELPERS ========================

    private static Boolean containsRetailEmail(String toAddress, String ccAddress) {
        return containsEmail(toAddress, ccAddress, retailEmail, retailEmailLong);
    }

    private static Boolean containsCorporateEmail(String toAddress, String ccAddress) {
        return containsEmail(toAddress, ccAddress, corporateEmail, corporateEmailLong);
    }

    private static Boolean containsNodalEmail(String toAddress, String ccAddress) {
        return containsEmail(toAddress, ccAddress, nodalEmail, nodalEmailLong);
    }

    private static Boolean containsEmail(String toAddress, String ccAddress, String shortEmail, String longEmail) {
        if (String.isNotBlank(toAddress)) {
            if (toAddress.containsIgnoreCase(shortEmail)) {
                return true;
            }
            if (String.isNotBlank(longEmail) && toAddress.containsIgnoreCase(longEmail)) {
                return true;
            }
        }
        if (String.isNotBlank(ccAddress)) {
            if (ccAddress.containsIgnoreCase(shortEmail)) {
                return true;
            }
            if (String.isNotBlank(longEmail) && ccAddress.containsIgnoreCase(longEmail)) {
                return true;
            }
        }
        return false;
    }

    // ======================== CASE TYPE CHECK HELPERS ========================

    private static String getParentCaseType(Case parentCase) {
        if (parentCase.RecordType != null && parentCase.RecordType.Name != null) {
            if (parentCase.RecordType.Name.containsIgnoreCase(System.Label.CRM_Corp_Not_Logged) 
                || parentCase.RecordType.Name.containsIgnoreCase(System.Label.CRM_Corporate_RecType_Name)) {
                return 'Corporate';
            }
        }
        return 'Retail'; // Default
    }

    private static Boolean isRetailCase(Case parentCase) {
        // Retail case has RecordType "Not Logged" and owner is Email Queue (NOT Nodal Queue)
        if (parentCase.RecordType != null && parentCase.RecordType.DeveloperName == 'CRM_Not_Logged') {
            // If it's owned by Nodal Queue, it's a Nodal case, not Retail
            Id nodalId = getNodalQueueId();
            if (nodalId != null && parentCase.OwnerId == nodalId) {
                return false;
            }
            return true;
        }
        return false;
    }

    private static Id nodalQueueId;
    private static Boolean nodalQueueIdQueried = false;
    private static Id getNodalQueueId() {
        if (!nodalQueueIdQueried) {
            nodalQueueIdQueried = true;
            List<Group> nodalQueues = [
                SELECT Id FROM Group 
                WHERE Type = 'Queue' AND DeveloperName = :System.Label.CRM_Nodal_Queue 
                LIMIT 1
            ];
            nodalQueueId = !nodalQueues.isEmpty() ? nodalQueues[0].Id : null;
        }
        return nodalQueueId;
    }

    private static Boolean isNodalCase(Case parentCase) {
        // Nodal case also has RecordType "Not Logged" but owner is Nodal Queue
        if (parentCase.RecordType != null && parentCase.RecordType.DeveloperName == 'CRM_Not_Logged') {
            Id nodalId = getNodalQueueId();
            return nodalId != null && parentCase.OwnerId == nodalId;
        }
        return false;
    }

    // ======================== CASE BUILDER HELPERS ========================

    private static Case buildCorporateCase(EmailMessage em, Case parentCase, Map<String, Id> recordTypeMap, Map<String, String> queueIdMap) {
        Case newCase = new Case();
        newCase.CRM_Linking_Parent_CaseId__c = parentCase.Id;
        newCase.CRM_Reply_Over_Closed_Case_Retail__c = true;
        newCase.Description = trimDescription(em.TextBody);
        newCase.Origin = 'Email';
        newCase.OwnerId = queueIdMap.get('Corp Mailing Queue Rec');
        newCase.RecordTypeId = recordTypeMap.get('CRM_Corporate_Not_Logged');
        newCase.Status = 'New';
        newCase.Subject = trimSubject(em.Subject);
        newCase.SuppliedEmail = em.FromAddress;
        // Corporate does NOT populate AccountId
        return newCase;
    }

    private static Case buildRetailCase(EmailMessage em, Case parentCase, Map<String, Id> recordTypeMap, Map<String, String> queueIdMap) {
        Case newCase = new Case();
        newCase.AccountId = parentCase.AccountId;
        newCase.CRM_Linking_Parent_CaseId__c = parentCase.Id;
        newCase.CRM_Reply_Over_Closed_Case_Retail__c = true;
        newCase.Description = trimDescription(em.TextBody);
        newCase.Origin = 'Email';
        newCase.OwnerId = queueIdMap.get('Mailing Queue Rec');
        newCase.RecordTypeId = recordTypeMap.get('CRM_Not_Logged');
        newCase.Status = 'New';
        newCase.Subject = trimSubject(em.Subject);
        newCase.SuppliedEmail = em.FromAddress;
        return newCase;
    }

    private static Case buildNodalCase(EmailMessage em, Case parentCase, Map<String, Id> recordTypeMap, Map<String, String> queueIdMap) {
        Case newCase = new Case();
        newCase.AccountId = parentCase.AccountId;
        newCase.CRM_Linking_Parent_CaseId__c = parentCase.Id;
        newCase.CRM_Reply_Over_Closed_Case_Retail__c = true;
        newCase.Description = trimDescription(em.TextBody);
        newCase.Origin = 'Email';
        newCase.OwnerId = queueIdMap.get('Nodal Mailing Queue Rec');
        newCase.RecordTypeId = recordTypeMap.get('CRM_Not_Logged'); // Same as Retail
        newCase.Status = 'New';
        newCase.Subject = trimSubject(em.Subject);
        newCase.SuppliedEmail = em.FromAddress;
        return newCase;
    }

    // ======================== EMAIL MESSAGE BUILDER ========================

    private static EmailMessage buildEmailMessage(EmailMessage original, Id parentCaseId) {
        EmailMessage newEm = new EmailMessage();
        newEm.BccAddress = original.BccAddress;
        newEm.CRM_Auto_Email__c = true;
        newEm.CRM_Past_Message_Id__c = original.Id;
        newEm.CcAddress = original.CcAddress;
        newEm.FromAddress = original.FromAddress;
        newEm.FromName = original.FromName;
        newEm.HtmlBody = original.HtmlBody;
        newEm.Incoming = true;
        newEm.ParentId = parentCaseId;
        newEm.Subject = original.Subject;
        newEm.TextBody = original.TextBody;
        newEm.ToAddress = original.ToAddress;
        return newEm;
    }

    // ======================== UTILITY HELPERS ========================

    private static String trimDescription(String textBody) {
        if (String.isBlank(textBody)) {
            return textBody;
        }
        return textBody.length() > 32000 ? textBody.left(32000) : textBody;
    }

    private static String trimSubject(String subject) {
        if (String.isBlank(subject)) {
            return subject;
        }
        return subject.length() > 254 ? subject.left(254) : subject;
    }
}
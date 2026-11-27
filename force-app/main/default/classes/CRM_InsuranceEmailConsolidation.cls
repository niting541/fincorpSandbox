/**
 * CRM_InsuranceEmailConsolidation
 * --------------------------------
 * WHY THIS CLASS EXISTS:
 * Customer emails reach us through Salesforce Email-to-Case on several different mailbox addresses
 * (Insurance, Corporate, Retail, Nodal). When ONE customer email is sent to MORE THAN ONE of those
 * mailboxes (for example To: Corporate and Cc: Insurance), Salesforce creates a SEPARATE Case for each
 * mailbox - and it creates them in SEPARATE transactions, a moment apart.
 *
 * The business rule: if an email involves Insurance at all, only ONE Insurance case should remain. The
 * extra Corporate/Retail/Nodal "duplicate" cases for that same email must be removed. This class does that:
 *   1. Deletes the duplicate non-insurance case(s) created from an insurance-mixed email.
 *   2. Removes repeated copies of the same incoming email that pile up on the Insurance case.
 *   3. When a customer replies on a CLOSED insurance case, creates a fresh Insurance case and moves the
 *      reply onto it.
 *
 * THE TRICKY PART: because the duplicate copies arrive in different transactions, we can't see them all at
 * once. We tie the copies of one physical email together using the email header "MessageIdentifier", which
 * is the SAME on every copy. That is also how we catch a BCC: if Insurance was BCC'd, the Corporate copy
 * shows no Insurance address, but it still shares the same MessageIdentifier as the Insurance copy.
 */
public without sharing class CRM_InsuranceEmailConsolidation {

    // The Case record-type NAME used for insurance cases.
    private static final String INSURANCE_RT = 'Insurance';
    // The Case Status value that means "closed".
    private static final String CLOSED = 'Closed';
    // Remembers which email Ids we have already handled in THIS transaction. Email-to-Case can call this
    // class more than once per transaction (once per routing copy); this set guarantees each email is
    // processed only once, while still letting sibling emails through.
    @TestVisible private static Set<Id> processedIds = new Set<Id>();
    // Test-only switch. Tests set this to true so they can insert their setup data without this logic firing.
    @TestVisible private static Boolean bypass = false;

    // A tiny holder meaning "please clone this reply email onto a new insurance case".
    // viaClosedCaseId is the closed case the reply arrived on.
    private class CloneReq {
        EmailMessage src;
        Id viaClosedCaseId;
    }

    // Input wrapper for the Invocable entry point, so a Flow can pass an EmailMessage Id in.
    // public class Request {
    //     @InvocableVariable(required=true)
    //     public Id emailId;
    // }

    // NOTE: run() is the @InvocableMethod the Flow "CRM_Insurance_Email_Consolidation" calls (its Apex
    // action is "CRM_InsuranceEmailConsolidation"). It is intentionally commented out - the class is now
    // invoked directly from CRM_EmailMessage_TriggerHandler.AfterInsert. While this stays commented out,
    // that Flow must be disabled/deleted, otherwise it will fail at runtime looking for this action.
    // @InvocableMethod(label='Consolidate Insurance Mixed Email' description='Consolidates insurance-mixed Email-to-Case onto the Insurance case.')
    // public static void run(List<Request> requests) {
    //     if (requests == null || requests.isEmpty()) { return; }
    //     // (review pt 4 - fewer SOQL) Pass Id-only stubs and let consolidate() run the single email query.
    //     // Previously run() queried the emails and consolidate() re-queried the same rows (a duplicate SOQL).
    //     List<EmailMessage> stubs = new List<EmailMessage>();   // (review pt 2) renamed for readability
    //     for (Request req : requests) {
    //         if (req != null && req.emailId != null) { stubs.add(new EmailMessage(Id = req.emailId)); }
    //     }
    //     if (stubs.isEmpty()) { return; }
    //     consolidate(stubs);
    // }

    /**
     * The main logic. Receives the just-inserted incoming email(s) and decides what to delete or clone.
     * Written to be safe to call several times in one transaction (see processedIds).
     */
    public static void consolidate(List<EmailMessage> newEmails) {
        // Nothing to do if a test disabled us, or there is no input.
        if (bypass || newEmails == null || newEmails.isEmpty()) { return; }

        // Collect the email Ids we have NOT already handled in this transaction.
        Set<Id> candidateIds = new Set<Id>();
        for (EmailMessage email : newEmails) {
            if (email.Id != null && !processedIds.contains(email.Id)) { candidateIds.add(email.Id); }
        }
        if (candidateIds.isEmpty()) { return; }

        // One query loads every field we need, INCLUDING the parent case's record type and status. We have to
        // query because those parent fields are not available on the records the trigger/flow hand us.
        List<EmailMessage> queried = [
            SELECT Id, ParentId, Parent.RecordType.Name, Parent.Status,
                   ToAddress, CcAddress, BccAddress, MessageIdentifier, CRM_Past_Message_Id__c,
                   Subject, HtmlBody, TextBody, FromAddress, FromName, MessageDate, Incoming, Status
            FROM EmailMessage WHERE Id IN :candidateIds
        ];

        // Keep only genuine INCOMING emails that are attached to a Case, and mark them as handled.
        // Skip flow-created clones: the reply-routing flow (Create_New_Case_After_Reply_Over_N_W_Case) MOVES an
        // insurance-mixed reply onto a brand-new Corporate case by cloning it there (CRM_Past_Message_Id__c set
        // to the original email's Id). That clone is Incoming and carries the insurance address, so without this
        // guard Branch B below would see a "fresh" corporate case whose only email looks insurance-involved and
        // DELETE the case the flow just created. Ignoring clones leaves that deliberate corporate routing intact.
        List<EmailMessage> toProcess = new List<EmailMessage>();
        for (EmailMessage email : queried) {
            if (email.Incoming == true && email.ParentId != null && email.CRM_Past_Message_Id__c == null) {
                toProcess.add(email);
                processedIds.add(email.Id);
            }
        }
        if (toProcess.isEmpty()) { return; }
        
        // The Insurance mailbox address(es), read from Custom Labels. With no address configured we cannot
        // tell what counts as "insurance", so stop.
        List<String> insAddr = new List<String>();
        addIfNotBlank(insAddr, System.Label.CRM_InsuranceEmail);
        addIfNotBlank(insAddr, System.Label.CRM_InsuranceEmail_Long);
        if (insAddr.isEmpty()) { return; }

        // --- Sort the emails into two groups and gather the facts we will need later ---
        List<EmailMessage> insuranceEmails = new List<EmailMessage>();   // emails sitting on an Insurance case
        List<EmailMessage> nonInsCandidates = new List<EmailMessage>();  // emails sitting on a non-insurance case
        Set<Id> parentCaseIds = new Set<Id>();                           // every case id we may need to count
        Set<Id> insCaseIds = new Set<Id>();                              // just the insurance case ids
        Map<Id, Boolean> nonInsHasInsAddr = new Map<Id, Boolean>();      // per non-ins email: does it carry the insurance address?
        Boolean anyNonInsWithoutAddr = false;                            // any non-ins email WITHOUT the address? (then a BCC lookup may be needed)
        Set<String> normalizedInsMsgIds = new Set<String>();             // message-ids of the insurance emails (cleaned)
        Set<String> insMsgIdVariants = new Set<String>();                // ...with bracket/no-bracket variants for the SOQL IN
        Set<String> candMsgIdVariants = new Set<String>();               // message-id variants of the non-ins emails

        for (EmailMessage email : toProcess) {
            String parentRtName = (email.Parent != null && email.Parent.RecordType != null) ? email.Parent.RecordType.Name : null;
            // Does this email itself carry the insurance address anywhere (To / Cc / Bcc)?
            Boolean insAddrOnEmail = containsAny(email.ToAddress, insAddr)
                || containsAny(email.CcAddress, insAddr) || containsAny(email.BccAddress, insAddr);
            if (parentRtName == INSURANCE_RT) {
                // This email landed on an Insurance case - it is the copy we want to KEEP.
                insuranceEmails.add(email);
                if (email.ParentId != null) { insCaseIds.add(email.ParentId); }
                String normalizedMsgId = normalize(email.MessageIdentifier);
                if (normalizedMsgId != null) { normalizedInsMsgIds.add(normalizedMsgId); }
                if (String.isNotBlank(email.MessageIdentifier)) { addMsgIdVariants(insMsgIdVariants, email.MessageIdentifier); }
            } else {
                // This email landed on a Corporate/Retail/Nodal case - it might be a duplicate to delete.
                nonInsCandidates.add(email);
                parentCaseIds.add(email.ParentId);
                nonInsHasInsAddr.put(email.Id, insAddrOnEmail);
                if (!insAddrOnEmail) { anyNonInsWithoutAddr = true; }   // no visible address -> a BCC lookup might be needed
                addMsgIdVariants(candMsgIdVariants, email.MessageIdentifier);
            }
        }
        if (insuranceEmails.isEmpty() && nonInsCandidates.isEmpty()) { return; }

        // --- Tie together copies of the SAME physical email across cases, using MessageIdentifier ---
        // One query finds other emails sharing a MessageIdentifier with anything in this batch, and we sort
        // the results into:
        //   nonInsSibByMsgId : non-insurance copies that share a msg-id with an INCOMING insurance email (Branch A)
        //   insuranceMsgIds  : msg-ids that already live on an Insurance case (used to catch BCC, Branch B)
        Map<String, List<EmailMessage>> nonInsSibByMsgId = new Map<String, List<EmailMessage>>();
        Set<String> insuranceMsgIds = new Set<String>(normalizedInsMsgIds);
        Set<String> allMsgIdVariants = new Set<String>();
        allMsgIdVariants.addAll(insMsgIdVariants);
        allMsgIdVariants.addAll(candMsgIdVariants);
        // Save a query when it cannot help: this lookup only matters if there is an insurance email to match
        // siblings to, OR a non-insurance email with NO visible address (a possible BCC). If every non-ins
        // email already shows the address, Branch B can delete it without this query, so skip it.
        Boolean needMsgIdQuery = !insuranceEmails.isEmpty() || anyNonInsWithoutAddr;
        if (needMsgIdQuery && !allMsgIdVariants.isEmpty()) {
            for (EmailMessage related : [
                SELECT Id, ParentId, MessageIdentifier, Incoming, Parent.RecordType.Name
                FROM EmailMessage WHERE MessageIdentifier IN :allMsgIdVariants
            ]) {
                String normalizedMsgId = normalize(related.MessageIdentifier);
                if (normalizedMsgId == null) { continue; }
                Boolean relatedIsInsurance = (related.Parent != null && related.Parent.RecordType != null
                    && related.Parent.RecordType.Name == INSURANCE_RT);
                if (relatedIsInsurance) {
                    // This msg-id lives on an Insurance case -> remember it, so a matching non-ins email (even
                    // a BCC one with no visible address) can be recognised as insurance-involved below.
                    if (related.Incoming == true) { insuranceMsgIds.add(normalizedMsgId); }
                } else if (normalizedInsMsgIds.contains(normalizedMsgId)) {
                    // This is a non-insurance copy of an incoming insurance email -> a sibling we may delete.
                    if (!nonInsSibByMsgId.containsKey(normalizedMsgId)) { nonInsSibByMsgId.put(normalizedMsgId, new List<EmailMessage>()); }
                    nonInsSibByMsgId.get(normalizedMsgId).add(related);
                    parentCaseIds.add(related.ParentId);
                }
            }
        }

        // --- Early exit: is anything here actually about insurance? ---
        // "Insurance-involved" means: there is an insurance email, OR a non-ins email carries the insurance
        // address, OR a non-ins email shares a msg-id with an Insurance case (BCC). If none is true, this is
        // plain Corporate/Retail/Nodal traffic - stop now, before the counting query and any DML.
        Boolean insuranceInvolved = !insuranceEmails.isEmpty();
        if (!insuranceInvolved) {
            for (EmailMessage email : nonInsCandidates) {
                String normalizedMsgId = normalize(email.MessageIdentifier);
                if (nonInsHasInsAddr.get(email.Id) == true
                    || (normalizedMsgId != null && insuranceMsgIds.contains(normalizedMsgId))) {
                    insuranceInvolved = true;
                    break;
                }
            }
        }
        if (!insuranceInvolved) {
            return;
        }

        // --- Count incoming emails per case, AND find duplicate emails already on the Insurance case ---
        // One query does both jobs:
        //   cnt              : how many incoming emails each case has. Used by isFresh - we only ever delete a
        //                      case that holds exactly ONE incoming email, so a case with a real conversation
        //                      is never touched.
        //   dupEmailsToDelete: keep the first copy of each identical email on a case and mark the later
        //                      identical copies for deletion (collapses multi-mailbox reply duplicates).
        Map<Id, Integer> cnt = new Map<Id, Integer>();
        Set<Id> dupEmailsToDelete = new Set<Id>();
        Set<Id> allInvolvedCaseIds = new Set<Id>();
        allInvolvedCaseIds.addAll(parentCaseIds);
        allInvolvedCaseIds.addAll(insCaseIds);
        if (!allInvolvedCaseIds.isEmpty()) {
            Map<String, Id> keeper = new Map<String, Id>();
            for (EmailMessage email : [
                SELECT Id, ParentId, MessageIdentifier, Subject, FromAddress, MessageDate
                FROM EmailMessage
                WHERE ParentId IN :allInvolvedCaseIds AND Incoming = true
                ORDER BY CreatedDate ASC, Id ASC
            ]) {
                // tally one more incoming email for this case
                Integer current = cnt.containsKey(email.ParentId) ? cnt.get(email.ParentId) : 0;
                cnt.put(email.ParentId, current + 1);
                // Keep the earliest copy of each identical email on a case and mark the rest as duplicates.
                // On an Insurance case we de-dup by dupKey (with its Subject|From|Date fallback). On a
                // NON-insurance case (retail/corporate/nodal) we only de-dup on a real MessageIdentifier -
                // this removes the byte-identical copies that pile up when a reply is delivered to several
                // routing mailboxes (retail + insurance + ...) and all thread onto the same case, without
                // risking a false match via the Subject|From|Date fallback.
                Boolean isInsCase = insCaseIds.contains(email.ParentId);
                String dedupMsgId = normalize(email.MessageIdentifier);
                if (isInsCase || dedupMsgId != null) {
                    String dedupKey = dupKey(email);
                    if (!keeper.containsKey(dedupKey)) { keeper.put(dedupKey, email.Id); }   // first copy: keep
                    else { dupEmailsToDelete.add(email.Id); }                                 // later copy: delete
                }
            }
        }

        Set<Id> casesToDelete = new Set<Id>();
        List<CloneReq> cloneReqs = new List<CloneReq>();

        // --- Branch A: we are processing the INSURANCE copy of an email ---
        for (EmailMessage email : insuranceEmails) {
            String normalizedMsgId = normalize(email.MessageIdentifier);
            // Delete the matching Corporate/Retail/Nodal sibling case(s) for this same email - but only if the
            // sibling is "fresh" (holds just this one email), so we never delete a case that has history.
            if (normalizedMsgId != null && nonInsSibByMsgId.containsKey(normalizedMsgId)) {
                for (EmailMessage sibling : nonInsSibByMsgId.get(normalizedMsgId)) {
                    if (isFresh(cnt, sibling.ParentId)) { casesToDelete.add(sibling.ParentId); }
                }
            }
            // If the customer replied on a CLOSED insurance case, queue up a brand-new insurance case for it.
            if (email.Parent != null && email.Parent.Status == CLOSED) {
                CloneReq cloneReq = new CloneReq();
                cloneReq.src = email;
                cloneReq.viaClosedCaseId = email.ParentId;
                cloneReqs.add(cloneReq);
            }
        }

        // --- Branch B: we are processing a NON-insurance copy of an insurance-involved email ---
        for (EmailMessage email : nonInsCandidates) {
            if (!isFresh(cnt, email.ParentId)) { continue; }   // case has history -> leave it alone
            Boolean addrSignal = (nonInsHasInsAddr.get(email.Id) == true);                              // visibly carries the insurance address, OR
            String normalizedMsgId = normalize(email.MessageIdentifier);
            Boolean msgIdSignal = (normalizedMsgId != null && insuranceMsgIds.contains(normalizedMsgId)); // shares a msg-id with an Insurance case (BCC)
            if (addrSignal || msgIdSignal) {
                casesToDelete.add(email.ParentId);
            }
        }

        // If, after all that, there is nothing to create or delete, stop.
        if (cloneReqs.isEmpty() && casesToDelete.isEmpty() && dupEmailsToDelete.isEmpty()) {
            return;
        }

        // --- Make the actual database changes ---
        // Everything below is wrapped in try/catch on purpose: this runs INSIDE the Email-to-Case save, and a
        // failure here must NEVER roll back the case/email creation. If anything fails we log it and move on.
        try {
        // (Closed-case replies) Work out which new Insurance cases we need to create.
        Map<String, Id> newCaseByKey = new Map<String, Id>();
        Set<String> preexistingKeys = new Set<String>();
        Set<Id> closedCaseIds = new Set<Id>();
        Set<String> replyMsgVariants = new Set<String>();
        for (CloneReq cloneReq : cloneReqs) {
            if (cloneReq.viaClosedCaseId != null) {
                closedCaseIds.add(cloneReq.viaClosedCaseId);
                addMsgIdVariants(replyMsgVariants, cloneReq.src.MessageIdentifier);
            }
        }
        if (!closedCaseIds.isEmpty()) {
            // Don't double-create: if a new insurance case for this exact reply already exists (we made it on
            // an earlier run), reuse it instead of making another one.
            if (!replyMsgVariants.isEmpty()) {
                for (EmailMessage existing : [
                    SELECT MessageIdentifier, Parent.CRM_Linking_Parent_CaseId__c, ParentId
                    FROM EmailMessage
                    WHERE MessageIdentifier IN :replyMsgVariants
                      AND Parent.RecordType.Name = :INSURANCE_RT
                      AND Parent.CRM_Linking_Parent_CaseId__c IN :closedCaseIds
                ]) {
                    String cloneKey = closedKey(existing.MessageIdentifier, existing.Parent.CRM_Linking_Parent_CaseId__c);
                    if (cloneKey != null) { preexistingKeys.add(cloneKey); newCaseByKey.put(cloneKey, existing.ParentId); }
                }
            }
            Id insRtId = insuranceRtId();
            Id insQueueId = insuranceQueueId();
            // One new case per unique reply (skip any we found already exist above).
            Map<String, CloneReq> seedByKey = new Map<String, CloneReq>();
            for (CloneReq cloneReq : cloneReqs) {
                if (cloneReq.viaClosedCaseId == null) { continue; }
                String cloneKey = keyFor(cloneReq);
                if (!newCaseByKey.containsKey(cloneKey) && !seedByKey.containsKey(cloneKey)) { seedByKey.put(cloneKey, cloneReq); }
            }
            if (!seedByKey.isEmpty()) {
                List<String> orderedKeys = new List<String>(seedByKey.keySet());
                List<Case> newCases = new List<Case>();
                for (String cloneKey : orderedKeys) {
                    CloneReq seed = seedByKey.get(cloneKey);
                    newCases.add(new Case(
                        RecordTypeId = insRtId,
                        OwnerId = insQueueId,                           // owned by the Insurance Queue
                        Status = 'New',
                        Origin = 'Email',
                        Subject = left(seed.src.Subject, 255),          // Case.Subject max length is 255
                        Description = left(seed.src.TextBody, 32000),   // Case.Description max length is 32000
                        SuppliedEmail = seed.src.FromAddress,
                        CRM_Linking_Parent_CaseId__c = seed.viaClosedCaseId,   // link the new case back to the closed one
                        CRM_Reply_Over_Closed_Case_Retail__c = true
                    ));
                }
                insert newCases;
                // Remember the new case id for each reply, so we can attach the cloned email to it next.
                for (Integer idx = 0; idx < orderedKeys.size(); idx++) {
                    newCaseByKey.put(orderedKeys[idx], newCases[idx].Id);
                }
            }
        }

        // Build the cloned reply emails (one per new case) and collect the original emails to remove afterwards.
        List<EmailMessage> clones = new List<EmailMessage>();
        List<Id> cloneSrcIds = new List<Id>();
        Set<Id> closedSourcesToDelete = new Set<Id>();
        Set<String> clonedKeys = new Set<String>();
        for (CloneReq cloneReq : cloneReqs) {
            String cloneKey = keyFor(cloneReq);
            if (preexistingKeys.contains(cloneKey)) {
                // Already handled on a previous run -> just remove this duplicate reply from the closed case.
                if (cloneReq.viaClosedCaseId != null) { closedSourcesToDelete.add(cloneReq.src.Id); }
                continue;
            }
            Id targetCaseId = newCaseByKey.get(cloneKey);
            if (targetCaseId == null) { continue; }
            if (clonedKeys.contains(cloneKey)) {
                // Same reply seen twice in this batch -> clone it once, drop the extra original.
                if (cloneReq.viaClosedCaseId != null) { closedSourcesToDelete.add(cloneReq.src.Id); }
                continue;
            }
            clonedKeys.add(cloneKey);
            clones.add(cloneEmail(cloneReq.src, targetCaseId));
            cloneSrcIds.add(cloneReq.src.Id);
            if (cloneReq.viaClosedCaseId != null) { closedSourcesToDelete.add(cloneReq.src.Id); }
        }
        if (!clones.isEmpty()) {
            insert clones;
            copyAttachments(cloneSrcIds, clones);   // carry any attachments over to the cloned emails
        }

        // Remove the original reply emails that we moved off the closed case(s).
        if (!closedSourcesToDelete.isEmpty()) {
            List<EmailMessage> srcDel = new List<EmailMessage>();
            for (Id emailId : closedSourcesToDelete) { srcDel.add(new EmailMessage(Id = emailId)); }
            delete srcDel;
        }

        // Remove the duplicate email copies that piled up on the Insurance case.
        if (!dupEmailsToDelete.isEmpty()) {
            List<EmailMessage> delEm = new List<EmailMessage>();
            for (Id emailId : dupEmailsToDelete) { delEm.add(new EmailMessage(Id = emailId)); }
            delete delEm;
        }

        // Remove the duplicate Corporate/Retail/Nodal case(s).
        if (!casesToDelete.isEmpty()) {
            List<Case> del = new List<Case>();
            for (Id caseId : casesToDelete) { del.add(new Case(Id = caseId)); }
            delete del;
        }
        } catch (Exception e) {
            // Log the problem to the integration log instead of letting it break Email-to-Case.
            String errMsg = e.getMessage();
            insert new CRM_Integration_Log__c(
                CRM_Flow_Name__c = 'Insurance Email Consolidation',
                CRM_Description__c = (errMsg != null && errMsg.length() > 32000) ? errMsg.substring(0, 31999) : errMsg
            );
        }
    }

    // "Fresh" = the case holds exactly one incoming email. We only delete fresh cases, so a case that already
    // has back-and-forth conversation is never removed.
    private static Boolean isFresh(Map<Id, Integer> cnt, Id caseId) {
        return cnt.containsKey(caseId) && cnt.get(caseId) == 1;
    }

    // Builds a unique key for an email so we can spot duplicates. Prefer the MessageIdentifier; if there is
    // none, fall back to Subject + From + Date. Scoped to the parent case so two cases never collide.
    private static String dupKey(EmailMessage email) {
        String mid = normalize(email.MessageIdentifier);
        String base = (mid != null)
            ? mid
            : (String.valueOf(email.Subject) + '|' + String.valueOf(email.FromAddress) + '|' + String.valueOf(email.MessageDate));
        return String.valueOf(email.ParentId) + '||' + base;
    }

    // Key used to recognise a reply we have already cloned onto a new case: message-id + the closed case it came from.
    private static String closedKey(String msgId, Id closedCaseId) {
        String normalizedMsgId = normalize(msgId);
        return (normalizedMsgId == null) ? null : (normalizedMsgId + '|' + closedCaseId);
    }

    // The key for a clone request. Uses closedKey when possible; otherwise a per-email fallback so two
    // different emails never share a key.
    private static String keyFor(CloneReq cloneReq) {
        String key = closedKey(cloneReq.src.MessageIdentifier, cloneReq.viaClosedCaseId);
        return (key != null) ? key : ('noid|' + cloneReq.src.Id);
    }

    // Makes a copy of an incoming email and attaches it to a different (new) case.
    private static EmailMessage cloneEmail(EmailMessage src, Id targetCaseId) {
        return new EmailMessage(
            ParentId = targetCaseId,
            ToAddress = src.ToAddress,
            CcAddress = src.CcAddress,
            BccAddress = src.BccAddress,
            FromAddress = src.FromAddress,
            FromName = src.FromName,
            Subject = src.Subject,
            HtmlBody = src.HtmlBody,
            TextBody = src.TextBody,
            Incoming = true,
            MessageDate = (src.MessageDate != null ? src.MessageDate : System.now()),
            Status = (String.isNotBlank(src.Status) ? src.Status : '0'),
            MessageIdentifier = src.MessageIdentifier
        );
    }

    // Re-attaches any files/attachments from the original emails onto the cloned emails, so nothing is lost
    // when a reply moves to a new case. clones[i] matches sourceEmailIds[i] by position.
    private static void copyAttachments(List<Id> sourceEmailIds, List<EmailMessage> clones) {
        if (sourceEmailIds == null || sourceEmailIds.isEmpty()) { return; }
        Map<Id, List<ContentDocumentLink>> linksByEmail = new Map<Id, List<ContentDocumentLink>>();
        for (ContentDocumentLink link : [
            SELECT Id, LinkedEntityId, ContentDocumentId, ShareType, Visibility
            FROM ContentDocumentLink WHERE LinkedEntityId IN :sourceEmailIds
        ]) {
            if (!linksByEmail.containsKey(link.LinkedEntityId)) {
                linksByEmail.put(link.LinkedEntityId, new List<ContentDocumentLink>());
            }
            linksByEmail.get(link.LinkedEntityId).add(link);
        }
        if (linksByEmail.isEmpty()) { return; }
        List<ContentDocumentLink> newLinks = new List<ContentDocumentLink>();
        for (Integer idx = 0; idx < clones.size(); idx++) {
            Id sourceId = sourceEmailIds[idx];
            if (!linksByEmail.containsKey(sourceId)) { continue; }
            for (ContentDocumentLink link : linksByEmail.get(sourceId)) {
                newLinks.add(new ContentDocumentLink(
                    ContentDocumentId = link.ContentDocumentId,
                    LinkedEntityId = clones[idx].Id,
                    ShareType = (link.ShareType != null ? link.ShareType : 'V'),
                    Visibility = (link.Visibility != null ? link.Visibility : 'AllUsers')
                ));
            }
        }
        if (!newLinks.isEmpty()) { insert newLinks; }
    }

    // Looks up the Id of the "Insurance" Case record type. Uses schema describe, so no SOQL is needed.
    private static Id insuranceRtId() {
        Schema.RecordTypeInfo rti = Schema.SObjectType.Case.getRecordTypeInfosByName().get(INSURANCE_RT);
        return (rti != null) ? rti.getRecordTypeId() : null;
    }

    // Looks up the Insurance Queue (the queue that should own new insurance cases). The queue's developer
    // name comes from a Custom Label.
    private static Id insuranceQueueId() {
        for (Group queue : [
            SELECT Id FROM Group
            WHERE Type = 'Queue' AND DeveloperName = :System.Label.CRM_InsuranceQueue
            LIMIT 1
        ]) {
            return queue.Id;
        }
        return null;
    }

    // True if the given address field contains any of the insurance addresses (case-insensitive).
    private static Boolean containsAny(String field, List<String> needles) {
        if (String.isBlank(field)) { return false; }
        String lowerField = field.toLowerCase();
        for (String needle : needles) {
            if (String.isNotBlank(needle) && lowerField.contains(needle.toLowerCase())) { return true; }
        }
        return false;
    }

    // Cleans a MessageIdentifier for comparison: trims it, removes the < > brackets, and lowercases it - so
    // the same id written slightly differently still matches.
    @TestVisible
    private static String normalize(String msgId) {
        if (String.isBlank(msgId)) { return null; }
        return msgId.trim().replace('<', '').replace('>', '').toLowerCase();
    }

    // A MessageIdentifier can be stored with or without angle brackets depending on the source. We add all
    // three forms (trimmed, bare, and <bare>) so the SOQL "IN" matches whichever form is stored.
    private static void addMsgIdVariants(Set<String> target, String msgId) {
        if (String.isBlank(msgId)) { return; }
        String bare = msgId.trim().replace('<', '').replace('>', '');
        target.add(msgId.trim());
        target.add(bare);
        target.add('<' + bare + '>');
    }

    // Adds a value to the list only if it is not blank (small helper for building the address list).
    private static void addIfNotBlank(List<String> target, String val) {
        if (String.isNotBlank(val)) { target.add(val); }
    }

    // Returns at most the first "max" characters of a string (used to fit text into fixed-length fields).
    private static String left(String value, Integer max) {
        if (String.isBlank(value)) { return value; }
        return value.length() > max ? value.substring(0, max) : value;
    }
}
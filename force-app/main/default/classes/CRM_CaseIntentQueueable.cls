public with sharing class CRM_CaseIntentQueueable implements Queueable, Database.AllowsCallouts {

    private Map<Id, String> caseIdToSegment;  // caseId -> Retail/Corporate

    public CRM_CaseIntentQueueable(Map<Id, String> caseIdToSegment) {
        this.caseIdToSegment = caseIdToSegment;
    }

    public void execute(QueueableContext ctx) {
        // Query -> valid Sub Queries ka grouped text banao (dependency ke saath)
        String queryWithSubs = buildGroupedMapping();

        for (Id caseId : caseIdToSegment.keySet()) {
            String segment = caseIdToSegment.get(caseId);

            // Case ka existing summary + emails build karo
            Case c = [SELECT Id, TEST_Field_Email_Summary__c FROM Case WHERE Id = :caseId LIMIT 1];
            String existingSummary = c.TEST_Field_Email_Summary__c != null
                ? c.TEST_Field_Email_Summary__c : '';
            String emailBody = buildEmailBody(caseId);

            String output = callPrompt(segment, emailBody, existingSummary, queryWithSubs);
            if (String.isNotBlank(output)) {
                applyToCase(caseId, segment, output);
            }
        }
    }

    // Query -> [sub1, sub2, ...] grouped text, taaki LLM sahi combo chune
    private String buildGroupedMapping() {
        Map<String, Set<String>> subByQuery =
            getDependencyMap('CRM_Query_Descriptions__c', 'CRM_Sub_Query_Descriptions__c');
        List<String> lines = new List<String>();
        for (String q : subByQuery.keySet()) {
            Set<String> subs = subByQuery.get(q);
            if (subs != null && !subs.isEmpty()) {
                lines.add('Query "' + q + '" -> Sub Queries: ' + String.join(new List<String>(subs), ', '));
            } else {
                lines.add('Query "' + q + '" -> Sub Queries: (none)');
            }
        }
        return String.join(lines, '\n');
    }

    private String buildEmailBody(Id caseId) {
        List<EmailMessage> emails = [
            SELECT Subject, TextBody, Incoming, CreatedDate
            FROM EmailMessage WHERE ParentId = :caseId ORDER BY CreatedDate ASC
        ];
        String t = '';
        for (EmailMessage em : emails) {
            t += (em.Incoming ? 'Incoming' : 'Outgoing') + ': '
              + (em.Subject != null ? em.Subject : '') + ' - '
              + (em.TextBody != null ? em.TextBody : '') + '\n';
        }
        return String.isBlank(t) ? '(no emails)' : t;
    }

    private List<String> getValues(String fieldApi) {
        List<String> out = new List<String>();
        Map<String, Schema.SObjectField> f = Case.SObjectType.getDescribe().fields.getMap();
        if (f.containsKey(fieldApi.toLowerCase())) {
            for (Schema.PicklistEntry pe : f.get(fieldApi.toLowerCase()).getDescribe().getPicklistValues()) {
                if (pe.isActive()) out.add(pe.getValue());
            }
        }
        return out;
    }

    // ---------- PROMPT CALL ----------
    private String callPrompt(String segment, String emailBody, String existingSummary,
                              String queryWithSubs) {
        try {
            ConnectApi.EinsteinPromptTemplateGenerationsInput input =
                new ConnectApi.EinsteinPromptTemplateGenerationsInput();
            Map<String, ConnectApi.WrappedValue> params =
                new Map<String, ConnectApi.WrappedValue>();

            params.put('Input:segment', wrap(segment));
            params.put('Input:emailBody', wrap(emailBody));
            params.put('Input:existingSummary', wrap(existingSummary));
            params.put('Input:validQuery', wrap(queryWithSubs));
            params.put('Input:validSubQuery', wrap(''));

            input.inputParams = params;
            input.isPreview = false;
            input.additionalConfig = new ConnectApi.EinsteinLlmAdditionalConfigInput();
            input.additionalConfig.applicationName = 'PromptBuilderPreview';

            ConnectApi.EinsteinPromptTemplateGenerationsRepresentation res =
                ConnectApi.EinsteinLLM.generateMessagesForPromptTemplate(
                    'Case_Intent_Tagging', input);
            if (res != null && res.generations != null && !res.generations.isEmpty()) {
                return res.generations[0].text;
            }
        } catch (Exception e) {
            System.debug('Prompt callout failed: ' + e.getMessage());
        }
        return null;
    }

    private ConnectApi.WrappedValue wrap(String val) {
        ConnectApi.WrappedValue w = new ConnectApi.WrappedValue();
        w.value = (val != null ? val : '');
        return w;
    }

    // ---------- APPLY TO CASE ----------
    private void applyToCase(Id caseId, String segment, String promptOutput) {
        String qd = extract(promptOutput, 'Query Description:');
        String sq = extract(promptOutput, 'Sub Query Description:');
        String summary = extractSummary(promptOutput);

        // valid values sets (exact match ke liye)
        Set<String> validQueries = new Set<String>(getValues('CRM_Query_Descriptions__c'));
        Map<String, Set<String>> subByQuery =
            getDependencyMap('CRM_Query_Descriptions__c', 'CRM_Sub_Query_Descriptions__c');

        // ---- Query Description validate (exact match against picklist) ----
        // agar LLM ne invalid diya to Query ko blank karo, phir sub-query se recover karne ki koshish
        if (String.isNotBlank(qd) && !validQueries.contains(qd)) {
            qd = null; // invalid, discard
        }

        // ---- Sub Query se Query recover karna (agar sub valid hai par query nahi) ----
        // agar qd null/invalid hai par sq kisi valid query ke andar aata hai, to wahi query le lo
        if (String.isBlank(qd) && String.isNotBlank(sq)) {
            for (String q : subByQuery.keySet()) {
                if (subByQuery.get(q).contains(sq)) {
                    qd = q; // sub-query jis query ke andar valid hai, wahi query set karo
                    break;
                }
            }
        }

        // ---- Sub Query validate: chosen query ke andar valid honi chahiye ----
        if (String.isNotBlank(qd) && String.isNotBlank(sq)) {
            Set<String> validSubs = subByQuery.get(qd);
            if (validSubs == null || !validSubs.contains(sq)) {
                sq = null; // invalid combo, discard sub-query
            }
        } else {
            sq = null;
        }

        // ---- Final fallback: kuch valid na mila to No Information ----
        if (String.isBlank(qd)) {
            if (validQueries.contains('No Information')) {
                qd = 'No Information';
                // No Information ke andar wali sub-query le lo agar hai
                Set<String> niSubs = subByQuery.get('No Information');
                if (niSubs != null && niSubs.contains('No Information')) {
                    sq = 'No Information';
                } else if (niSubs != null && !niSubs.isEmpty()) {
                    sq = new List<String>(niSubs)[0];
                }
            }
        }

        // Current case values load karo (null-check ke liye)
        Case c = [
            SELECT Id, Test_Field_Query_Description__c, Test_Field_Sub_Query_Description__c
            FROM Case WHERE Id = :caseId LIMIT 1
        ];

        Case upd = new Case(Id = caseId);
        Boolean changed = false;

        // Query - sirf tab jab abhi null
        if (String.isBlank(c.Test_Field_Query_Description__c) && String.isNotBlank(qd)) {
            upd.Test_Field_Query_Description__c = qd;
            changed = true;
        }

        // Sub Query - sirf tab jab abhi null
        if (String.isBlank(c.Test_Field_Sub_Query_Description__c) && String.isNotBlank(sq)) {
            upd.Test_Field_Sub_Query_Description__c = sq;
            changed = true;
        }

        // Summary - hamesha (incremental)
        if (String.isNotBlank(summary)) {
            upd.TEST_Field_Email_Summary__c = summary.left(32000);
            changed = true;
        }

        if (changed) {
            try { update upd; }
            catch (Exception e) { System.debug('Case update failed: ' + e.getMessage()); }
        }
    }

    // ---------- HELPERS ----------
    private String extract(String text, String label) {
        for (String line : text.split('\n')) {
            String t = line.trim();
            if (t.toLowerCase().startsWith(label.toLowerCase())) {
                return t.substring(label.length()).trim();
            }
        }
        return null;
    }
    private String extractSummary(String text) {
        Integer idx = text.toLowerCase().indexOf('summary:');
        if (idx == -1) return null;
        return text.substring(idx + 'summary:'.length()).trim();
    }

    private Map<String, Set<String>> getDependencyMap(String ctrlApi, String depApi) {
        Map<String, Set<String>> result = new Map<String, Set<String>>();
        Map<String, Schema.SObjectField> fields = Case.SObjectType.getDescribe().fields.getMap();
        if (!fields.containsKey(ctrlApi.toLowerCase()) || !fields.containsKey(depApi.toLowerCase()))
            return result;
        Schema.DescribeFieldResult ctrl = fields.get(ctrlApi.toLowerCase()).getDescribe();
        Schema.DescribeFieldResult dep  = fields.get(depApi.toLowerCase()).getDescribe();
        List<String> cv = new List<String>();
        for (Schema.PicklistEntry pe : ctrl.getPicklistValues()) { cv.add(pe.getValue()); result.put(pe.getValue(), new Set<String>()); }
        for (Schema.PicklistEntry pe : dep.getPicklistValues()) {
            Map<String, Object> m = (Map<String, Object>) JSON.deserializeUntyped(JSON.serialize(pe));
            Object vf = m.get('validFor'); if (vf == null) continue;
            String hex = EncodingUtil.convertToHex(EncodingUtil.base64Decode(String.valueOf(vf)));
            for (Integer i = 0; i < cv.size(); i++) {
                Integer bi = i/8; Integer bit = 7 - Math.mod(i,8);
                if (bi*2+2 <= hex.length()) {
                    Integer b = hexByteToInt(hex.substring(bi*2, bi*2+2));
                    if ((b & (1 << bit)) != 0) result.get(cv[i]).add(pe.getValue());
                }
            }
        }
        return result;
    }
    private Integer hexByteToInt(String h2) {
        String d='0123456789abcdef'; String h=h2.toLowerCase();
        return (d.indexOf(h.substring(0,1))*16)+d.indexOf(h.substring(1,2));
    }
}
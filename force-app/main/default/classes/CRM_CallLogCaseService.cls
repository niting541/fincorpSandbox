/**
 * Call-tag parsing helpers for tests and callers. Case inserts use CRM_CallLogTriggerHandler
 * (one Case per distinct IVR request type in the tag; Call Log Case__c = first type in tag order).
 */
public without sharing class CRM_CallLogCaseService {
    /**
     * Parses trailing year / year-range from Call Tag.
     * Supports: last segment "2025 To 2026" / "2023-2026" / "2023,2026" (single token);
     * or two trailing tokens "... ,2023 , 2026"; or a single trailing "2025".
     */
    @TestVisible
    static YearRange parseYearRangeFromCallTag(String callTag) {
        YearRange yr = new YearRange();
        if (String.isBlank(callTag)) {
            return yr;
        }
        List<String> parts = splitCsv(callTag);
        if (parts.isEmpty()) {
            return yr;
        }
        Integer n = parts.size();
        String penultimate = n >= 2 ? parts[n - 2] : null;
        String last = parts[n - 1];
        if (isFourDigitYearToken(penultimate) && isFourDigitYearToken(last)) {
            yr.startYear = Integer.valueOf(penultimate);
            yr.endYear = Integer.valueOf(last);
            yr.trailingTokensToExclude = 2;
            return yr;
        }
        if (String.isBlank(last)) {
            return yr;
        }

        Matcher rangeMatcher = Pattern.compile('(?i)^(\\d{4})\\s*(?:to|,|\\-)\\s*(\\d{4})$').matcher(last);
        if (rangeMatcher.matches()) {
            yr.startYear = Integer.valueOf(rangeMatcher.group(1));
            yr.endYear = Integer.valueOf(rangeMatcher.group(2));
            yr.trailingTokensToExclude = 1;
            return yr;
        }

        Matcher singleYear = Pattern.compile('^(\\d{4})$').matcher(last);
        if (singleYear.matches()) {
            yr.startYear = Integer.valueOf(singleYear.group(1));
            yr.endYear = yr.startYear;
            yr.trailingTokensToExclude = 1;
            return yr;
        }

        return yr;
    }

    private static Boolean isFourDigitYearToken(String s) {
        return !String.isBlank(s) && Pattern.compile('^\\d{4}$').matcher(s.trim()).matches();
    }

    @TestVisible
    static List<String> splitCsv(String raw) {
        List<String> out = new List<String>();
        if (String.isBlank(raw)) {
            return out;
        }
        for (String p : raw.split(',')) {
            if (!String.isBlank(p)) {
                out.add(p.trim());
            }
        }
        return out;
    }

    /**
     * Returns template keys (FINAL_..., STATEMENT_..., etc.) matched from comma-separated tag segments.
     */
    @TestVisible
    static Set<String> resolveMatchedTemplates(String callTag, YearRange yr) {
        Set<String> matched = new Set<String>();
        List<String> parts = splitCsv(callTag);
        if (parts.isEmpty()) {
            return matched;
        }
        if (yr != null && yr.trailingTokensToExclude > 0) {
            for (Integer i = 0; i < yr.trailingTokensToExclude && !parts.isEmpty(); i++) {
                parts.remove(parts.size() - 1);
            }
        }
        for (String segment : parts) {
            String key = matchSegmentToTemplateKey(segment);
            if (key != null) {
                matched.add(key);
            }
        }
        return matched;
    }

    private static String matchSegmentToTemplateKey(String segment) {
        if (String.isBlank(segment)) {
            return null;
        }
        String s = segment.toLowerCase();
        if (s.contains('final interest certificate')) {
            return 'FINAL_INTEREST_CERTIFICATE';
        }
        if (s.contains('provisional') && (s.contains('certificate') || s.contains('interest'))) {
            return 'PROVISIONAL_INTEREST_CERTIFICATE';
        }
        if (s.contains('repayment schedule')) {
            return 'REPAYMENT_SCHEDULE';
        }
        if (s.contains('account statement') || s.contains('statement of account')) {
            return 'STATEMENT_OF_ACCOUNT';
        }
        return null;
    }

    public static void createCasesFromCallLogs(List<tdc_360CTI__Call_Log__c> newRows) {
        CRM_CallLogTriggerHandler.processCallLogsForCases(newRows);
    }

    public class YearRange {
        public Integer startYear;
        public Integer endYear;
        /** Number of trailing CSV tokens that were only year metadata (1 or 2). */
        public Integer trailingTokensToExclude = 0;
    }
}
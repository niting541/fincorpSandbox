public with sharing class CRM_TopSubQueryController {

    @AuraEnabled(cacheable=true)
    public static Map<String, List<String>> getFilterOptions() {
        Map<String, List<String>> options = new Map<String, List<String>>();

        Set<String> origins = new Set<String>();
        Set<String> sources = new Set<String>();
        Set<String> queryDescs = new Set<String>();

        // Origin, Source, QueryDesc - Case se nikalo
        List<Case> cases = [
            SELECT Origin, CRM_Source__c, CRM_Query_Descriptions__c
            FROM Case
            WHERE CRM_Query_Type__c = 'Complaint'
            AND Status = 'Closed'
            AND RecordType.Name != 'Corporate'
            AND RecordType.Name != 'Corporate Not Logged'
            AND CRM_Query_Descriptions__c != 'Document Related'
            AND CRM_Query_Descriptions__c != 'Corp -Document Generation'
            AND CRM_Product_Name__c != null
            AND CRM_Action_Status__c = 'Accept Case'
            LIMIT 50000
        ];

        for (Case c : cases) {
            if (String.isNotBlank(c.Origin)) origins.add(c.Origin);
            if (String.isNotBlank(c.CRM_Source__c)) sources.add(c.CRM_Source__c);
            if (String.isNotBlank(c.CRM_Query_Descriptions__c)) queryDescs.add(c.CRM_Query_Descriptions__c);
        }

        // Product - MDT se nikalo (sirf Retail = true)
        List<String> productList = new List<String>();
        for (CRM_Loan_Product_Mapping__mdt mdt : [
            SELECT DeveloperName
            FROM CRM_Loan_Product_Mapping__mdt
            WHERE CRM_Is_Retail__c = true
            ORDER BY DeveloperName ASC
        ]) {
            productList.add(mdt.DeveloperName);
        }

        List<String> originList = new List<String>(origins);
        List<String> sourceList = new List<String>(sources);
        List<String> queryDescList = new List<String>(queryDescs);

        originList.sort();
        sourceList.sort();
        queryDescList.sort();

        options.put('origins', originList);
        options.put('sources', sourceList);
        options.put('queryDescs', queryDescList);
        options.put('products', productList);

        return options;
    }

    @AuraEnabled(cacheable=true)
    public static List<Map<String, Object>> getTopSubQueries(
        String origin,
        String crmSource,
        String createdDateStart,
        String createdDateEnd,
        String crmQueryDescriptions,
        String crmProductName
    ) {
        String query = 'SELECT CRM_Product_Name__c, CRM_Query_Descriptions__c FROM Case'
            + ' WHERE CRM_Query_Type__c = \'Complaint\''
            + ' AND Status = \'Closed\''
            + ' AND RecordType.Name != \'Corporate\''
            + ' AND RecordType.Name != \'Corporate Not Logged\''
            + ' AND CRM_Query_Descriptions__c != \'Document Related\''
            + ' AND CRM_Query_Descriptions__c != \'Corp -Document Generation\''
            + ' AND CRM_Product_Name__c != null'
            + ' AND CRM_Action_Status__c = \'Accept Case\'';

        if (String.isNotBlank(origin)) {
            query += ' AND Origin = \'' + String.escapeSingleQuotes(origin) + '\'';
        }
        if (String.isNotBlank(crmSource)) {
            query += ' AND CRM_Source__c = \'' + String.escapeSingleQuotes(crmSource) + '\'';
        }
        if (String.isNotBlank(createdDateStart)) {
            query += ' AND CreatedDate >= ' + createdDateStart + 'T00:00:00Z';
        }
        if (String.isNotBlank(createdDateEnd)) {
            query += ' AND CreatedDate <= ' + createdDateEnd + 'T23:59:59Z';
        }
        if (String.isNotBlank(crmQueryDescriptions)
            && crmQueryDescriptions != 'Document Related'
            && crmQueryDescriptions != 'Corp -Document Generation') {
            query += ' AND CRM_Query_Descriptions__c = \'' + String.escapeSingleQuotes(crmQueryDescriptions) + '\'';
        }
        if (String.isNotBlank(crmProductName)) {
            query += ' AND CRM_Product_Name__c = \'' + String.escapeSingleQuotes(crmProductName) + '\'';
        }

        List<Case> cases = Database.query(query);

        Map<String, Map<String, Integer>> productSubQueryMap = new Map<String, Map<String, Integer>>();

        for (Case c : cases) {
            String product = c.CRM_Product_Name__c;
            String subQuery = c.CRM_Query_Descriptions__c;
            if (String.isBlank(subQuery)) continue;
            if (!productSubQueryMap.containsKey(product)) {
                productSubQueryMap.put(product, new Map<String, Integer>());
            }
            Map<String, Integer> sqMap = productSubQueryMap.get(product);
            Integer currentCount = sqMap.containsKey(subQuery) ? sqMap.get(subQuery) : 0;
            sqMap.put(subQuery, currentCount + 1);
        }

        List<Map<String, Object>> result = new List<Map<String, Object>>();

        for (String product : productSubQueryMap.keySet()) {
            Map<String, Integer> sqMap = productSubQueryMap.get(product);
            String topSubQuery = '';
            Integer maxCount = 0;
            for (String sq : sqMap.keySet()) {
                if (sqMap.get(sq) > maxCount) {
                    maxCount = sqMap.get(sq);
                    topSubQuery = sq;
                }
            }
            Map<String, Object> row = new Map<String, Object>();
            row.put('product', product);
            row.put('topSubQuery', topSubQuery);
            row.put('caseCount', maxCount);
            result.add(row);
        }

        for (Integer i = 0; i < result.size() - 1; i++) {
            for (Integer j = 0; j < result.size() - i - 1; j++) {
                Integer countA = (Integer) result[j].get('caseCount');
                Integer countB = (Integer) result[j + 1].get('caseCount');
                if (countA < countB) {
                    Map<String, Object> temp = result[j];
                    result[j] = result[j + 1];
                    result[j + 1] = temp;
                }
            }
        }

        return result;
    }
}
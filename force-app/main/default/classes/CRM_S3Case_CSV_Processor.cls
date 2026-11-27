public without sharing class CRM_S3Case_CSV_Processor {

    public static void processCSVFromS3() {
        System.debug('================ START processCSVFromS3 ================');
        try {
            CRM_AWS_Credential__mdt awsConfig = [
                SELECT CRM_Bucket_Name__c, CRM_Bucket_Region__c, CRM_Access_Key__c, CRM_Secret_Key__c
                FROM CRM_AWS_Credential__mdt WHERE DeveloperName = :Label.CRM_S3_UAT_Bucket LIMIT 1];

            String bucketName = awsConfig.CRM_Bucket_Name__c;
            String region     = awsConfig.CRM_Bucket_Region__c;
            String fileKey    = 'Mobikwik PL/testing sheet h - Processed_CSV_Result (6).csv';

            System.debug('Bucket Name => ' + bucketName);
            System.debug('Region => '      + region);
            System.debug('File Key => '    + fileKey);

            String signedUrl = generateSignedUrl(bucketName, region, fileKey, 'GET', 3600);
            System.debug('Generated Signed URL => ' + signedUrl);

            Http http = new Http();
            HttpRequest request = new HttpRequest();
            request.setEndpoint(signedUrl);
            request.setMethod('GET');
            request.setTimeout(120000);

            HttpResponse response = http.send(request);
            System.debug('HTTP Response Code => ' + response.getStatusCode());

            if (response.getStatusCode() != 200) {
                System.debug('FILE FETCH FAILED => ' + response.getBody());
                return;
            }

            System.debug('FILE FETCH SUCCESS');
            processCSV(response.getBodyAsBlob().toString(), bucketName, region, fileKey);

        } catch (Exception ex) {
            System.debug('MAIN METHOD EXCEPTION => ' + ex.getMessage());
        }
        System.debug('================ END processCSVFromS3 ================');
    }

    public static String generateSignedUrl(
        String bucketName, String region, String fileKey, String method, Integer expires) {

        CRM_AWS_Credential__mdt awsConfig = [
            SELECT CRM_Access_Key__c, CRM_Secret_Key__c
            FROM CRM_AWS_Credential__mdt
            WHERE DeveloperName = :Label.CRM_S3_UAT_Bucket LIMIT 1];

        String accessKey = awsConfig.CRM_Access_Key__c;
        String secretKey = awsConfig.CRM_Secret_Key__c;

        Datetime currentDateTime = Datetime.now();
        String dateStamp = currentDateTime.formatGmt('yyyyMMdd');
        String amzDate   = currentDateTime.formatGmt('yyyyMMdd\'T\'HHmmss\'Z\'');
        String service   = 's3';

        String credentialScope = dateStamp + '/' + region + '/' + service + '/aws4_request';
        String credential      = accessKey + '/' + credentialScope;
        String host            = bucketName + '.s3.' + region + '.amazonaws.com';

        String canonicalUri = '/' + fileKey
            .replace(' ', '%20')
            .replace('(', '%28')
            .replace(')', '%29');

        String signedHeaders        = 'host';
        String canonicalQueryString =
            'X-Amz-Algorithm=AWS4-HMAC-SHA256' +
            '&X-Amz-Credential=' + EncodingUtil.urlEncode(credential, 'UTF-8') +
            '&X-Amz-Date='       + amzDate +
            '&X-Amz-Expires='    + String.valueOf(expires) +
            '&X-Amz-SignedHeaders=' + signedHeaders;

        String canonicalHeaders = 'host:' + host + '\n';
        String payloadHash      = 'UNSIGNED-PAYLOAD';
        String canonicalRequest =
            method + '\n' + canonicalUri + '\n' + canonicalQueryString + '\n' +
            canonicalHeaders + '\n' + signedHeaders + '\n' + payloadHash;

        String stringToSign =
            'AWS4-HMAC-SHA256' + '\n' + amzDate + '\n' + credentialScope + '\n' +
            EncodingUtil.convertToHex(Crypto.generateDigest('SHA-256', Blob.valueOf(canonicalRequest)));

        Blob dateKey       = Crypto.generateMac('HmacSHA256', Blob.valueOf(dateStamp),     Blob.valueOf('AWS4' + secretKey));
        Blob regionKey     = Crypto.generateMac('HmacSHA256', Blob.valueOf(region),         dateKey);
        Blob serviceKey    = Crypto.generateMac('HmacSHA256', Blob.valueOf(service),        regionKey);
        Blob signingKey    = Crypto.generateMac('HmacSHA256', Blob.valueOf('aws4_request'), serviceKey);
        Blob signatureBlob = Crypto.generateMac('HmacSHA256', Blob.valueOf(stringToSign),   signingKey);

        return 'https://' + host + canonicalUri + '?' + canonicalQueryString +
               '&X-Amz-Signature=' + EncodingUtil.convertToHex(signatureBlob);
    }

    // PUT ke liye alag signedUrl
    public static String generateSignedUrlForPut(
        String bucketName, String region, String fileKey,
        String accessKey, String secretKey, Blob fileBody) {

        Datetime currentDateTime = Datetime.now();
        String dateStamp = currentDateTime.formatGmt('yyyyMMdd');
        String amzDate   = currentDateTime.formatGmt('yyyyMMdd\'T\'HHmmss\'Z\'');
        String service   = 's3';

        String credentialScope = dateStamp + '/' + region + '/' + service + '/aws4_request';
        String credential      = accessKey + '/' + credentialScope;
        String host            = bucketName + '.s3.' + region + '.amazonaws.com';

        String canonicalUri = '/' + fileKey
            .replace(' ', '%20')
            .replace('(', '%28')
            .replace(')', '%29');

        String signedHeaders        = 'host';
        String canonicalQueryString =
            'X-Amz-Algorithm=AWS4-HMAC-SHA256' +
            '&X-Amz-Credential=' + EncodingUtil.urlEncode(credential, 'UTF-8') +
            '&X-Amz-Date='       + amzDate +
            '&X-Amz-Expires=3600' +
            '&X-Amz-SignedHeaders=' + signedHeaders;

        String canonicalHeaders = 'host:' + host + '\n';
        String payloadHash      = 'UNSIGNED-PAYLOAD';
        String canonicalRequest =
            'PUT' + '\n' + canonicalUri + '\n' + canonicalQueryString + '\n' +
            canonicalHeaders + '\n' + signedHeaders + '\n' + payloadHash;

        String stringToSign =
            'AWS4-HMAC-SHA256' + '\n' + amzDate + '\n' + credentialScope + '\n' +
            EncodingUtil.convertToHex(Crypto.generateDigest('SHA-256', Blob.valueOf(canonicalRequest)));

        Blob dateKey       = Crypto.generateMac('HmacSHA256', Blob.valueOf(dateStamp),     Blob.valueOf('AWS4' + secretKey));
        Blob regionKey     = Crypto.generateMac('HmacSHA256', Blob.valueOf(region),         dateKey);
        Blob serviceKey    = Crypto.generateMac('HmacSHA256', Blob.valueOf(service),        regionKey);
        Blob signingKey    = Crypto.generateMac('HmacSHA256', Blob.valueOf('aws4_request'), serviceKey);
        Blob signatureBlob = Crypto.generateMac('HmacSHA256', Blob.valueOf(stringToSign),   signingKey);

        return 'https://' + host + canonicalUri + '?' + canonicalQueryString +
               '&X-Amz-Signature=' + EncodingUtil.convertToHex(signatureBlob);
    }

    public static void processCSV(String csvBody, String bucketName, String region, String originalFileKey) {
        System.debug('================ START processCSV ================');

        if (String.isBlank(csvBody)) { System.debug('CSV EMPTY'); return; }

        List<String> csvRows = parseCSVRows(csvBody);
        System.debug('TOTAL ACTUAL ROWS => ' + csvRows.size());
        if (csvRows.size() <= 1) { System.debug('NO DATA FOUND'); return; }

        List<String> csvHeaders = parseCSVColumns(csvRows[0]);
        System.debug('CSV Headers => ' + csvHeaders);

        // ✅ Queue Name => Id map — ek baar SOQL, loop ke bahar
        Map<String, Id> queueNameToIdMap = new Map<String, Id>();
        for (Group g : [SELECT Id, Name FROM Group WHERE Type = 'Queue']) {
            queueNameToIdMap.put(g.Name.trim().toLowerCase(), g.Id);
        }
        System.debug('Queue Map => ' + queueNameToIdMap);

        // ✅ STEP 1 — Header mein Integration_App_Id ka column index dhundo
        Integer integrationAppIdColIndex = -1;
        for (Integer h = 0; h < csvHeaders.size(); h++) {
            if (csvHeaders[h].trim().toLowerCase() == 'crm_integration_app_id__c') {
                integrationAppIdColIndex = h;
                break;
            }
        }
        System.debug('Integration_App_Id Column Index => ' + integrationAppIdColIndex);

        // ✅ STEP 2 — Saari rows se Integration_App_Id values collect karo (non-blank only)
        Set<String> allAppIds = new Set<String>();
        if (integrationAppIdColIndex >= 0) {
            for (Integer rowIndex = 1; rowIndex < csvRows.size(); rowIndex++) {
                String row = csvRows[rowIndex];
                if (String.isBlank(row)) { continue; }
                List<String> cols = parseCSVColumns(row);
                if (integrationAppIdColIndex < cols.size()) {
                    String appIdVal = cols[integrationAppIdColIndex].trim();
                    if (!String.isBlank(appIdVal)) {
                        allAppIds.add(appIdVal);
                    }
                }
            }
        }
        System.debug('All App Ids collected from CSV => ' + allAppIds);

        // ✅ STEP 3 — Ek hi bulk SOQL — governor limit safe
        //    CRM_LAN_Loan_Account_No__c ko map key banao taaki row loop mein seedha nikaal sakein
        Map<String, Opportunity> appIdToOppMap = new Map<String, Opportunity>();
        if (!allAppIds.isEmpty()) {
            for (Opportunity opp : [
                SELECT Id, AccountId, CRM_LAN_Loan_Account_No__c
                FROM Opportunity
                WHERE CRM_LAN_Loan_Account_No__c IN :allAppIds
            ]) {
                appIdToOppMap.put(opp.CRM_LAN_Loan_Account_No__c, opp);
            }
        }
        System.debug('Opportunity Map size => ' + appIdToOppMap.size());

        Map<String, Schema.SObjectField> caseFieldMap = Schema.SObjectType.Case.fields.getMap();
        Map<String, String> labelToApiMap = new Map<String, String>();
        for (String fieldApiName : caseFieldMap.keySet()) {
            Schema.DescribeFieldResult fd = caseFieldMap.get(fieldApiName).getDescribe();
            labelToApiMap.put(fd.getLabel().trim().toLowerCase(), fieldApiName);
            labelToApiMap.put(fieldApiName.toLowerCase(), fieldApiName);
        }
        System.debug('labelToApiMap built');

        Map<String, String> rowIndexToProcessedRow = new Map<String, String>();
        List<SObject>       recordsForInsert       = new List<SObject>();
        List<String>        insertRowIndexes        = new List<String>();

        for (Integer rowIndex = 1; rowIndex < csvRows.size(); rowIndex++) {

            String currentRow = csvRows[rowIndex];
            if (String.isBlank(currentRow)) { continue; }

            System.debug('Processing Row => ' + rowIndex);

            List<String> rowColumns = parseCSVColumns(currentRow);
            Map<String, String> rowData = new Map<String, String>();
            for (Integer i = 0; i < csvHeaders.size(); i++) {
                rowData.put(
                    csvHeaders[i].trim(),
                    (i < rowColumns.size()) ? rowColumns[i].trim() : ''
                );
            }

            try {
                Case caseRecord = new Case();

                // ✅ STEP 4 — Is row ka Integration_App_Id nikalo
                //    Value ho to map se Opportunity dhundo aur Case pe CRM_App_Id__c + AccountId tag karo
                String rowAppId = '';
                if (integrationAppIdColIndex >= 0 && integrationAppIdColIndex < rowColumns.size()) {
                    rowAppId = rowColumns[integrationAppIdColIndex].trim();
                }

                if (!String.isBlank(rowAppId)) {
                    if (appIdToOppMap.containsKey(rowAppId)) {
                        Opportunity matchedOpp = appIdToOppMap.get(rowAppId);
                        caseRecord.put('CRM_App_Id__c', matchedOpp.Id);        // Opportunity lookup
                        caseRecord.put('AccountId',     matchedOpp.AccountId);  // Account lookup
                        System.debug('Opp Matched => AppId: ' + rowAppId
                            + ' | OppId: '     + matchedOpp.Id
                            + ' | AccountId: ' + matchedOpp.AccountId);
                    } else {
                        System.debug('Opp NOT Found for AppId => ' + rowAppId);
                    }
                } else {
                    System.debug('Integration_App_Id is blank for Row => ' + rowIndex);
                }

                for (String csvColumn : rowData.keySet()) {
                    String csvValue = rowData.get(csvColumn);
                    if (String.isBlank(csvValue)) { continue; }

                    // Integration_App_Id ko normal field mapping se skip karo — upar handle ho gaya
                    if (csvColumn.trim().toLowerCase() == 'crm_integration_app_id__c') {
                        System.debug('Skipping Integration_App_Id column — already handled');
                        continue;
                    }

                    String normalizedColumn = csvColumn.trim().toLowerCase();
                    String matchedField     = null;

                    if (labelToApiMap.containsKey(normalizedColumn)) {
                        matchedField = labelToApiMap.get(normalizedColumn);
                        System.debug('Exact Match => ' + csvColumn + ' => ' + matchedField);
                    }

                    if (matchedField == null) {
                        for (String key : labelToApiMap.keySet()) {
                            if (key.contains(normalizedColumn) || normalizedColumn.contains(key)) {
                                matchedField = labelToApiMap.get(key);
                                System.debug('Partial Match => ' + csvColumn + ' => ' + matchedField);
                                break;
                            }
                        }
                    }

                    if (matchedField == null) {
                        System.debug('No Match => ' + csvColumn);
                        continue;
                    }

                    try {
                        Schema.DescribeFieldResult fd = caseFieldMap.get(matchedField).getDescribe();

                        if (!fd.isCreateable()) {
                            System.debug('Skipping Non Editable => ' + matchedField);
                            continue;
                        }

                        // ✅ OwnerId — Queue Name se ID assign karo
                        if (matchedField.toLowerCase() == 'ownerid') {
                            String queueName = csvValue.trim().toLowerCase();
                            if (queueNameToIdMap.containsKey(queueName)) {
                                caseRecord.put('OwnerId', queueNameToIdMap.get(queueName));
                                System.debug('Queue Matched => ' + csvValue + ' => ' + queueNameToIdMap.get(queueName));
                            } else {
                                System.debug('Queue NOT Found in Map => ' + csvValue);
                            }
                            continue;
                        }

                        if (matchedField.toLowerCase() == 'recordtypeid') {
                            caseRecord.put('RecordTypeId', csvValue.trim());
                            continue;
                        }

                        Schema.DisplayType fieldType = fd.getType();
                        Object finalValue = csvValue;

                        System.debug('Mapping => ' + matchedField + ' | Type => ' + fieldType + ' | Value => ' + csvValue);

                        if (fieldType == Schema.DisplayType.Picklist || fieldType == Schema.DisplayType.MultiPicklist) {
                            finalValue = csvValue.trim();
                            System.debug('Picklist Assigned Directly => ' + matchedField + ' = ' + finalValue);
                        }
                        else if (fieldType == Schema.DisplayType.Date) {
                            finalValue = Date.valueOf(csvValue.trim());
                        }
                        else if (fieldType == Schema.DisplayType.DateTime) {
                            String raw     = csvValue.trim();
                            String cleaned = raw;

                            if (cleaned.contains('T') || (cleaned.contains('-') && cleaned.contains(':'))) {
                                cleaned = cleaned.replace('T', ' ').replace('Z', '');
                                if (cleaned.contains('.')) { cleaned = cleaned.substring(0, cleaned.indexOf('.')); }
                                finalValue = Datetime.valueOf(cleaned);
                            } else {
                                List<String> mp = cleaned.split(',');
                                if (mp.size() < 2) { continue; }

                                String datePart = mp[0].trim();
                                String timePart = mp[1].trim().toLowerCase();
                                List<String> dp = datePart.split('/');
                                if (dp.size() != 3) { continue; }

                                Integer day   = Integer.valueOf(dp[0]);
                                Integer month = Integer.valueOf(dp[1]);
                                Integer year  = Integer.valueOf(dp[2]);

                                Boolean isPM = timePart.contains('pm');
                                Boolean isAM = timePart.contains('am');
                                timePart = timePart.replace('am','').replace('pm','').trim();

                                List<String> tp = timePart.split(':');
                                if (tp.size() < 2) { continue; }

                                Integer hour   = Integer.valueOf(tp[0]);
                                Integer minute = Integer.valueOf(tp[1]);
                                if (isPM && hour < 12) { hour += 12; }
                                if (isAM && hour == 12) { hour = 0; }

                                finalValue = Datetime.newInstance(year, month, day, hour, minute, 0);
                            }
                            System.debug('Parsed DateTime => ' + finalValue);
                        }
                        else if (fieldType == Schema.DisplayType.Boolean) {
                            finalValue = (csvValue.trim().toLowerCase() == 'true');
                        }
                        else if (
                            fieldType == Schema.DisplayType.Currency ||
                            fieldType == Schema.DisplayType.Double   ||
                            fieldType == Schema.DisplayType.Percent) {
                            finalValue = Decimal.valueOf(csvValue.trim());
                        }
                        else if (fieldType == Schema.DisplayType.Integer) {
                            finalValue = Integer.valueOf(csvValue.trim());
                        }

                        caseRecord.put(matchedField, finalValue);
                        System.debug('Mapped => ' + matchedField + ' = ' + finalValue);

                    } catch (Exception ex) {
                        System.debug('Mapping Failed => ' + matchedField + ' | ' + ex.getMessage());
                    }
                }

                recordsForInsert.add(caseRecord);
                insertRowIndexes.add(String.valueOf(rowIndex));
                System.debug('Row ' + rowIndex + ' queued for insert');

            } catch (Exception ex) {
                System.debug('ROW EXCEPTION => ' + ex.getMessage());
            }

            rowIndexToProcessedRow.put(String.valueOf(rowIndex), currentRow);
        }

        debugCaseRecords(recordsForInsert);
        System.debug('TOTAL CASES READY => ' + recordsForInsert.size());

        String processedFileKey = buildProcessedFileKey(originalFileKey);
        System.debug('Processed File Key => ' + processedFileKey);

        if (!recordsForInsert.isEmpty()) {
            System.debug('Executing Batch Insert');
            Database.executeBatch(
                new CRM_GenericInsertBatch(
                    recordsForInsert,
                    insertRowIndexes,
                    rowIndexToProcessedRow,
                    csvRows[0],
                    bucketName,
                    region,
                    processedFileKey
                ), 1
            );
        } else {
            saveProcessedCSV(csvRows[0], rowIndexToProcessedRow, bucketName, region, processedFileKey);
        }

        System.debug('================ END processCSV ================');
    }

    public static String buildProcessedFileKey(String originalFileKey) {
        String folder   = '';
        String fileName = originalFileKey;

        Integer lastSlash = originalFileKey.lastIndexOf('/');
        if (lastSlash >= 0) {
            folder   = originalFileKey.substring(0, lastSlash + 1);
            fileName = originalFileKey.substring(lastSlash + 1);
        }

        String nameWithoutExt = fileName;
        String ext            = '';
        Integer dotIdx        = fileName.lastIndexOf('.');
        if (dotIdx >= 0) {
            nameWithoutExt = fileName.substring(0, dotIdx);
            ext            = fileName.substring(dotIdx);
        }

        return folder + nameWithoutExt + '_Processed' + ext;
    }

    public static void saveProcessedCSV(String headerRow, Map<String, String> rowIndexToProcessedRow, String bucketName, String region, String processedFileKey) {
        System.debug('Saving Processed CSV to S3 => ' + processedFileKey);
    
        List<String> finalRows = new List<String>();
        finalRows.add(headerRow + ',Is_Success,Failure_Reason');
    
        List<String> sortedKeys = new List<String>(rowIndexToProcessedRow.keySet());
        sortedKeys.sort();
        for (String key : sortedKeys) {
            finalRows.add(rowIndexToProcessedRow.get(key));
        }
    
        String csvContent = String.join(finalRows, '\n');
        Blob   csvBlob    = Blob.valueOf(csvContent);
    
        // ✅ S3 PUT
        CRM_AWS_Credential__mdt awsConfig = [
            SELECT CRM_Access_Key__c, CRM_Secret_Key__c
            FROM CRM_AWS_Credential__mdt
            WHERE DeveloperName = :Label.CRM_S3_UAT_Bucket LIMIT 1];
    
        String accessKey = awsConfig.CRM_Access_Key__c;
        String secretKey = awsConfig.CRM_Secret_Key__c;
    
        String putUrl = generateSignedUrlForPut(bucketName, region, processedFileKey, accessKey, secretKey, csvBlob);
        System.debug('PUT Signed URL => ' + putUrl);
    
        Http http = new Http();
        HttpRequest req = new HttpRequest();
        req.setEndpoint(putUrl);
        req.setMethod('PUT');
        req.setHeader('Content-Type', 'text/csv');
        req.setBodyAsBlob(csvBlob);
        req.setTimeout(120000);
    
        HttpResponse res = http.send(req);
        System.debug('S3 PUT Response Code => ' + res.getStatusCode());
    
        if (res.getStatusCode() == 200) {
            System.debug('CSV Uploaded to S3 Successfully => ' + processedFileKey);
        } else {
            System.debug('CSV Upload FAILED => ' + res.getBody());
        }
    
        // ✅ ContentVersion — Salesforce Files mein bhi save karo
        try {
            // File name — sirf last part (folder hata ke)
            String cvFileName = processedFileKey;
            Integer lastSlash = processedFileKey.lastIndexOf('/');
            if (lastSlash >= 0) {
                cvFileName = processedFileKey.substring(lastSlash + 1);
            }
    
            ContentVersion cv = new ContentVersion();
            cv.Title           = cvFileName;
            cv.PathOnClient    = cvFileName + '.csv';
            cv.VersionData     = csvBlob;
            cv.IsMajorVersion  = true;
            insert cv;
    
            System.debug('ContentVersion Created => Id: ' + cv.Id + ' | Title: ' + cv.Title);
        } catch (Exception cvEx) {
            System.debug('ContentVersion Creation FAILED => ' + cvEx.getMessage());
        }
    }

    public static List<String> parseCSVRows(String csvBody) {
        List<String> rows    = new List<String>();
        String currentRow    = '';
        Boolean insideQuotes = false;

        for (Integer i = 0; i < csvBody.length(); i++) {
            String ch = csvBody.substring(i, i + 1);
            if (ch == '"') { insideQuotes = !insideQuotes; }
            if (ch == '\n' && !insideQuotes) {
                if (!String.isBlank(currentRow.trim())) { rows.add(currentRow.trim()); }
                currentRow = '';
            } else if (ch != '\r') {
                currentRow += ch;
            }
        }
        if (!String.isBlank(currentRow.trim())) { rows.add(currentRow.trim()); }
        return rows;
    }

    public static List<String> parseCSVColumns(String row) {
        List<String> columns = new List<String>();
        String currentValue  = '';
        Boolean insideQuotes = false;

        for (Integer i = 0; i < row.length(); i++) {
            String ch = row.substring(i, i + 1);
            if (ch == '"') { insideQuotes = !insideQuotes; }
            else if (ch == ',' && !insideQuotes) {
                columns.add(currentValue.trim());
                currentValue = '';
            } else {
                currentValue += ch;
            }
        }
        columns.add(currentValue.trim());
        return columns;
    }

    public static void debugCaseRecords(List<SObject> recordsForInsert) {
        System.debug('================ ALL CASE RECORDS BEFORE INSERT ================');
        for (Integer idx = 0; idx < recordsForInsert.size(); idx++) {
            Case debugCase = (Case) recordsForInsert[idx];
            System.debug('---------- CASE INDEX => ' + idx + ' ----------');
            for (String fn : debugCase.getPopulatedFieldsAsMap().keySet()) {
                System.debug('FIELD => ' + fn + ' = ' + debugCase.getPopulatedFieldsAsMap().get(fn));
            }
        }
        System.debug('================ END ALL CASE DEBUG ================');
    }
}
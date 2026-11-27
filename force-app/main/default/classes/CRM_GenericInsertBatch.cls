global class CRM_GenericInsertBatch implements Database.Batchable<SObject>, Database.Stateful, Database.AllowsCallouts {

    global List<SObject>        recordsToInsert;
    global List<String>         insertRowIndexes;
    global Map<String, String>  rowIndexToProcessedRow;
    global String               headerRow;
    global Integer              currentIndex;
    global String               bucketName;
    global String               region;
    global String               processedFileKey;

    global CRM_GenericInsertBatch(
        List<SObject>       inputRecords,
        List<String>        rowIndexes,
        Map<String, String> processedRowMap,
        String              header,
        String              bucket,
        String              reg,
        String              fileKey
    ) {
        this.recordsToInsert        = inputRecords;
        this.insertRowIndexes       = rowIndexes;
        this.rowIndexToProcessedRow = processedRowMap;
        this.headerRow              = header;
        this.currentIndex           = 0;
        this.bucketName             = bucket;
        this.region                 = reg;
        this.processedFileKey       = fileKey;
    }

    global List<SObject> start(Database.BatchableContext bc) {
        return recordsToInsert;
    }

    global void execute(Database.BatchableContext bc, List<SObject> scope) {
        if (scope.isEmpty()) { return; }

        String rowIdx      = insertRowIndexes[currentIndex];
        String originalRow = rowIndexToProcessedRow.get(rowIdx);
        System.debug('Execute => currentIndex: ' + currentIndex + ' | rowIdx: ' + rowIdx);

        try {
            insert scope[0];
            System.debug('SUCCESS Row ' + rowIdx + ' => Id: ' + scope[0].Id);
            rowIndexToProcessedRow.put(rowIdx, originalRow + ',YES,""');
        } catch (Exception ex) {
            String errorMsg = ex.getMessage().replace('"', '\'');
            System.debug('FAILED Row ' + rowIdx + ' => ' + errorMsg);
            rowIndexToProcessedRow.put(rowIdx, originalRow + ',NO,"' + errorMsg + '"');

            try {
                String body = 'Batch Insert Error:\n\n';
                body += 'Row Index: ' + rowIdx + '\n';
                body += 'Error: '     + ex.getMessage() + '\n';
                body += 'Line: '      + ex.getLineNumber() + '\n\n';
                body += 'Failed Record Fields:\n';
                for (String fn : scope[0].getPopulatedFieldsAsMap().keySet()) {
                    body += fn + ' = ' + scope[0].getPopulatedFieldsAsMap().get(fn) + '\n';
                }

                Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
                mail.setToAddresses(new List<String>{ 'akashonline.sharma@gmail.com' });
                mail.setSubject('Batch Insert Failed - Row ' + rowIdx);
                mail.setPlainTextBody(body);
                Messaging.sendEmail(new List<Messaging.SingleEmailMessage>{ mail });
                System.debug('Error Email Sent for Row ' + rowIdx);
            } catch (Exception mailEx) {
                System.debug('Email Failed => ' + mailEx.getMessage());
            }
        }

        currentIndex++;
    }

    global void finish(Database.BatchableContext bc) {
        System.debug('========== BATCH COMPLETED ==========');
        CRM_S3Case_CSV_Processor.saveProcessedCSV(
            headerRow,
            rowIndexToProcessedRow,
            bucketName,
            region,
            processedFileKey
        );
    }
}
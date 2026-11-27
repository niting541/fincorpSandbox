public class CRM_ProtectedDocController {
    public String base64Data { get; set; }
    public String fileName { get; set; }

   //Document Generation Through Responce based
    public void prepareDownload() {
        try {
            Map<String, String> params = ApexPages.currentPage().getParameters();
            String loanId    = params.get(CRM_Constants.VAR_LOANID);
            String targetPage = params.get('targetPage');
            //this.fileName    = targetPage + 'Preview_Protected.pdf';
             Datetime now = Datetime.now();
            String timestamp = now.format('yyyyMMdd') + '_' + now.format('HHmmss');            
            // Clean base name (optional but safer)
            String cleanName = targetPage != null ? targetPage.replaceAll('[^a-zA-Z0-9_]', '_') : 'Preview';            
            // Final filename with timestamp
            this.fileName = cleanName + '_Protected_' + timestamp + '.pdf';

            // Get original PDF via getContentAsPDF (existing flow)
            PageReference pg = new PageReference('/apex/' + targetPage);
            pg.getParameters().putAll(params);
            Blob originalPdfBlob = Test.isRunningTest()
                ? Blob.valueOf('Test')
                : pg.getContentAsPDF();

         
            this.base64Data = protectPdf(originalPdfBlob, loanId, targetPage);

        } catch (Exception e) {
            System.debug('Download Error: ' + e.getMessage());
        }
    }

    //Document Generation through Base64
    @AuraEnabled
    public static String protectAndDownload(String base64String, Id loanId, String docFileName) {
        try {
            system.debug('hey i am here in protect and download');
            Blob originalPdfBlob = EncodingUtil.base64Decode(base64String);
            
            return protectPdf(originalPdfBlob, loanId, docFileName);

        } catch (Exception e) {
            System.debug('protectAndDownload Error: ' + e.getMessage());
            return null;
        }
    }

  
    private static String protectPdf(Blob originalPdfBlob, Id loanId, String docFileName) {
        Opportunity loanRecord = [SELECT Id, Account.Name, Account.PersonBirthdate, Account.Phone, Account.RecordType.Name FROM Opportunity WHERE Id = :loanId LIMIT 1];

        Boolean isRetail = loanRecord.Account.RecordType.Name
            .equalsIgnoreCase(CRM_Constants.VAR_RETAIL_VALUE);

        Map<String, Object> inputMap = new Map<String, Object>{
            CRM_Constants.VAR_FILEBLOB              => originalPdfBlob,
            CRM_GenerateDoC_Constants.VAR_OPPRECORD => loanRecord,
            CRM_Constants.VAR_IS_RETAIL             => isRetail,
            CRM_Constants.VAR_DOC_FILENAME          => docFileName
        };

        Blob protectedBlob = CRM_DocGenCtrl.passwordProtectCtrl(inputMap);
        System.debug('protectedBlob==>' + protectedBlob);
        System.debug('protectedBlob1==>' + EncodingUtil.base64Encode(protectedBlob));
        return protectedBlob != null
            ? EncodingUtil.base64Encode(protectedBlob)
            : null;
    }
    
    @AuraEnabled
public static String protectSOAAndDownload(Id loanId) {
    try {
        // Get latest PDF ContentVersion linked to this loan
        /*ContentVersion version = [SELECT VersionData FROM ContentVersion
            WHERE ContentDocumentId IN (SELECT ContentDocumentId FROM ContentDocumentLink WHERE LinkedEntityId = :loanId)
            AND FileExtension =: CRM_Constants.VAR_PDF
            ORDER BY CreatedDate DESC LIMIT 1];*/
         List<ContentDocumentLink> files = [SELECT Id,ContentDocumentId,ContentDocument.CreatedDate FROM ContentDocumentLink 
                                           WHERE LinkedEntityId = :loanId order by ContentDocument.CreatedDate desc];
        System.debug('files==>' + files);
        if(files.isEmpty()){
            throw new AuraHandledException('No files found.');
        }
         List<ID> fileIDs = new List<ID>();
        for (ContentDocumentLink docLink : files) {
            fileIDs.add(docLink.ContentDocumentId);
        }
        System.debug('fileIDs==>' + fileIDs);
        List<ContentVersion> version = [SELECT VersionData FROM ContentVersion WHERE ContentDocumentId IN : fileIDs AND FileExtension =: CRM_Constants.VAR_PDF
                                     order by ContentDocument.CreatedDate desc LIMIT 1];
        System.debug('version==>' + version);
        if(version.isEmpty()){
            throw new AuraHandledException('No PDF file found.');
        }
        return protectPdf(version[0].VersionData, loanId, CRM_Constants.VAR_DOC_TYPE_STATEMENTOFACCOUNT);

    } catch (Exception e) {
        System.debug('protectSOAAndDownload Error: ' + e.getMessage());
        return null;
    }
}
}
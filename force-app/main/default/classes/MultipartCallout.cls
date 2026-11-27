public class MultipartCallout {
    public static void sendMultipartRequest() {
        // Step 1: Query the ContentVersion using ContentDocumentId
        ContentVersion cv = [
            SELECT VersionData, Title, FileType
            FROM ContentVersion
            WHERE ContentDocumentId = '069C4000005s03iIAA'
            ORDER BY CreatedDate DESC
            LIMIT 1
        ];

        Blob fileBlob = cv.VersionData;
        String fileName = cv.Title;
        String fileType = cv.FileType == 'PDF' ? 'application/pdf' : 'image/jpeg';

        String boundary = '---------------------------123456789';
        String lineBreak = '\r\n';

        // Build the multipart body as a string (before and after the file)
        String preamble = '--' + boundary + lineBreak +
                          'Content-Disposition: form-data; name="file"; filename="' + fileName + '"' + lineBreak +
                          'Content-Type: ' + fileType + lineBreak + lineBreak;

        String afterFile = lineBreak;

        List<String> flags = new List<String>{
            'returnMaskingInfo',
            'checkPreMasked',
            'maskAllAadhaarNumbers',
            'flagNonAadhaarCards'
        };

        String flagBody = '';
        for (String flag : flags) {
            flagBody += '--' + boundary + lineBreak +
                        'Content-Disposition: form-data; name="' + flag + '"' + lineBreak + lineBreak +
                        'yes' + lineBreak;
        }

        String closing = '--' + boundary + '--';

        // Convert string parts to Blob
        String fullBodyString = preamble + '[BINARY_FILE]' + afterFile + flagBody + closing;
        Integer binaryStart = fullBodyString.indexOf('[BINARY_FILE]');
        Integer binaryEnd = binaryStart + '[BINARY_FILE]'.length();

        // Split the string into before and after the binary file
        Blob beforeFileBlob = Blob.valueOf(fullBodyString.substring(0, binaryStart));
        Blob afterFileBlob = Blob.valueOf(fullBodyString.substring(binaryEnd));

        // Combine all parts manually
        Blob finalBody = beforeFileBlob;
        finalBody = Blob.valueOf(beforeFileBlob.toString() + fileBlob.toString() + afterFileBlob.toString());

        // Prepare HTTP request
        HttpRequest req = new HttpRequest();
        req.setEndpoint('https://ind-ckyc.hyperverge.co/api/v1/maskAadhaar');
        req.setMethod('POST');
        req.setHeader('Content-Type', 'multipart/form-data; boundary=' + boundary);
        req.setHeader('appId', 'uhfjpc');
        req.setHeader('appKey', 'x4mdksze720f8sebl2cs');
        req.setHeader('transactionid', '123');
        req.setBodyAsBlob(finalBody);

        Http http = new Http();
        HttpResponse res = http.send(req);
        System.debug('Response Status: ' + res.getStatus());
        System.debug('Response Body: ' + res.getBody());
    }
}
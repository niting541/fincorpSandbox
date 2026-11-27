public class FileCompressor {


    public static Blob compress() {
        Compression.ZipWriter writer = new Compression.ZipWriter();
        List<id> contentDocumentIds = new List<id>();
        
        for (ContentVersion cv : [SELECT PathOnClient, Versiondata
                                   FROM ContentVersion
                                   ORDER By ContentSize desc limit 1]) 
        {
              writer.addEntry(cv.PathOnClient, cv.versiondata);
            
        }
        
        blob zipAttachment = writer.getArchive();
        
        Messaging.EmailFileAttachment efa = new Messaging.EmailFileAttachment();
        efa.setFileName('attachments.zip');
        efa.setBody(zipAttachment);
        
        List<Messaging.EmailFileAttachment> fileAttachments = new List<Messaging.EmailFileAttachment>();
        fileAttachments.add(efa);
        
        Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();
        email.setFileAttachments(fileAttachments);
        email.setToAddresses(new String[] { 'akashonline.sharma@gmail.com','prateek.sejwal@herofincorp.com','Coforge.Akash@herofincorp.biz' });
        email.setPlainTextBody('Hello, this is a test email sent from Apex!');
        Messaging.sendEmail(new Messaging.SingleEmailMessage[] { email }); 
        return null; 
    }
}
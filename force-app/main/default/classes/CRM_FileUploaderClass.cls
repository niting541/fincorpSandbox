/*
Class Name    		:	CRM_FileUploaderClass
Created By    		:	Birlasoft(Shubham)
Creation date 		:	4/11/2023
Description   		: 	Upload File 
Change details		:
*/

public with sharing class CRM_FileUploaderClass {
    
    
    public static String uploadFile(String base64, String filename, String recordId) {
        ContentVersion cv = createContentVersion(base64, filename);
        ContentDocumentLink cdl = createContentLink(cv.Id, recordId);
        if (cv == null || cdl == null) { return null; }
        return cdl.Id;
    }
    
    private static ContentVersion createContentVersion(String base64, String filename) {
        ContentVersion cv = new ContentVersion();
        cv.VersionData = EncodingUtil.base64Decode(base64);
        cv.Title = filename;
        cv.PathOnClient = filename;
        try {
            insert cv;
            return cv;
        } catch(DMLException e) {
            System.debug(e);
            return null;
        }
    }
    
    private static ContentDocumentLink createContentLink(String contentVersionId, String recordId) {
        if (contentVersionId == null || recordId == null) { return null; }
        ContentDocumentLink cdl = new ContentDocumentLink();
        cdl.ContentDocumentId = [
            SELECT ContentDocumentId 
            FROM ContentVersion 
            WHERE Id =: contentVersionId
        ].ContentDocumentId;
        cdl.LinkedEntityId = recordId;
        // ShareType is either 'V', 'C', or 'I'
        // V = Viewer, C = Collaborator, I = Inferred
        cdl.ShareType = CRM_Constants.VAR_V;
        try {
            insert cdl;
            return cdl;
        } catch(DMLException e) {
            System.debug(e);
            return null;
        }
    }
    
    // @AuraEnabled
    // public static void uploadFileEscalationDepartmental(String base64Data, String fileName, List<string> recordIds) {

    //     System.debug('base64Data');
    //     System.debug(base64Data);
    //     System.debug(fileName);
    //     System.debug(recordIds);

    //     if (String.isBlank(base64Data) || String.isBlank(fileName)) {
    //         throw new AuraHandledException('Invalid file data');
    //     }

    //     try {
    //         System.debug('Inside try');
    //         List<ContentVersion> lstCV = new List<ContentVersion>();
    //         for(Id recId: recordIds){
    //             ContentVersion cv = new ContentVersion();
    //             cv.Title = fileName;
    //             cv.PathOnClient = fileName;
    //             cv.VersionData = EncodingUtil.base64Decode(base64Data);
    //             cv.FirstPublishLocationId = recId;
    //             lstCV.add(cv);
    //         }
    //         if(!lstCV.isEmpty()){
    //             insert lstCV;
    //         }
    //         system.debug('lstCV: '+lstCV);
    //         // ContentVersion cv = new ContentVersion();
    //         // cv.Title = fileName;
    //         // cv.PathOnClient = fileName;
    //         // cv.VersionData = EncodingUtil.base64Decode(base64Data);
    //         // cv.FirstPublishLocationId = recordId;

    //         // insert cv;

    //         // return cv.Id;

    //     } catch (Exception e) {
    //         throw new AuraHandledException('Upload failed: ' + e.getMessage());
    //     }
    // }

   
//    private static Map<String, List<String>> chunkMap = new Map<String, List<String>>();

//     @AuraEnabled
//     public static String uploadChunk(Map<String, Object> params) {
//         System.debug('params: '+params);
//         String recordId = (String) params.get('recordId');
//         String fileName = (String) params.get('fileName');
//         String base64Chunk = (String) params.get('base64Chunk');
//         Boolean isLastChunk = (Boolean) params.get('isLastChunk');
//         String uploadSessionId = (String) params.get('uploadSessionId');
//         system.debug('recordId: '+recordId);
//         system.debug('fileName: '+fileName);
//         system.debug('base64Chunk: '+base64Chunk);
//         system.debug('isLastChunk: '+isLastChunk);
//         system.debug('uploadSessionId: '+uploadSessionId);

//         if (!chunkMap.containsKey(uploadSessionId)) {
//             chunkMap.put(uploadSessionId, new List<String>());
//         }

//         chunkMap.get(uploadSessionId).add(base64Chunk);
//         system.debug('chunkMap: '+chunkMap);
//         if (isLastChunk) {

//             List<String> chunks = chunkMap.get(uploadSessionId);
//             String fullBase64 = String.join(chunks, '');

//             Blob fileBody = EncodingUtil.base64Decode(fullBase64);

//             ContentVersion cv = new ContentVersion();
//             cv.Title = fileName;
//             cv.PathOnClient = fileName;
//             cv.VersionData = fileBody;

//             insert cv;

//             Id contentDocumentId = [
//                 SELECT ContentDocumentId
//                 FROM ContentVersion
//                 WHERE Id = :cv.Id
//             ].ContentDocumentId;

//             ContentDocumentLink cdl = new ContentDocumentLink();
//             cdl.ContentDocumentId = contentDocumentId;
//             cdl.LinkedEntityId = recordId;
//             cdl.ShareType = 'V';

//             insert cdl;

//             chunkMap.remove(uploadSessionId);

//             return contentDocumentId;
//         }

//         return null;
//     }

    @AuraEnabled
    public static Decimal getFileSize(Id documentId) {
        return [SELECT ContentSize FROM ContentDocument WHERE Id = :documentId LIMIT 1].ContentSize;
    }

     /*****************************************************
        * Method Name: createContentDocumentLink
        * Author     : 
        * Description: This method is used to create file Uploaded by user
        * Created Date: 14/02/2023
        * Related Component : 
        *****************************************************/
        @InvocableMethod(label = 'Create ContentDocumentLink')
        public static void createContentDocLink(CRM_FlowInputForContentDocLink[] inputs) { 
            List<ContentDocumentLink> lstCDL = new List<ContentDocumentLink>();
            for(CRM_FlowInputForContentDocLink input : inputs) {
                for(Id recId: input.recordIds){
                    ContentDocumentLink cdl = new ContentDocumentLink();
                    cdl.ContentDocumentId = input.ContentDocumentId;
                    cdl.LinkedEntityId = recId;
                    cdl.ShareType = 'V'; 
                    cdl.Visibility = 'AllUsers';
                    lstCDL.add(cdl);
                }
            }
            try {
                if(!lstCDL.isEmpty()){
                    insert lstCDL;
                }
            } catch (Exception ex) {
                CRM_Integration_Log__c intLog = new CRM_Integration_Log__c(CRM_Flow_Name__c = CRM_Constants.VAR_FILE_LINKING_ERROR,CRM_Description__c = ex.getMessage() != null && ex.getMessage().length()> 32000 ? ex.getMessage().substring(0, 31999):ex.getMessage());
                Insert intLog;
                throw new AuraHandledException('Error linking file: ' + ex.getMessage());
            }
        }

        public class CRM_FlowInputForContentDocLink {
            @InvocableVariable
            public String ContentDocumentId;
            @InvocableVariable
            public List<String> recordIds;
        }
}
public without sharing class CRM_FileUploaderService {
    @AuraEnabled
    public static void uploadFiles(List<Map<String, Object>> fileList, Id parentId, Boolean hasAadhaar) {
        if (parentId == null) {
            throw new AuraHandledException(CRM_Constants.VAR_PARENTIDMISSING);
        }
 
        List<ContentVersion> contentVersions = new List<ContentVersion>();
 
        for (Map<String, Object> file : fileList) {
            String fileName = (String) file.get(CRM_Constants.VAR_UPLOADEDFILENAME);
            String base64Data = (String) file.get(CRM_Constants.VAR_Base64Data_VALUE);
 
            if (String.isEmpty(base64Data)) {
                throw new AuraHandledException(CRM_Constants.VAR_DATAMISSERRORMSG + fileName);
            }
 
            ContentVersion cv = new ContentVersion();
            cv.Title = fileName.contains('.') ? fileName.substringBefore('.') : fileName;
            cv.PathOnClient = fileName; // must include extension like .pdf for FileType to be inferred
            cv.VersionData = EncodingUtil.base64Decode(base64Data);
            contentVersions.add(cv);
        }
 
        if (!contentVersions.isEmpty()) {
            insert contentVersions;
        }
 
        Map<Id, Id> conVerVsConDocMap = new Map<Id, Id>();
        Map<Id, Id> conVerVsConDocLinkMap = new Map<Id, Id>();
        List<ContentDocumentLink> links = new List<ContentDocumentLink>();
        List<ContentDocument> cdUpdate = new List<ContentDocument>();
        Id userId = Id.ValueOf(Label.CRM_DefaultFileOwner);
 
        // Re-query with FileType included
        List<ContentVersion> queriedContentVersions = [
            SELECT Id, FileType, Title, ContentDocumentId, PathOnClient
            FROM ContentVersion
            WHERE Id IN :contentVersions
        ];
 
        for (ContentVersion cv : queriedContentVersions) {
            links.add(new ContentDocumentLink(
                ContentDocumentId = cv.ContentDocumentId,
                LinkedEntityId = parentId,
                ShareType = CRM_Constants.VAR_V,
                Visibility = CRM_Constants.VAR_INTERNALUSERS
            ));
            cdUpdate.add(new ContentDocument(Id = cv.ContentDocumentId, OwnerId = userId));
 
            conVerVsConDocMap.put(cv.Id, cv.ContentDocumentId);
 
            if (String.valueOf(parentId).startsWith(CRM_Constants.VAR_500)) {
                conVerVsConDocLinkMap.put(cv.Id, parentId);
            }
        }
 
        handleMasking(queriedContentVersions, conVerVsConDocMap, conVerVsConDocLinkMap);
 
        if (!links.isEmpty()) {
            insert links;
        }
 
        if (!cdUpdate.isEmpty()) {
            update cdUpdate;
        }
 
        if (hasAadhaar) {
            try {
                Schema.SObjectType sObjectType = parentId.getSObjectType();
                SObject parentRecord = sObjectType.newSObject(parentId);
                parentRecord.put(CRM_Constants.VAR_CRMUPLOADEDAADHAR, true);
                update parentRecord;
            } catch (Exception ex) {
                System.debug(CRM_Constants.VAR_FAILURE + ex.getMessage());
            }
        }
    }
 
    private static void handleMasking(List<ContentVersion> newConverList, Map<Id, Id> conVerVsConDocMap, Map<Id, Id> conVerVsConDocLinkMap) {
        Integer recCount = 0;
        Boolean callFut = false;
        List<Map<String, String>> listArgMap = new List<Map<String, String>>();
 
        for (ContentVersion convers : newConverList) {
            if (!convers.Title.endsWith(CRM_Constants.VAR_MASKED) && !conVerVsConDocLinkMap.isEmpty()) {
                String fileType = convers.FileType;
 
                // Fallback if FileType is still null
                if (String.isBlank(fileType) && convers.PathOnClient != null && convers.PathOnClient.contains('.')) {
                    fileType = convers.PathOnClient.substringAfterLast('.').toUpperCase();
                }
 
                Map<String, String> argMap = new Map<String, String>{
                    CRM_Constants.VAR_FILETYPE => fileType,
                    CRM_Constants.VAR_FILENAME => convers.PathOnClient,
                    CRM_Constants.VAR_ID => String.valueOf(convers.Id),
                    CRM_Constants.VAR_TITLE => convers.Title,
                    CRM_Constants.VAR_VCASEID => String.valueOf(conVerVsConDocLinkMap.get(convers.Id)),
                    CRM_Constants.VAR_CONDOC => String.valueOf(conVerVsConDocMap.get(convers.Id))
                };
 
                if (!System.isFuture() && !System.isBatch()) {
                    listArgMap.add(argMap);
                    recCount++;
                    if (newConverList.size() > 25 && recCount == 25) {
                        callFuture(listArgMap);
                        recCount = 0;
                        listArgMap.clear();
                    } else {
                        callFut = true;
                    }
                }
            }
        }
 
        if (callFut && !listArgMap.isEmpty()) {
            callFuture(listArgMap);
        }
 
        CRM_Constants.ISCONTENTVERTRIGGEREXECUTED = false;
    }
 
    private static void callFuture(List<Map<String, String>> listParamMap) {
        System.debug('callFuture>> ' + listParamMap);
        CRM_AadharMasking.adhaarMaskIntegration(JSON.serialize(listParamMap));
    }
 
    @AuraEnabled(cacheable=true)
public static List<ContentVersion> getUploadedFiles(Id parentId) {
    return [
        SELECT Id, Title, FileType, ContentDocumentId, ContentSize, CreatedDate
        FROM ContentVersion
        WHERE ContentDocumentId IN (
            SELECT ContentDocumentId
            FROM ContentDocumentLink
            WHERE LinkedEntityId = :parentId
        )
        ORDER BY CreatedDate DESC
    ];
}
 
}
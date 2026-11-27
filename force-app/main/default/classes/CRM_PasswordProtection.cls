/*****************************************************
* Class Name: CRM_PasswordProtection
* Author     : 
* Description: This class is used to as a controller for crm_password_protection Lwc
* Created Date: 17/06/2025
* Related Component : 
* Test Class : CRM_Email_Verification_Test
*****************************************************/
public without sharing class CRM_PasswordProtection {
    
    
    
    @AuraEnabled(cacheable=false)
    public static String getRecordType(Id caseId) {
        try{
            if (caseId != null) {
                case caseRec = [SELECT Account.RecordType.Name FROM case WHERE Id = :caseId LIMIT 1];
                return caseRec.Account.RecordType.Name;
            }else{
                return null;
            }
        }
        catch(exception error){
            throw new AuraHandledException(error.getMessage()+' '+error.getLineNumber());
        }
    }
    @AuraEnabled(cacheable=true)
    public static String getDownloadUrl(Id caseId) {
        try{
            if (caseId != null) {
                Case caseRec = [SELECT CRM_Document_Download_URL__c FROM Case WHERE Id = :caseId LIMIT 1];
                return caseRec.CRM_Document_Download_URL__c;
            }else{
                return null;
            }
        }
        catch(exception error){
            throw new AuraHandledException(error.getMessage()+' '+error.getLineNumber());
        }
    }
    
    
    
    /*@AuraEnabled
public static String uploadDocuments(String recordId, List<Map<String, Object>> documents) {
System.debug('Current User Id:3->' + UserInfo.getUserName());

if (String.isBlank(recordId)) {
throw new AuraHandledException(CRM_Constants.VAR_CASIDREQUIRED);
}

if (documents == null || documents.isEmpty()) { 
throw new AuraHandledException(CRM_Constants.VAR_DOCRECEIVED);
}

try {
List<ContentVersion> contentVersions = new List<ContentVersion>();

for (Map<String, Object> doc : documents) {
String fileName = (String)doc.get(CRM_Constants.VAR_FileName_VALUE) != null ? (String)doc.get(CRM_Constants.VAR_FileName_VALUE) : '';
String base64Data = (String)doc.get(CRM_Constants.VAR_Base64Data_VALUE) != null ? (String)doc.get(CRM_Constants.VAR_Base64Data_VALUE) : '';

if (String.isBlank(fileName) || String.isBlank(base64Data)) {
throw new AuraHandledException(CRM_Constants.VAR_INVALIDDOC);
}
ContentVersion cv = new ContentVersion();
cv.Title = fileName;
cv.PathOnClient = fileName;
try {
cv.VersionData = EncodingUtil.base64Decode(base64Data);
} catch (Exception decodeEx) {
String errMsg = decodeEx.getMessage() + '::' + CRM_Constants.VAR_LINE_NO_BREAK + '::' + decodeEx.getLineNumber();
Map<String, Object> fieldsToInsertIntLog = new Map<String, Object>{
CRM_Constants.VAR_CRM_FLOW_NAME   => CRM_Constants.VAR_CIBILDOCFAILURE,
CRM_Constants.VAR_CRM_DESCRITPION   => errMsg
};
if (String.isNotBlank(recordId)) {
fieldsToInsertIntLog.put(CRM_Constants.VAR_CRM_CASE,recordId);
}
CRM_CalloutUtil.logIntegrationError(fieldsToInsertIntLog);
throw new AuraHandledException(CRM_Constants.VAR_BASE64DECOD + fileName);
}
contentVersions.add(cv);
}

insert contentVersions;


List<ContentDocumentLink> links = new List<ContentDocumentLink>();
List<ContentDocument> docListUpdate = new List<ContentDocument>();

for (ContentVersion cv : [SELECT Id, ContentDocumentId FROM ContentVersion WHERE Id IN :contentVersions]) {
links.add(new ContentDocumentLink(
LinkedEntityId = recordId,
ContentDocumentId = cv.ContentDocumentId,
ShareType = CRM_Constants.VAR_CONTENTDOC_V_SHARETYPE
));

}


CRM_ContentDocumentLinkTriggerExecution.bypassVisibilityOverride = true;
insert links;


List<Map<String, String>> requestList = new List<Map<String, String>>();
for (ContentVersion cv : [SELECT Id, Title, FileExtension, ContentDocumentId FROM ContentVersion WHERE Id IN :contentVersions]) {
Map<String, String> reqMap = new Map<String, String>();
reqMap.put('ConDoc', cv.ContentDocumentId);
reqMap.put('CaseId', recordId);
reqMap.put('Title', cv.Title);
reqMap.put('id', cv.Id);
reqMap.put('FileName', cv.Title);
reqMap.put('FileType', cv.FileExtension); // like PDF, PNG, etc.
requestList.add(reqMap);
}

// Convert to JSON and call async future method
String reqJson = JSON.serialize(requestList);
CRM_AsyncFutureHandler.adhaarMaskIntegration(reqJson);

/*Integer chunkSize = 4;
List<List<Map<String, String>>> chunks = new List<List<Map<String, String>>>();

// Prepare 2 empty chunks
for (Integer i = 0; i < requestList.size(); i++) {
Integer chunkIndex = i / chunkSize; // 0 for first 4, 1 for next 4
if (chunks.size() <= chunkIndex) {
chunks.add(new List<Map<String, String>>());
}
chunks[chunkIndex].add(requestList[i]);
}

// Now call integration for each chunk
for (List<Map<String, String>> subList : chunks) {
String reqJson = JSON.serialize(subList);
CRM_AsyncFutureHandler.adhaarMaskIntegration(reqJson);
}


Case caseToUpdate = new Case(
Id = recordId,
CRM_Email_Verifed__c = true,
Status = CRM_Constants.VAR_CASE_STATUS_WORKING,
CRM_Case_Action__c = ''
);
update caseToUpdate;


Departmental_Task__c task = [SELECT id,CRM_Status__c from Departmental_Task__c where CRM_CaseId__c =: recordId AND Name =: CRM_Constants.VAR_DOCSTATUS AND CRM_Document_Status__c =: CRM_Constants.VAR_DOCREQKYCCIR ];
task.CRM_Status__c = CRM_Constants.VAR_TASK_STATUS_COMPLETED;

update task;

return CRM_Constants.VAR_SUCCESS;
} catch (Exception e) {
String errMsg = e.getMessage() + '::' + CRM_Constants.VAR_LINE_NO_BREAK + '::' + e.getLineNumber();
Map<String, Object> fieldsToInsertIntLog = new Map<String, Object>{
CRM_Constants.VAR_CRM_FLOW_NAME   => CRM_Constants.VAR_CIBILRELFAILURE,
CRM_Constants.VAR_CRM_DESCRITPION   => errMsg
};
if (String.isNotBlank(recordId)) {
fieldsToInsertIntLog.put(CRM_Constants.VAR_CRM_CASE,recordId);
}
CRM_CalloutUtil.logIntegrationError(fieldsToInsertIntLog);
throw new AuraHandledException(CRM_Constants.VAR_ERRUPLOADDOC + e.getMessage());
}
}

@AuraEnabled
public static String uploadSingleFile(String recordId, String fileName, String base64Data) {
try {
ContentVersion cv = new ContentVersion();
cv.Title = fileName;
cv.PathOnClient = fileName;
cv.VersionData = EncodingUtil.base64Decode(base64Data);
insert cv;

ContentDocumentLink cdl = new ContentDocumentLink(
LinkedEntityId = recordId,
ContentDocumentId = [SELECT ContentDocumentId FROM ContentVersion WHERE Id = :cv.Id].ContentDocumentId,
ShareType = CRM_Constants.VAR_CONTENTDOC_V_SHARETYPE
);
CRM_ContentDocumentLinkTriggerExecution.bypassVisibilityOverride = true;
insert cdl;

return cv.Id; // ✅ Return CV Id
} catch (Exception e) {
throw new AuraHandledException('Upload failed: ' + e.getMessage());
}
}

@AuraEnabled
public static String finalizeDocuments(String recordId, List<Id> cvIds) {
try {
if (cvIds == null || cvIds.isEmpty()) {
return 'No documents to finalize';
}

List<ContentVersion> uploadedDocs = [
SELECT Id, Title, FileExtension, ContentDocumentId
FROM ContentVersion
WHERE Id IN :cvIds
];

List<Map<String, String>> requestList = new List<Map<String, String>>();
for (ContentVersion cv : uploadedDocs) {
requestList.add(new Map<String, String>{
'ConDoc'   => cv.ContentDocumentId,
'CaseId'   => recordId,
'Title'    => cv.Title,
'id'       => cv.Id,
'FileName' => cv.Title,
'FileType' => cv.FileExtension
});
}

// Integration once
String reqJson = JSON.serialize(requestList);
CRM_AsyncFutureHandler.adhaarMaskIntegration(reqJson);

// Case update
Case caseToUpdate = new Case(
Id = recordId,
CRM_Email_Verifed__c = true,
Status = CRM_Constants.VAR_CASE_STATUS_WORKING,
CRM_Case_Action__c = ''
);
update caseToUpdate;

// Task update
Departmental_Task__c task = [
SELECT Id, CRM_Status__c
FROM Departmental_Task__c
WHERE CRM_CaseId__c = :recordId
AND Name = :CRM_Constants.VAR_DOCSTATUS
AND CRM_Document_Status__c = :CRM_Constants.VAR_DOCREQKYCCIR
LIMIT 1
];
task.CRM_Status__c = CRM_Constants.VAR_TASK_STATUS_COMPLETED;
update task;

return 'success';
} catch (Exception e) {
throw new AuraHandledException('Finalize failed: ' + e.getMessage());
}
}*/
    //private static Map<String, List<String>> chunkMap = new Map<String, List<String>>();
    
    @AuraEnabled
    public static String uploadFileChunk(Map<String, Object> params) {
        String recordId    = (String) params.get(CRM_Constants.VAR_REC_ID);
        try {
            String fileName      = (String) params.get(CRM_Constants.VAR_FileName_VALUE);
            String base64Chunk   = (String) params.get(CRM_Constants.VAR_BASE64_CHUNK);
            Boolean isLastChunk  = (Boolean) params.get(CRM_Constants.VAR_LAST_CHUNK);
            Boolean isFirstChunk = (Boolean) params.get('isFirstChunk');
            String contentNoteId = (String) params.get('contentNoteId');
            
            if (String.isBlank(recordId))   throw new AuraHandledException('recordId required');
            if (String.isBlank(fileName))   throw new AuraHandledException('fileName required');
            if (String.isBlank(base64Chunk)) throw new AuraHandledException('base64Chunk required');
            
            base64Chunk = base64Chunk.deleteWhitespace();
            
            base64Chunk = base64Chunk.removeEnd('=').removeEnd('=');
            
            
            
            if (isFirstChunk && !isLastChunk) {
                ContentNote cn = new ContentNote();
                cn.Title   = 'TMPUPLOAD_' + System.now().getTime() + '_' + fileName.left(50);
                cn.Content = Blob.valueOf(base64Chunk); // store padding-free base64
                insert cn;
                
                return cn.Id; // JS will store this and send back on every subsequent chunk
            }
            
            if (isFirstChunk && isLastChunk) {
                String paddedBase64 = padBase64(base64Chunk);
                return insertFinalFile(fileName, paddedBase64, recordId);
            }
            
            if (String.isBlank(contentNoteId)) {
                throw new AuraHandledException('contentNoteId is missing');
            }
            
            ContentNote existingNote = [
                SELECT Id, Content FROM ContentNote WHERE Id = :contentNoteId LIMIT 1
            ];
            
            String accumulated = existingNote.Content.toString();
            
            String updated = accumulated + base64Chunk;
            
            
            if (!isLastChunk) {
                existingNote.Content = Blob.valueOf(updated);
                update existingNote;
                return null;
            }
            
            
            String fullBase64 = padBase64(updated);
            
            
            delete existingNote;
            
            return insertFinalFile(fileName, fullBase64, recordId);
            
        } catch (Exception e) {
            String errMsg = e.getMessage() + '::' + CRM_Constants.VAR_LINE_NO_BREAK + '::' + e.getLineNumber();
            Map<String, Object> fieldsToInsertIntLog = new Map<String, Object>{
                CRM_Constants.VAR_CRM_FLOW_NAME    => CRM_Constants.VAR_CIBILRELFAILURE,
                    CRM_Constants.VAR_CRM_DESCRITPION  => errMsg
                    };
                        if (String.isNotBlank(recordId)) {
                            fieldsToInsertIntLog.put(CRM_Constants.VAR_CRM_CASE, recordId);
                        }
            CRM_CalloutUtil.logIntegrationError(fieldsToInsertIntLog);
            throw new AuraHandledException('Upload failed: ' + e.getMessage() + ':' + e.getLineNumber());
        }
    }
    
    private static String padBase64(String base64) {
        Integer mod = Math.mod(base64.length(), 4);
        if (mod == 2) return base64 + '==';
        if (mod == 3) return base64 + '=';
        return base64; 
    }
    
    // ── Insert final ContentVersion and link to Case ──
    private static String insertFinalFile(String fileName, String fullBase64, String recordId) {
        Blob finalBlob = EncodingUtil.base64Decode(fullBase64);
        System.debug('Final blob size bytes: ' + finalBlob.size());
        
        ContentVersion finalCv = new ContentVersion();
        finalCv.Title          = fileName;
        finalCv.PathOnClient   = fileName;
        finalCv.VersionData    = finalBlob;
        finalCv.IsMajorVersion = true;
        insert finalCv;
        
        Id contentDocId = [
            SELECT ContentDocumentId FROM ContentVersion WHERE Id = :finalCv.Id LIMIT 1
        ].ContentDocumentId;
        
        ContentDocumentLink cdl = new ContentDocumentLink();
        cdl.LinkedEntityId    = recordId;
        cdl.ContentDocumentId = contentDocId;
        cdl.ShareType         = CRM_Constants.VAR_CONTENTDOC_V_SHARETYPE;
        CRM_ContentDocumentLinkTriggerExecution.bypassVisibilityOverride = true;
        insert cdl;
        
        return finalCv.Id;
    }
    
    @AuraEnabled
    public static void delete_ContentNote(String contentNoteId) {
        try {
            if (String.isBlank(contentNoteId)) return;
            List<ContentDocument> docs = [
                SELECT Id FROM ContentDocument WHERE Id = :contentNoteId LIMIT 1
            ];
            if (!docs.isEmpty()) delete docs;
        } catch (Exception e) {
            System.debug('Cleanup failed: ' + e.getMessage());
        }
    }
    
    
    
    
    /**
* Finalizes after all files uploaded.
* Runs integration, updates Case + Departmental Task.
*/
    @AuraEnabled
    public static String finalizeDocuments(String recordId, List<Id> cvIds,String phoneNumber, String emailAddress) {
        try {
            if (cvIds == null || cvIds.isEmpty()) {
                return CRM_Constants.VAR_NODOC_FINALIZED;
            }
            
            // Get uploaded files
            List<ContentVersion> uploadedDocs = [
                SELECT Id, Title, FileExtension, ContentDocumentId
                FROM ContentVersion
                WHERE Id IN :cvIds
            ];
            
            // Build request list for integration
            List<Map<String, String>> requestList = new List<Map<String, String>>();
            for (ContentVersion cv : uploadedDocs) {
                requestList.add(new Map<String, String>{
                    CRM_Constants.VAR_CONDOC   => cv.ContentDocumentId,
                        CRM_Constants.VAR_VCASEID   => recordId,
                        CRM_Constants.VAR_TITLE    => cv.Title,
                        CRM_Constants.VAR_ID   => cv.Id,
                        CRM_Constants.VAR_FILENAME  => cv.Title,
                        CRM_Constants.VAR_FILETYPE  => cv.FileExtension
                        });
            }
            
            // Integration (one call for all docs)
            //String reqJson = JSON.serialize(requestList);
            //CRM_AsyncFutureHandler.adhaarMaskIntegration(reqJson);
            
            Integer chunkSize = 1;
            List<List<Map<String, String>>> chunks = new List<List<Map<String, String>>>();
            
            // Prepare 2 empty chunks
            for (Integer i = 0; i < requestList.size(); i++) {
                Integer chunkIndex = i / chunkSize; // 0 for first 4, 1 for next 4
                if (chunks.size() <= chunkIndex) {
                    chunks.add(new List<Map<String, String>>());
                }
                chunks[chunkIndex].add(requestList[i]);
            }
            
            // Now call integration for each chunk
            for (List<Map<String, String>> subList : chunks) {
                String reqJson = JSON.serialize(subList);
                CRM_AsyncFutureHandler.adhaarMaskIntegration(reqJson);
            }
            
            
            // Update Case
            
            Case caseToUpdate = new Case(
                Id = recordId,
                CRM_Email_Verifed__c = true,
                Status = CRM_Constants.VAR_CASE_STATUS_WORKING,
                CRM_Case_Action__c = ''
            );
            
            //Phone and the optional email share CRM_Tracking_Notes_Remarks__c, so build one combined
            //value rather than assigning twice, which would drop whichever was written first.
            List<String> contactNotes = new List<String>();
            if (String.isNotBlank(phoneNumber)) {
                contactNotes.add('CIC Link Phone Number - ' + phoneNumber);
            }
            if (String.isNotBlank(emailAddress)) {
                contactNotes.add('CIC Link Email - ' + emailAddress);
            }
            if (!contactNotes.isEmpty()) {
                caseToUpdate.CRM_Tracking_Notes_Remarks__c = String.join(contactNotes, '\n');
            }
            
            update caseToUpdate;
            
            List<Departmental_Task__c> taskList = [SELECT Id, CRM_Status__c FROM Departmental_Task__c
                                                   WHERE CRM_CaseId__c = :recordId
                                                   AND Name = :CRM_Constants.VAR_DOCSTATUS
                                                   AND CRM_Document_Status__c = :CRM_Constants.VAR_DOCREQKYCCIR
                                                   LIMIT 1
                                                  ];
            
            Departmental_Task__c task = taskList.isEmpty() ? null : taskList.get(0);
            
            if (task != null) {
                task.CRM_Status__c = CRM_Constants.VAR_TASK_STATUS_COMPLETED;
                update task;
            }
            
            return CRM_Constants.VAR_SUCCESS;
        } catch (Exception e) {
            String errMsg = e.getMessage() + '::' + CRM_Constants.VAR_LINE_NO_BREAK + '::' + e.getLineNumber();
            Map<String, Object> fieldsToInsertIntLog = new Map<String, Object>{
                CRM_Constants.VAR_CRM_FLOW_NAME   => CRM_Constants.VAR_CIBILDMLFAILURE,
                    CRM_Constants.VAR_CRM_DESCRITPION   => errMsg
                    };
                        if (String.isNotBlank(recordId)) {
                            fieldsToInsertIntLog.put(CRM_Constants.VAR_CRM_CASE,recordId);
                        }
            CRM_CalloutUtil.logIntegrationError(fieldsToInsertIntLog);
            throw new AuraHandledException('Finalize failed: ' + e.getMessage() + '-' + e.getLineNumber());
        }
    }
    
    @AuraEnabled(cacheable=true)
    public static Map<String, Object> evaluateCaseAccess(String recordId) {
        Map<String, Object> resultMap = new Map<String, Object>{
            CRM_Constants.VAR_ISPWDPROTECTION => false,
                CRM_Constants.VAR_ISLINKEXPIRED => false,
                CRM_Constants.VAR_SHOWUPLOADSECTION => false,
                CRM_Constants.VAR_DOCALREADYSUBMITTED => false,
                CRM_GenerateDoc_Constants.VAR_ShowNOCSection => false   // LCPS - 1001
                };
                    
                    if (String.isBlank(recordId)) {
                        throw new AuraHandledException(CRM_Constants.VAR_MISSINGRECID);
                    }
        
        Case caseRecord = [
            SELECT Id,Status, CRM_Query_Descriptions__c,CRM_Query_Type__c, CRM_Case_Action__c, CreatedDate,CRM_PDD_Information__c, CRM_Email_Verifed__c,CRM_Application_Status__c,CRM_Initiate_KYC_Date__c,CRM_Sub_Query_Descriptions__c
            FROM Case
            WHERE Id = :recordId
            LIMIT 1
        ];
        
        Datetime now = Datetime.now();
        Datetime threshold3Min = now.addMinutes(-5);
        // Datetime threshold5Days = now.addDays(Integer.valueof(label.CRM_Upload_Doc_Link_Expiry_Days));
        
        //For testing purpose
        Datetime threshold5Days = now.addMinutes(-15);
        //Datetime threshold2Days = now.addDays(Integer.valueof(label.CRM_NOC_Link_Expiry_Hours));
      //  Datetime nocExpiryThreshold = now.addDays(Integer.valueOf(System.Label.CRM_NOC_Link_Expiry_Hours));
         Datetime nocExpiryThreshold = now.addMinutes(-10);
        Datetime Pennydropthreshold2Days = now.addDays(Integer.valueof(label.CRM_PennyDropThresholdDays));
        String queryDesc = caseRecord.CRM_Query_Descriptions__c;
        String subQueryDesc = caseRecord.CRM_Sub_Query_Descriptions__c;
        if (queryDesc == CRM_Constants.VAR_QUERY_DESCRIPTION_DOCUMENTGENERATION || queryDesc == CRM_Constants.VAR_QUERY_DESCRIPTION_CORP_DOCUMENTGENERATION) {
            resultMap.put(CRM_Constants.VAR_ISPWDPROTECTION, true);
        } else if (queryDesc == CRM_Constants.VAR_QUERY_DESCRIPTION_CIBILRELATED) {
            if (caseRecord.CRM_Initiate_KYC_Date__c < threshold5Days) {
                resultMap.put(CRM_Constants.VAR_ISLINKEXPIRED, true);
            }else if (caseRecord.CRM_Email_Verifed__c) {
                resultMap.put(CRM_Constants.VAR_DOCALREADYSUBMITTED, true);
            } else {
                resultMap.put(CRM_Constants.VAR_SHOWUPLOADSECTION, true);
                
                //Surface which document types the agent actually requested so the upload page can show
                //only those. A blank or missing value means not specified, and the page shows all sections.
                //List query on purpose: a missing task must degrade to "show all", never throw.
                List<Departmental_Task__c> reqTasks = [
                    SELECT Id, CRM_Requested_Document_Types__c
                    FROM Departmental_Task__c
                    WHERE CRM_CaseId__c = :recordId
                    AND Name = :CRM_Constants.VAR_DOCSTATUS
                    AND CRM_Document_Status__c = :CRM_Constants.VAR_DOCREQKYCCIR
                    ORDER BY CreatedDate DESC
                    LIMIT 1
                ];
                if (!reqTasks.isEmpty() && String.isNotBlank(reqTasks[0].CRM_Requested_Document_Types__c)) {
                    //The stored value comes straight from the flow multi-select, whose choice values carry
                    //trailing spaces and arrive semicolon separated, so match on substrings rather than equality.
                    String raw = reqTasks[0].CRM_Requested_Document_Types__c;
                    List<String> keys = new List<String>();
                    if (raw.containsIgnoreCase('Bureau Report')) { keys.add('bureauReport'); }
                    if (raw.containsIgnoreCase('KYC Document')) { keys.add('kycDocument'); }
                    if (raw.containsIgnoreCase('Copy of PAN Card')) { keys.add('panCard'); }
                    if (raw.containsIgnoreCase('Bank Statement')) { keys.add('bankStatement'); }
                    if (!keys.isEmpty()) {
                        resultMap.put(CRM_Constants.VAR_REQUESTEDDOCTYPES, keys);
                    }
                }
            }
        }
        else if (subQueryDesc == CRM_Constants.VAR_NOC_REQUIRED) {
            
            if (caseRecord.CRM_Email_Verifed__c == false && caseRecord.CRM_Query_Type__c == CRM_Constants.VAR_QUERY_TYPE_COMPLAINT && caseRecord.Status == 'Working') {
                resultMap.put(CRM_Constants.VAR_ISLINKEXPIRED, true);
                resultMap.put(CRM_GenerateDoc_Constants.VAR_ShowNOCSection, false);
                return resultMap;
            }
            
            else if (caseRecord.CRM_Initiate_KYC_Date__c < nocExpiryThreshold ) {
                System.debug('in intiate kyc date');
               // resultMap.put(CRM_Constants.VAR_ISLINKEXPIRED, true);
                resultMap.put(CRM_GenerateDoc_Constants.VAR_ShowNOCSection, false);
            }
            else if (caseRecord.CRM_Email_Verifed__c == false  && (caseRecord.CRM_PDD_Information__c == CRM_GenerateDoc_Constants.VAR_PDD_IS_CORRECT || caseRecord.CRM_PDD_Information__c == CRM_GenerateDoc_Constants.VAR_UPDATE_PDD_RC_PRESENT)){
                System.debug('in email verified fasle and 1 &2');
                resultMap.put(CRM_Constants.VAR_ISPWDPROTECTION, true);
            }
             if(caseRecord.CRM_PDD_Information__c == 'No, Update PDD Info Later, RC Is Not Present'){
                                
                if((caseRecord.Status =='Working' ||caseRecord.Status =='Closed') && resultMap.get(CRM_Constants.VAR_ISLINKEXPIRED) == false){
                    resultMap.put(CRM_Constants.VAR_ISPWDPROTECTION, true);
                    
                }
                else if (caseRecord.CRM_Email_Verifed__c && resultMap.get(CRM_Constants.VAR_ISLINKEXPIRED) == false) {
                    resultMap.put(CRM_Constants.VAR_DOCALREADYSUBMITTED, true);
                    resultMap.put(CRM_GenerateDoc_Constants.VAR_ShowNOCSection, false);
                    resultMap.put(CRM_Constants.VAR_ISPWDPROTECTION, false);
                    return resultMap;
                }
                else if(caseRecord.Status =='Customer Pending'){
                    resultMap.put(CRM_GenerateDoc_Constants.VAR_ShowNOCSection, true);
                    resultMap.put(CRM_Constants.VAR_SUBQUERYDESC, subQueryDesc);
                }
            }
            
            return resultMap; 
        }
        
        /*   else if (queryDesc == CRM_Constants.VAR_DOC_TYPE_NOC || subQueryDesc == CRM_Constants.VAR_NOC_REQUIRED) {

if (caseRecord.CRM_Initiate_KYC_Date__c < threshold5Days) {
resultMap.put(CRM_Constants.VAR_ISLINKEXPIRED, true);
resultMap.put(CRM_GenerateDoc_Constants.VAR_ShowNOCSection, false);
}
else if(caseRecord.CRM_Email_Verifed__c) {
resultMap.put(CRM_Constants.VAR_DOCALREADYSUBMITTED, true);
resultMap.put(CRM_GenerateDoc_Constants.VAR_ShowNOCSection, false);
}
else if (caseRecord.CRM_Case_Action__c == CRM_GenerateDoc_Constants.VAR_CREATE_TASK) {
resultMap.put(CRM_Constants.VAR_ISPWDPROTECTION, true);
return resultMap;
}
else {
resultMap.put(CRM_GenerateDoc_Constants.VAR_ShowNOCSection, true);
resultMap.put(CRM_Constants.VAR_SUBQUERYDESC, subQueryDesc);
}

return resultMap; 
}*/
        
        else if (subQueryDesc == CRM_Constants.VAR_PRC_REFUND) {
            resultMap.put(CRM_Constants.VAR_SUBQUERYDESC, caseRecord.CRM_Sub_Query_Descriptions__c);
            
            if (caseRecord.CRM_Initiate_KYC_Date__c < Pennydropthreshold2Days) {
                resultMap.put(CRM_Constants.VAR_ISLINKEXPIRED, true);
                resultMap.put(CRM_Constants.VAR_SHOWBANKSECTION, false);
                return resultMap;
            } else{
                resultMap.put(CRM_Constants.VAR_SHOWBANKSECTION, true);
                if (caseRecord.CRM_Email_Verifed__c){
                    resultMap.put(CRM_Constants.VAR_DETAILSALREADYSUBMITTED, true);
                    resultMap.put(CRM_Constants.VAR_SHOWBANKSECTION, false);
                    return resultMap;
                }
            }
        }
        else if(queryDesc == CRM_Constants.VAR_QUERY_DESCRIPTION_CONTACT_DETAILS_UPDATE && subQueryDesc == CRM_Constants.VAR_RE_KYC_CHANGE_REQUEST){
            if (caseRecord.CRM_Initiate_KYC_Date__c < threshold5Days) {
                resultMap.put(CRM_Constants.VAR_ISLINKEXPIRED, true);
            }
        }
        
        return resultMap;
    }
    
    //Method Created by pavan For Penny Drop LCPS-979
    @AuraEnabled
    public static String saveBankDetails(String recordId, String bankAccNumber, String ifscCode) {
        system.debug('entered saveBankDetails');
        system.debug('entered_bankAccNumber '+bankAccNumber);
        system.debug('entered_ifscCode '+ifscCode);
        try {
            if (String.isBlank(recordId)) {
                return CRM_Constants.VAR_CASEIDMISSING;
            }
            
            Case c = [
                SELECT Id, CRM_Sub_Query_Descriptions__c,CRM_Email_Verifed__c,CRM_Bank_Account_Number__c,CRM_IFSC_Code__c,Status,CRM_Initiate_KYC_Date__c
                FROM Case 
                WHERE Id = :recordId
                LIMIT 1
            ];
            system.debug('Case c++ '+ c);
            
            if (c.CRM_Email_Verifed__c ) {
                return CRM_Constants.VAR_DETAILSSUBMITTED;
            }
            
            // Only apply logic for "Processing of Refund"
            if (c.CRM_Sub_Query_Descriptions__c == CRM_Constants.VAR_PRC_REFUND) {
                system.debug('CRM_Sub_Query_Descriptions__c_refund '+ c);
                
                Case updateCase = new Case(
                    Id = recordId,
                    CRM_Email_Verifed__c = true,
                    CRM_Bank_Account_Number__c = bankAccNumber,
                    CRM_IFSC_Code__c = ifscCode,
                    Status = CRM_Constants.VAR_CASE_STATUS_WORKING,
                    CRM_Manual_Task__c = true
                );
                update updateCase;
                system.debug('updateCaserefund '+ updateCase);
            }
            
            return CRM_Constants.VAR_SUCCESS;
        }
        catch (Exception e) {
            
            String errMsg = e.getMessage() + '::' + CRM_Constants.VAR_LINE_NO_BREAK + '::' + e.getLineNumber();
            Map<String, Object> fieldsToInsertIntLog = new Map<String, Object>{
                CRM_Constants.VAR_CRM_FLOW_NAME   => CRM_Constants.VAR_PENNYDROP,
                    CRM_Constants.VAR_CRM_DESCRITPION   => errMsg
                    };
                        if (String.isNotBlank(recordId)) {
                            fieldsToInsertIntLog.put(CRM_Constants.VAR_CRM_CASE,recordId);
                        }
            CRM_CalloutUtil.logIntegrationError(fieldsToInsertIntLog);
            
            return 'ERROR: ' + e.getMessage();
        }
    }
    @AuraEnabled(cacheable=true)
    public static Boolean isBankDetailsVerified(Id recordId) {
        Case rec = [
            SELECT CRM_Email_Verifed__c, CRM_Sub_Query_Descriptions__c 
            FROM Case
            WHERE Id = :recordId AND CRM_Sub_Query_Descriptions__c  =: CRM_Constants.VAR_PRC_REFUND
            LIMIT 1
        ];
        return rec.CRM_Email_Verifed__c;
    }
    //LCPS-979 Ended by Keerthana
    
    public class CaseInitResult {
        @AuraEnabled public String caseId;
        @AuraEnabled public Boolean isSuccess;
        @AuraEnabled public String errorMessage;
    }
    
    @AuraEnabled
    public static CaseInitResult initiateCaseForCustomer(String accId, String changeType) {
        CaseInitResult result = new CaseInitResult();
        try {
            if (accId == null || String.isBlank(changeType)) {
                result.isSuccess = false;
                result.errorMessage = CRM_Constants.VAR_ACCOUNT_CHANGETYPE_REQUIRED;
                return result;
            }
            List<Account> lstAcc = [SELECT Id, CRM_Rekyc_Change_Type__c, Phone, PersonEmail, (select id from cases where status =: CRM_Constants.VAR_CASE_STATUS_WORKING and CRM_Sub_Query_Descriptions__c =: CRM_Constants.VAR_RE_KYC)  FROM Account WHERE Id = :accId LIMIT 1];
            if(lstAcc.size() > 0){
                if(lstAcc[0].Cases.size() > 0){
                    result.isSuccess = false;
                    result.errorMessage = label.CRM_Link_Expire_Open_Case_Error;
                    return result;
                }
                Account acc = lstAcc[0];
                acc.CRM_Rekyc_Change_Type__c = changeType == CRM_Constants.VAR_CHANGE ? CRM_Constants.VAR_CHANGETYPE_CHANGE : CRM_Constants.VAR_CHANGETYPE_NO_CHANGE;
                acc.CRM_Rekyc_Change_Type_Date__c = Date.today();
                if(changeType==CRM_Constants.VAR_NO_CHANGE){
                    acc.CRM_ReKYC_Disbursal_Date__c = Date.today();
                    acc.CRM_Rekyc_Self_Declaration__c = true;
                }else{
                    acc.CRM_Rekyc_Self_Declaration__c = false;
                }
                update acc;
            }else{
                result.isSuccess = false;
                result.errorMessage = CRM_Constants.VAR_ACCOUNT_NOT_FOUND;
                return result;
            }
            
            if(changeType == CRM_Constants.VAR_CHANGE){
                List<Opportunity> oppList = [SELECT Id FROM Opportunity WHERE AccountId = :accId ORDER BY CloseDate DESC LIMIT 1];
                Id caseRecordTypeId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get(CRM_Constants.VAR_RETAIL_VALUE).getRecordTypeId();
                Case cs = new Case();
                cs.Status = CRM_Constants.VAR_CASE_STATUS_WORKING;
                cs.CRM_Query_Type__c = CRM_Constants.VAR_Case_STATUS_REQUEST;
                cs.CRM_Query_Descriptions__c = CRM_Constants.VAR_QUERY_DESCRIPTION_CONTACT_DETAILS_UPDATE;
                cs.CRM_Sub_Query_Descriptions__c = CRM_Constants.VAR_RE_KYC;
                cs.recordTypeId = caseRecordTypeId;
                cs.AccountId = accId;
                cs.CRM_Source__c = CRM_Constants.VAR_SOURCE_TYPE_CUSTOMER;
                cs.Origin = CRM_Constants.VAR_CASE_ORIGIN_WEBSITE;
                cs.CRM_Resolution_Type__c = CRM_Constants.VAR_RESOLUTION_TYPE_NONFTR;
                cs.CRM_Problem_Description__c = System.Label.CRM_Re_KYC_Auto_Case_Problem_Description;
                if(!oppList.isEmpty()){
                    cs.CRM_App_Id__c = oppList[0].Id;
                }
                
                DateTime nowDT = System.now();
                TimeZone tz = UserInfo.getTimeZone();
                if (nowDT.time() < Time.newInstance(13, 0, 0, 0)) {
                    cs.CRM_TAT_Start_Date_Time__c = DateTime.newInstance(Date.today(), Time.newInstance(0, 0, 0, 0));
                } 
                else {
                    cs.CRM_TAT_Start_Date_Time__c = DateTime.newInstance(Date.today().addDays(1), Time.newInstance(0, 0, 0, 0));
                }
                
                cs.CRM_TAT__c = CRM_Constants.VAR_TAT_NUMBER;
                cs.CRM_Action_Status__c = CRM_Constants.VAR_ACCEPT_CASE;
                cs.CRM_Call_Back_No__c = lstAcc[0].Phone;
                cs.SuppliedEmail = lstAcc[0].PersonEmail;
                Group groupObj = [SELECT Id FROM Group WHERE  DeveloperName =: System.Label.CRM_PDD_Approval_Rejected_Queue LIMIT 1];
                cs.OwnerId = groupObj.Id;
                insert cs;
                result.caseId = cs.Id;
                result.isSuccess = true;
                result.errorMessage = null;
                return result;
            }
            else{
                result.caseId = null;
                result.isSuccess = true;
                result.errorMessage = null;
                //CRM_Email_Verification.regenerateOTP(accId);//LCPS-997 OTP for Rekyc
                return result;
            }
        } catch (Exception ex) {
            result.isSuccess = false;
            result.errorMessage = ex.getMessage();
            result.caseId = null;
            return result;
        }
    }
    
    @AuraEnabled
    public static Map<String, String> getLoanData(String loanId) {
        
        Opportunity opp = [
            SELECT Id, AccountId, Account.CRM_Is_Residential_Address_Mailing__c,
            Account.CRM_Is_Office_Address_Mailing__c,
            Account.CRM_Is_Permanent_Address_Mailing__c,
            Account.CRM_Residential_Address_Line_1__c,
            Account.CRM_Residential_Address_Line_2__c,
            Account.CRM_Residential_Address_Line_3__c,
            Account.CRM_Office_Address_Line_1__c,
            Account.CRM_Office_Address_Line_2__c,
            Account.CRM_Office_Address_Line_3__c,
            Account.CRM_Permanent_Address_Line_1__c,
            Account.CRM_Permanent_Address_Line_2__c,
            Account.CRM_Permanent_Address_Line_3__c,
            Account.ShippingCity, Account.ShippingState, Account.ShippingPostalCode,
            Account.BillingCity, Account.BillingState, Account.BillingPostalCode,
            Account.PersonMailingCity, Account.PersonMailingState, Account.PersonMailingPostalCode,
            Account.RecordType.Name, CRM_LAN_Loan_Account_No__c
            FROM Opportunity
            WHERE Id = :loanId
            LIMIT 1
        ];
        Map<String, String> addressMap = new Map<String, String>();
        Datetime now = Datetime.now();
        Datetime threshold5Days = now.addDays(Integer.valueof(label.CRM_Upload_Doc_Link_Expiry_Days));
        List<Account> lstAcc = [SELECT Id, CRM_Rekyc_Change_Type__c, Phone, PersonEmail,CRM_Rekyc_Change_Type_Date__c, (select id from cases where status =: CRM_Constants.VAR_CASE_STATUS_WORKING and CRM_Sub_Query_Descriptions__c =: CRM_Constants.VAR_RE_KYC)  FROM Account WHERE Id = :opp.AccountId LIMIT 1];
        if(lstAcc.size() > 0 && (lstAcc[0].Cases.size() > 0 || lstAcc[0].CRM_Rekyc_Change_Type_Date__c != null)){
            addressMap.put(CRM_Constants.VAR_IS_LINK_EXPIRED, 'true');
            return addressMap;
        }
        
        if (opp.Account != null) {
            addressMap = CRM_DocGenCtrl.prepareAddressRequestMap(opp);
            addressMap.put(CRM_Constants.VAR_IS_LINK_EXPIRED, 'false');
            addressMap.put(CRM_Constants.VAR_ACCOUNT_ID, opp.AccountId);
            addressMap.put(CRM_Constants.VAR_LOANNO, opp.CRM_LAN_Loan_Account_No__c);
        }
        
        return addressMap;
    }
    @AuraEnabled
    public static String finalizeNocDocuments(  // LCPS - 1001 Rohit 
        Id recordId,List<Id> cvIds,Map<String, String> nocDetails) {
            try {
                if (String.isBlank(recordId)) {
                    throw new AuraHandledException(CRM_GenerateDoc_Constants.VAR_RECORD_ID_EXCEPTION);
                }
                if (cvIds == null || cvIds.isEmpty()) {
                    return CRM_Constants.VAR_NODOC_FINALIZED;
                }
                /*  Case existingCase = [SELECT Id, CRM_Query_Descriptions__c, CRM_Sub_Query_Descriptions__c,CRM_Initiate_KYC_Date__c, CRM_Email_Verifed__c FROM Case WHERE Id = :recordId LIMIT 1 ];
Datetime nocExpiryThreshold = Datetime.now().addHours(-Integer.valueOf(System.Label.CRM_NOC_Link_Expiry_Hours));

if (
existingCase.CRM_Initiate_KYC_Date__c == null ||
existingCase.CRM_Initiate_KYC_Date__c < nocExpiryThreshold
) {
throw new AuraHandledException('This link has expired. Please contact customer support.');
}

if (existingCase.CRM_Email_Verifed__c) {
throw new AuraHandledException('Details are already submitted for this link.');
}*/
                
                // 1) Get uploaded files (if later you want integration / validation)
                List<ContentVersion> uploadedDocs = [
                    SELECT Id, Title, FileExtension, ContentDocumentId
                    FROM ContentVersion
                    WHERE Id IN :cvIds
                ];
                
                // 2) Read NOC values from Map
                String vehicleRegNo = (nocDetails != null) ? nocDetails.get(CRM_GenerateDoc_Constants.VAR_VEH_NUM) : null;
                String chassisNo    = (nocDetails != null) ? nocDetails.get(CRM_GenerateDoc_Constants.VAR_CHESSIS_NUM) : null;
                String engineNo     = (nocDetails != null) ? nocDetails.get(CRM_GenerateDoc_Constants.VAR_eng_NUM) : null;
                
                // 3) Update Case
                Case caseRec  = new Case(
                    Id = recordId,
                    CRM_Email_Verifed__c = true,
                    Status = CRM_Constants.VAR_CASE_STATUS_WORKING,
                    CRM_Case_Action__c = CRM_GenerateDoc_Constants.VAR_PDDTASK,
                    CRM_Application_Status__c = 'NOC'
                    
                );
                
                
                if (String.isNotBlank(vehicleRegNo))     caseRec .CRM_Vehicle_Registration_No__c  = vehicleRegNo;
                if (String.isNotBlank(chassisNo)) caseRec .CRM_Chassis_No__c = chassisNo;
                if (String.isNotBlank(engineNo))  caseRec .CRM_Engine_No__c = engineNo;
                
                update caseRec ;
                
                
                return CRM_Constants.VAR_SUCCESS;
                
            } catch (Exception e) {
                String errMsg = e.getMessage() + '::' + CRM_Constants.VAR_LINE_NO_BREAK + '::' + e.getLineNumber();
                Map<String, Object> fieldsToInsertIntLog = new Map<String, Object>{
                    CRM_Constants.VAR_CRM_FLOW_NAME   => CRM_GenerateDoc_Constants.VAR_NEW_NOC_ERROR,
                        CRM_Constants.VAR_CRM_DESCRITPION => errMsg
                        };
                            if (String.isNotBlank(recordId)) {
                                fieldsToInsertIntLog.put(CRM_Constants.VAR_CRM_CASE, recordId);
                            }
                CRM_CalloutUtil.logIntegrationError(fieldsToInsertIntLog);
                
                throw new AuraHandledException('Finalize NOC failed: ' + e.getMessage() + '-' + e.getLineNumber());
            }
        }
    
    
    
}
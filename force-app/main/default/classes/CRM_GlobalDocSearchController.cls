/*
Class Name          :   CRM_GlobalDocSearchController
Created By          :   
Creation date       :   28/05/2026
Description         :   This Class is used to search and get Documents from S3 for Case, 
                        Departmental Tasks, and Email Messages using Case Number as input.
*/
public without sharing class CRM_GlobalDocSearchController {

    @AuraEnabled
    public static GlobalSearchResult searchDocuments(String searchInput) {
        GlobalSearchResult result = new GlobalSearchResult();
        result.caseDocuments = new List<DocumentGroup>();
        result.taskDocuments = new List<DocumentGroup>();
        result.emailDocuments = new List<DocumentGroup>();

        if (String.isBlank(searchInput)) {
            return result;
        }

        String trimmedInput = searchInput.trim();

        // Detect input type: Salesforce ID (15 or 18 chars) or Case Number
        if ((trimmedInput.length() == 15 || trimmedInput.length() == 18) && trimmedInput instanceOf Id) {
            Id recordId = Id.valueOf(trimmedInput);
            String objectType = recordId.getSObjectType().getDescribe().getName();

            if (objectType == CRM_Constants.VAR_TASK) {
                // User entered a Departmental Task ID
                return searchByTaskId(trimmedInput, result);
            } else if (objectType == CRM_Constants.VAR_EMAILMESSAGE) {
                // User entered an Email Message ID
                return searchByEmailId(trimmedInput, result);
            } else if (objectType == 'Case') {
                // User entered a Case ID directly
                return searchByCaseId(trimmedInput, result);
            } else {
                result.errorMessage = 'Invalid ID. Please enter a Case Number, Departmental Task ID, or Email Message ID.';
                return result;
            }
        } else {
            // Treat as Case Number
            return searchByCaseNumber(trimmedInput, result);
        }
    }

    private static GlobalSearchResult searchByCaseNumber(String caseNumber, GlobalSearchResult result) {
        List<Case> csList = [SELECT Id, CaseNumber, CRM_App_Id__r.crm_product_external_id__c,
                             CRM_App_Id__r.CRM_Product__c, CRM_Migration_Id__c, CRM_Old_Case_Number__c, CreatedDate
                             FROM Case
                             WHERE CaseNumber = :caseNumber LIMIT 1];

        if (csList.isEmpty()) {
            result.errorMessage = 'No Case found with Case Number: ' + caseNumber;
            return result;
        }

        return searchByCaseRecord(csList[0], result);
    }

    private static GlobalSearchResult searchByCaseId(String caseId, GlobalSearchResult result) {
        List<Case> csList = [SELECT Id, CaseNumber, CRM_App_Id__r.crm_product_external_id__c,
                             CRM_App_Id__r.CRM_Product__c, CRM_Migration_Id__c, CRM_Old_Case_Number__c, CreatedDate
                             FROM Case
                             WHERE Id = :caseId LIMIT 1];

        if (csList.isEmpty()) {
            result.errorMessage = 'No Case found with the provided ID.';
            return result;
        }

        return searchByCaseRecord(csList[0], result);
    }

    private static GlobalSearchResult searchByCaseRecord(Case caseRec, GlobalSearchResult result) {
        result.caseId = caseRec.Id;
        result.caseNumber = caseRec.CaseNumber;

        // 1. Get Case documents
        DocumentGroup caseGroup = getCaseDocuments(caseRec);
        if (caseGroup != null && !caseGroup.documents.isEmpty()) {
            result.caseDocuments.add(caseGroup);
        }

        // 2. Get Departmental Task documents
        List<Departmental_Task__c> taskList = [SELECT Id, CRM_CaseId__c, CRM_Migration_Id__c, CreatedDate, Name
                                               FROM Departmental_Task__c
                                               WHERE CRM_CaseId__c = :caseRec.Id];
        for (Departmental_Task__c task : taskList) {
            DocumentGroup taskGroup = getTaskDocuments(task, caseRec);
            if (taskGroup != null && !taskGroup.documents.isEmpty()) {
                result.taskDocuments.add(taskGroup);
            }
        }

        // 3. Get Email Message documents
        List<EmailMessage> emailList = [SELECT Id, CRM_Migration_Id__c, ParentId, CreatedDate, Subject
                                        FROM EmailMessage
                                        WHERE ParentId = :caseRec.Id];
        for (EmailMessage email : emailList) {
            DocumentGroup emailGroup = getEmailDocuments(email, caseRec);
            if (emailGroup != null && !emailGroup.documents.isEmpty()) {
                result.emailDocuments.add(emailGroup);
            }
        }

        return result;
    }

    private static GlobalSearchResult searchByTaskId(String taskId, GlobalSearchResult result) {
        List<Departmental_Task__c> taskList = [SELECT Id, CRM_CaseId__c, CRM_Migration_Id__c, CreatedDate, Name
                                               FROM Departmental_Task__c
                                               WHERE Id = :taskId LIMIT 1];

        if (taskList.isEmpty()) {
            result.errorMessage = 'No Departmental Task found with ID: ' + taskId;
            return result;
        }

        Departmental_Task__c task = taskList[0];

        // Get parent Case for bucket determination
        List<Case> csList = [SELECT Id, CaseNumber, CRM_App_Id__r.crm_product_external_id__c,
                             CRM_App_Id__r.CRM_Product__c, CRM_Migration_Id__c, CRM_Old_Case_Number__c, CreatedDate
                             FROM Case
                             WHERE Id = :task.CRM_CaseId__c LIMIT 1];

        if (csList.isEmpty()) {
            result.errorMessage = 'No parent Case found for this Departmental Task.';
            return result;
        }

        Case caseRec = csList[0];
        result.caseId = caseRec.Id;
        result.caseNumber = caseRec.CaseNumber;

        DocumentGroup taskGroup = getTaskDocuments(task, caseRec);
        if (taskGroup != null && !taskGroup.documents.isEmpty()) {
            result.taskDocuments.add(taskGroup);
        }

        return result;
    }

    private static GlobalSearchResult searchByEmailId(String emailId, GlobalSearchResult result) {
        List<EmailMessage> emailList = [SELECT Id, CRM_Migration_Id__c, ParentId, CreatedDate, Subject
                                        FROM EmailMessage
                                        WHERE Id = :emailId LIMIT 1];

        if (emailList.isEmpty()) {
            result.errorMessage = 'No Email Message found with ID: ' + emailId;
            return result;
        }

        EmailMessage email = emailList[0];

        // Get parent Case for bucket determination
        List<Case> csList = [SELECT Id, CaseNumber, CRM_App_Id__r.crm_product_external_id__c,
                             CRM_App_Id__r.CRM_Product__c, CRM_Migration_Id__c, CRM_Old_Case_Number__c, CreatedDate
                             FROM Case
                             WHERE Id = :email.ParentId LIMIT 1];

        if (csList.isEmpty()) {
            result.errorMessage = 'No parent Case found for this Email Message.';
            return result;
        }

        Case caseRec = csList[0];
        result.caseId = caseRec.Id;
        result.caseNumber = caseRec.CaseNumber;

        DocumentGroup emailGroup = getEmailDocuments(email, caseRec);
        if (emailGroup != null && !emailGroup.documents.isEmpty()) {
            result.emailDocuments.add(emailGroup);
        }

        return result;
    }

    private static DocumentGroup getCaseDocuments(Case caseRec) {
        DocumentGroup docGroup = new DocumentGroup();
        docGroup.sourceType = 'Case';
        docGroup.sourceName = caseRec.CaseNumber;
        docGroup.sourceId = caseRec.Id;
        docGroup.documents = new List<CRM_GetMaskedDocumentController.CRM_DocumentData>();
        docGroup.checkResult = false;

        String prodCode = caseRec.CRM_App_Id__r?.CRM_Product__c;
        String lanBucket = '';
        DateTime createdDateTime = caseRec.CreatedDate;

        if (!String.isBlank(caseRec.CRM_Migration_Id__c) && !String.isBlank(caseRec.CRM_Old_Case_Number__c)) {
            lanBucket = caseRec.CRM_Old_Case_Number__c;
        } else {
            lanBucket = caseRec.CaseNumber;
        }

        String configProductStr = !String.isBlank(prodCode) && CRM_ProductVsNamedCredMapping__mdt.getInstance(prodCode) != null
                                  ? CRM_ProductVsNamedCredMapping__mdt.getInstance(prodCode).CRM_NamedCredential__c
                                  : createdDateTime >= (DateTime)JSON.deserialize('"' + LABEL.CRM_Old_S3_Bucket_Sync_Date + '"', DateTime.class)
                                    ? LABEL.CRM_DefaultS3Bucket : LABEL.CRM_Default_UCL_Bucket;

        if (!String.isBlank(configProductStr)) {
            String prefix;
            if (configProductStr == LABEL.CRM_DefaultS3Bucket && String.isNotBlank(caseRec.CRM_Old_Case_Number__c) && String.isNotBlank(caseRec.CRM_Migration_Id__c)) {
                prefix = CRM_Constants.VAR_PREFIX_Cases;
            } else {
                prefix = CRM_Constants.VAR_PREFIX;
            }

            List<CRM_GetMaskedDocumentController.CRM_DocumentData> docs = fetchDocumentsFromS3(configProductStr, prefix, lanBucket);
            if (!docs.isEmpty()) {
                docGroup.documents = docs;
                docGroup.checkResult = true;
            } else {
                // Fallback to UCL bucket
                docs = fetchDocumentsFromS3(LABEL.CRM_Default_UCL_Bucket, CRM_Constants.VAR_PREFIX, caseRec.CaseNumber);
                docGroup.documents = docs;
                docGroup.checkResult = false;
            }
        }
        return docGroup;
    }

    private static DocumentGroup getTaskDocuments(Departmental_Task__c task, Case caseRec) {
        DocumentGroup docGroup = new DocumentGroup();
        docGroup.sourceType = 'Departmental Task';
        docGroup.sourceName = task.Name != null ? task.Name : task.Id;
        docGroup.sourceId = task.Id;
        docGroup.documents = new List<CRM_GetMaskedDocumentController.CRM_DocumentData>();
        docGroup.checkResult = true;

        String prodCode = caseRec.CRM_App_Id__r?.CRM_Product__c;
        DateTime createdDateTime = caseRec.CreatedDate;
        String lanBucket = task.CRM_Migration_Id__c != null ? task.CRM_Migration_Id__c : task.Id;
        String prefix = CRM_Constants.VAR_PREFIX_task;

        String configProductStr = !String.isBlank(prodCode) && CRM_ProductVsNamedCredMapping__mdt.getInstance(prodCode) != null
                                  ? CRM_ProductVsNamedCredMapping__mdt.getInstance(prodCode).CRM_NamedCredential__c
                                  : createdDateTime >= (DateTime)JSON.deserialize('"' + LABEL.CRM_Old_S3_Bucket_Sync_Date + '"', DateTime.class)
                                    ? LABEL.CRM_DefaultS3Bucket : LABEL.CRM_Default_UCL_Bucket;

        if (!String.isBlank(configProductStr)) {
            docGroup.documents = fetchDocumentsFromS3(configProductStr, prefix, lanBucket);
        }
        return docGroup;
    }

    private static DocumentGroup getEmailDocuments(EmailMessage email, Case caseRec) {
        DocumentGroup docGroup = new DocumentGroup();
        docGroup.sourceType = 'Email Message';
        docGroup.sourceName = email.Subject != null ? email.Subject : email.Id;
        docGroup.sourceId = email.Id;
        docGroup.documents = new List<CRM_GetMaskedDocumentController.CRM_DocumentData>();
        docGroup.checkResult = true;

        String prodCode = caseRec.CRM_App_Id__r?.CRM_Product__c;
        DateTime createdDateTime = caseRec.CreatedDate;
        String lanBucket = email.CRM_Migration_Id__c != null ? email.CRM_Migration_Id__c : email.Id;
        String prefix = CRM_Constants.VAR_PREFIX_email;

        String configProductStr = !String.isBlank(prodCode) && CRM_ProductVsNamedCredMapping__mdt.getInstance(prodCode) != null
                                  ? CRM_ProductVsNamedCredMapping__mdt.getInstance(prodCode).CRM_NamedCredential__c
                                  : createdDateTime >= (DateTime)JSON.deserialize('"' + LABEL.CRM_Old_S3_Bucket_Sync_Date + '"', DateTime.class)
                                    ? LABEL.CRM_DefaultS3Bucket : LABEL.CRM_Default_UCL_Bucket;

        if (!String.isBlank(configProductStr)) {
            docGroup.documents = fetchDocumentsFromS3(configProductStr, prefix, lanBucket);
        }
        return docGroup;
    }

    private static List<CRM_GetMaskedDocumentController.CRM_DocumentData> fetchDocumentsFromS3(String configProductStr, String prefix, String lanBucket) {
        List<CRM_GetMaskedDocumentController.CRM_DocumentData> docList = new List<CRM_GetMaskedDocumentController.CRM_DocumentData>();

        CRM_WebService__mdt adharMskDtl = CRM_Utility.getWebServiceDetails(CRM_Constants.VAR_ADHARMASK);
        adharMskDtl.CRM_ServiceEndPoint__c = CRM_Constants.VAR_CALLOUT + configProductStr + prefix + lanBucket + '/';
        adharMskDtl.CRM_RequestType__c = CRM_Constants.VAR_GET;
        HTTPResponse res = CRM_CalloutUtil.apiCallout(adharMskDtl, '', null);

        if (res != null && Integer.valueOf(res.getStatusCode()) == 200) {
            String xmlResBody = res.getBody();
            Dom.Document doc = new Dom.Document();
            doc.load(xmlResBody);
            Dom.XMLNode rootElement = doc.getRootElement();
            for (Dom.XMLNode childElement : rootElement.getChildElements()) {
                if (childElement.getName() == CRM_Constants.VAR_CONTENTS) {
                    for (Dom.XMLNode detailElement : childElement.getChildElements()) {
                        if (detailElement.getName() == CRM_Constants.VAR_KEY) {
                            CRM_GetMaskedDocumentController.CRM_DocumentData docDetail = new CRM_GetMaskedDocumentController.CRM_DocumentData();
                            docDetail.docKey = detailElement.getText();
                            List<String> keyStrList = docDetail.docKey.split('/');
                            docDetail.docName = keyStrList.get(keyStrList.size() - 1);
                            docList.add(docDetail);
                        }
                    }
                }
            }
        }
        return docList;
    }

    @AuraEnabled
    public static String getSignedURL(String fileKey, Integer expires, String method, String recordId, Boolean checkResult) {
        return CRM_GetMaskedDocumentController.getSignedURL(fileKey, expires, method, recordId, checkResult);
    }

    public class GlobalSearchResult {
        @AuraEnabled public String caseId { get; set; }
        @AuraEnabled public String caseNumber { get; set; }
        @AuraEnabled public String errorMessage { get; set; }
        @AuraEnabled public List<DocumentGroup> caseDocuments { get; set; }
        @AuraEnabled public List<DocumentGroup> taskDocuments { get; set; }
        @AuraEnabled public List<DocumentGroup> emailDocuments { get; set; }
    }

    public class DocumentGroup {
        @AuraEnabled public String sourceType { get; set; }
        @AuraEnabled public String sourceName { get; set; }
        @AuraEnabled public String sourceId { get; set; }
        @AuraEnabled public Boolean checkResult { get; set; }
        @AuraEnabled public List<CRM_GetMaskedDocumentController.CRM_DocumentData> documents { get; set; }
    }
}
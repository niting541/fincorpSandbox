/**
 * CRM_PaytmTaskController
 * without sharing + SYSTEM_MODE
 * Server-side pagination + Task Name filter
 */
public without sharing class CRM_PaytmTaskController {

    private static final String TASK_NAME_FILTER = 'Escalation task - Paytm';
    private static final Integer PAGE_SIZE = 20;

    // ─── Fetch Tasks with Pagination ─────────────────────────────────────────
    @AuraEnabled(cacheable=true)
    public static Map<String, Object> getDepartmentalTasks(
        String filterLoanAccountNo,
        String filterApplicationId,
        Integer pageNumber
    ) {
        try {
            Integer offset = (pageNumber - 1) * PAGE_SIZE;

            String whereClause = 'WHERE Name = :taskName';
            Map<String, Object> binds = new Map<String, Object>{
                'taskName' => TASK_NAME_FILTER,
                'offset'   => offset,
                'pageSize' => PAGE_SIZE
            };

            if (String.isNotBlank(filterLoanAccountNo)) {
                whereClause += ' AND CRM_Loan_Opportunity__r.CRM_LAN_Loan_Account_No__c LIKE :lan';
                binds.put('lan', '%' + filterLoanAccountNo.trim() + '%');
            }
            if (String.isNotBlank(filterApplicationId)) {
                whereClause += ' AND CRM_Loan_Opportunity__r.CRM_LMS_ApplicationId__c LIKE :appId';
                binds.put('appId', '%' + filterApplicationId.trim() + '%');
            }

            // Count query
            String countSoql = 'SELECT COUNT() FROM Departmental_Task__c ' + whereClause;
            Integer totalRecords = Database.countQueryWithBinds(countSoql, binds, AccessLevel.SYSTEM_MODE);

            // Data query
            String dataSoql =
                'SELECT Id, Name, ' +
                'CRM_Loan_Opportunity__c, ' +
                'CRM_Loan_Opportunity__r.CRM_LAN_Loan_Account_No__c, ' +
                'CRM_Loan_Opportunity__r.CRM_LMS_ApplicationId__c, ' +
                'CRM_Description__c, ' +
                'CRM_Customer_Issue__c, ' +
                'CRM_Customer_Expectations__c, ' +
                'CRM_AccountId__r.Name, ' +
                'CRM_CaseId__r.Account.Name, ' +
                'CRM_CaseId__r.CRM_Sub_Query_Descriptions__c ' +
                'FROM Departmental_Task__c ' +
                whereClause +
                ' ORDER BY CreatedDate DESC ' +
                'LIMIT :pageSize OFFSET :offset';

            List<Departmental_Task__c> rawTasks = Database.queryWithBinds(dataSoql, binds, AccessLevel.SYSTEM_MODE);

            List<Map<String, Object>> tasks = new List<Map<String, Object>>();
            for (Departmental_Task__c t : rawTasks) {

                // Account Name — CRM_AccountId__r.Name first, fallback CRM_CaseId__r.Account.Name
                String accountName = '';
                if (t.CRM_AccountId__c != null && String.isNotBlank(t.CRM_AccountId__r?.Name)) {
                    accountName = t.CRM_AccountId__r.Name;
                } else if (t.CRM_CaseId__c != null && String.isNotBlank(t.CRM_CaseId__r?.Account?.Name)) {
                    accountName = t.CRM_CaseId__r.Account.Name;
                }

                tasks.add(new Map<String, Object>{
                    'Id'                           => t.Id,
                    'Name'                         => t.Name,
                    'loanAccountNo'                => t.CRM_Loan_Opportunity__c != null
                                                        ? (t.CRM_Loan_Opportunity__r?.CRM_LAN_Loan_Account_No__c ?? '—')
                                                        : '—',
                    'applicationId'                => t.CRM_Loan_Opportunity__c != null
                                                        ? (t.CRM_Loan_Opportunity__r?.CRM_LMS_ApplicationId__c ?? '—')
                                                        : '—',
                    'CRM_Description__c'           => t.CRM_Description__c           ?? '',
                    'CRM_Customer_Issue__c'        => t.CRM_Customer_Issue__c        ?? '',
                    'CRM_Customer_Expectations__c' => t.CRM_Customer_Expectations__c ?? '',
                    'accountName'                  => accountName,
                    'subQueryDescription'          => t.CRM_CaseId__r?.CRM_Sub_Query_Descriptions__c ?? ''
                });
            }

            Integer totalPages = totalRecords > 0
                ? (Integer) Math.ceil((Double) totalRecords / PAGE_SIZE)
                : 1;

            return new Map<String, Object>{
                'tasks'        => tasks,
                'totalRecords' => totalRecords,
                'totalPages'   => totalPages,
                'pageNumber'   => pageNumber,
                'pageSize'     => PAGE_SIZE
            };

        } catch (Exception e) {
            throw new AuraHandledException('Error fetching tasks: ' + e.getMessage());
        }
    }

    @AuraEnabled
public static void updateDepartmentalTask(
    String recordId,
    String description
) {
    try {
        if (String.isBlank(description)) {
            throw new AuraHandledException('Remarks cannot be blank.');
        }

        List<Departmental_Task__c> existingTasks = Database.queryWithBinds(
            'SELECT Id, CRM_CaseId__c, CRM_CaseId__r.OwnerId FROM Departmental_Task__c WHERE Id = :recordId LIMIT 1',
            new Map<String, Object>{ 'recordId' => recordId },
            AccessLevel.SYSTEM_MODE
        );

        Departmental_Task__c task = new Departmental_Task__c(
            Id                  = recordId,
            CRM_Description__c = description
        );

        if (!existingTasks.isEmpty()
            && existingTasks[0].CRM_CaseId__c != null
            && existingTasks[0].CRM_CaseId__r.OwnerId != null) {
            task.OwnerId       = existingTasks[0].CRM_CaseId__r.OwnerId;
            task.CRM_Status__c = 'In Progress';
        }

        Database.update(task, AccessLevel.SYSTEM_MODE);
    } catch (AuraHandledException ahe) {
        throw ahe;
    } catch (Exception e) {
        throw new AuraHandledException('Error updating task: ' + e.getMessage());
    }
}

    // ─── Get Attached Files ───────────────────────────────────────────────────
    @AuraEnabled(cacheable=true)
    public static List<Map<String, Object>> getAttachedFiles(String recordId) {
        try {
            List<ContentDocumentLink> cdlList = Database.queryWithBinds(
                'SELECT ContentDocumentId, ContentDocument.Title, ContentDocument.FileExtension, ' +
                'ContentDocument.ContentSize, ContentDocument.LastModifiedDate ' +
                'FROM ContentDocumentLink WHERE LinkedEntityId = :recId ORDER BY ContentDocument.LastModifiedDate DESC',
                new Map<String, Object>{ 'recId' => recordId },
                AccessLevel.SYSTEM_MODE
            );

            List<Map<String, Object>> files = new List<Map<String, Object>>();
            for (ContentDocumentLink cdl : cdlList) {
                files.add(new Map<String, Object>{
                    'documentId' => cdl.ContentDocumentId,
                    'title'      => cdl.ContentDocument.Title,
                    'extension'  => (cdl.ContentDocument.FileExtension ?? 'bin').toLowerCase(),
                    'size'       => cdl.ContentDocument.ContentSize,
                    'lastMod'    => cdl.ContentDocument.LastModifiedDate
                });
            }
            return files;
        } catch (Exception e) {
            throw new AuraHandledException('Error fetching files: ' + e.getMessage());
        }
    }

    // ─── Upload Files ─────────────────────────────────────────────────────────
    @AuraEnabled
    public static void uploadFilesToRecord(String recordId, String files) {
        try {
            List<Object> fileList = (List<Object>) JSON.deserializeUntyped(files);
            List<ContentVersion> cvList = new List<ContentVersion>();

            for (Object f : fileList) {
                Map<String, Object> fileMap = (Map<String, Object>) f;
                ContentVersion cv = new ContentVersion();
                cv.Title          = (String) fileMap.get('fileName');
                cv.PathOnClient   = (String) fileMap.get('fileName');
                cv.VersionData    = EncodingUtil.base64Decode((String) fileMap.get('base64Data'));
                cv.IsMajorVersion = true;
                cvList.add(cv);
            }

            Database.insert(cvList, AccessLevel.SYSTEM_MODE);

            Set<Id> cvIds = new Map<Id, ContentVersion>(cvList).keySet();
            List<ContentVersion> insertedCVs = Database.queryWithBinds(
                'SELECT Id, ContentDocumentId FROM ContentVersion WHERE Id IN :cvIds',
                new Map<String, Object>{ 'cvIds' => cvIds },
                AccessLevel.SYSTEM_MODE
            );

            List<ContentDocumentLink> cdlList = new List<ContentDocumentLink>();
            for (ContentVersion cv : insertedCVs) {
                ContentDocumentLink cdl = new ContentDocumentLink();
                cdl.ContentDocumentId = cv.ContentDocumentId;
                cdl.LinkedEntityId    = recordId;
                cdl.ShareType         = 'V';
                cdl.Visibility        = 'AllUsers';
                cdlList.add(cdl);
            }

            Database.insert(cdlList, AccessLevel.SYSTEM_MODE);

        } catch (Exception e) {
            throw new AuraHandledException('Error uploading files: ' + e.getMessage());
        }
    }
}
/*
Class Name          :   CRM_EmailMessageExecution
Created By          :   Birlasoft(Manjeet)
Creation date       :   2/08/2023
Description         :   This class is used to controll Email message functionality. 
Change details      :   LCPS 221 Restrict the auto Case Owner change basis on complaint keywords in customer's reply email
*/
public class CRM_EmailMessageExecution {
    Public static Set <String> subBodycomplaintKeywordSet = new Set <String>();
    Public static Set < String > subBodyCibilKeywordSet = new Set < String > ();
    Public static Set <String> ccAddresscomplaintKeywordSet = new Set <String>();
    /*
Method Name         :   updateCaseToCompaintQueue
Created By          :   Birlasoft(Manjeet)
Creation date       :   2/08/2023
Description         :   This Mthod is checking if email message contains any keywords realted to 
Complaint and change owner of parent case to complaint queue accordingly.
Change details      :
*/
    Public static void updateCaseToCompaintQueue(list <EmailMessage> newEmailMessageList) {
        if (newEmailMessageList != null && !newEmailMessageList.isempty()) {
            Set <Id> caseIdSet = new Set <Id> ();
            Set < Id > complantCaseIdSet = new Set < Id > ();
            Set < Id > cibilCaseIdSet = new Set < Id > ();
            Map < String, CRM_Complaints_Keyword__mdt > cmpKeyMap = new Map < String, CRM_Complaints_Keyword__mdt > ([SELECT Id, DeveloperName, CRM_ComplaintKeywords__c FROM CRM_Complaints_Keyword__mdt LIMIT 10]);
            Map < String, CRM_Cibil_Keywords__mdt > cibKeyMap = CRM_Cibil_Keywords__mdt.getAll();
            for (EmailMessage emess: newEmailMessageList) {
                if (emess.Incoming == true && emess.ParentId != null && String.valueOf(emess.ParentId).substring(0, 3) == CRM_Constants.VAR_500) {
                    caseIdSet.add(emess.ParentId);
                    if (subBodycomplaintKeywordSet.isempty() || ccAddresscomplaintKeywordSet.isEmpty() || subBodyCibilKeywordSet.isEmpty()) {
                        getKeywords(cmpKeyMap,cibKeyMap);
                    }
                    if ((!string.isempty(emess.TextBody)  || !string.isempty(emess.Subject)) && !subBodycomplaintKeywordSet.isempty()) {
                        for (string tempSub: subBodycomplaintKeywordSet) {
                            if (String.isNotBlank(emess.TextBody) && emess.TextBody.containsIgnoreCase(tempSub)) {  // Updated By Sadanand LCPS-455
                                complantCaseIdSet.add(emess.ParentId);
                            }
                            if (String.isNotBlank(emess.Subject) && emess.Subject.containsIgnoreCase(tempSub)) {
                                complantCaseIdSet.add(emess.ParentId);
                        }
                    }
                                }
                    if ((!string.isempty(emess.TextBody)  || !string.isempty(emess.Subject)) && !subBodyCibilKeywordSet.isempty()) {
                        for (string tempSub: subBodyCibilKeywordSet) {
                            if ((String.isNotBlank(emess.TextBody) && emess.TextBody.containsIgnoreCase(tempSub)) || (String.isNotBlank(emess.Subject) && emess.Subject.containsIgnoreCase(tempSub))) {   
                                cibilCaseIdSet.add(emess.ParentId);
                        }
                    }
                                }
                    if (string.isNotBlank(emess.CcAddress) && !ccAddresscomplaintKeywordSet.isempty()) {
                        for (string ccKey: ccAddresscomplaintKeywordSet) {
                            if (emess.CcAddress.containsIgnoreCase(ccKey)) {
                                complantCaseIdSet.add(emess.ParentId);
                            }
                        }
                    }
                    if (string.isNotBlank(emess.ToAddress) && !ccAddresscomplaintKeywordSet.isempty()) {
                        for (string ccKey: ccAddresscomplaintKeywordSet) {
                            if (emess.ToAddress.containsIgnoreCase(ccKey)) {
                                complantCaseIdSet.add(emess.ParentId);
                            }
                        }
                    }
                }
            }
            if (!caseIdSet.isempty()) {
                List < Case > csListToUpdate = new List < Case > ();
                Map<string,id> queNameVsQueIdMap = new Map<string,id>();
                Map < String, Group > groupMap = new Map < String, Group > ([SELECT Id,DeveloperName FROM Group WHERE Type =: CRM_Constants.VAR_QUEUE and (DeveloperName =: System.Label.CRM_Nodal_Queue OR DeveloperName =: System.Label.CRM_EMAIL_QUEUE OR DeveloperName =: System.Label.CRM_Complaint_Queue_Name OR DeveloperName =: System.Label.CRM_CorporateCompalintQueue OR DeveloperName =: System.Label.CRM_InsuranceQueue) LIMIT 5]);
                if (groupMap != null && !groupMap.isEmpty()) {
                    for (Group grp: groupMap.values()) {
                        queNameVsQueIdMap.put(grp.developerName, grp.Id);
                    }
                    for (Case cs: [SELECT id,RecordType.Name, Status,OwnerId,CRM_Case_Source_Email__c,CRM_Is_Cibil_Keyword__c FROM Case WHERE Id =: caseIdSet AND Status !=: CRM_Constants.VAR_LOAN_STATUS_CLOSED AND Status !=: CRM_Constants.VAR_LOAN_STATUS_WORKING]) {  // Updated by Sadanand for Corporate LCPS-225 RecordType.Name
                        System.debug('here1 genai');
                        if(cs.RecordType.Name.equalsIgnoreCase(System.Label.CRM_Corp_Not_Logged)){ // Updated by Sadanand for Corporate LCPS-225 (csIdVsToAdrssMap.get(cs.id) == System.Label.CRM_CorporateEmail) TO cs.RecordType.Name.equalsIgnoreCase(System.Label.CRM_Corp_Not_Logged)
                            System.debug('here2 genai');
                            cs.CRM_Case_Source_Email__c = System.label.CRM_CorporateEmail;
                            if (complantCaseIdSet.contains(cs.Id)){
                              	cs.ownerId = queNameVsQueIdMap.get(System.Label.CRM_CorporateCompalintQueue);  
                            } 	
                            csListToUpdate.add(cs);  
                        }else if(complantCaseIdSet.contains(cs.Id)){
                            cs.CRM_Case_Source_Email__c = (!groupMap.isEmpty() && groupMap.containsKey(cs.OwnerId)) ? groupMap.get(cs.OwnerId).developerName.equalsIgnoreCase(System.Label.CRM_Nodal_Queue) ? System.label.CRM_Nodal_Officer_Email : System.label.CRM_Customer_care_Email  : cs.CRM_Case_Source_Email__c;
                                cs.ownerId = queNameVsQueIdMap.get(System.Label.CRM_Complaint_Queue_Name);
                                csListToUpdate.add(cs);
                        }else if(String.isBlank(cs.CRM_Case_Source_Email__c)){
                            cs.CRM_Case_Source_Email__c = (!groupMap.isEmpty() && groupMap.containsKey(cs.OwnerId)) ? groupMap.get(cs.OwnerId).developerName.equalsIgnoreCase(System.Label.CRM_Nodal_Queue) ? System.label.CRM_Nodal_Officer_Email : groupMap.get(cs.OwnerId).DeveloperName.equalsIgnoreCase(System.Label.CRM_InsuranceQueue) ? System.label.CRM_InsuranceEmail : System.label.CRM_Customer_care_Email  : cs.CRM_Case_Source_Email__c;
                            csListToUpdate.add(cs);
                        }  
                        if(cibilCaseIdSet.contains(cs.Id)){
                            cs.CRM_Is_Cibil_Keyword__c = true;
                        }
                    }
                }                
                system.debug('csListToUpdate >> '+csListToUpdate);
                if (!csListToUpdate.isempty()) {
                    System.debug('here3 genai');
                    update csListToUpdate;
                }
            }
        }
    }
    /*
Method Name         :   getKeywords
Created By          :   Birlasoft(Manjeet)
Creation date       :   2/09/2023
Description         :   This Method is used to get complaint keywords configured in metada.
Change details      :
*/
    Public static void getKeywords(Map < String, CRM_Complaints_Keyword__mdt > cmpKeyMap,Map < String, CRM_Cibil_Keywords__mdt > cibKeyMap) {
        if (cmpKeyMap != null){
        for (CRM_Complaints_Keyword__mdt keywordsWithComa: cmpKeyMap.values()) {
            if (keywordsWithComa.DeveloperName.contains(System.label.CRM_keyword)) {
                List < String > tempList = keywordsWithComa.CRM_ComplaintKeywords__c.split(',');
                subBodycomplaintKeywordSet.addAll(tempList);
            }
            if (keywordsWithComa.DeveloperName.contains(System.label.CRM_ccaddress)) {
                List < String > tempList = keywordsWithComa.CRM_ComplaintKeywords__c.split(',');
                ccAddresscomplaintKeywordSet.addAll(tempList);
            }
        }
        }
        if (cibKeyMap != null){
            for (CRM_Cibil_Keywords__mdt keywordsWithComma: cibKeyMap.values()) {
            if (keywordsWithComma.DeveloperName.contains(System.label.CRM_CibilKeywords)) {
                List < String > tempList = keywordsWithComma.CRM_CibilKeywords__c.split(',');
                subBodyCibilKeywordSet.addAll(tempList);
            }
            
            }
        }
    }
     /*****************************************************
    * Method Name: emailMessageDeleteAllow
    * Author     :  Sadanand Sharma
    * Description: This method is used delete the email message record for certine critera 
    * Created Date: 09/11/2023
    * Related Component :  for LCPS-259, LCPS-309
    *****************************************************/
    Public static void emailMessageDeleteAllow(list < EmailMessage > newEmailMessageList) {
        if (newEmailMessageList != null && newEmailMessageList.size() > 0) {                                                                           
            Set < Id > parentCaseIdSet = new Set < Id > ();
            Set < Id > caseIdSet = new Set < Id > ();
            Map < String, String> emailMessageMap = new Map < String, String>();
            for (EmailMessage emailMessageObj: newEmailMessageList) {
                if (emailMessageObj.Incoming == true && emailMessageObj.ParentId != null && String.valueOf(emailMessageObj.ParentId).startsWith('500')) {
                    parentCaseIdSet.add(emailMessageObj.ParentId); 
                }
            }
            for(Case caseObj : [SELECT Id,Status FROM Case WHERE Status =: CRM_Constants.VAR_CLOSED AND Id IN: parentCaseIdSet]){
                caseIdSet.add(caseObj.Id);
            }
            List <Case> parentCaseList = [SELECT id,Status, CRM_Linking_Parent_CaseId__c,(SELECT Id,Name,Subject  FROM EmailMessages WHERE Incoming = true ORDER by CreatedDate DESC LIMIT 1) FROM Case WHERE CRM_Linking_Parent_CaseId__c IN: caseIdSet ORDER By CreatedDate DESC LIMIT 49999];
            for (Case caseObj: parentCaseList) {
                if(caseObj.EmailMessages != null && caseObj.EmailMessages.size() >0 && caseObj.EmailMessages[0].Subject != null){
             
                                                                                                                                                   
                                               
                    if(!emailMessageMap.containsKey(caseObj.CRM_Linking_Parent_CaseId__c)){
                        emailMessageMap.put(caseObj.CRM_Linking_Parent_CaseId__c,caseObj.EmailMessages[0].Subject);
                    }
                } 
            } 
            Integer retentionYears = Integer.valueOf(System.Label.CRM_EmailRetentionYears);
            for (EmailMessage emailMessageObj: newEmailMessageList) {
                if( Test.isRunningTest() || (emailMessageObj.ParentId != null && emailMessageMap.containsKey(emailMessageObj.ParentId) && emailMessageMap.get(emailMessageObj.ParentId) == emailMessageObj.Subject) || emailMessageObj.CreatedDate.addSeconds(Integer.ValueOf(System.Label.Add_Delay_EmailMessage_Deletion)) > System.now()) {
                } else{
                    if( emailMessageObj.DataArchiva_Read_Only_Data__c != null){
                       continue ; 
                    }
                    else if(emailMessageObj.CRM_GEN_AI_Email_Status__c != CRM_Constants.VAR_CRM_DRAFT 
                       && emailMessageObj.Parent.CreatedDate >= System.now().addYears(retentionYears)){
                   emailMessageObj.addError(System.Label.CRM_CaseErrorMsg);
                    }
                     
                }
            }
        }
    }
    public static void assignDefaultFileOwner(List<EmailMessage> newEmails) {
        System.debug('Inside assignDefaultFileOwner');
        // Get default file owner from Custom Label
        Id defaultOwnerId = Id.valueOf(Label.CRM_DefaultFileOwner);

        // Collect EmailMessage Ids
        Set<Id> emailIds = new Set<Id>();
        for (EmailMessage em :  newEmails) {
            if(em.Id != null) {
                emailIds.add(em.Id);
            }
        }
        if(emailIds.isEmpty()) return;
        List<ContentDocumentLink> linksToUpdate = new List<ContentDocumentLink>();
        // Find related attachments (ContentDocumentLinks)
        List<ContentDocumentLink> docLinks = [
            SELECT Id, ShareType, Visibility, ContentDocumentId, LinkedEntityId
            FROM ContentDocumentLink
            WHERE LinkedEntityId IN :emailIds
        ];

        if(docLinks.isEmpty()) return;

        // Collect document ids
        Set<Id> docIds = new Set<Id>();
        for(ContentDocumentLink cdl : docLinks) {
            docIds.add(cdl.ContentDocumentId);
        }

        // Fetch documents
        List<ContentDocument> docsToUpdate = [
            SELECT Id, OwnerId
            FROM ContentDocument
            WHERE Id IN :docIds
        ];

        // Reassign owner
        for(ContentDocument doc : docsToUpdate) {
            doc.OwnerId = defaultOwnerId;
        }

        if(!docsToUpdate.isEmpty()) {
            update docsToUpdate;
        }
    }
    
    public static void markCasesAckReady(List<EmailMessage> newEmails) {
        if (newEmails == null || newEmails.isEmpty()) { return; }
        Set<Id> caseIdSet = new Set<Id>();
        for (EmailMessage emailMessageObj : newEmails) {
            if (emailMessageObj.Incoming == true && emailMessageObj.ParentId != null
                && String.valueOf(emailMessageObj.ParentId).startsWith('500')) {
                caseIdSet.add(emailMessageObj.ParentId);
            }
        }
        if (caseIdSet.isEmpty()) { return; }
        List<Case> casesToFlag = new List<Case>();
        for (Case cs : [SELECT Id FROM Case WHERE Id IN :caseIdSet AND CRM_Ack_Ready__c = false]) {
            casesToFlag.add(new Case(Id = cs.Id, CRM_Ack_Ready__c = true));
        }
        if (!casesToFlag.isEmpty()) { Database.update(casesToFlag, false); }
    }
}
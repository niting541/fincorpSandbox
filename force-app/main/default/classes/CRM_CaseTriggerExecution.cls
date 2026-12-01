/* 
Author : Hritik Bhardwaj    
Created On :25/01/2023
JIRA US : EC20-174 & EC20-149
Purpose : Trigger to prevent duplicate case creation
Dependent Test Class : CRM_CaseTrigger_Helper_Test
*/
public without sharing class CRM_CaseTriggerExecution  {
    /*****************************************************
* Method Name: generateCompositeKey
* Author     : pavan
* Created Date: 16/07/2025
* Related Component : 
*****************************************************/  
    private static String generateCompositeKey(Case c, Boolean includeSource) {
        String key = String.valueOf(c.CRM_App_Id__c) + '|' +
            String.valueOf(c.CRM_Query_Type__c) + '|' +
            String.valueOf(c.CRM_Query_Descriptions__c);
        if (includeSource) {
            key += '|' + String.valueOf(c.CRM_Source__c);
        }
        return key;
    }
    Private Static BusinessHours caseBusinessHour = null;
    /*****************************************************
* Method Name: DuplicateValidation
* Author     : Birlasoft
* Description: This method is used to check if duplicate case already present or not
* Created Date: 19/04/2023
* Related Component : 
*****************************************************/    
    public static void DuplicateValidation(List < Case > dupliCaseList,Map < Id, SObject > oldItems) {
        Map < String, Case > duplicateRecord = checkDuplicates(dupliCaseList);
        // started by pavan LCPS-920
        Set<String> allowedSources = CRM_FieldSetController.getAllowedSources();
        Set<Id> appIdSet = new Set<Id>();
        Map<Id, Case> oldCaseMap = oldItems != null ? (Map<Id, Case>) oldItems : new Map<Id, Case>();
        List<String> notAllowedSources = Label.CRM_Not_Allowed_Complaint_sources.split(',');
        
        for (Case cs : dupliCaseList) {
            
             if (isIvrCallLogCase(cs)) {
                continue;
            }
            
            // Skip social media complaints entirely — no duplicate check, no error
            // if (CRM_Constants.VAR_QUERY_TYPE_COMPLAINT.equalsIgnoreCase(cs.CRM_Query_Type__c)
            //   && CRM_Constants.VAR_SOCIALMEDIA.equalsIgnoreCase(cs.Origin)) {
            // continue;
            //}
            
            if (String.isNotBlank(cs.CRM_App_Id__c)) {
                appIdSet.add(cs.CRM_App_Id__c);
            }
            
        }
        
        List<Case> existingCases = [
            SELECT Id, CRM_Query_Descriptions__c, CRM_Query_Type__c, CRM_App_Id__c,CRM_Source__c, Status,CRM_Action_Status__c,CRM_Is_GenAI__c, CaseNumber, Origin
            FROM Case
            WHERE CRM_App_Id__c IN :appIdSet limit 50000
        ]; // new field added to Skip social media complaints entirely — no duplicate check, no error
        Map<String, Case> existingComplaintMap = new Map<String, Case>();
        for (Case ex : existingCases) {
            
            // Skip social media complaints entirely — no duplicate check, no error
            //if (CRM_Constants.VAR_QUERY_TYPE_COMPLAINT.equalsIgnoreCase(ex.CRM_Query_Type__c)
            //  && CRM_Constants.VAR_SOCIALMEDIA.equalsIgnoreCase(ex.Origin)) {
            //continue;
            //}
            
            if (ex.Status != CRM_Constants.VAR_CLOSED
                && ex.CRM_Query_Type__c == CRM_Constants.VAR_QUERY_TYPE_COMPLAINT
                && ex.CRM_Source__c != null
                && notAllowedSources.contains(ex.CRM_Source__c)
                && ex.CRM_Query_Descriptions__c != null) {
                    
                    String key = generateCompositeKey(ex, false);
                    if (!existingComplaintMap.containsKey(key)) {
                        existingComplaintMap.put(key, ex);
                    }
                }
        }
        for (Case newCaseRec : dupliCaseList) {
            
            // Skip social media complaints entirely — no duplicate check, no error
            //if (CRM_Constants.VAR_QUERY_TYPE_COMPLAINT.equalsIgnoreCase(newCaseRec.CRM_Query_Type__c)
            //&& CRM_Constants.VAR_SOCIALMEDIA.equalsIgnoreCase(newCaseRec.Origin)) {
            //continue;
            //}
            
            
            Case oldCase;             
            if (oldCaseMap.containsKey(newCaseRec.Id)) {
                oldCase = oldCaseMap.get(newCaseRec.Id);
            } else {
                String compKey = generateCompositeKey(newCaseRec, false);
                oldCase = existingComplaintMap.get(compKey);
            }
            if (oldCase != null) {
                Boolean hasOldCase = oldCase != null;
                Boolean isDifferentCase = hasOldCase && oldCase.Id != newCaseRec.Id;
                Boolean isSameCase = hasOldCase && oldCase.Id == newCaseRec.Id;
                
                Boolean isActionStatusAccept = newCaseRec.CRM_Action_Status__c != null
                    && newCaseRec.CRM_Action_Status__c.equalsIgnoreCase(Label.CRM_Accept_Case);
                
                Boolean isStatusWorking = newCaseRec.Status != null
                    && newCaseRec.Status.equalsIgnoreCase(CRM_Constants.VAR_CASE_STATUS_WORKING);
                
                Boolean isStatusChanged = newCaseRec.Status != oldCase.Status;
                
                Boolean isOldGenAi = oldCase.CRM_Is_GenAI__c == true;
                
                Boolean isActionStatusChangedToAccept =
                    isDifferentCase
                    &&(newCaseRec.CRM_Action_Status__c != oldCase.CRM_Action_Status__c
                       && isActionStatusAccept)
                    &&(newCaseRec.Status != oldCase.Status
                       && isStatusWorking) ;
                Boolean isNewEmailToCase =
                    isSameCase
                    && isActionStatusAccept
                    && (newCaseRec.CRM_Is_GenAI__c == oldCase.CRM_Is_GenAI__c
                        && isOldGenAi)
                    &&(isStatusChanged
                       && oldCase.Status != Label.User_Verification && oldCase.Status != CRM_Constants.VAR_Customer_Pending
                       && isStatusWorking);
                Boolean isgenAIFalse =
                    isSameCase
                    && isActionStatusAccept
                    && newCaseRec.CRM_Is_GenAI__c == oldCase.CRM_Is_GenAI__c
                    && isStatusChanged
                    && oldCase.Status != Label.User_Verification && oldCase.Status != CRM_Constants.VAR_Customer_Pending
                    && isStatusWorking;
                Boolean isEmailToCase =
                    isSameCase
                    && isActionStatusAccept
                    && (newCaseRec.CRM_Is_GenAI__c != oldCase.CRM_Is_GenAI__c
                        && isOldGenAi)
                    &&(isStatusChanged
                       && (oldCase.Status == Label.User_Verification || oldCase.Status == Label.CRM_GENAI_Working)
                       && isStatusWorking);
                
                if ((oldCaseMap == null || oldCaseMap.isEmpty()) || isActionStatusChangedToAccept || isNewEmailToCase || isEmailToCase || isgenAIFalse) {
                    String recordTypeDevName = Schema.SObjectType.Case.getRecordTypeInfosById().get(newCaseRec.RecordTypeId).getDeveloperName();
                    
                    if (!recordTypeDevName.equalsIgnoreCase(CRM_Constants.VAR_CORPORATE_VALUE)
                        && newCaseRec.CRM_Query_Type__c == CRM_Constants.VAR_QUERY_TYPE_COMPLAINT
                        && notAllowedSources.contains(newCaseRec.CRM_Source__c)) {
                            
                            String compKey = generateCompositeKey(newCaseRec, false);
                            Case existing = existingComplaintMap.get(compKey);
                            if (existing != null) {
                                String err = Label.CRM_Add_Error_DuplicateFound
                                    .replace(System.Label.CRM_CaseNumber, existing.CaseNumber)
                                    .replace(System.Label.CRM_QueryDescription, existing.CRM_Query_Descriptions__c);
                                newCaseRec.addError(err);
                            }
                        }
                }
            }
            //ended by pavan LCPS-920
            
            if(oldItems != null && oldItems.containsKey(newCaseRec.Id)){
                Case caseOldObj = (Case)oldItems.get(newCaseRec.Id);
                //You can not Update case record if you change any value of : Source , Origin , Query Type Or Query and Sub Quesry Discription
                if(newCaseRec.CRM_Query_Type__c  == caseOldObj.CRM_Query_Type__c && newCaseRec.Origin  == caseOldObj.Origin && newCaseRec.CRM_Source__c == caseOldObj.CRM_Source__c && newCaseRec.CRM_Query_Descriptions__c  == caseOldObj.CRM_Query_Descriptions__c && newCaseRec.CRM_Sub_Query_Descriptions__c  == caseOldObj.CRM_Sub_Query_Descriptions__c ){
                    continue;
                }
            }
            String recordTypeDevName = Schema.SObjectType.Case.getRecordTypeInfosById().get(newCaseRec.RecordTypeId).getDeveloperName();
            if (!recordTypeDevName.equalsIgnoreCase(CRM_Constants.VAR_CORPORATE_VALUE)) { // Added By Sadanand LCPS-242
                String compReqCaseSourecKey = String.isNotBlank(newCaseRec.CRM_Query_Type__c) ? newCaseRec.CRM_Query_Type__c.equalsIgnoreCase(CRM_Constants.VAR_QUERY_TYPE_COMPLAINT) ? caseDuplicateKeyPrepare(newCaseRec, 'complaintSoureKey') : caseDuplicateKeyPrepare(newCaseRec, 'requestKey') : ''; // Updated By Sadanand LCPS-242
                String compReqCaseOriginKey = String.isNotBlank(newCaseRec.CRM_Query_Type__c) ? newCaseRec.CRM_Query_Type__c.equalsIgnoreCase(CRM_Constants.VAR_QUERY_TYPE_COMPLAINT) ? caseDuplicateKeyPrepare(newCaseRec, 'complaintOriginKey') : caseDuplicateKeyPrepare(newCaseRec, 'requestKey') : '' ; // Added By Sadanand LCPS-242
                if ((duplicateRecord.containskey(compReqCaseSourecKey) && (duplicateRecord.get(compReqCaseSourecKey).CRM_Query_Type__c == newCaseRec.CRM_Query_Type__c || duplicateRecord.get(compReqCaseSourecKey).CRM_Query_Type__c == CRM_Constants.VAR_QUERY_TYPE_COMPLAINT))  || (duplicateRecord.containskey(compReqCaseOriginKey) && (duplicateRecord.get(compReqCaseOriginKey).CRM_Query_Type__c == newCaseRec.CRM_Query_Type__c || duplicateRecord.get(compReqCaseOriginKey).CRM_Query_Type__c == CRM_Constants.VAR_QUERY_TYPE_COMPLAINT))) { // Updated By Sadanand LCPS-242
                    // started by pavan LCPS-920
                    if (newCaseRec.CRM_Query_Type__c == CRM_Constants.VAR_QUERY_TYPE_COMPLAINT && allowedSources.contains(newCaseRec.CRM_Source__c)) {
                        continue;
                    }                    
                    //ended by pavan LCPS-920
                    if ((newCaseRec.CRM_Query_Type__c.equalsIgnoreCase(CRM_Constants.VAR_QUERY_TYPE_COMPLAINT) && !duplicateRecord.containsKey(compReqCaseSourecKey) && !duplicateRecord.containsKey(compReqCaseOriginKey)) || newCaseRec.CRM_Query_Type__c == CRM_Constants.VAR_QUERY_TYPE_ENQUIRY || (!duplicateRecord.containsKey(compReqCaseSourecKey) && newCaseRec.CRM_Source__c.equalsIgnoreCase(System.label.CRM_Soruce_Nodal_officer))) { // Added By Sadanand LCPS-242
                        //If a complaint is raised (With any Source and Origin), No request should be allowed. Enquiries should be allowed. Users can also raise a Complaint with different source and Origin but not the same source and Origin as Previous complaint
                        //Allow enquery cases
                        //Allow 2 Requests if the Source for 2nd Request is Nodal Officer
                    }else{
                        string errorMessage = duplicateRecord.containsKey(compReqCaseSourecKey) ? duplicateRecord.get(compReqCaseSourecKey).CaseNumber : duplicateRecord.get(compReqCaseOriginKey).CaseNumber;
                        errorMessage = Label.CRM_Add_Error_DuplicateFound.replace(System.Label.CRM_CaseNumber, errorMessage);
                        errorMessage = errorMessage.replace(System.Label.CRM_QueryDescription, duplicateRecord.get(compReqCaseSourecKey).CRM_Query_Descriptions__c);
                        newCaseRec.addError(errorMessage);
                    }
                }
            }
        }
    }
    
    /*****************************************************
* Method Name: checkDuplicates
* Author     : Birlasoft
* Description: This method is used to idetify duplicate case
* Created Date: 19/04/2023
* Related Component : 
*****************************************************/ 
    public static Map < String, Case > checkDuplicates(List < Case > DuplcaseList) {
        Set < string > loanIds = new Set < string > ();
        Set < string > caseIds = new Set < string > ();
        
        for (Case caserec: DuplcaseList) {
             if (isIvrCallLogCase(caserec)) {
                continue;
            }
            
            
            // Added By Sadanand LCPS-457
            if (caserec?.Origin != null && caserec.Origin.equalsIgnoreCase(CRM_Constants.VAR_SOCIALMEDIA) && String.isNotBlank(caserec.CRM_Locobuzz_App_Id__c) && 
                caserec.Status != CRM_Constants.VAR_CLOSED && caserec?.RecordTypeId == null) {
                    caserec.RecordTypeId = Schema.SObjectType.Case.getRecordTypeInfosByName().get(CRM_Constants.VAR_RETAIL_VALUE).getRecordTypeId();
                }
            // Added By Sadanand LCPS-457 till here
            
            // Skip social media complaints entirely — no duplicate check, no error
            if (CRM_Constants.VAR_QUERY_TYPE_COMPLAINT.equalsIgnoreCase(caserec.CRM_Query_Type__c)
                && CRM_Constants.VAR_SOCIALMEDIA.equalsIgnoreCase(caserec.Origin)) {
                    continue;
                }
            
            String recordTypeDevName = Schema.SObjectType.Case.getRecordTypeInfosById().get(caserec.RecordTypeId).getDeveloperName();
            if (!recordTypeDevName.equalsIgnoreCase(CRM_Constants.VAR_CORPORATE_VALUE)) { // Added By Sadanand LCPS-242
                if (caserec.CRM_App_Id__c != null) {
                    loanIds.add(caserec.CRM_App_Id__c);
                }
                caseIds.add(caserec.Id);
            }
        }
        Map < String, Case > isDuplicate = new Map < String,
            case >();
        if (loanIds.size() > 0) {
            //Updated By Sadanand LCPS-225 RecordType.Name !=: Label.CRM_Corp_Not_Logged
            for (Case caseRec: [SELECT Id,
                                CaseNumber,
                                CRM_App_Id__c,
                                AccountId,
                                CRM_Query_Descriptions__c,
                                CRM_Sub_Query_Descriptions__c,
                                Origin,
                                Status,
                                SuppliedEmail,
                                CRM_Source__c,
                                CRM_LAN_No__c,
                                CRM_Query_Type__c
                                FROM Case
                                WHERE Id Not IN: caseIds AND CRM_App_Id__c IN: loanIds AND(RecordType.Name !=: Label.CRM_Not_Logged OR RecordType.Name !=: Label.CRM_Corp_Not_Logged) AND
                                Status !=: Label.CRM_Case_Status AND Status !=: CRM_Constants.VAR_REOPEN AND AccountId != null AND CRM_Source__c != null AND
                                CRM_Query_Descriptions__c != null AND CRM_Sub_Query_Descriptions__c != null
                               ]) {
                                   
                                   // Skip social media complaints entirely — no duplicate check, no error
                                   if (CRM_Constants.VAR_QUERY_TYPE_COMPLAINT.equalsIgnoreCase(caseRec.CRM_Query_Type__c)
                                       && CRM_Constants.VAR_SOCIALMEDIA.equalsIgnoreCase(caseRec.Origin)) {
                                           continue;
                                       }
                                   
                                   system.debug('query type is there coming here'+caseRec.CRM_Query_Type__c);
                                   if (caseRec.CRM_Query_Type__c != null && caseRec.CRM_Query_Type__c.equalsIgnoreCase(CRM_Constants.VAR_QUERY_TYPE_COMPLAINT)) { // Added By Sadanand LCPS-242
                                       isDuplicate.put(caseDuplicateKeyPrepare(caseRec, 'complaintSoureKey'), caseRec); // Added By Sadanand LCPS-242
                                       // Commented By Sadanand LCPS-472
                                       // isDuplicate.put(caseDuplicateKeyPrepare(caseRec, 'complaintOriginKey'), caseRec); // Added By Sadanand LCPS-242
                                       isDuplicate.put(caseDuplicateKeyPrepare(caseRec, 'requestKey'), caseRec); // Added By Sadanand LCPS-242
                                   } else {
                                       system.debug('testing here in else');
                                       isDuplicate.put(caseDuplicateKeyPrepare(caseRec, 'requestKey'), caseRec); // Added By Sadanand LCPS-242
                                   }
                               }
        }
        return isDuplicate;
    }
    /* 
Author : Birlasoft(Manjeet Srivastwa)  
Created On : 20/03/2023
JIRA US : EC20-551
Purpose : To Capture current date and Time when Query Des. and SubQuery Des. is populated on case
Dependent Test Class : CRM_CaseTrigger_Helper_Test
*/
    Public static void popDateTimeOnQuerySubQueryUpdate(List < Case > newCaseList, Map < Id, Case > oldCaseMap) {
        //Run In case of Update
        if (!newCaseList.isEmpty() && oldCaseMap != null && !oldCaseMap.isEmpty()) {
            id ioQueueId = [select Id from Group where Type =: CRM_Constants.VAR_QUEUE
                            AND DeveloperNAME =: System.label.CRM_Queue
                           ].id; // Added for EC20-571
            for (Case cs: newCaseList) {
                if (oldCaseMap.containskey(cs.Id) &&
                    ((oldCaseMap.get(cs.Id).CRM_Query_Descriptions__c != cs.CRM_Query_Descriptions__c) ||
                     (oldCaseMap.get(cs.Id).CRM_Sub_Query_Descriptions__c != cs.CRM_Sub_Query_Descriptions__c))
                    && oldCaseMap.get(cs.Id).CRM_TAT_Start_Date_Time__c == null 
                   ) {
                       setTATStartDate(cs);
                   }
                // If Block Added for EC20-571
                if ((oldCaseMap.get(cs.Id).CRM_Complaint_Status__c != cs.CRM_Complaint_Status__c) &&
                    cs.CRM_Complaint_Status__c == CRM_Constants.VAR_REFERTOIO && ioQueueId != null) {
                        cs.OwnerId = ioQueueId;
                    }
                // If Block Added for EC20-571
                if (String.isBlank(oldCaseMap.get(cs.Id).CRM_IO_Feedback__c) && !String.isBlank(cs.CRM_IO_Feedback__c) &&
                    String.isBlank(oldCaseMap.get(cs.Id).CRM_IO_Decision__c) && !String.isBlank(cs.CRM_IO_Decision__c)) {
                        cs.CRM_Complaint_Status__c = CRM_Constants.VAR_REFERBYIO;
                    }
                if (oldCaseMap.get(cs.Id).Status != CRM_Constants.VAR_LOAN_STATUS_CLOSED && cs.Status == CRM_Constants.VAR_LOAN_STATUS_CLOSED &&
                    datetime.now() < cs.CRM_TAT_Start_Date_Time__c) {
                        cs.CRM_TAT_Start_Date_Time__c = datetime.now();
                    }
            }
        }
        // Run In case of Insert
        if (!newCaseList.isEmpty() && oldCaseMap == null) {
            for (Case cs: newCaseList) {
                if ((!String.isBlank(cs.CRM_Query_Descriptions__c) && !String.isBlank(cs.CRM_Sub_Query_Descriptions__c)) || (cs.Origin == CRM_Constants.VAR_EMAIL &&  cs.CRM_TAT_Start_Date_Time__c == null) || (cs.Origin == Label.CRM_Origin_HO_WalkIn &&  cs.CRM_TAT_Start_Date_Time__c == null)|| (cs.Origin == Label.CRM_Origin_Mobile_App &&  cs.CRM_TAT_Start_Date_Time__c == null) ) {
                    setTATStartDate(cs);
                }
                if (cs.Status == CRM_Constants.VAR_LOAN_STATUS_CLOSED &&
                    datetime.now() < cs.CRM_TAT_Start_Date_Time__c) {
                        cs.CRM_TAT_Start_Date_Time__c = datetime.now();
                    }
            }
        }
    }
    /*****************************************************
* Method Name: setTATStartDate
* Author     : Birlasoft
* Description: Logic to Populate TAT Start Date.
* Created Date: 19/04/2023
* Related Component : 
*****************************************************/
    Public static void setTATStartDate(Case cs) {
        if (caseBusinessHour == null) {
            getCaseBusinessHour();
        }
        if (system.now().hour() < 13 && BusinessHours.isWithin(caseBusinessHour.Id, system.now())) {
            cs.CRM_TAT_Start_Date_Time__c = CRM_Utility.getStartOfBusinessWorkingDatetime(caseBusinessHour, system.now());
        } else {
            DateTime dt = DateTime.newInstance(system.now().year(), system.now().month(),
                                               system.now().day() + 1, 00, 00, 00);
            cs.CRM_TAT_Start_Date_Time__c = CRM_Utility.getStartOfBusinessWorkingDatetime(caseBusinessHour, dt);
        }
    }
    
    /* 
Author : Birlasoft(Manjeet Srivastwa)  
Created On : 20/03/2023
JIRA US : EC20-551
Purpose : To get Current Active Business Hour.
Dependent Test Class : CRM_CaseTrigger_Helper_Test
*/
    Public static void getCaseBusinessHour() {
        caseBusinessHour = [select id, Name, TimeZoneSidKey from BusinessHours where Name =: System.label.CRM_BusinessHours];
    }
    
    /* 
Author : Birlasoft 
Created On : 10/03/2023
JIRA US : EC20-1141
Purpose : To set customer flags according to their number of complaints , request and enquiry .
*/
    
    public static void setCustomerFlag(Map < Id, Case > caseMap)
    {
        List<Case> lstCase = [select id, AccountId from Case where id in: caseMap.keyset()];
        set<Id> sAccId = new set<Id>();
        for(Case cs: lstCase){
            if(cs.AccountId != null){
                sAccId.add(cs.AccountId);
            }
        }
        DateTime currentDate = system.Now();
        DateTime last90 = system.Now() - 90;
        DateTime last60 = system.Now() - 60;
        Set<String> caseOrigin = new Set<String>{CRM_Constants.VAR_EMAIL, CRM_Constants.VAR_CASE_ORIGIN_WALKIN,CRM_Constants.VAR_INBOUND};
            Set<String> queryType = new Set<String>{CRM_Constants.VAR_QUERY_TYPE_ENQUIRY, CRM_Constants.VAR_QUERY_TYPE_REQUEST};
                if(sAccId != null && sAccId.size() > 0){
                    List<Account> lstRedAccount = [select id, CRM_Customer_Flag__c, (select id from Cases where CreatedDate <= :currentDate AND CreatedDate >= :last90 AND CRM_Query_Type__c  =: CRM_Constants.VAR_QUERY_TYPE_COMPLAINT) from Account where id in: sAccId];
                    List<Account> lstAmberAccount = [select id, CRM_Customer_Flag__c, (select id from Cases where CreatedDate <= :currentDate AND CreatedDate >= :last60 AND CRM_Query_Type__c  IN:queryType AND Origin IN:caseOrigin) from Account where id in: sAccId];
                    List<Account> redList = new List<Account>();
                    if(lstRedAccount.size() > 0){
                        for(Account acc: lstRedAccount){
                            if(acc.Cases != null && acc.Cases.size() > 0 ){
                                if(acc.Cases.size() > 3){
                                    acc.CRM_Customer_Flag__c = CRM_Constants.VAR_RED_FLAG; 
                                    redList.add(acc);
                                } 
                            }
                        }
                        if(redList.size()>0){
                            update redList;
                        }
                    } 
                    if(lstAmberAccount.size() > 0 && redList.size() == 0){
                        for(Account acc: lstAmberAccount){
                            if(acc.Cases != null && acc.Cases.size() >= 5){
                                acc.CRM_Customer_Flag__c = CRM_Constants.VAR_AMBER_FLAG;
                            }  
                            else{
                                acc.CRM_Customer_Flag__c = CRM_Constants.VAR_GREEN_FLAG; 
                            } 
                        }
                        if(lstAmberAccount.size()>0){
                            update lstAmberAccount;
                        }
                    }
                    
                    
                }
    }
    
    /* Author : Birlasoft(Ritesh Jaiswal)  
Created On : 
JIRA US : https://herofincorp.atlassian.net/browse/EC20-98
Dependent Test Class : CRM_CaseTrigger_Helper_Test

Public static void sendSurvey(Map < Id, Case > caseMap) {
System.debug('sendSurvey : '+caseMap);
List <case> updateCaseSurvey = new List <case>(); 
List <case> SurveyCaseRec = [Select CRM_Survey_Status__c,Accountid,Case.Contact.Phone,Case.Account.CRM_Last_Survey_Send_Date__c, IsClosed,Status, origin from
case where id in: caseMap.keyset() and Status = 'Closed' and CRM_Survey_Status__c!='Initiated' and CRM_Survey_Status__c != 'Send'
];
Map < Id, Date > SurveySentDateUpdate = new Map < Id, Date > ();
List < Account > UpdateAccountSurveyDate = new List < Account > ();
for (Case caseRecordVar: SurveyCaseRec) {
System.debug('sendSurvey final : '+caseRecordVar.CRM_Survey_Status__c);  
if ((caseRecordVar.CRM_Survey_Status__c==null || caseRecordVar.CRM_Survey_Status__c != 'Initiated') && caseRecordVar.Status == 'Closed' && caseRecordVar.CRM_Survey_Status__c != 'Send') {   
System.debug('sendSurvey final : '+caseRecordVar.CRM_Survey_Status__c);  
caseRecordVar.CRM_Survey_Status__c='Initiated';
}
updateCaseSurvey.add(caseRecordVar);
System.debug('sendSurvey final : '+caseRecordVar);  
}
update updateCaseSurvey;

}*/
    /*======================================================*/    
    /* Author : Jilan  
Created On : Sep-11-2023
JIRA US : 
Dependent Test Class : CRM_CaseTrigger_Helper_Test
*/
    public static void checkFromEmaile2c(List<Case> cases)
    {
        try
        {
            List<String> emailList=new List<String>();
            List<CRM_BlockE2C__c> crmBlockEmail =CRM_BlockE2C__c.getAll().values();
            for(CRM_BlockE2C__c blockEmail:crmBlockEmail){
                emailList.add(blockEmail.Block_Email_Id__c);
            }
            if(emailList.size()>0){
                for(Case c:cases)
                {
                    if(c.Origin==CRM_Constants.VAR_EMAIL && emailList.contains(c.SuppliedEmail) )
                    {
                        c.addError('We cannot create the case because this email is sent from blocked email id.');
                    }
                } 
            }
            
        }
        catch(Exception e)
        {
            System.debug('Exception: '+e.getStackTraceString());
        }
    }
    /*****************************************************
* Method Name: caseDuplicateKeyPrepare
* Author     : Sadanand
* Description: This method is used to idetgenrate uniqueue for duplicate case
* Created Date: 11/12/2023 LCPS-242
* Related Component : 
*****************************************************/
    public static String caseDuplicateKeyPrepare(Case caseObj, String complaintKeyType) {
        if (caseObj.CRM_Query_Type__c != null && caseObj.CRM_Query_Type__c?.equalsIgnoreCase(CRM_Constants.VAR_QUERY_TYPE_COMPLAINT) && complaintKeyType == 'complaintSoureKey') {
            return caseObj != null ? caseObj.CRM_App_Id__c + ' : ' + caseObj.AccountId + ' : ' + caseObj.CRM_Query_Descriptions__c + ' : ' + caseObj.CRM_Sub_Query_Descriptions__c + ' : ' + caseObj.CRM_Source__c : null;    // Updated By Sadanand LCPS-472
        }else if (caseObj.CRM_Query_Type__c != null && caseObj.CRM_Query_Type__c?.equalsIgnoreCase(CRM_Constants.VAR_QUERY_TYPE_COMPLAINT) && complaintKeyType == 'complaintOriginKey') {
            return caseObj != null ? caseObj.CRM_App_Id__c + ' : ' + caseObj.AccountId + ' : ' + caseObj.CRM_Query_Descriptions__c + ' : ' + caseObj.CRM_Sub_Query_Descriptions__c + ' : ' + caseObj.CRM_Source__c : null;   // Updated By Sadanand LCPS-472
        } else  if (caseObj.CRM_Source__c  != null && caseObj.CRM_Source__c?.equalsIgnoreCase(System.label.CRM_Soruce_Nodal_officer)) {
            return caseObj != null ? caseObj.CRM_App_Id__c + ' : ' + caseObj.AccountId + ' : ' + caseObj.CRM_Query_Descriptions__c + ' : ' + caseObj.CRM_Sub_Query_Descriptions__c + ' : ' + caseObj.CRM_Source__c : null;
        }else {
            return caseObj != null ? caseObj.CRM_App_Id__c + ' : ' + caseObj.AccountId + ' : ' + caseObj.CRM_Query_Descriptions__c + ' : ' + caseObj.CRM_Sub_Query_Descriptions__c : null;
        }
    }
    /*****************************************************
* Method Name: E2CUpdateWrongAccAssign
* Author     : Sadanand
* Description: This method is used to idetgenrate uniqueue for duplicate case
* Created Date: 11/12/2023 LCPS-293 Corporate
* Related Component : 
*****************************************************/
    public static void E2CUpdateWrongAccAssign(List < Case > caseList) {
        
        try{
            if (caseList != null && caseList.size() > 0) {
                
                
                caseList = CRM_Utility.removeArchivedCases(caseList);
                if (caseList.isEmpty()) { return; }
                
                
                Set < String > accountIsSet = new Set < String > ();
                for (Case caseObj: caseList) {
                    if (caseObj.ContactId != null) {
                        accountIsSet.add(caseObj.ContactId);
                    }
                }
                Map < Id, RecordType > recordTypeObjMap = new Map < Id, RecordType > ([SELECT Id, Name, DeveloperName, SobjectType FROM RecordType WHERE SobjectType = :CRM_Constants.VAR_CAPCASE]);
                Map < String, Account > accountIdObjMap = new Map < String, Account > ();
                for (Account accObj: [SELECT Id, PersonContactId, Name, RecordType.DeveloperName FROM Account WHERE PersonContactId IN: accountIsSet]) {
                    accountIdObjMap.put(accObj.PersonContactId, accObj);
                }
                for (Case caseObj: caseList) {
                    if (recordTypeObjMap.containsKey(caseObj.RecordTypeId) && ((caseObj.ContactId != null || caseObj.AccountId != null) && caseObj.Status == System.Label.CRM_New && recordTypeObjMap.get(caseObj.RecordTypeId).Name.equalsIgnoreCase(System.label.CRM_Corp_Not_Logged)) || (caseObj.ContactId != null && accountIdObjMap.containsKey(caseObj.ContactId) && recordTypeObjMap.get(caseObj.RecordTypeId).Name.equalsIgnoreCase(System.label.CRM_Not_Logged) && accountIdObjMap.get(caseObj.ContactId).RecordType.DeveloperName.equalsIgnoreCase(CRM_Constants.VAR_CORPORATE_RECORD_TYPE_VALUE))) {
                        caseObj.ContactId = null;
                        caseObj.AccountId = null; // Updated By Sadanand LCPS-673
                    }
                }
            }
        }
        Catch(Exception e){
            system.debug('===Exception is-: '+e.getMessage()+'===Line Number-: '+e.getLineNumber());
        }
        
    }
    /*****************************************************
* Method Name: Validate_PDD_details_for_RTO LCPS 209
* Author     : Aman Kumar
* Description: This method is used to validate the PDD details on Opportunity for RTO Case Creation
* Created Date: 23/01/2024
* Related Component : 
*****************************************************/
    public static void Validate_PDD_details_for_RTO(List<Case> cases) {
        try { 
            //List<Case> cases = Trigger.new;
            Set<Id> appIds = new Set<Id>();
            Map<Id, String> loanStatusMap = new Map<Id, String>();
            for (Case c : cases){
                if(c.CRM_App_Id__c != null){
                    appIds.add(c.CRM_App_Id__c);
                }
            }
            if(appIds != null && appIds.size() >0){
                Map<Id, CRM_PDD__c> appPDDMap = new Map<Id, CRM_PDD__c>();
                for (CRM_PDD__c pdd : [SELECT Id, Name,CRM_Loan_Opportunity__c, CRM_Loan_Opportunity__r.CRM_Loan_Status__c, CRM_Vehicle_Registration_No__c,
                                       CRM_Chassis_No__c, CRM_Engine_No__c 
                                       FROM CRM_PDD__c 
                                       WHERE CRM_Loan_Opportunity__c IN :appIds]) {
                                           if(pdd.CRM_Loan_Opportunity__c != null){
                                               appPDDMap.put(pdd.CRM_Loan_Opportunity__c, pdd);  
                                               loanStatusMap.put(pdd.CRM_Loan_Opportunity__c, pdd.CRM_Loan_Opportunity__r.CRM_Loan_Status__c);
                                           }                                                   
                                       }
                for (Case c : cases) {
                    if(c.CRM_App_Id__c != null){
                        String loanStatus = loanStatusMap.get(c.CRM_App_Id__c);
                        CRM_PDD__c pddDetail = appPDDMap.get(c.CRM_App_Id__c);
                        if (CRM_Constants.VAR_LOAN_STATUS_ACTIVE.equalsIgnoreCase(loanStatus) &&
                            Label.RTO_Authentication_Mail_Request.equalsIgnoreCase(c.CRM_Query_Descriptions__c)) {
                                c.addError(Label.CRM_RTO_Authentication_Loan_Validation_Error);
                            }  
                        if (Label.RTO_Authentication_Mail_Request.equals(c.CRM_Query_Descriptions__c) && 
                            (pddDetail == null || pddDetail.CRM_Engine_No__c == null || 
                             pddDetail.CRM_Chassis_No__c == null || pddDetail.CRM_Vehicle_Registration_No__c == null)) 
                        {
                            c.addError(Label.CRM_RTO_Authentication_PDD_Error);
                        }
                    }
                }
            }
        } catch (Exception e) {
            System.debug('An error occurred: ' + e.getMessage());
        }
    }
    /*****************************************************
* Method Name: Send_Email_Verification
* Author     : Khuldeep
* Description: This method is used to send email onced the case is created for email updation 
* Created Date: 29/02/2024 LCPS-205 
* Related Component : 
*****************************************************/
    public static void send_Email_Verification(List<case> CaseRecord) {
        List<Messaging.SingleEmailMessage> emailMessages = new List<Messaging.SingleEmailMessage>();
        List<Case> casesToUpdate = new List<Case>();//added by pavan LCPS-1087
        Map<String,OrgWideEmailAddress> owdMap = new Map<String,OrgWideEmailAddress>();
        
        for(OrgWideEmailAddress owea : [SELECT id, DisplayName, Address FROM OrgWideEmailAddress WHERE Address IN (:System.Label.CRM_CustomerCare_OWEA, :System.Label.CRM_Nodal_Officer_Email)] ){
            owdMap.put(owea.Address, owea);
        }
        Map<Id, Case> oldCaseMap=(Map<Id, Case>)trigger.oldMap;
        Map<Id, Case> newCaseMap=new Map<Id, Case>(CaseRecord);
        List<String> products = String.isNotBlank(Label.CRM_Loan_Products_To_Block) ? Label.CRM_Loan_Products_To_Block.split(',') : null;
        System.debug('oldCaseMap-->'+oldCaseMap +' '+'newCaseMap-->'+newCaseMap );
        List<Case> caseList = [SELECT id,Origin,CRM_Case_Source_Email__c,CRM_LAN_No__c,CaseNumber,CRM_New_Email_Id__c,CRM_Sub_Query_Descriptions__c,Status,CRM_Action_Status__c,CRM_Email_Communication_Language__c,CRM_Email_Verifed__c FROM Case WHERE id IN: newCaseMap.keySet() AND CRM_Product_Name__c NOT IN: Products];//Updated by pavan LCPS-1087
        Map<Id, String> caseIdToTemplateName = new Map<Id, String>();
        Set<String> templateNames = new Set<String>();
        
        if (!caseList.isEmpty()) {
            for (Case cas : caseList) {
                String templateName = Label.CRM_Email_Template_for_Email_Verification;
                if (String.isNotBlank(cas.CRM_Email_Communication_Language__c) &&
                    !cas.CRM_Email_Communication_Language__c.equalsIgnoreCase('English')) {
                        templateName += '_' + cas.CRM_Email_Communication_Language__c;
                    }
                templateNames.add(templateName);
                caseIdToTemplateName.put(cas.Id, templateName);
            }
        }
        
        Map<String, EmailTemplate> templatesMap = new Map<String, EmailTemplate>();
        for (EmailTemplate et : [
            SELECT HtmlValue, Name, Subject
            FROM EmailTemplate
            WHERE Name IN :templateNames]) {
                templatesMap.put(et.Name, et);
            }
        
        System.debug('caseList-->'+caseList);
        List<CRM_CreateEmail_Message.CRM_Request> listOfCaseAndTemplate = new List<CRM_CreateEmail_Message.CRM_Request>();
        CRM_CreateEmail_Message.CRM_Request recCreate = new CRM_CreateEmail_Message.CRM_Request();
        if (caseList.size() > 0 && caseList != null){
            for (case cas : caseList){
                	
                
                if ((oldCaseMap == null || oldCaseMap.isEmpty()) || (newCaseMap.get(cas.id).Status != oldCaseMap.get(cas.id).Status && newCaseMap.get(cas.id).Status.EqualsIgnoreCase('Working'))){
                    if (cas.CRM_New_Email_Id__c != null && cas.CRM_Sub_Query_Descriptions__c != null && cas.CRM_Sub_Query_Descriptions__c.EqualsIgnoreCase(Label.CRM_Email_Updation) && cas.Status != CRM_Constants.VAR_CLOSED && cas.Origin != 'Mobile app' && cas.CRM_Email_Verifed__c != true) {
                        Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();
                        Case casRec = new Case();
                        if(cas.CRM_Case_Source_Email__c != null) {
                            if (cas.CRM_Case_Source_Email__c?.EqualsIgnoreCase(System.label.CRM_Customer_care_Email)) {
                                email.setOrgWideEmailAddressId(owdMap.get(System.label.CRM_CustomerCare_OWEA).id);
                            }
                            else if(cas.CRM_Case_Source_Email__c?.EqualsIgnoreCase(System.label.CRM_Nodal_Officer_Email)){
                                email.setOrgWideEmailAddressId(owdMap.get(System.label.CRM_Nodal_Officer_Email).id);  
                            }
                        }
                        else if(cas.CRM_Case_Source_Email__c == null){
                            email.setOrgWideEmailAddressId(owdMap.get(System.label.CRM_CustomerCare_OWEA).id);  
                        }
                        email.setToAddresses(new String[] { cas.CRM_New_Email_Id__c });
                        email.setSaveAsActivity(false);
                        String templateName = caseIdToTemplateName.get(cas.Id);
                        EmailTemplate emailTemplate = templatesMap.get(templateName);
                        String body = emailTemplate.HtmlValue;
                        String verificationLink = Label.CRM_Email_Verification_Site+ cas.Id;
                        String finalVerficationLink = Label.CRM_ClickHereToVerifyEmailAddress_Content.replace(Label.CRM_VerifyLinkConstant, verificationLink);
                        body = body.replace(Label.CRM_Verification_Email_Link, finalVerficationLink);
                        body = body.replace(Label.CRM_Replace_EmailField, cas.CRM_LAN_No__c);
                        email.setHtmlBody(body);
                        email.Subject = emailTemplate.Subject.replace(Label.CRM_Replace_EmailField, cas.CRM_LAN_No__c).replace(Label.CRM_Replace_SubjectField, cas.CaseNumber);
                        emailMessages.add(email);
                        recCreate.caseid = cas.id;
                        recCreate.TemplateName = emailTemplate.Name;  
                        listOfCaseAndTemplate.add(recCreate);
                        casesToUpdate.add(cas);//added by pavan LCPS-1087
                    }
                }
            }
            try{
                if (!emailMessages.isEmpty() && !listOfCaseAndTemplate.isEmpty() && !Test.IsRunningTest()) {
                    Messaging.sendEmail(emailMessages);
                    CRM_CreateEmail_Message.SaveEmailData(listOfCaseAndTemplate);
                }
                 /*for (Case cas : casesToUpdate) {
                    if(cas.Status == CRM_Constants.VAR_CASE_STATUS_WORKING && cas.CRM_Email_Verifed__c != true){
                        cas.Status = CRM_Constants.VAR_Customer_Pending;
                    }                    
                }
        
                
                if (!casesToUpdate.isEmpty()) {
                    update casesToUpdate;//added by pavan LCPS-1087
                }*/
                
            }
            catch (Exception ex) {
                CRM_Integration_Log__c intLog = new CRM_Integration_Log__c(CRM_Flow_Name__c = CRM_Constants.VAR_RETEMAILNAME,CRM_Description__c = ex.getMessage() != null && ex.getMessage().length()> 32000 ? ex.getMessage().substring(0, 31999):ex.getMessage());
                Insert intLog;
            }
        }
    }
    
    
    /*****************************************************
* Method Name: updateCaseClosedByUser
* Author     : Khuldeep
* Description: This method is used to populate name and email of the user who closed the case record  
* Created Date: 17/04/2024 LCPS-517 
* Related Component : 
*****************************************************/    
    public static void updateCaseClosedByUser(List < Case > newCaseList, Map < Id, Case > oldCaseMap) {
        for(Case c : newCaseList){           
            	
            if((trigger.isInsert || (trigger.isUpdate && oldCaseMap?.get(c.Id)?.Status != c.Status)) 
               && c.Status == Label.CRM_Case_Status && c.CRM_Case_Closed_By_User__c == null){
                   c.CRM_Case_Closed_By_User__c = UserInfo.getUserId();    
            }
        }
    }
    /*****************************************************
* Method Name: updateCaseStatusForEmailVerification
* Author     : pavan
* Related Component : 
*****************************************************/  
    public static void updateCaseStatusForEmailVerification(
            List<Case> newCaseList,
            Map<Id, Case> oldCaseMap
        ) {
            for (Case c : newCaseList) {
        
                Boolean statusChangedToWorking =
                    Trigger.isInsert ||
                    (
                        Trigger.isUpdate &&
                        oldCaseMap?.get(c.Id)?.Status != c.Status
                    );
        
                if (
                    statusChangedToWorking &&
                    c.Status == CRM_Constants.VAR_CASE_STATUS_WORKING &&
                    c.CRM_New_Email_Id__c != null &&
                    c.CRM_Sub_Query_Descriptions__c != null &&
                    c.CRM_Sub_Query_Descriptions__c.equalsIgnoreCase(Label.CRM_Email_Updation) &&
                    c.Origin != 'Mobile app' &&
                    c.CRM_Email_Verifed__c != true
                ) {
                    c.Status = CRM_Constants.VAR_Customer_Pending;
                }
            }
    }
    /* Author : Birlasoft(Ritesh Jaiswal)  
Created On : 
Description: This method is used to update survey status to initiated once the case status is closed
JIRA US : https://herofincorp.atlassian.net/browse/EC20-98
Dependent Test Class : CRM_CaseTrigger_Helper_Test
*/
    public static void sendSurvey(List<case> newCaseList, Map<Id,Case> oldCaseMap){
        if(newCaseList.size() > 0){
            for(Case caseRecordVar : newCaseList){
                if((oldCaseMap == null && caseRecordVar?.Status == Label.CRM_Case_Status) ||
                   (oldCaseMap != null && String.isBlank(caseRecordVar?.CRM_Survey_Status__c) && caseRecordVar?.Status == Label.CRM_Case_Status && caseRecordVar?.Status != oldCaseMap.get(caseRecordVar.Id)?.Status)){
                       caseRecordVar.CRM_Survey_Status__c = Label.CRM_Litmus_Case_Status_Type;    
                   }
            }  
        }
    }
    public static void casependingbeforeinsert(List<Case> newCaseList) {
    CRM_PendingWithController.setPendingWith(newCaseList);
   }
    public static void casependingbeforeupdate(List<Case> newCaseList,Map<Id, Case> oldCaseMap) {
    List<Case> casesToProcess = new List<Case>();

    for (Case cs : newCaseList) {
        Case oldCase = oldCaseMap.get(cs.Id);

        if (cs.Status != oldCase.Status) {
            casesToProcess.add(cs);
        }
    }

    if (!casesToProcess.isEmpty()) {
        CRM_PendingWithController.setPendingWith(casesToProcess);
    }
 }
    
    /*****************************************************
* Method Name: checkCibilKeyword
* Author     : khuldeep 
* Description: This method is used to send email onced the case is created for email updation 
* Created Date: 03/05/2024 LCPS-205 
* Related Component : 
*****************************************************/   
    
    public static void checkCibilKeyword(List<case> CaseRecord) {
        String[] cibilKeywords = String.isNotBlank(Label.CRM_Check_Cibil_Keywords) ? Label.CRM_Check_Cibil_Keywords.split(',') : null;
        
        Map<Id, Case> oldCaseMap = (Map<Id, Case>)trigger.oldMap;
        Map<Id, Case> newCaseMap = (Map<Id, Case>)trigger.newMap;
        
        if (CaseRecord.size() > 0){
            for (Case record : CaseRecord) {
                if ((oldCaseMap == null || oldCaseMap.isEmpty()) || (newCaseMap.get(record.id).CRM_Action_Status__c != oldCaseMap.get(record.id).CRM_Action_Status__c && newCaseMap.get(record.id).CRM_Action_Status__c.EqualsIgnoreCase(Label.CRM_Accept_Case))){
                    for (String keyword : cibilKeywords) {
                        
                        if ((record.CRM_Problem_Description__c != null && record.CRM_Problem_Description__c?.toLowerCase().contains(keyword.trim().toLowerCase())) || (record.Description != null && record.Description?.toLowerCase().contains(keyword.trim().toLowerCase()))) {
                            record.CRM_Is_Cibil_Keyword__c = true;
                            break; 
                        }
                    }
                }
            }
        }
        
    }
    
    /*
// Added By Sadanand LCPS-473
public static void validationOnEditCrossGroupCases(Map<Id, SObject> newCaseMap, List<case> oldCaseList) {
List<String> profileNameList = System.Label.CRM_Profile_Name_For_Cross_Group_Validation.split(',');
List<User> currentUser = [SELECT Profile.Name FROM User WHERE Id = :UserInfo.getUserId() AND Profile.Name IN: profileNameList LIMIT 1];
Map<Id, String> caseRecordTypeMap = getCaseRecordTypeMap();
if (currentUser.size() > 0) {
for (Case caseRecord: oldCaseList) {
if ((currentUser[0].Profile.Name.toLowerCase().contains('corp') && 
!caseRecordTypeMap.get(caseRecord.RecordTypeId).toLowerCase().contains('corp')) || (
!currentUser[0].Profile.Name.toLowerCase().contains('corp') &&
caseRecordTypeMap.get(caseRecord.RecordTypeId).toLowerCase().contains('corp'))) {
newCaseMap.get(caseRecord.Id).addError(System.Label.CRM_Case_Cross_Group_Error);
}
}
}
}

public static Map<Id, String> getCaseRecordTypeMap() {
Map<Id, String> caseRecordTypeMap = new Map<Id, String>();
for(Schema.RecordTypeInfo recordTypeInfo : Schema.SObjectType.Case.getRecordTypeInfos()) {
caseRecordTypeMap.put(recordTypeInfo.getRecordTypeId(), recordTypeInfo.getName());
}
return caseRecordTypeMap;
}
// Added By Sadanand LCPS-473 Till Here
*/
    //Added by Akash for LCPS-941
    public static void syncChildFileToParent(List<Case> newCases, Map<Id, Case> oldMap) {
        Map<Id, Id> childToParentMap = new Map<Id, Id>();
        
        //Added by Akash for LCPS - 1016
        Set<String> validStatuses = new Set<String>{'manual case linking','auto case linking'};
            for (Case childCase : newCases) {
                Case oldCase = oldMap.get(childCase.Id);
                
                Boolean nowValid = childCase.ParentId != null && childCase.CRM_Action_Status__c != null &&
                    validStatuses.contains(String.valueOf(childCase.CRM_Action_Status__c).toLowerCase());
                
                Boolean wasValidBefore = oldCase.ParentId != null && oldCase.CRM_Action_Status__c != null &&
                    validStatuses.contains(String.valueOf(oldCase.CRM_Action_Status__c).toLowerCase());
                
                if (nowValid && !wasValidBefore) {
                    childToParentMap.put(childCase.Id, childCase.ParentId);
                }   
            }
        //Ended by Akash for LCPS - 1016
        
        if (childToParentMap.isEmpty()) {
            return;
        }
        Set<Id> childCaseIds = childToParentMap.keySet();
        Map<Id, Set<Id>> caseToEmailMap = new Map<Id, Set<Id>>();
        for (EmailMessage em : [
            SELECT Id, ParentId
            FROM EmailMessage
            WHERE ParentId IN :childCaseIds
        ]) {
            if (!caseToEmailMap.containsKey(em.ParentId)) {
                caseToEmailMap.put(em.ParentId, new Set<Id>());
            }
            caseToEmailMap.get(em.ParentId).add(em.Id);
        }
        Set<Id> linkedEntities = new Set<Id>();
        linkedEntities.addAll(childCaseIds); // direct case files
        for (Set<Id> emailIds : caseToEmailMap.values()) {
            linkedEntities.addAll(emailIds); // email files
        }
        List<ContentDocumentLink> childLinks = [
            SELECT ContentDocumentId, LinkedEntityId
            FROM ContentDocumentLink
            WHERE LinkedEntityId IN :linkedEntities
        ];
        Set<Id> parentIds = new Set<Id>(childToParentMap.values());
        Map<Id, Set<Id>> parentExistingDocs = new Map<Id, Set<Id>>();
        for (ContentDocumentLink link : [
            SELECT ContentDocumentId, LinkedEntityId
            FROM ContentDocumentLink
            WHERE LinkedEntityId IN :parentIds
        ]) {
            if (!parentExistingDocs.containsKey(link.LinkedEntityId)) {
                parentExistingDocs.put(link.LinkedEntityId, new Set<Id>());
            }
            parentExistingDocs.get(link.LinkedEntityId).add(link.ContentDocumentId);
        }
        
        List<ContentDocumentLink> newLinks = new List<ContentDocumentLink>();
        Set<String> insertedCombos = new Set<String>(); // extra safeguard
        
        for (ContentDocumentLink link : childLinks) {
            Id caseIdForLink;
            if (childCaseIds.contains(link.LinkedEntityId)) {
                caseIdForLink = link.LinkedEntityId;
            } 
            else {
                for (Id cId : caseToEmailMap.keySet()) {
                    if (caseToEmailMap.get(cId).contains(link.LinkedEntityId)) {
                        caseIdForLink = cId;
                        break;
                    }
                }
            }
            
            if (caseIdForLink == null) continue;
            
            Id parentId = childToParentMap.get(caseIdForLink);
            String comboKey = parentId + '_' + link.ContentDocumentId;
            
            // Skip if already linked or in same batch
            if ((parentExistingDocs.containsKey(parentId) &&
                 parentExistingDocs.get(parentId).contains(link.ContentDocumentId))
                || insertedCombos.contains(comboKey)) {
                    continue;
                }
            
            insertedCombos.add(comboKey);
            newLinks.add(new ContentDocumentLink(
                ContentDocumentId = link.ContentDocumentId,
                LinkedEntityId = parentId,
                ShareType = CRM_Constants.VAR_CONTENTDOC_V_SHARETYPE,
                Visibility = CRM_Constants.VAR_INTERNALUSERS 
            ));
        }
        if (!newLinks.isEmpty()) {
            insert newLinks;
        }
    }
    //Added by Akash for LCPS-943 converting s3 generic URLs
    public static void generatePreSignedUrl(List<Case> cases) {
        if (cases.isEmpty()) return;
        
        String customerSelfie = CRM_Constants.VAR_CUSTOMERLIVESELFIE;
        CRM_ProductVsNamedCredAWS_S3Mapping__mdt selfieData = CRM_ProductVsNamedCredAWS_S3Mapping__mdt.getInstance(customerSelfie);
        CRM_AWS_Credential__mdt aws = CRM_AWS_Credential__mdt.getInstance(selfieData.CRM_NamedCredential__c);
        String region    = aws.CRM_Bucket_Region__c;
        String accessKey = aws.CRM_Access_Key__c;
        String secretKey = aws.CRM_Secret_Key__c;
        
        for (Case c : cases) {
            try {
                if (String.isBlank(c.CRM_Customer_Live_Selfie__c) || c.CRM_Customer_Live_Selfie__c.startsWith(CRM_Constants.VAR_HTTP)) {
                    continue;
                }
                String s3Path = c.CRM_Customer_Live_Selfie__c.replace(CRM_Constants.VAR_S3SLASHES,'').replaceAll(CRM_Constants.VAR_SPECCHARS,''); 
                List<String> parts = s3Path.split('/');
                String bucket = parts[0];
                
                String key = '';
                for (Integer i = 1; i < parts.size(); i++) {
                    key += (i > 1 ? '/' : '') + parts[i];
                }
                
                Long expiresInSec = 604800; 
                String amzDate    = Datetime.now().formatGmt(CRM_Constants.VAR_YRMDHS);
                String dateStamp  = Datetime.now().formatGmt(CRM_Constants.VAR_DTFORMT);
                
                String method = CRM_Constants.VAR_GET;
                String host   = bucket + CRM_Constants.VAR_S3DOT + region + CRM_Constants.VAR_AMAZONAWS;
                String canonicalUri = CRM_Constants.VAR_Forward_Slash + key;
                String credentialScope = dateStamp + CRM_Constants.VAR_Forward_Slash + region + CRM_Constants.VAR_AWSREQ;
                String signedHeaders = CRM_Constants.VAR_HOST;
                String algorithm = CRM_Constants.VAR_AWSSHA;
                
                String canonicalQueryString = CRM_Constants.VAR_AWSALG + algorithm
                    + CRM_Constants.VAR_AWSCREDS + EncodingUtil.urlEncode(accessKey + CRM_Constants.VAR_Forward_Slash + credentialScope, CRM_Constants.VAR_UTF)
                    + CRM_Constants.VAR_AWS_Date_Prefix + amzDate
                    + CRM_Constants.VAR_AWS_Date_Exp_Prefix + expiresInSec
                    + CRM_Constants.VAR_AWSSIGNEDHEADERS + signedHeaders;
                
                String canonicalRequest = method + CRM_Constants.VAR_LINE_BREAK +
                    canonicalUri + CRM_Constants.VAR_LINE_BREAK +
                    canonicalQueryString + CRM_Constants.VAR_LINE_BREAK +
                    CRM_Constants.VAR_HOSTSEMC + host + CRM_Constants.VAR_NN +
                    signedHeaders + CRM_Constants.VAR_LINE_BREAK +
                    CRM_Constants.VAR_UNPAY;
                
                String stringToSign = algorithm + CRM_Constants.VAR_LINE_BREAK +
                    amzDate + CRM_Constants.VAR_LINE_BREAK +
                    credentialScope + CRM_Constants.VAR_LINE_BREAK +
                    EncodingUtil.convertToHex(Crypto.generateDigest(CRM_Constants.VAR_SHA, Blob.valueOf(canonicalRequest)));
                
                Blob kDate    = Crypto.generateMac(CRM_Constants.VAR_ALGO, Blob.valueOf(dateStamp), Blob.valueOf(CRM_Constants.VAR_AWS4 + secretKey));
                Blob kRegion  = Crypto.generateMac(CRM_Constants.VAR_ALGO, Blob.valueOf(region), kDate);
                Blob kService = Crypto.generateMac(CRM_Constants.VAR_ALGO, Blob.valueOf(CRM_Constants.VAR_S3), kRegion);
                Blob kSigning = Crypto.generateMac(CRM_Constants.VAR_ALGO, Blob.valueOf(CRM_Constants.VAR_AWS4REQ), kService);
                
                String signature = EncodingUtil.convertToHex(
                    Crypto.generateMac(CRM_Constants.VAR_ALGO, Blob.valueOf(stringToSign), kSigning)
                );
                
c.CRM_Customer_Live_Selfie__c = CRM_Constants.VAR_HTTPS + host + canonicalUri + CRM_Constants.VAR_QMARK + canonicalQueryString + CRM_Constants.VAR_AWS_Signature_Prefix + signature;
                
            } catch (Exception error) {
                String errorMessage = error.getMessage();
                CRM_Integration_Log__c intLog = new CRM_Integration_Log__c(
                    CRM_Flow_Name__c   = CRM_Constants.VAR_CUSTOMERLIVESELFIE, 
                    CRM_Description__c = errorMessage != null && errorMessage.length() > 32000 
                    ? errorMessage.substring(0, 31999) 
                    : errorMessage
                );
                insert intLog;
            }
        }
    }
    
    @future(callout=true)
    public static void triggerSOAForAPICases(Set<Id> caseIds) {
        
        if (caseIds == null || caseIds.isEmpty()) {
            return;
        }
        Set<String> excludedProducts = new Set<String>();
        if (String.isNotBlank(Label.CRM_EMI_Hold_Request_Exclude_Products)) {
            for (String prod : Label.CRM_EMI_Hold_Request_Exclude_Products.split(',')) {
                excludedProducts.add(prod.trim());
            }
        }
        
        Set<String> allowedOrigins = new Set<String>();
        if (String.isNotBlank(Label.CRM_CaseInsertionOrigins)) {
            for (String orgVal : Label.CRM_CaseInsertionOrigins.split(',')) {
                allowedOrigins.add(orgVal.trim());
            }
        }
        List<Case> cases = [SELECT Id, CRM_App_Id__c, CRM_Sub_Query_Descriptions__c, CRM_App_Id__r.CRM_Product__c, CRM_App_Id__r.CRM_Disbursal_Date__c, Status, CRM_Query_Type__c, Origin FROM Case
                            WHERE Id IN :caseIds
                            AND CRM_Sub_Query_Descriptions__c = :CRM_GenerateDoc_Constants.VAR_EMI_HOLD_REQUEST
                            AND Status = :CRM_Constants.VAR_CASE_STATUS_WORKING
                            AND CRM_Query_Type__c = :CRM_Constants.VAR_Case_STATUS_REQUEST
                            AND CRM_Digi_KYC_URL__c = null
                            AND CRM_App_Id__r.CRM_Product__c NOT IN :excludedProducts
                            AND Origin IN :allowedOrigins];
        
        for (Case c : cases) {
            if (c.CRM_App_Id__c == null || c.CRM_App_Id__r.CRM_Disbursal_Date__c == null) {
                continue;
            }
            
            CRM_SoaPreivewForLoanCtrl.SOARequestWrapper req = new CRM_SoaPreivewForLoanCtrl.SOARequestWrapper();
            req.loanId   = c.CRM_App_Id__c;
            req.startDate = String.valueOf(c.CRM_App_Id__r.CRM_Disbursal_Date__c);
            req.endDate   = String.valueOf(Date.today());
            req.subQuery  = c.CRM_Sub_Query_Descriptions__c;
            
            try {
                CRM_SoaPreivewForLoanCtrl.generateSOAFromLoanId(req);
            } catch (Exception e) {
                System.debug('SOA Error: ' + e.getMessage());
            }
        }
    }
    @future(callout=true)
    public static void triggerSOAForProcessingOfRefundCases(Set<Id> caseIds) {
        
        if (caseIds == null || caseIds.isEmpty()) {
            return;
        }
        Set<String> allowedOrigins = new Set<String>();
        if (String.isNotBlank(Label.CRM_CaseInsertionOrigins)) {
            for (String orgVal : Label.CRM_CaseInsertionOrigins.split(',')) {
                allowedOrigins.add(orgVal.trim());
            }
        }
        List<Case> cases = [SELECT Id, CRM_App_Id__c, CRM_Sub_Query_Descriptions__c, CRM_App_Id__r.CRM_Product__c, CRM_App_Id__r.CRM_Disbursal_Date__c, Status, CRM_Query_Type__c, Origin FROM Case
                            WHERE Id IN :caseIds
                            AND CRM_Sub_Query_Descriptions__c = :CRM_Constants.VAR_PRC_REFUND
                            AND Status = :CRM_Constants.VAR_CASE_STATUS_WORKING
                            AND CRM_Query_Type__c = :CRM_Constants.VAR_Case_STATUS_REQUEST
                            AND CRM_Digi_KYC_URL__c = null
                            AND Origin IN :allowedOrigins];
        
        for (Case c : cases) {
            if (c.CRM_App_Id__c == null || c.CRM_App_Id__r.CRM_Disbursal_Date__c == null) {
                continue;
            }
            
            CRM_SoaPreivewForLoanCtrl.SOARequestWrapper req = new CRM_SoaPreivewForLoanCtrl.SOARequestWrapper();
            req.loanId   = c.CRM_App_Id__c;
            req.startDate = String.valueOf(c.CRM_App_Id__r.CRM_Disbursal_Date__c);
            req.endDate   = String.valueOf(Date.today());
            req.subQuery  = c.CRM_Sub_Query_Descriptions__c;
            
            try {
                CRM_SoaPreivewForLoanCtrl.generateSOAFromLoanId(req);
            } catch (Exception e) {
                System.debug('SOA Error: ' + e.getMessage());
            }
        }
    }
    
    //LCPS-1041 Added by Keerthana
    public static void handleRepeatCases(List<Case> newCases, Map<Id, Case> oldCaseMap) {
        
        Set<String> lanNumbers = new Set<String>();
        Set<String> phones = new Set<String>();
        Set<String> emails = new Set<String>();
        Set<String> subQueries = new Set<String>();
        Set<Id> currentCaseIds = new Set<Id>();
        
        List<Case> casesToProcess = new List<Case>();
        Map<String, Case> latestCaseMap = new Map<String, Case>();
        
        Integer dayLimit = Integer.valueOf(Label.CRM_Days_Gap_For_Next_Case_Creation);
        Date today = Date.today();
        Date cutoffDate = today.addDays(-dayLimit);
        
        Set<String> digitalOrigins = new Set<String>(Label.CRM_DigitalOrigins.split(','));
        
        try {
            for (Case c : newCases) {
                if (c.Id != null) {
                    currentCaseIds.add(c.Id);
                }
                
                if (oldCaseMap != null && oldCaseMap.containsKey(c.Id) && !hasRepeatFieldsChanged(oldCaseMap.get(c.Id), c)) {
                    continue;
                }
                
                casesToProcess.add(c);
                
                if (String.isNotBlank(c.CRM_LAN_No__c)) {
                    lanNumbers.add(c.CRM_LAN_No__c);
                }
                
                if (String.isNotBlank(c.CRM_Call_Back_No__c)) {
                    phones.add(c.CRM_Call_Back_No__c);
                }
                
                if (String.isNotBlank(c.SuppliedEmail)) {
                    emails.add(c.SuppliedEmail.toLowerCase());
                }
                
                if (String.isNotBlank(c.CRM_Sub_Query_Descriptions__c)) {
                    subQueries.add(c.CRM_Sub_Query_Descriptions__c);
                }
            }
            
            if (casesToProcess.isEmpty()) {
                return;
            }
            
            List<Case> existingCases = [SELECT Id, CaseNumber, CRM_LAN_No__c, CRM_Call_Back_No__c,SuppliedEmail, CRM_Sub_Query_Descriptions__c, CRM_Query_Type__c, CRM_Repeat_Count__c, CreatedDate, ClosedDate FROM Case WHERE CreatedDate >= :cutoffDate AND CRM_Sub_Query_Descriptions__c IN :subQueries AND (
                CRM_LAN_No__c IN :lanNumbers OR CRM_Call_Back_No__c IN :phones OR SuppliedEmail IN :emails) AND Id NOT IN :currentCaseIds ORDER BY CreatedDate DESC ];
            
            for (Case oldCase : existingCases) {
                
                String key = getcustomerIdentifierKey(oldCase);
                if (key != null && !latestCaseMap.containsKey(key)) {
                    latestCaseMap.put(key, oldCase);
                }
            }
            for (Case newCase : casesToProcess) {
                newCase.CRM_Case_Origin_Type__c = digitalOrigins.contains(newCase.Origin) ? 'Digital': 'Non-Digital';
                String key = getcustomerIdentifierKey(newCase);
                if (key == null) {
                    continue;
                }
                Case previousCase = latestCaseMap.get(key);
                if (previousCase == null) {
                    continue;
                }
                
                Integer gapDays = previousCase.CreatedDate.date().daysBetween(today);
                if (gapDays <= dayLimit) {
                    newCase.CRM_Is_Repeat__c = true;
                    newCase.CRM_Repeat_Flag_Date__c = System.now();
                    newCase.CRM_Days_Gap__c = gapDays;
                    newCase.CRM_Repeat_Count__c = previousCase.CRM_Repeat_Count__c == null ? 1: previousCase.CRM_Repeat_Count__c.intValue() + 1;
                    if ((previousCase.CRM_Query_Type__c == CRM_Constants.VAR_QUERY_TYPE_REQUEST || previousCase.CRM_Query_Type__c == CRM_Constants.VAR_QUERY_TYPE_ENQUIRY) && newCase.CRM_Query_Type__c == CRM_Constants.VAR_QUERY_TYPE_COMPLAINT) {
                        newCase.CRM_Is_Conversion__c = true;
                    }
                }
            }
            
        } catch (Exception ex) {
            
            Map<String, Object> fieldsToInsertIntLog = new Map<String, Object>{
                CRM_Constants.VAR_CRM_FLOW_NAME => CRM_GenerateDoc_Constants.VAR_REPEAT_CONVERSION,
                    CRM_Constants.VAR_CRM_DESCRITPION => ex.getMessage()
                    };
                        
                        CRM_CalloutUtil.logIntegrationError(fieldsToInsertIntLog);
        }
    }
    @TestVisible
    private static Boolean hasRepeatFieldsChanged(Case oldCase, Case newCase) {
        
        return oldCase.CRM_LAN_No__c != newCase.CRM_LAN_No__c ||
            oldCase.CRM_Call_Back_No__c != newCase.CRM_Call_Back_No__c ||
            oldCase.SuppliedEmail != newCase.SuppliedEmail ||
            oldCase.CRM_Sub_Query_Descriptions__c != newCase.CRM_Sub_Query_Descriptions__c ||
            oldCase.CRM_Query_Type__c != newCase.CRM_Query_Type__c;
    }
    private static String getcustomerIdentifierKey(Case c) {
        
        String customerIdentifier;
        
        if (String.isNotBlank(c.CRM_LAN_No__c)) {
            customerIdentifier = c.CRM_LAN_No__c;
        }
        else if (String.isNotBlank(c.CRM_Call_Back_No__c)) {
            customerIdentifier = c.CRM_Call_Back_No__c;
        }
        else if (String.isNotBlank(c.SuppliedEmail)) {
            customerIdentifier = c.SuppliedEmail.toLowerCase();
        }
        
        if (String.isBlank(customerIdentifier)) {
            return null;
        }
        
        c.CRM_Customer_Identifier__c = customerIdentifier;
        
        return customerIdentifier + '|' + c.CRM_Sub_Query_Descriptions__c;
    }
      private static Boolean isIvrCallLogCase(Case c) {
        return c != null
            && CRM_Constants.VAR_ORIGIN_IVR.equalsIgnoreCase(c.Origin)
            && c.CRM_IVR_Call_Log__c != null;
    }

    /*****************************************************
* Method Name: applyCasePrimaryToCallLog
* Description: On Case after-insert, stamps Call Log Case__c for IVR Cases linked via
*              CRM_IVR_Call_Log__c. Primary Case is chosen without CRM_Case_Primary__c:
*              Agent Transferred (Transfer to Agent) preferred; otherwise the newest Case
*              for that Call Log. Cross-object Call Log update only — no Case field updates.
*****************************************************/
    public static void applyCasePrimaryToCallLog(List<Case> newCases) {
        if (newCases == null || newCases.isEmpty()) {
            return;
        }

        Set<Id> callLogIds = new Set<Id>();
        for (Case caseRec : newCases) {
            if (caseRec == null || caseRec.CRM_IVR_Call_Log__c == null) {
                continue;
            }
            if (
                String.isBlank(caseRec.Origin) ||
                CRM_Constants.VAR_ORIGIN_IVR.equalsIgnoreCase(caseRec.Origin)
            ) {
                callLogIds.add(caseRec.CRM_IVR_Call_Log__c);
            }
        }
        if (callLogIds.isEmpty()) {
            return;
        }

        Map<Id, Id> callLogIdToPrimaryCaseId = resolveIvrPrimaryCaseIdByCallLog(callLogIds);
        if (callLogIdToPrimaryCaseId.isEmpty()) {
            return;
        }

        List<tdc_360CTI__Call_Log__c> callLogsToUpdate = new List<tdc_360CTI__Call_Log__c>();
        for (Id callLogId : callLogIdToPrimaryCaseId.keySet()) {
            callLogsToUpdate.add(new tdc_360CTI__Call_Log__c(
                Id = callLogId,
                Case__c = callLogIdToPrimaryCaseId.get(callLogId)
            ));
        }
        update callLogsToUpdate;
    }

    /**
     * Picks Call Log → primary Case Id: Agent Transferred preferred, else newest Case.
     */
    private static Map<Id, Id> resolveIvrPrimaryCaseIdByCallLog(Set<Id> callLogIds) {
        Map<Id, Id> primaryByCallLogId = new Map<Id, Id>();
        if (callLogIds == null || callLogIds.isEmpty()) {
            return primaryByCallLogId;
        }

        Map<Id, Id> agentTransferredByCallLogId = new Map<Id, Id>();
        Map<Id, Id> newestCaseByCallLogId = new Map<Id, Id>();
        for (Case ivrCase : [
            SELECT Id, CRM_IVR_Call_Log__c, CRM_Sub_Query_Descriptions__c, Subject, CreatedDate
            FROM Case
            WHERE CRM_IVR_Call_Log__c IN :callLogIds
            ORDER BY CreatedDate ASC
        ]) {
            Id callLogId = ivrCase.CRM_IVR_Call_Log__c;
            if (callLogId == null) {
                continue;
            }
            newestCaseByCallLogId.put(callLogId, ivrCase.Id);
            if (isAgentTransferredIvrCase(ivrCase)) {
                agentTransferredByCallLogId.put(callLogId, ivrCase.Id);
            }
        }

        for (Id callLogId : callLogIds) {
            if (agentTransferredByCallLogId.containsKey(callLogId)) {
                primaryByCallLogId.put(callLogId, agentTransferredByCallLogId.get(callLogId));
            } else if (newestCaseByCallLogId.containsKey(callLogId)) {
                primaryByCallLogId.put(callLogId, newestCaseByCallLogId.get(callLogId));
            }
        }
        return primaryByCallLogId;
    }

    private static Boolean isAgentTransferredIvrCase(Case ivrCase) {
        if (ivrCase == null) {
            return false;
        }
        String subQuery = ivrCase.CRM_Sub_Query_Descriptions__c;
        String subject = ivrCase.Subject;
        String transferPhrase = CRM_Constants.VAR_TRANSFER_TO_AGENT;
        return (!String.isBlank(subQuery) && subQuery.equalsIgnoreCase(transferPhrase))
            || (!String.isBlank(subject) && subject.equalsIgnoreCase(transferPhrase));
    }
//LCPS -1033 Added bu Keerthana
 @future(callout=true)
public static void triggerFCAPIForTaskCreation(Set<Id> caseIds) {
    
    if (caseIds == null || caseIds.isEmpty()) {
            return;
        }
    List<Case> cases = [SELECT Id, CRM_App_Id__c, CRM_Sub_Query_Descriptions__c, CRM_Query_Descriptions__c, Status, CRM_Query_Type__c,CRM_Mode_Of_Delivery__c, Origin,CRM_App_Id__r.CRM_LMS_ApplicationId__c,AccountId,CRM_App_Id__r.CRM_LAN_Loan_Account_No__c,CRM_Case_Action__c,CRM_Solution_Details__c,CRM_Auto_Closure__c FROM Case
                            WHERE Id IN :caseIds
                            AND CRM_Sub_Query_Descriptions__c =: CRM_GenerateDoc_Constants.CRM_SUBQUERY_DESCRIPTION AND CRM_Query_Descriptions__c =: CRM_GenerateDoc_Constants.CRM_QUERY_DESCRIPTION
                            AND RecordType.name =: CRM_GenerateDoc_Constants.CRM_RECORD_TYPE];
    if (!cases.isEmpty()) {
        CRM_FCTaskCreationCtrl.processCases(cases);
    }
    
}
    /*public static void shareCasesWithIOUsers(List<Case> caseList) {
        if (caseList == null || caseList.isEmpty()) {
            return;
        }
        
        Set<Id> caseIdsSet = new Set<Id>();
        for (Case c : caseList) {
            if (c.Id != null) {
                caseIdsSet.add(c.Id);
            }
        }
        
        if (caseIdsSet.isEmpty()) {
            return;
        }
        
        List<Group> queues = [SELECT Id FROM Group WHERE Type =: CRM_Constants.VAR_QUEUE AND DeveloperName =: System.Label.CRM_Queue LIMIT 1];
        
        if (queues.isEmpty()) {
            System.debug(LoggingLevel.ERROR, 'IO Queue not found.');
            return;
        }
        
        Id ioQueueId = queues[0].Id;
        Set<Id> queueUserIds = new Set<Id>();
        
        for (GroupMember gm : [SELECT UserOrGroupId FROM GroupMember WHERE GroupId = :ioQueueId]) {
            if (gm.UserOrGroupId.getSObjectType() == User.SObjectType) {
                queueUserIds.add(gm.UserOrGroupId);
            }
        }
        
        Map<String, Set<Id>> usersByProfileType = new Map<String, Set<Id>>{CRM_Constants.VAR_RETAIL_VALUE => new Set<Id>(),CRM_Constants.VAR_CORPORATE_RECORD_TYPE_VALUE => new Set<Id>()};
            Set<String> eligibleProfileNames = new Set<String>{
                CRM_Constants.VAR_CASEWORKFLOW,
                    CRM_GenerateDoc_Constants.CRM_PROFILE_MANAGER,
                    CRM_Constants.VAR_CORPORATECASEWORKFLOW,
                    CRM_GenerateDoc_Constants.CRM_PROFILE_CORP_MANAGER
                    };
                        
                        for (User u : [SELECT Id, Profile.Name FROM User WHERE Id IN :queueUserIds AND IsActive = true
                                       AND Profile.Name IN :eligibleProfileNames]) {
                                           if (u.Profile.Name == CRM_Constants.VAR_CASEWORKFLOW ||u.Profile.Name == CRM_GenerateDoc_Constants.CRM_PROFILE_MANAGER) {
                                               usersByProfileType.get(CRM_Constants.VAR_RETAIL_VALUE).add(u.Id);
                                           } else {
                                               usersByProfileType.get(CRM_Constants.VAR_CORPORATE_RECORD_TYPE_VALUE).add(u.Id);
                                           }
                                       }
        
        Map<String, Schema.RecordTypeInfo> recordTypesByDeveloperName =
            Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName();
        
        Map<String, Id> recordTypeIds = new Map<String, Id>();
        
        if (recordTypesByDeveloperName.containsKey(CRM_Constants.VAR_RETAIL_VALUE)) {
            recordTypeIds.put(
                CRM_Constants.VAR_RETAIL_VALUE,
                recordTypesByDeveloperName.get(CRM_Constants.VAR_RETAIL_VALUE).getRecordTypeId()
            );
        }
        
        if (recordTypesByDeveloperName.containsKey(CRM_Constants.VAR_CORPORATE_RECORD_TYPE_VALUE)) {
            recordTypeIds.put(
                CRM_Constants.VAR_CORPORATE_RECORD_TYPE_VALUE,
                recordTypesByDeveloperName.get(CRM_Constants.VAR_CORPORATE_RECORD_TYPE_VALUE).getRecordTypeId()
            );
        }
        
        Map<Id, Set<Id>> eligibleUsersByCase = new Map<Id, Set<Id>>();
        Set<Id> candidateCaseIds = new Set<Id>();
        Set<Id> candidateUserIds = new Set<Id>();
        
        for (Case c : caseList) {
            if (c.Id == null || !caseIdsSet.contains(c.Id)) {
                continue;
            }
            Set<Id> eligibleUsers = new Set<Id>();
            
            if (recordTypeIds.get(CRM_Constants.VAR_RETAIL_VALUE) != null && c.RecordTypeId == recordTypeIds.get(CRM_Constants.VAR_RETAIL_VALUE)) {
                eligibleUsers.addAll(usersByProfileType.get(CRM_Constants.VAR_RETAIL_VALUE));
            } else if (recordTypeIds.get(CRM_Constants.VAR_CORPORATE_RECORD_TYPE_VALUE) != null &&c.RecordTypeId == recordTypeIds.get(CRM_Constants.VAR_CORPORATE_RECORD_TYPE_VALUE)) {
                eligibleUsers.addAll(usersByProfileType.get(CRM_Constants.VAR_CORPORATE_RECORD_TYPE_VALUE));
            }
            
            if (!eligibleUsers.isEmpty()) {
                eligibleUsersByCase.put(c.Id, eligibleUsers);
                candidateCaseIds.add(c.Id);
                candidateUserIds.addAll(eligibleUsers);
            }
        }
        
        if (candidateCaseIds.isEmpty() || candidateUserIds.isEmpty()) {
            return;
        }
        
        Set<String> existingKeys = new Set<String>();
        
        for (CaseShare cs : [ SELECT CaseId, UserOrGroupId FROM CaseShare WHERE CaseId IN :candidateCaseIds 
                             AND UserOrGroupId IN :candidateUserIds AND CaseAccessLevel = 'Edit']) {
                                 existingKeys.add(String.valueOf(cs.CaseId) + '-' +String.valueOf(cs.UserOrGroupId));
                             }
        
        List<CaseShare> sharesToInsert = new List<CaseShare>();
        for (Id caseId : eligibleUsersByCase.keySet()) {
            sharesToInsert.addAll(buildMissingSharesForCase(caseId,eligibleUsersByCase.get(caseId),existingKeys));
        }
        
        if (!sharesToInsert.isEmpty()) {
            Database.SaveResult[] results =Database.insert(sharesToInsert, false);
            
            for (Integer i = 0; i < results.size(); i++) {
                if (!results[i].isSuccess()) {
                    System.debug(
                        LoggingLevel.ERROR,
                        'CaseShare insert failed. CaseId=' +
                        sharesToInsert[i].CaseId +
                        ', UserId=' +
                        sharesToInsert[i].UserOrGroupId +
                        ', Errors=' + results[i].getErrors()
                    );
                }
            }
        }
    }
    
    
    private static List<CaseShare> buildMissingSharesForCase(Id caseId,Set<Id> userIds,Set<String> existingKeys) {
        List<CaseShare> shares = new List<CaseShare>();
        
        for (Id userId : userIds) {
            String key = String.valueOf(caseId) + '-' +
                String.valueOf(userId);
            
            if (!existingKeys.contains(key)) {
                shares.add(new CaseShare(
                    CaseId = caseId,
                    UserOrGroupId = userId,
                    CaseAccessLevel = 'Edit',
                    RowCause = Schema.CaseShare.RowCause.Manual
                ));
                existingKeys.add(key);
            }
        }
        
        return shares;
    }*/

}
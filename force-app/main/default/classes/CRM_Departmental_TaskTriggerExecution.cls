/*
Class Name    		:	CRM_Departmental_TaskTriggerExecution
Created By    		:	Birlasoft
Creation date 		:	1/10/2023
Description   		: 	 
Change details		:
*/
public without sharing class CRM_Departmental_TaskTriggerExecution {
    
    Public Final Static String CONSTANT = CRM_Constants.VAR_CONSTANT;
    Public Final Static String VARIABLE = CRM_Constants.VAR_VARIABLE;
    Public Final Static String CALCULATE = CRM_Constants.VAR_CALCULATE;
    
    /*****************************************************
* Method Name: handleRetailContactUpdate
* Author     : 
* Description: This method is used to make Callout and Update Reatil Contact
* Created Date: 02/07/2023
* Related Component : 
*****************************************************/
    public static void handleRetailContactUpdate(List < Departmental_Task__c > departmentList) {
        Set<Id> addDeptSet = new Set<Id>();
        String actionName = '';
        List<Case> caseToupdateList = new List<Case>();
        for (Departmental_Task__c deptRecord: departmentList) {
            if ((deptRecord.CRM_Department_Activity__c == CRM_Constants.VAR_RETCONACTIVITY && deptRecord.Name == CRM_Constants.VAR_RETCONNAME) ||
                (deptRecord.CRM_Department_Activity__c == CRM_Constants.VAR_RETEMAILACT && deptRecord.Name == CRM_Constants.VAR_RETEMAILNAME)) {
                    addDeptSet.add(deptRecord.Id);
                    actionName = System.Label.CRM_ContactUpdate;
                }
        }
        if(!addDeptSet.isEmpty()){
            generateJSON(addDeptSet, actionName); 
        }
    }
    
    /*****************************************************
* Method Name: handleAddressUpdate
* Author     : 
* Description: This method is used to make Callout
* Created Date: 14/02/2023
* Related Component : 
*****************************************************/
    public static void handleAddressUpdate(List < Departmental_Task__c > departmentList, Map < Id, Departmental_Task__c > oldMapRecord) {
        Set<Id> addDeptSet = new Set<Id>();
        String actionName = '';
        for (Departmental_Task__c deptRecord: departmentList) {
            Departmental_Task__c oldRecord = oldMapRecord != null ? oldMapRecord.get(deptRecord.Id) : null;
            if ((String.isBlank(deptRecord.CRM_Department_Action_on_Activity__c) &&
                deptRecord.CRM_Department_Activity__c == CRM_Constants.VAR_DIGIKYCInvestigationTask && 
                deptRecord.CRM_Status_Of_Investigation__c == CRM_Constants.VAR_Identified && oldRecord != null && oldRecord.CRM_Status_Of_Investigation__c != CRM_Constants.VAR_Identified) ||  
                (// LCPS-1039 Starts
                    ( deptRecord.CRM_Sub_Query_Description__c == CRM_Constants.VAR_MANUAL_ADDRESS_CHANGE ||
                        deptRecord.CRM_Sub_Query_Description__c == CRM_Constants.VAR_MANUAL_RE_KYC) && ( deptRecord.Name == CRM_Constants.VAR_ADDRESS_APPROVAL_TASK ||
                        deptRecord.Name == CRM_Constants.VAR_RE_KYC_APPROVAL_TASK ) &&
                    deptRecord.CRM_CPV_Status__c == CRM_Constants.VAR_PurgingFlagYes &&
                    oldRecord != null &&
                    oldRecord.CRM_CPV_Status__c != CRM_Constants.VAR_PurgingFlagYes &&
                    deptRecord.CRM_Department_Action_on_Activity__c == CRM_Constants.VAR_APPROVE  ) ||
                // LCPS-1039 Ends)
                (deptRecord.CRM_Department_Action_on_Activity__c == System.Label.CRM_WorkOrder_Address &&
                (oldRecord == null || (oldRecord != null &&  oldRecord.CRM_Department_Action_on_Activity__c != System.Label.CRM_WorkOrder_Address)) &&
                deptRecord.CRM_Sub_Query_Description__c != CRM_Constants.VAR_MANUAL_ADDRESS_CHANGE &&
                deptRecord.CRM_Sub_Query_Description__c != CRM_Constants.VAR_MANUAL_RE_KYC &&
                (deptRecord.CRM_Department_Activity__c == System.Label.CRM_Address_Approve_Change ||   // LCPS-1039
                deptRecord.CRM_Department_Activity__c == System.Label.CRM_Corporate_Address_Change ||  // LCPS-1039
                deptRecord.CRM_Department_Activity__c == CRM_Constants.VAR_DIGI_KYC)) ||
                (deptRecord?.CRM_Department_Action_on_Activity__c == CRM_Constants.VAR_APPROVE &&  
                deptRecord.Name == CRM_Constants.VAR_ADDRESS_APPROVAL_TASK &&
                oldRecord?.CRM_Department_Action_on_Activity__c != CRM_Constants.VAR_APPROVE) && 
                ( deptRecord.CRM_Sub_Query_Description__c == Label.CRM_AddressChangeRequest ||
                  deptRecord.CRM_Sub_Query_Description__c == CRM_Constants.VAR_RE_KYC )) { // Updated by Sadanand LCPS-731
                    addDeptSet.add(deptRecord.Id);
                    actionName = System.Label.CRM_Address;
                }
            if ((String.isBlank(deptRecord.CRM_Department_Action_on_Activity__c) &&
            deptRecord.CRM_Department_Activity__c == CRM_Constants.VAR_DIGIKYCInvestigationTask && 
            deptRecord.CRM_Status_Of_Investigation__c == CRM_Constants.VAR_Identified && oldRecord != null && oldRecord.CRM_Status_Of_Investigation__c != CRM_Constants.VAR_Identified && deptRecord.CRM_Sub_Query_Description__c == CRM_Constants.VAR_Contact_Number_Updation)  ||
                (deptRecord.CRM_Department_Action_on_Activity__c == System.Label.CRM_WorkOrder_Address &&
                (oldRecord == null || (oldRecord != null && oldRecord.CRM_Department_Action_on_Activity__c != System.Label.CRM_WorkOrder_Address)) &&
                (deptRecord.CRM_Department_Activity__c == System.Label.CRM_Contact_Number_Change ||
                deptRecord.CRM_Department_Activity__c == CRM_Constants.VAR_UPDOFEMAIL ||
                (deptRecord.CRM_Department_Activity__c == CRM_Constants.VAR_DIGI_KYC &&  deptRecord.CRM_Sub_Query_Description__c == CRM_Constants.VAR_Contact_Number_Updation)))) {  // Updated by Sadanand LCPS-731
                    addDeptSet.add(deptRecord.Id);
                    actionName = System.Label.CRM_ContactUpdate;
                }
        }
        if(!addDeptSet.isEmpty()){
            generateJSON(addDeptSet, actionName); 
        }
    }
    
    /*****************************************************
* Method Name: handlePddApproval
* Author     : 
* Description: This method is used to make Callout
* Created Date: 21/03/2023
* Related Component : 
*****************************************************/
    public static void handlePddApproval(List < Departmental_Task__c > departmentList, Map < Id, Departmental_Task__c > oldMapRecord) {
        Set<Id> pddDeptRejectSet = new Set<Id>();  // Added by Sadanand for LCPS 139
        Set<Id> closeIdSet = new Set<Id>();
        Set<Id> pddDeptSet = new Set<Id>();
        for (Departmental_Task__c deptRecord: departmentList) {
            Departmental_Task__c oldRecord = oldMapRecord.get(deptRecord.Id);
            if (deptRecord.CRM_Department_Activity__c == System.Label.CRM_PDD_Approval && deptRecord.CRM_Department_Action_on_Activity__c == System.Label.CRM_PDD_Approval_Approved &&
                oldRecord.CRM_Department_Action_on_Activity__c != System.Label.CRM_PDD_Approval_Approved && deptRecord.CRM_Sub_Query_Description__c != System.Label.CRM_NOC_For_Wrong_Hypothecation) {
                    pddDeptSet.add(deptRecord.Id);
                }
            if (deptRecord.CRM_Department_Activity__c == System.Label.CRM_PDD_Approval && deptRecord.CRM_Department_Action_on_Activity__c == System.Label.CRM_PDD_Approval_Reject &&
                oldRecord.CRM_Department_Action_on_Activity__c != System.Label.CRM_PDD_Approval_Reject && (String.isEmpty(deptRecord.CRM_Integration_Status__c) || deptRecord.CRM_Integration_Status__c == System.Label.CRM_Success_Message)) {
                    closeIdSet.add(deptRecord.Id);
                    pddDeptRejectSet.add(deptRecord.Id);  // Added by Sadanand for LCPS 139
                }
            if(deptRecord.CRM_Department_Activity__c == System.Label.CRM_PDD_Approval && deptRecord.CRM_Department_Action_on_Activity__c == System.Label.CRM_PDD_Approval_Approved
               && oldRecord.CRM_Department_Action_on_Activity__c != System.Label.CRM_PDD_Approval_Approved && deptRecord.CRM_Sub_Query_Description__c == System.Label.CRM_NOC_For_Wrong_Hypothecation){
                   closeIdSet.add(deptRecord.Id);
               }
        }
        if(!closeIdSet.isEmpty()){
            updateDepartmentTaskStatus(CRM_Constants.VAR_CLOSED, closeIdSet);
        }
        // Added by Sadanand for LCPS 139
        if(!pddDeptRejectSet.isEmpty()){
            pddUpdateCaseOwner(pddDeptRejectSet);
        }
        // Ended by Sadanand for LCPS 139
        if(!pddDeptSet.isEmpty()){
            //generateJSON(pddDeptSet, CRM_Constants.VAR_PDDUPDATE); 
            System.enqueueJob(new CRM_CalloutQueueable(pddDeptSet,CRM_Constants.VAR_PDDUPDATE));
        }
    }
    
    /*****************************************************
* Method Name: generateJSON
* Author     : 
* Description: This method is used to generate JSON
* Created Date: 14/02/2023
* Related Component : 
*****************************************************/
    public static void generateJSON(Set<Id> idSet, String actionName) {
        List < CRM_Integration_Mapping__mdt > JsonDynamic = [SELECT CRM_Mapping_Key__c, CRM_Mapping_Value__c, CRM_Type__c FROM CRM_Integration_Mapping__mdt WHERE CRM_Integration_Type__c =: actionName];
        String request;
        system.debug('JsonDynamic >> '+JsonDynamic);
        if (!JsonDynamic.isEmpty()) {
            List<Departmental_Task__c> recordList = getRecordDetails(idSet, JsonDynamic);
            if (!recordList.isEmpty() && JsonDynamic.size() > 0) {
                for(Departmental_Task__c Record : recordList){
                    if (actionName == CRM_Constants.VAR_PDDUPDATE) {
                        request = generatePDDUpdateJSON(Record, JsonDynamic);
                    } else {
                        system.debug('Calling generateJSON >> '+JsonDynamic);
                        request = generateJSON(Record, JsonDynamic);
                    }
                    system.debug('At callout point >> '+request);
                    // CRM_CalloutUtil.calloutFinOneAPI(Record.Id, request, actionName);
                    if(actionName == System.Label.CRM_ContactUpdate){
                        CRM_AsyncFutureHandler.contactUpdateAPI(JSON.serialize(Record), request, actionName);
                    }
                    else{
                        CRM_AsyncFutureHandler.callFinOneAPI(Record.Id, request, actionName);
                    }                       
                    
                }
            }
        }
    }
    /*****************************************************
* Method Name: generateJSON
* Author     : 
* Description: This method is used to generate JSON
* Created Date: 14/02/2023
* Related Component : 
*****************************************************/
    public static String generateJSON(Departmental_Task__c Record, List < CRM_Integration_Mapping__mdt > fieldList) {
        JSONGenerator gen = JSON.createGenerator(true);
        gen.writeStartObject();
        for (CRM_Integration_Mapping__mdt fieldName: fieldList) {
            if (fieldName.CRM_Type__c == VARIABLE) {
                Object value = getFieldValue(Record, fieldName.CRM_Mapping_Value__c);
                String fieldValue = String.valueOf(value != null ? value : '');
                gen.writeStringField(fieldName.CRM_Mapping_Key__c, fieldValue);
            }
            if (fieldName.CRM_Type__c == CONSTANT) {
                gen.writeStringField(fieldName.CRM_Mapping_Key__c, fieldName.CRM_Mapping_Value__c);
            }
            if (fieldName.CRM_Type__c == CALCULATE && fieldName.CRM_Mapping_Key__c == CRM_Constants.VAR_REQUESTID) {
                gen.writeStringField(fieldName.CRM_Mapping_Key__c, generateRequestId());
            }
        }
        gen.writeEndObject();
        system.debug('returning');
        return gen.getAsString();
    }
    
    /*****************************************************
* Method Name: generatePDDUpdateJSON
* Author     : 
* Description: This method is used to generate JSON for PDD Update
* Created Date: 14/02/2023
* Related Component : 
*****************************************************/
    public static String generatePDDUpdateJSON(Departmental_Task__c Record, List < CRM_Integration_Mapping__mdt > fieldList) {
        CRM_WebService__mdt JsonDynamic = [SELECT CRM_JSONBody__c FROM CRM_WebService__mdt WHERE DeveloperName =: CRM_Constants.VAR_PDDUPDATE LIMIT 1];
        String jsonRequest = JsonDynamic.CRM_JSONBody__c;
        for (CRM_Integration_Mapping__mdt fieldName: fieldList) {
            if (fieldName.CRM_Type__c == VARIABLE) {
                Object value = getFieldValue(Record, fieldName.CRM_Mapping_Value__c);
                String fieldValue = String.valueOf(value != null ? value : '');
                jsonRequest = jsonRequest.replace(fieldName.CRM_Mapping_Key__c, fieldValue);
            }
            if (fieldName.CRM_Type__c == CONSTANT) {
                jsonRequest = jsonRequest.replace(fieldName.CRM_Mapping_Key__c, fieldName.CRM_Mapping_Value__c);
            }
            if (fieldName.CRM_Type__c == CALCULATE && fieldName.CRM_Mapping_Key__c == CRM_Constants.VAR_CRM_REQUESTID) {
                jsonRequest = jsonRequest.replace(fieldName.CRM_Mapping_Key__c, generateRequestId());
            }
        }
        return jsonRequest;
    }
    
    /*****************************************************
* Method Name: getRecordDetails
* Author     : 
* Description: This method is used to get Record Details
* Created Date: 14/02/2023
* Related Component : 
*****************************************************/
    public Static List<Departmental_Task__c> getRecordDetails(Set<Id> idSet, List < CRM_Integration_Mapping__mdt > fieldList) {
        String query = 'SELECT Id,';
        for (CRM_Integration_Mapping__mdt fieldName: fieldList) {
            if (fieldName.CRM_Type__c == VARIABLE) {
                query = query + fieldName.CRM_Mapping_Value__c + ' ,';
            }
        }
        query = query.removeEnd(',') + ' FROM Departmental_Task__c WHERE Id IN (';
        for(Id record : + idSet){
            query = query + '\'' + String.escapeSingleQuotes(record) + '\',';
        }
        query = query.removeEnd(',') + ')';
        List<Departmental_Task__c> record = database.query(query);
        return record;
    }
    
    /*****************************************************
* Method Name: getFieldValue
* Author     : 
* Description: This method is used to get related Record details
* Created Date: 14/02/2023
* Related Component : 
*****************************************************/
    public static Object getFieldValue(SObject record, String field) {
        if (record == null)
            return null;
        if (!field.contains('.'))
            return record.get(field);
        return getFieldValue(record.getSObject(field.substringBefore('.')), field.substringAfter('.'));
    }
    /*****************************************************
* Method Name: getStatus
* Author     : Birlasoft
* Description: This method is used to update callout result in department Task
* Created Date: 14/02/2023
* Related Component : 
*****************************************************/    
    public static void getStatus(HttpResponse response, String deptId, String actionName) {
        JSONParser parser = JSON.createParser(response.getBody());
        String status = '';
        while (parser.nextToken() != null) {
            if (parser.getCurrentName() == 'status') {
                status = parser.getText();
            }
        }
        if (status == 'F' || status == 'Failure') {
            updateDepartmentTask(System.Label.CRM_Constant_Error, response.getBody(), deptId, actionName);
        } else {
            updateDepartmentTask(System.Label.CRM_Success_Message, null, deptId, actionName);
            
        }
    }
    /*****************************************************
* Method Name: updateDepartmentTask
* Author     : 
* Description: This method is used to update callout result in department Task
* Created Date: 14/02/2023
* Related Component : 
*****************************************************/
    public static void updateDepartmentTask(String status, String Description, String Id, String actionName) {
		//Exisitng SOQL moved up by Akash
		Departmental_Task__c dep = [Select id,CRM_CaseId__c, CRM_Department_Activity__c, CRM_CPV_Status__c  from Departmental_Task__c where Id =:Id];  // Updated by Sadanand LCPS-731   // Added CRM_CPV_Status__c LCPS - 1039
		Case cs = [Select id,CRM_Case_Action__c,AccountId,CRM_Email__c,CRM_Contact_Number__c,CRM_Sub_Query_Descriptions__c,Status,CRM_New_Phone_Number_Of_Customer__c,CRM_New_Email_Id__c,CRM_Query_Type__c
				   from Case where Id =: dep.CRM_CaseId__c];
			   
        Departmental_Task__c deptRecord = new Departmental_Task__c();
		   
        if (!String.isEmpty(Id)) {
            deptRecord.Id = Id;
            if (status == System.Label.CRM_Success_Message) {
			
				//Added by Akash for LCPS 240 CKYC Change
                if(string.isNotBlank(cs.CRM_Sub_Query_Descriptions__c) && cs.CRM_Sub_Query_Descriptions__c.equalsIgnoreCase(CRM_Constants.VAR_ADDRESS_CHANGE_REQUEST)){
                    Set<Id> contentDocIdSet = new Set<Id>();
                    for(ContentDocumentLink cdList : [SELECT id,ContentDocumentId
                                                      FROM ContentDocumentLink
                                                      WHERE linkedentityid =:cs.Id]){
                        contentDocIdSet.add(cdList.ContentDocumentId);                                      
                    }
                    List<ContentVersion> cvList = [SELECT ID FROM ContentVersion 
                                                   WHERE ContentDocument.id IN:contentDocIdSet
                                                   AND Is_Masked__c=TRUE];
                //Above SOQL on content object is done to check if we have masked adhar file on case.

                    if(cvList!=null && cvList.size()>0){
                    	deptRecord.CRM_Integration_Status__c = System.Label.CRM_LMS_Success_Message;
                    	deptRecord.crm_status__c = CRM_Constants.VAR_TASK_STATUS_OPEN;
                        deptRecord.CRM_Response__c = (Description != null) ? Description : null;
                    }
                    else{
                    	deptRecord.CRM_Integration_Status__c = System.Label.CRM_Success_Message;
                    	deptRecord.CRM_Status__c = CRM_Constants.VAR_CLOSED;    
                        deptRecord.CRM_Response__c = (Description != null) ? Description : null;
                    }
                }else{
                    //End LCPS 240 CKYC Change
                    deptRecord.CRM_Integration_Status__c = System.Label.CRM_Success_Message;
                    deptRecord.CRM_Status__c = CRM_Constants.VAR_CLOSED;   
                    deptRecord.CRM_Response__c = (Description != null) ? Description : null;
                }
                
            } 
			
			else {
                deptRecord.CRM_Integration_Status__c = System.Label.CRM_Constant_Error;
                deptRecord.CRM_Status__c = System.Label.CRM_Constant_System_Failure;
                deptRecord.CRM_Description__c = Description;
                if (actionName == System.Label.CRM_Address) {
                    deptRecord.CRM_Department_Action_on_Activity__c = System.Label.CRM_Address_Error_Update;
                }
                if (actionName == CRM_Constants.VAR_PDDUPDATE) {
                    deptRecord.CRM_Department_Action_on_Activity__c = System.Label.CRM_PDD_Approval_Reject;
                }
                if (actionName == System.Label.CRM_ContactUpdate) {
                    deptRecord.CRM_Department_Action_on_Activity__c = CRM_Constants.VAR_CONTACTNOTAPP;
                }
            }
            update deptRecord;
            if(deptRecord.CRM_Department_Action_on_Activity__c != CRM_Constants.VAR_CONTACTNOTAPP){
                Account acc = [Select id,PersonEmail,Phone from Account where Id =: cs.AccountId];
                if(cs != null && cs.CRM_Sub_Query_Descriptions__c != null){
                    String subQuery = cs.CRM_Sub_Query_Descriptions__c;
                    if((subQuery.EqualsIgnoreCase(Label.CRM_Email_Updation)) || (subQuery.EqualsIgnoreCase(CRM_Constants.VAR_Contact_Number_Updation) && status == System.Label.CRM_Success_Message) || (subQuery.EqualsIgnoreCase(CRM_GenerateDoc_Constants.VAR_UNREGISTER_SUB_QUERY))){//modifed by pavan LCPS-1022
                    
                    //Added by Jilan/Akash based on disucssion of changes related to Auto-Closure in complaint queries.
                    if(cs.CRM_Query_Type__c != CRM_Constants.VAR_QUERY_TYPE_COMPLAINT){
                        if(subQuery.EqualsIgnoreCase(CRM_Constants.VAR_Contact_Number_Updation))
                        {
                        cs.CRM_Solution_Details__c = CRM_Constants.VAR_Contact_Updation_Solution_Details;
                        cs.CRM_Auto_Closure__c = true;
                        }
                        cs.CRM_Case_Action__c = 'Close Case';
                   		cs.Status = 'Closed';
                        Update cs;
                    }


                    if(subQuery.EqualsIgnoreCase(Label.CRM_Email_Updation) || subQuery.EqualsIgnoreCase(CRM_GenerateDoc_Constants.VAR_UNREGISTER_SUB_QUERY))//modified by pavan LCPS-1022
                	{
                    if(cs.CRM_New_Email_Id__c != null)
                    { 
                        acc.PersonEmail =  cs.CRM_New_Email_Id__c;
                    }
                    
                    else if(cs.CRM_Email__c != null)
                    {
                        acc.PersonEmail = cs.CRM_Email__c;
                    }
                	}
                    
                    if(subQuery.EqualsIgnoreCase(CRM_Constants.VAR_Contact_Number_Updation))
                	{
                    if( cs.CRM_New_Phone_Number_Of_Customer__c != null )
                    {
                        acc.Phone = cs.CRM_New_Phone_Number_Of_Customer__c;
                        
                    }
                    if( cs.CRM_Contact_Number__c != null )
                    {
                        acc.Phone = cs.CRM_Contact_Number__c;
                        
                    }
                }
                    
                    Update acc;
                }
            }
                    
                }
                
            // Added by Sadanand LCPS-731
            try {
            if((cs != null && cs.CRM_Sub_Query_Descriptions__c != null && (cs.CRM_Sub_Query_Descriptions__c == CRM_Constants.VAR_ADDRESS_CHANGE_REQUEST || cs.CRM_Sub_Query_Descriptions__c == CRM_Constants.VAR_RE_KYC || cs.CRM_Sub_Query_Descriptions__c == CRM_Constants.VAR_MANUAL_ADDRESS_CHANGE 
            || cs.CRM_Sub_Query_Descriptions__c == CRM_Constants.VAR_MANUAL_RE_KYC) && cs.CRM_Query_Type__c != CRM_Constants.VAR_QUERY_TYPE_COMPLAINT &&  status == System.Label.CRM_Success_Message) || Test.isRunningTest()){
                
               if(cs.AccountId != null && (cs.CRM_Sub_Query_Descriptions__c == CRM_Constants.VAR_MANUAL_ADDRESS_CHANGE ||
                 cs.CRM_Sub_Query_Descriptions__c == CRM_Constants.VAR_MANUAL_RE_KYC) && dep.CRM_CPV_Status__c == 'Yes' ){    // LCPS - 1039
                    Account accToUpdate = new Account();
                    accToUpdate.Id = cs.AccountId;
                    accToUpdate.CRM_ReKYC_Disbursal_Date__c = Date.today();
                    update accToUpdate;
                }
                
                cs.CRM_Auto_Closure__c = true;
                cs.CRM_Case_Action__c = CRM_Constants.VAR_CASECLOSE;
                cs.Status = System.Label.CRM_Case_Status;
                
                if(cs.CRM_Sub_Query_Descriptions__c == CRM_Constants.VAR_MANUAL_RE_KYC && dep.CRM_CPV_Status__c == 'Yes'){ // LCPS - 1039
                    cs.CRM_Solution_Details__c = CRM_Constants.VAR_REKYC_UPDATED_SOLUTION_DETAILS;
                } else {
                    cs.CRM_Solution_Details__c = CRM_Constants.VAR_Address_Updation_Solution_Details;
                }
                
                Update cs;
            }
        } catch (exception ex) {
            CRM_Integration_Log__c intLog = new CRM_Integration_Log__c(CRM_Flow_Name__c = CRM_Constants.VAR_DIGI_KYC,CRM_Description__c = ex.getMessage());
            INSERT intLog;
        }
            // Added by Sadanand LCPS-731 till here
        }
    }
    
    /*****************************************************
* Method Name: updateDepartmentTaskStatus
* Author     : 
* Description: This method is used to update Status in department task
* Created Date: 14/02/2023
* Related Component : 
*****************************************************/
    public static void updateDepartmentTaskStatus(String status, Set<Id> recordId) {
        List<Departmental_Task__c> deptList = new List<Departmental_Task__c>();
        for(Id record : recordId){
            Departmental_Task__c dept = new Departmental_Task__c();
            dept.Id = record;
            dept.CRM_Status__c = status;
            deptList.add(dept);
        }
        if(!deptList.isEmpty()){
            try {
                update deptList;
            } catch (exception ex) {
                throw new System.DmlException(ex.getMessage());
            }
        }
    }
    /*****************************************************
* Method Name: generateRequestId
* Author     : 
* Description: This method is used to generate RequestId
* Created Date: 14/02/2023
* Related Component : 
*****************************************************/
    public static String generateRequestId() {
        String requestId = '';
        try {
            String hashString = System.Label.CRM_Constant_1000 + String.valueOf(Datetime.now().formatGMT(System.Label.CRM_Constant_DateTime_Format));
            Blob hash = Crypto.generateDigest(System.Label.CRM_Constant_MD5, Blob.valueOf(hashString));
            String hexDigest = EncodingUtil.convertToHex(hash);
            hexDigest = hexDigest.substring(1, 19);
            requestId = hexDigest;
        } catch (Exception e) {
            requestId = CRM_Constants.VAR_DEFAULT_REQUEST_ID;
        }
        return requestId;
    }
    
    /*****************************************************
* Method Name: docGen
* Author     : 
* Description: This method is used to generate document
* Created Date: 14/02/2023
* Related Component : 
****************************************************/
    public static void docGen(List < Departmental_Task__c > taskList, Map < Id,Departmental_Task__c > oldMap,Boolean isInsert) {
        Set<Id> docGenSOAIds = new  Set<Id>();
        Set<Id> docGenIds = new  Set<Id>();
        Set<String> docTypeSet = new Set<String>{CRM_Constants.VAR_DOC_TYPE_CLOSURE,
            									 CRM_Constants.VAR_DOC_TYPE_REPAYMENT, CRM_Constants.VAR_DOC_TYPE_WELCOME,
            									 CRM_Constants.VAR_DOC_TYPE_FORECLOSURE,CRM_Constants.VAR_DOC_TYPE_CANCEL,
            									 CRM_Constants.VAR_DOC_TYPE_Tax_Invoice, CRM_GenerateDoc_Constants.VAR_DOC_TYPE_PROVISIONAL, 
                                                 CRM_GenerateDoc_Constants.VAR_DOC_TYPE_FINAL, CRM_GenerateDoc_Constants.VAR_DOC_TYPE_BALANCECONFIRMATION};
        for (Departmental_Task__c task: taskList) {
            if((isInsert && task.CRM_Status__c == CRM_Constants.VAR_TASK_STATUS_OPEN) || 
               (!isInsert && task.CRM_Status__c!= oldMap.get(task.Id).CRM_Status__c && task.CRM_Status__c == CRM_Constants.VAR_TASK_STATUS_Retry)){
                   
                   if (task.CRM_Department_Activity__c == CRM_Constants.VAR_ACTIVITY_TYPE_GENERATE_DOCUMENT) {
                       if (task.CRM_Department_Action_on_Activity__c == CRM_Constants.VAR_DOC_TYPE_STATEMENTOFACCOUNT) {
                           docGenSOAIds.add(task.Id);
                       }else if(docTypeSet.contains(task.CRM_Department_Action_on_Activity__c)) {
                           System.debug('doctype===>'+task.CRM_Department_Action_on_Activity__c);
                                    docGenIds.add(task.Id);
                                }
                   }else if (task.CRM_Department_Activity__c == CRM_Constants.VAR_NOC_REQUIRED) {
                       docGenIds.add(task.Id);
                   } 
               }
        }
        
        if(docGenIds.size()>0){
            System.debug(' doc gen callout queueable');
            System.enqueueJob(new CRM_DocGenCalloutQueueable(docGenIds, new List<Departmental_Task__c>(), docGenIds.size()));
        }
        if(docGenSOAIds.size()>0){ 
            System.enqueueJob(new CRM_DocGenSoaCalloutQueueable(docGenSOAIds));
        }
    }
    
    /*****************************************************
* Method Name: emailSmsSend
* Author     : 
* Description: This method is used to send email and Sms
* Created Date: 14/02/2023
* Related Component : 
*****************************************************/
    public static void emailSmsSend(List < Departmental_Task__c > taskList, Map < Id, Departmental_Task__c > oldMapRecord) {
        List < String > taskIds = new List < String > ();
           
        Set<String> docTypeSet = new Set<String>{CRM_Constants.VAR_DOC_TYPE_CLOSURE,CRM_Constants.VAR_DOC_TYPE_STATEMENTOFACCOUNT,
            									 CRM_Constants.VAR_DOC_TYPE_REPAYMENT, CRM_Constants.VAR_DOC_TYPE_WELCOME,
            									 CRM_Constants.VAR_DOC_TYPE_FORECLOSURE,CRM_Constants.VAR_DOC_TYPE_CANCEL,
            									 CRM_Constants.VAR_DOC_TYPE_Tax_Invoice, CRM_GenerateDoc_Constants.VAR_DOC_TYPE_PROVISIONAL, 
                                                 CRM_GenerateDoc_Constants.VAR_DOC_TYPE_FINAL, CRM_GenerateDoc_Constants.VAR_DOC_TYPE_BALANCECONFIRMATION,
            									 CRM_Constants.VAR_DOC_TYPE_DIGITAL_NOC	};
                                                     
        for (Departmental_Task__c task: taskList) { 
        String  actionActivity = task.CRM_Department_Action_on_Activity__c;
        if ((task.CRM_Department_Activity__c == CRM_Constants.VAR_ACTIVITY_TYPE_GENERATE_DOCUMENT || task.CRM_Department_Activity__c == CRM_Constants.VAR_NOC_REQUIRED) && 
            oldMapRecord != null && oldMapRecord.get(task.Id).CRM_Status__c != task.CRM_Status__c && task.CRM_Status__c == CRM_Constants.VAR_TASK_STATUS_COMPLETED &&
            task.CRM_Mode_of_Delivery__c != null && (task.CRM_Mode_of_Delivery__c.contains(CRM_Constants.VAR_EMAIL) || task.CRM_Mode_of_Delivery__c.contains(CRM_Constants.VAR_SMS)) &&
            docTypeSet.contains(actionActivity)) { 
                 taskIds.add(task.id);
             }
    	}
        if (taskIds.size() > 0)
            CRM_SendEmailSMSCtrl.sendEmailSMS(taskIds);
    }
    
    /*****************************************************
* Class Name : CRM_SetApproverOnDepTask
* Author     : Birlasoft (Manjeet Srivastwa)
* Description: Set Approver's on departmental task.
* Created Date: 14/03/2023
* Related Component : 
*/
    public Static void setApproversOnTask(list < Departmental_Task__c > depTaskList) {
        if (depTaskList != null && !depTaskList.isEmpty()) {
            list < string > aprvrList = new list < string > ();
            Integer totalWaiverAmt = Integer.valueof(System.Label.CRM_TotalWaiver);
            Integer principalWaiverAmt = Integer.valueof(System.Label.CRM_PrincipalWaiver);
            for (Departmental_Task__c depTsk: depTaskList) {
                if (depTsk.Name == CRM_Constants.VAR_WVRAPPLVAR &&
                    (depTsk.CRM_Principal_Waiver_Amount__c == null || depTsk.CRM_Principal_Waiver_Amount__c < principalWaiverAmt) &&
                    depTsk.CRM_Total__c < totalWaiverAmt && depTsk.CRM_Select_Approvers__c != null) {
                        aprvrList.addall(depTsk.CRM_Select_Approvers__c.split(';'));
                    }
            }
            if (!aprvrList.isEmpty()) {
                list < User > approverList = [Select id, Name from User where Name =: aprvrList];
                if (!approverList.isEmpty()) {
                    map < string, id > nameAndIdMap = new map < string, id > ();
                    for (User usr: approverList) {
                        nameAndIdMap.put(usr.Name, usr.id);
                    }
                    for (Departmental_Task__c depTsk: depTaskList) {
                        for (string aprvrName: depTsk.CRM_Select_Approvers__c.split(';')) {
                            if (depTsk.CRM_Approver_L1__c == null) {
                                depTsk.CRM_Approver_L1__c = nameAndIdMap.get(aprvrName);
                            } else if (depTsk.CRM_Approver_L2__c == null) {
                                depTsk.CRM_Approver_L2__c = nameAndIdMap.get(aprvrName);
                            } else if (depTsk.CRM_Approver_L3__c == null) {
                                depTsk.CRM_Approver_L3__c = nameAndIdMap.get(aprvrName);
                            }
                        }
                    }
                }
            }
        }
    }
    /*****************************************************
* Method Name: unlockRecord
* Author     : 
* Description: This method is used to Check if record Is Locked or Not.
* Created Date: 01/07/2023
* Related Component : 
*****************************************************/
    @InvocableMethod(label = 'Check Record Lock')
    public static void unlockRecord(id[] inputs) {
        Set<Id> lockedRecordIdSet = new Set<Id>();
        for(id input : inputs) {
            if(Approval.isLocked(input)){
                lockedRecordIdSet.add(input);
            }
        }
        if(!lockedRecordIdSet.isEmpty()){
            for(id recId: lockedRecordIdSet){
                Approval.unlock(recId);
                system.debug('Locking Status >> '+Approval.islocked(recId));
            }
        }
    }

    /*****************************************************
    * Method Name: pddUpdateCaseOwner
    * Author     : Sadanand
    * Description: This method is used to update case owner as QRU Team (Queue)
    * Created Date: 24/08/2023
    * Related Component : 
    *****************************************************/
    public static void pddUpdateCaseOwner(Set<Id> recordIds) {
        Map<String,Case> casemap = new Map<String,Case>();
        if(recordIds != null && recordIds.size() > 0){
            List<Departmental_Task__c> departmentalList = [SELECT Id,Name,CRM_CaseId__c FROM Departmental_Task__c WHERE CRM_CaseId__c != null AND CRM_CaseId__r.CRM_Query_Descriptions__c =: System.Label.CRM_PDD_QueryDescriptions AND CRM_CaseId__r.CRM_Sub_Query_Descriptions__c =: System.Label.CRM_Pdd_Update AND Id IN: recordIds LIMIT 9000];
            Group groupObj = [SELECT Id FROM Group WHERE  DeveloperName =: System.Label.CRM_PDD_Approval_Rejected_Queue LIMIT 1];
            for(Departmental_Task__c departmentalobj : departmentalList){
                if(!casemap.containsKey(departmentalobj.CRM_CaseId__c) && groupObj != null){
                    Case caseobj = new Case();
                    caseobj.Id = departmentalobj.CRM_CaseId__c;
                    caseobj.ownerId = groupObj.Id;
                    casemap.put(departmentalobj.CRM_CaseId__c,caseobj);
                }
            }
        }
        if(!casemap.isEmpty()){
            try {
                update casemap.values();
            } catch (exception ex) {
                throw new System.DmlException(ex.getMessage());
            }
        }
    }

        /*****************************************************
* Method Name: validateUsedCarRecord
* Author: Jilan
* Description: Validate the Task before update using the button.
* Created Date: 02/11/2023
* Related Component : 
*****************************************************/   

public  static void validateUsedCarRecord(List<Departmental_Task__c> taskRecords){

    Id UserID=UserInfo.getUserId();
    Id taskRecId;
    Map<Id, Departmental_Task__c> mapTaskIdvsRecord=new Map<Id, Departmental_Task__c>();
    
    for(Departmental_Task__c taskRecord:taskRecords ){
        taskRecId = taskRecord.Id;
        if(taskRecord.Name == System.Label.CRM_UsedCar_FC_Statement_Task ||  taskRecord.Name == System.Label.CRM_UsedCar_FC_Approval_Task || taskRecord.Name?.EqualsIgnoreCase(System.Label.CRM_NOC_Approval_Task)|| taskRecord.Name?.EqualsIgnoreCase(Label.CRM_RTO_Approval_Task) || taskRecord.Name?.EqualsIgnoreCase(Label.CRM_DigiKYC_Investigation_Task)){
       		mapTaskIdvsRecord.put(taskRecord.Id, taskRecord);
        }
    }
        
    if(mapTaskIdvsRecord.get(taskRecId) !=null){   
        try {   
        if(string.valueOf(mapTaskIdvsRecord.get(taskRecId).OwnerId).startsWith('00G')){
            List<GroupMember> Login_User_Memberships =[SELECT Group.Name FROM GroupMember WHERE UserOrGroupId =:UserID and Group.Type = 'Queue'and GroupId=:mapTaskIdvsRecord.get(taskRecId).OwnerId LIMIT 1];
            if(Login_User_Memberships?.size()>0){
                    if(
                        (String.isNotBlank(mapTaskIdvsRecord.get(taskRecId).CRM_Executive_Remarks__c) && mapTaskIdvsRecord.get(taskRecId).CRM_Executive_Remarks__c.length()<20) ||
                    (mapTaskIdvsRecord.get(taskRecId).Name.EqualsIgnoreCase(System.Label.CRM_RTO_Approval_Task) || mapTaskIdvsRecord.get(taskRecId).Name.EqualsIgnoreCase(System.Label.CRM_NOC_Approval_Task)) && String.isNotBlank(mapTaskIdvsRecord.get(taskRecId).CRM_Description__c) && mapTaskIdvsRecord.get(taskRecId).CRM_Description__c.length()<20 
                    ){
                    mapTaskIdvsRecord.get(taskRecId).CRM_Executive_Remarks__c.addError(CRM_Constants.VAR_Remarks_Required_Error);
                }
                }else{
                    System.debug('Inside Else Part');
                    mapTaskIdvsRecord.get(taskRecId).addError(CRM_Constants.VAR_Not_Member_of_Queue);
                }
        }   
        } catch (Exception e) {
                System.debug('Ex' + e.getMessage());
        }   
    }  
} 
    
/*****************************************************
* Method Name: updateTaskClosedDate
* Author: Jyothsna
* Description: Whenthe Task got closed updating the Closed Date value
* Created Date: 20/05/2026
* Related Component : 
*****************************************************/  
    public static void updateTaskClosedDate(List<Departmental_Task__c> newTaskList,Map<Id, Departmental_Task__c> oldTaskMap){
        if(newTaskList == null || oldTaskMap == null){
        return;
    }
        for(Departmental_Task__c task : newTaskList) {
            Departmental_Task__c oldTask = oldTaskMap.get(task.Id);
            if(task?.CRM_Status__c != null && task?.CRM_Status__c == CRM_Constants.VAR_LOAN_STATUS_CLOSED && oldTask?.CRM_Status__c != CRM_Constants.VAR_LOAN_STATUS_CLOSED) {
                task.CRM_Closed_Date__c = System.now();
            }
        }
    }
        // After Insert: Update Pending With for newly created Departmental Tasks.
    public static void taskpendingafterinsert (List<Departmental_Task__c> newTaskList) {
    Set<Id> caseIds = new Set<Id>();

    for (Departmental_Task__c task : newTaskList) {
        if (task.CRM_CaseId__c != null &&
            task.CRM_Status__c == CRM_Constants.VAR_TASK_STATUS_OPEN) {
            caseIds.add(task.CRM_CaseId__c);
        }
    }

    if (!caseIds.isEmpty()) {
        CRM_PendingWithController.updatePendingWithFromTask(caseIds);
    }
}


    // After Update: Update Pending With when relevant Task fields change.
    public static void taskpendingafterupdate(List<Departmental_Task__c> newTaskList,Map<Id, Departmental_Task__c> oldItems) {
    Set<Id> caseIds = new Set<Id>();

    for (Departmental_Task__c task : newTaskList) {
        Departmental_Task__c oldTask = oldItems.get(task.Id);

        if (task.CRM_Status__c != oldTask.CRM_Status__c) {
            if (task.CRM_CaseId__c != null) {
                caseIds.add(task.CRM_CaseId__c);
            }

            if (task.CRM_CaseId__c != null) {
                caseIds.add(oldTask.CRM_CaseId__c);
            }
        }
    }

    if (!caseIds.isEmpty()) {
        CRM_PendingWithController.updatePendingWithFromTask(caseIds);
    }
}
}
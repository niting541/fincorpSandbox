public class CRM_FCTaskCreationCtrl {
     @TestVisible
    private static List<Case_Flow_Manager__mdt> testCaseFlowManagerList;

    @TestVisible
    private static List<Department_Task_Details__mdt> testDeptTaskList;
    public static void processCases(List<Case> cases) {
        
        if (cases == null || cases.isEmpty()) {
            return;
        }
        
        String token = CRM_CalloutUtil.getMiddlewareAccessToken();
        
        if (String.isBlank(token)) {
            return;
        }
        
        List<Case> casesToUpdate = new List<Case>();
        List<Case> taskCases = new List<Case>();
        Map<Id, Opportunity> loansForLoanCallout = new Map<Id, Opportunity>();
        
        for (Case newCase : cases) {
            
            if (newCase.CRM_App_Id__c == null) {
                continue;
            }
            
            FCWrapperRequest request = buildFCRequest(newCase);
            
            if (request == null) {
                continue;
            }
            Map<String, Object> response = getCustomerOS(token, request);
            
            if (response == null) {
                continue;
            }
            String fcAllowFlag = response.containsKey('FcAllowFlag') && response.get('FcAllowFlag') != null? (String) response.get('FcAllowFlag'): null;
            newCase.CRM_FC_Allow_Flag__c = fcAllowFlag;
            
            if (fcAllowFlag == 'Y') {
                
                Opportunity loan = newCase.CRM_App_Id__r;
                if (loan != null  && newCase.Origin == System.Label.CRM_Digital_Channels && loan.CRM_Due_Date__c != null && loan.CRM_Due_Date__c < newCase.CreatedDate.date()) {
                    
                    loansForLoanCallout.put(loan.Id,loan);
                }
                
                taskCases.add(newCase);
            }
            
            else if (fcAllowFlag == 'N' || fcAllowFlag == '') {
                
                newCase.CRM_Solution_Details__c = System.Label.CRM_Case_AutoClosure_For_FC;
                newCase.CRM_Auto_Closure__c = true;
                newCase.Status = 'Closed';
            }
            
            casesToUpdate.add(newCase);
        }
        
        for (Opportunity loan : loansForLoanCallout.values()) {
            
            System.debug('Calling LoanCallout for Opportunity ===> ' +loan.Id);
            
            CRM_LoanDetailController.LoanCallout(loan.Id,loan.CRM_LMS_ApplicationId__c,System.Label.CRM_Charge_Info);
        }
        
        if (!casesToUpdate.isEmpty()) {
            update casesToUpdate;
        }
        if (!taskCases.isEmpty()) {
            createDepartmentalTasks(taskCases);
        }
    }
    
    private static Map<String, Object> getCustomerOS(String token, FCWrapperRequest request) {
        
        String paramValue;
        Map<String, Object> body = new Map<String, Object>();
        
        try {
            
            CRM_WebService__mdt apiSetting = CRM_WebService__mdt.getInstance(CRM_GenerateDoc_Constants.CRM_TASK_CREATION_API);
            
            if (apiSetting == null || String.isBlank(apiSetting.CRM_ServiceEndPoint__c)) {
                return null;
            }
            if (request.inputParamCode == CRM_GenerateDoc_Constants.CRM_INPUT_PARAM_LAN) {
                
                paramValue = request.lanNumber;
                
            }
            else if (request.inputParamCode == CRM_GenerateDoc_Constants.CRM_INPUT_PARAM_APPID) {
                
                paramValue = request.applicationId;
                
            }
            else {
                
                System.debug('Invalid InputParamCode: ' + request.inputParamCode );
                
                return null;
            }
            if (String.isBlank(paramValue)) {
                
                System.debug(
                    'FC API parameter value is blank.');
                
                return null;
            }
            
            HttpRequest req = new HttpRequest();
            
            req.setEndpoint(apiSetting.CRM_ServiceEndPoint__c);
            req.setMethod('POST');
            req.setHeader('Content-Type','application/json');
            req.setHeader('Authorization','Bearer ' + token);
            req.setHeader(CRM_GenerateDoc_Constants.CRM_REQUESTSOURCE,CRM_GenerateDoc_Constants.CRM_MODERN);
            body.put(CRM_GenerateDoc_Constants.CRM_INPUTPARAMCODE, request.inputParamCode);
            body.put(CRM_GenerateDoc_Constants.CRM_PARAMVALUE, paramValue);
            req.setBody(JSON.serialize(body));
            System.debug( 'FC API Request Body ===> ' + req.getBody());
            
            Http http = new Http();
            HttpResponse res = http.send(req);
            
            if (res.getStatusCode() >= Integer.valueOf(CRM_Constants.VAR_200) && res.getStatusCode() <= Integer.valueOf(CRM_Constants.VAR_204)) {
                List<Object> response = (List<Object>) JSON.deserializeUntyped(res.getBody());
                
                if (response != null && !response.isEmpty() && response[0] instanceof Map<String, Object>) {
                    
                    return (Map<String, Object>) response[0];
                }
            }
            
            return null;
            
        }
        catch (Exception ex) {
            String errMsg = ex.getMessage() + '::' + CRM_Constants.VAR_LINE_NO_BREAK + '::' + ex.getLineNumber() + '::ParamValue='+ paramValue;
            Map<String, Object> fieldsToInsertIntLog = new Map<String, Object>{
                CRM_Constants.VAR_CRM_FLOW_NAME   => 'Task Creation FOR FC API',
                    CRM_Constants.VAR_CRM_DESCRITPION   => errMsg
                    
                 };
                        
                        CRM_CalloutUtil.logIntegrationError(fieldsToInsertIntLog);
            
            return null;
        }
    }
    
    private static void createDepartmentalTasks(List<Case> taskCases) {
        
        if (taskCases == null || taskCases.isEmpty()) {
            return;
        }
        Set<String> flowManagerKeys = new Set<String>();
        
        for (Case cas : taskCases) {
            
            String key = buildFlowManagerKey(cas);
            
            if (key != null) {
                flowManagerKeys.add(key);
            }
        }
        
        if (flowManagerKeys.isEmpty()) {
            return;
        }
        List<Case_Flow_Manager__mdt> caseMetadataList =(Test.isRunningTest() && testCaseFlowManagerList != null) ? testCaseFlowManagerList
        : [SELECT Id, CRM_Query_Descriptions__c, CRM_Sub_Query_Description__c,
                                                         CRM_Customer_Type__c, CRM_Task_Creation__c FROM Case_Flow_Manager__mdt WHERE CRM_Customer_Type__c =:CRM_Constants.VAR_RETAIL_VALUE AND CRM_Task_Creation__c = true];
        System.debug('caseMetadataList==='+caseMetadataList);
        Map<String, Case_Flow_Manager__mdt> caseMetadataMap = new Map<String, Case_Flow_Manager__mdt>();
        Set<Id> caseFlowManagerIds = new Set<Id>();
        
        for (Case_Flow_Manager__mdt metadata : caseMetadataList) {
            
            String key = metadata.CRM_Query_Descriptions__c + '|' + metadata.CRM_Sub_Query_Description__c;
            
            if (flowManagerKeys.contains(key)) {
                
                caseMetadataMap.put(key,metadata);
                
                caseFlowManagerIds.add(metadata.Id);
            }
        }
        
        if (caseFlowManagerIds.isEmpty()) {
            return;
        }
        
        List<Department_Task_Details__mdt> taskMetadataList = (Test.isRunningTest() && testDeptTaskList != null) ? testDeptTaskList
        : [SELECT Id, Label, CRM_Activity_Name__c, CRM_Department_Queue_Name__c, CRM_Task_Type__c, CRM_Case_Flow_Manager__c
                                                               FROM Department_Task_Details__mdt WHERE CRM_Case_Flow_Manager__c IN :caseFlowManagerIds AND CRM_Task_Type__c = :CRM_GenerateDoc_Constants.VAR_AUTO];
        System.debug('taskMetadataList==='+taskMetadataList);
        Map<Id, Department_Task_Details__mdt> taskMetadataMap = new Map<Id, Department_Task_Details__mdt>();
        
        for (Department_Task_Details__mdt taskMetadata :taskMetadataList) {
            
            taskMetadataMap.put( taskMetadata.CRM_Case_Flow_Manager__c,taskMetadata);
        }
        
        List<Departmental_Task__c> departmentalTasks = new List<Departmental_Task__c>();
        
        for (Case cas : taskCases) {
            
            String key = buildFlowManagerKey(cas);
            
            Case_Flow_Manager__mdt caseMetadata = caseMetadataMap.get(key);
            
            if (caseMetadata == null) {
                
                System.debug(
                    'No Case Flow Manager metadata found for Case: ' +
                    cas.Id
                );
                
                continue;
            }
            
            Department_Task_Details__mdt taskMetadata = taskMetadataMap.get(caseMetadata.Id);
            
            if (taskMetadata == null) {
                
                System.debug(
                    'No Department Task metadata found for Case: ' +
                    cas.Id
                );
                
                continue;
            }
            
            Departmental_Task__c soaTask = new Departmental_Task__c();
            
            soaTask.Name = taskMetadata.Label;
            
            soaTask.CRM_CaseId__c = cas.Id;
            
            soaTask.CRM_AccountId__c = cas.AccountId;
            
            soaTask.CRM_Department_Activity__c = taskMetadata.CRM_Activity_Name__c;
            
            soaTask.CRM_Loan_Opportunity__c = cas.CRM_App_Id__c;
            
            soaTask.CRM_Department_Action_On_Activity__c = cas.CRM_Sub_Query_Descriptions__c;
            
            soaTask.CRM_Mode_Of_Delivery__c = cas.CRM_Mode_Of_Delivery__c;
            
            departmentalTasks.add(soaTask);
        }
        
        if (!departmentalTasks.isEmpty()) {
            
            insert departmentalTasks;
            
        }
    }
    
    private static String buildFlowManagerKey(Case cas) {
        
        if (cas == null) {
            return null;
        }
        
        if (String.isBlank(cas.CRM_Query_Descriptions__c) || String.isBlank(cas.CRM_Sub_Query_Descriptions__c)) {
            
            return null;
        }
        
        return cas.CRM_Query_Descriptions__c + '|' + cas.CRM_Sub_Query_Descriptions__c;
    }
    
    
    private static FCWrapperRequest buildFCRequest(Case newCase) {
        
        if (newCase == null || newCase.CRM_App_Id__c == null || newCase.CRM_App_Id__r == null) {
            
            return null;
        }
        
        String lanNumber = newCase.CRM_App_Id__r.CRM_LAN_Loan_Account_No__c;
        String applicationId = newCase.CRM_App_Id__r.CRM_LMS_ApplicationId__c;
        String inputParamCode;
        
        if (String.isNotBlank(lanNumber)) {
            
            inputParamCode = CRM_GenerateDoc_Constants.CRM_INPUT_PARAM_LAN;
        }
        else if (String.isNotBlank(applicationId)) {
            
            inputParamCode = CRM_GenerateDoc_Constants.CRM_INPUT_PARAM_APPID;
        }
        else {
            
            return null;
        }
        
        return new FCWrapperRequest(inputParamCode,lanNumber,applicationId);
    }
    
    
    public class FCWrapperRequest {
        
        public String inputParamCode;
        public String lanNumber;
        public String applicationId;
        
        public FCWrapperRequest(String inputParamCode,String lanNumber, String applicationId) {
            
            this.inputParamCode = inputParamCode;
            this.lanNumber = lanNumber;
            this.applicationId = applicationId;
        }
    }
}
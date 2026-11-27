/*
Description : This batch class is used to hit the Litmus API on the basis of Status
*/
global class CRM_LitmusIntegrationExceution implements Schedulable, Database.Batchable <sObject>, Database.AllowsCallouts {
    public List<Case> toUpdateRec = new List<Case>();
    global Database.QueryLocator start(Database.BatchableContext BC) {
        String caseStatusType = Label.CRM_Litmus_Case_Status_Type;
        String migrationId = '';
        String query = '';
        //String queryType = Label.Query_Type_Enquiry;
        String nocWrongHypoSubQueryDescription = Label.CRM_NOC_For_Wrong_Hypothecation;
        String queriesToRestrictLitmusSurvey = Label.CRM_Queries_to_restrict_Litmus_Survey;
        String DocumentGenerationQueryDescription = Label.Corp_Document_Generation;
        String corpDocumentGenerationQueryDescription = Label.CRM_Document_Generation;
        String notLogged = Label.CRM_Not_Logged;
        String corpNotLogged = Label.CRM_Corp_Not_Logged;
        String mobileApp = Label.CRM_Origin_Mobile_App;
        String whatsApp = Label.CRM_Constant_WhatsApp;
        String source = Label.CRM_SourceType;
        List<String> restrictRecordType = new List<String>{notLogged , corpNotLogged};
        List<String> DocumentGenerationQueryDescriptions = new List<String>{DocumentGenerationQueryDescription , corpDocumentGenerationQueryDescription};
        List<String> restrictOrigin = new List<String>{mobileApp , whatsApp};
        List<String> restrictQueryDescriptionsList = new List<String>();
        if (String.isNotBlank(queriesToRestrictLitmusSurvey)) {
            for (String s : queriesToRestrictLitmusSurvey.split(',')) {
                restrictQueryDescriptionsList.add(s.trim());
            }
        }
		if (!Test.isRunningTest()){
            //Changes in SOQL added by Akash for Litmus batch integration changes
            //Removed Query Type filter to include Enquiry cases for NPS survey
        	query = 'SELECT Id, CRM_Query_Type__c, CRM_App_Id__r.CRM_Disbursal_Date__c, CRM_App_Id__r.CRM_Loan_Status__c, '+
        'CRM_App_Id__r.CRM_State__c, CRM_App_Id__r.CRM_Product__c, CRM_App_Id__r.CRM_Branch__c, CRM_App_Id__r.CRM_Zone__c, '+
        'CRM_App_Id__r.CRM_LMS_ApplicationId__c, Owner.Name, CaseNumber, Origin, CRM_Query_Descriptions__c, CRM_Solution_Details__c, SuppliedEmail, Status, '+
        'CRM_Survey_Status__c, CRM_Call_Back_No__c, CRM_Source__c, Case.Contact.Phone, Case.CRM_Email__c, Case.Contact.Name, (SELECT Id FROM Departmental_Tasks__r) '+
        'FROM Case '+
        'WHERE CRM_Source__c != :source AND Case.Contact.Phone != null AND RecordType.Name NOT IN :restrictRecordType AND '+ 
        'CRM_Query_Descriptions__c NOT IN :restrictQueryDescriptionsList AND CRM_Sub_Query_Descriptions__c != :nocWrongHypoSubQueryDescription AND '+
                'IsClosed = true AND CRM_Survey_Status__c = :caseStatusType AND CRM_Migration_Id__c = :migrationId AND ClosedDate=Today AND ClosedDate = LAST_N_DAYS:' + Integer.ValueOf(LABEL.CRM_FromDate_LitmusFeedback) +
		' LIMIT '+ Label.CRM_Litmus_DataLimit;
        }else{
         	query = 'SELECT Id, CRM_Query_Type__c, CRM_App_Id__r.CRM_Disbursal_Date__c, CRM_App_Id__r.CRM_Loan_Status__c, '+
        'CRM_App_Id__r.CRM_State__c, CRM_App_Id__r.CRM_Product__c, CRM_App_Id__r.CRM_Branch__c, CRM_App_Id__r.CRM_Zone__c, '+
        'CRM_App_Id__r.CRM_LMS_ApplicationId__c, Owner.Name, CaseNumber, CRM_Query_Descriptions__c, CRM_Solution_Details__c, Origin, Status, '+
        'CRM_Survey_Status__c, CRM_Call_Back_No__c, SuppliedEmail, Case.Contact.Phone, Case.CRM_Email__c, Case.Contact.Name, (SELECT Id FROM Departmental_Tasks__r) '+
        'FROM Case '+
        'WHERE IsClosed = true AND CRM_Survey_Status__c = :caseStatusType AND CRM_Migration_Id__c = :migrationId'+
		' LIMIT '+ Label.CRM_Litmus_DataLimit;
        }
        
        return Database.getQueryLocator(query);
    }
    
    global void execute(SchedulableContext sc){
        Integer batchSize = Integer.ValueOf(Label.CRM_LitmusBatchSize);
        Database.executeBatch(This, batchSize);
    }

    global void execute(Database.BatchableContext BC, List<Case> caseList) {
        List<CRM_Integration_Log__c> intLogList = new List<CRM_Integration_Log__c>();
        String phoneRegex = '^(\\+91[\\-\\s]?)?[0]?(91)?[6789]\\d{9}$';
        Pattern phonePattern = Pattern.compile(phoneRegex);
        try{
            System.debug('caseList.size===>'+caseList.size());
            System.debug('caseList===>'+caseList);
            Set<String> caseAppIds = new Set<String>();
            for(Case caseRec : caseList){
                if(String.isNotBlank(caseRec.CRM_App_Id__c)){
                    caseAppIds.add(caseRec.CRM_App_Id__c);
                }
            }
            System.debug('caseAppIds===>'+caseAppIds);
            Date lastDedupeDate = System.today().addDays(-Integer.valueOf(Label.CRM_DeDupe_Litmus_AppId_Limit));
            List<Case> listCases = [SELECT Id,CRM_App_Id__c,CRM_Survey_Status__c FROM Case WHERE CRM_App_Id__c =: caseAppIds AND CRM_Survey_Status__c =: Label.CRM_Litmus_Survey_Status AND ClosedDate >=: lastDedupeDate];
            System.debug('listCases.size===>'+listCases.size());
            System.debug('listCases===>'+listCases);
            Set<String> appIdsAlreadySent = new Set<String>();
            for (Case c : listCases) {
                if (String.isNotBlank(c.CRM_App_Id__c)) {
                    appIdsAlreadySent.add(c.CRM_App_Id__c);
                }
            }
            System.debug('appIdsAlreadySent===>'+appIdsAlreadySent);
            Map<String, Case> finalCaseMap = new Map<String, Case>();
            for (Case caseRec: caseList){
                if(!appIdsAlreadySent.contains(caseRec.CRM_App_Id__c) && !finalCaseMap.containsKey(caseRec.CRM_App_Id__c)){
                    finalCaseMap.put(caseRec.CRM_App_Id__c, caseRec);
                    String callbackNumber = caseRec.Contact.Phone;
                    System.debug('phonePattern===>'+phonePattern);
                    System.debug('callbackNumber===>'+callbackNumber);
                    Matcher matcher = phonePattern.matcher(callbackNumber);
                        if (matcher.matches() && caseRec.CRM_Survey_Status__c.EqualsIgnoreCase(Label.CRM_Litmus_Case_Status_Type)){
                            Blob headerValue = Blob.valueOf('admin' + ':' + 'password');
                            String authorizationHeader = 'BASIC ' + EncodingUtil.base64Encode(headerValue);
                            //Create header map
                            Map <String,String> headers = new Map <String,String> {
                                'Content-Type' => 'application/json'
                            };
                            //Create url parameter
                            Map <String,String> param = new Map <String,String>{
                                'app_id' => System.Label.CRM_Litmus_App_Id != null ? System.Label.CRM_Litmus_App_Id : ' ', //Changes by Akash for Litmus Integration issue
                                'user_phone' => caseRec.Contact?.Phone !=null ? caseRec.Contact.Phone : ' ',
                                'user_email' => caseRec.SuppliedEmail !=null ? caseRec.SuppliedEmail : ' ',
                                'name' => caseRec.contact?.name!=null ? caseRec.contact.name : ' ',
                                'Origin' => caseRec.Origin!= null ? caseRec.Origin : ' ',
                                'tag_channel' => caseRec.Origin!= null ? caseRec.Origin : ' ',
                                'tag_product' => caseRec.CRM_App_Id__r?.CRM_Product__c != null ? caseRec.CRM_App_Id__r.CRM_Product__c : ' ',
                                'tag_zone' => caseRec.CRM_App_Id__r?.CRM_Zone__c != null ? caseRec.CRM_App_Id__r.CRM_Zone__c : ' ',
                                'tag_branch' => caseRec.CRM_App_Id__r?.CRM_Branch__c!= null ? caseRec.CRM_App_Id__r.CRM_Branch__c : ' ',
                                'tag_state' => caseRec.CRM_App_Id__r?.CRM_State__c!= null ? caseRec.CRM_App_Id__r.CRM_State__c : ' ',
                                'tag_loan_status' => caseRec.CRM_App_Id__r?.CRM_Loan_Status__c !=null ? caseRec.CRM_App_Id__r.CRM_Loan_Status__c : ' ',
                                'tag_disbursement_month' => caseRec.CRM_App_Id__r?.CRM_Disbursal_Date__c !=null ? String.ValueOf(caseRec.CRM_App_Id__r.CRM_Disbursal_Date__c) : ' ',
                                'tag_case_owner' => caseRec.owner.name!= null ? caseRec.owner.name : ' ',
                                'tag_query_description' => caseRec.CRM_Query_Descriptions__c !=null ? caseRec.CRM_Query_Descriptions__c : ' ',
                                'tag_solution_details' => caseRec.CRM_Solution_Details__c != null ? caseRec.CRM_Solution_Details__c :' ',
                                'tag_crm_case_no' => caseRec.CaseNumber!= null ? caseRec.CaseNumber : ' ',
                                'tag_private_dedup_field' => caseRec.CRM_App_Id__r?.CRM_LMS_ApplicationId__c !=null ? caseRec.CRM_App_Id__r.CRM_LMS_ApplicationId__c : ' ',
                                'has_hierarchy_data' => 'true',
                                'tag_crm_query_type_c' => caseRec.CRM_Query_Type__c !=null ? caseRec.CRM_Query_Type__c : ' ',  
                                'tag_private_group_h_0_0' => CRM_Constants.VAR_OVERALL,
                                'is_excluded_from_analytics' => Label.CRM_Is_Excluded_From_Analytics != null ? Label.CRM_Is_Excluded_From_Analytics : ' '
                                //Changes by Akash for Litmus Integration issue
                            };
                            CRM_WebService__mdt loanDetail = CRM_Utility.getWebServiceDetails(Label.CRM_Litmus);
                            HttpResponse response = new HttpResponse();
                            response = new CRM_APICallouts().post(loanDetail.CRM_Call_Back_URL__c, param, headers);
                            if (response.getStatusCode() >= Integer.valueOf(CRM_Constants.VAR_200) && response.getStatusCode() <= Integer.valueOf(CRM_Constants.VAR_204)){    
                                caseRec.CRM_Survey_Status__c = Label.CRM_Litmus_Survey_Status;    
                                toUpdateRec.add(caseRec);        
                            }else{
                                intLogList.add(new CRM_Integration_Log__c(CRM_Status_Code__c = response.getStatusCode(), CRM_Description__c = response.getBody(), CRM_Case__c = caseRec.Id, CRM_Flow_Name__c = Label.CRM_Litmus_Survey));
                            }
                        }
                    
                }
            }
			List<Database.SaveResult> srList = new List<Database.SaveResult>();
			if(toUpdateRec.size()>0){
				srList = Database.update(toUpdateRec, false);
			}
			for (Database.SaveResult sr : srList) {
				if (!sr.isSuccess()){
					for(Database.Error err : sr.getErrors()) {
                        intLogList.add(new CRM_Integration_Log__c(CRM_Description__c = err.getMessage()+' '+err.getFields(), CRM_Flow_Name__c = Label.CRM_Litmus_Survey , CRM_Case__c = sr.getId()));
					}
				}
                else{
                    intlogList.add( new CRM_Integration_Log__c(CRM_Description__c = 'Case has sent to Litmus', CRM_Flow_Name__c = Label.CRM_Litmus_Survey , CRM_Case__c = sr.getId()));
                }
			}
            if(intLogList.size()>0){
                Database.Insert(intLogList, false);
            }
		}	
        catch(Exception ex){
            intLogList.add(new CRM_Integration_Log__c(CRM_Description__c = ex.getMessage(), CRM_Flow_Name__c = Label.CRM_Litmus_Survey));
        }
    }
    global void finish(Database.BatchableContext BC) {
        //This code is added to delete the scheduleable jobs in the UI which don't have the next schedule time. Known issue of SF.
        for(CronTrigger cron:[SELECT ID FROM CronTrigger WHERE State = 'DELETED' AND CronJobDetail.name LIKE 'Litmus%']){
            System.abortJob(cron.Id);
        }
    }
}
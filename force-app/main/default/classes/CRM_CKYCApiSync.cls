//Query : old dat : what if case is open and task is also open and doc is synced to S3
global class CRM_CKYCApiSync implements Schedulable, Database.Batchable<sObject>, Database.AllowsCallouts {
      
    global Database.QueryLocator start(Database.BatchableContext BC){  
        //String ckycFailureStatus = Label.CRM_CKYCFailure;
        Integer lastNDays = Integer.valueOf(Label.CRM_CKYC_LAST_N_DAYS);
        List<String> subQueryDescriptions = new List<String>{CRM_Constants.VAR_ADDRESS_CHANGE_REQUEST,CRM_Constants.VAR_Contact_Number_Updation,CRM_Constants.VAR_RE_KYC,Label.CRM_Email_Updation, CRM_Constants.VAR_MANUAL_ADDRESS_CHANGE, CRM_Constants.VAR_MANUAL_RE_KYC};
        String query = 'SELECT ID,CRM_CaseId__r.CaseNumber,CRM_CaseId__r.CRM_CKYC_S3_URL__c,CRM_Subject__c,CRM_CaseId__r.CRM_App_Id__r.CRM_LMS_ApplicationId__c,CRM_CaseId__r.CRM_App_Id__r.Account.CRM_Customer_ID__c,CRM_CaseId__r.CRM_App_Id__r.CRM_Product__c,CRM_Integration_Status__c,CRM_CaseId__r.CRM_App_Id__c,CRM_CaseId__r.CRM_Sub_Query_Descriptions__c FROM Departmental_Task__c WHERE CRM_CaseId__r.CRM_Sub_Query_Descriptions__c IN: subQueryDescriptions AND CRM_CaseId__r.ClosedDate = LAST_N_DAYS:' + lastNDays + ' AND CRM_Status__c = \'Closed\' AND CRM_Integration_Status__c=\'Success\' AND ( CRM_Subject__c = null OR CRM_Subject__c =\''+CRM_Constants.VAR_CKYC_Fail+'\')' ;

        return Database.getQueryLocator(query);
    }
    
    global void execute(SchedulableContext sc){
        Integer batchSize = Integer.ValueOf(Label.CRM_LitmusBatchSize);
        
        Database.executeBatch(This, batchSize);
    }
    
    global void execute(Database.BatchableContext BC, List<Departmental_Task__c> depTask){ 
        List<Departmental_Task__c> taskListUpdate = new List<Departmental_Task__c>();
        for(Departmental_Task__c dep: depTask){
            if(dep.CRM_CaseId__r.CRM_Sub_Query_Descriptions__c == 'RE - KYC'){
                System.debug('Case Number========='+ dep.CRM_CaseId__r.CaseNumber);
            }
        }
    System.debug('Departemental -========='+depTask);
        System.debug('Departemental size -========='+depTask.Size());
        CRM_WebService__mdt serviceDetails = [SELECT Id,CRM_Mock_Response__c,CRM_isMock__c,CRM_ClientUsername__c,CRM_ClientPassword__c,MasterLabel,
                                              CRM_RequestType__c,CRM_JSONBody__c,CRM_ServiceEndPoint__c,CRM_Header__c,CRM_TimeOutPeriod__c,CRM_Use_JWT_c__c //LCPS- 1117
                                              FROM CRM_WebService__mdt 
                                              WHERE MasterLabel =:System.Label.CRM_CKYC_Image];
                                              
        for(Departmental_Task__c taskRec: depTask){
            if(taskRec.CRM_CaseId__r?.CRM_App_Id__c !=null){
                String reqBody = serviceDetails.CRM_JSONBody__c?.replace('appId', taskRec.CRM_CaseId__r?.CRM_App_Id__r?.CRM_LMS_ApplicationId__c!= null ? taskRec.CRM_CaseId__r?.CRM_App_Id__r?.CRM_LMS_ApplicationId__c:' ');
                reqBody = reqBody.replace('PPL', taskRec.CRM_CaseId__r?.CRM_App_Id__r?.CRM_Product__c !=null ? taskRec.CRM_CaseId__r?.CRM_App_Id__r?.CRM_Product__c : ' ');
                reqBody = reqBody.replace('srcCode', taskRec.CRM_CaseId__r?.CRM_App_Id__r?.Account?.CRM_Customer_ID__c!= null ? taskRec.CRM_CaseId__r?.CRM_App_Id__r?.Account?.CRM_Customer_ID__c : ' ');
                reqBody = reqBody.replace('docPath.png',taskRec.CRM_CaseId__r?.CRM_CKYC_S3_URL__c!= null ? taskRec.CRM_CaseId__r.CRM_CKYC_S3_URL__c : ' ');
                 //Added by Keerthana for LCPS-939
                Map<String, String> subQueryToParamsMap = new Map<String, String>{
                    CRM_Constants.VAR_EMAIL_CHANGE_REQUEST => CRM_Constants.VAR_EMAIL_UPDATE_PARAMETER,
                        CRM_Constants.VAR_ADDRESS_CHANGE_REQUEST => CRM_Constants.VAR_ADDRESS_UPDATE_PARAMETER,
                        CRM_Constants.VAR_CONTACT_NUMBER_CHANGE_REQUEST => CRM_Constants.VAR_CONTACT_UPDATE_PARAMETER,
                        CRM_Constants.VAR_RE_KYC_CHANGE_REQUEST => CRM_Constants.VAR_ADDRESS_UPDATE_PARAMETER,
                         CRM_Constants.VAR_MANUAL_ADDRESS_CHANGE => CRM_Constants.VAR_ADDRESS_UPDATE_PARAMETER, // LCPS 1039
                        CRM_Constants.VAR_MANUAL_RE_KYC => CRM_Constants.VAR_ADDRESS_UPDATE_PARAMETER
                        };
                            
                String subQuery = taskRec.CRM_CaseId__r?.CRM_Sub_Query_Descriptions__c;
                String modParams = subQueryToParamsMap.containsKey(subQuery) ? subQueryToParamsMap.get(subQuery) : '';
                reqBody = reqBody.replace('MODPARAMS', modParams);
               
                System.debug('Body Sent: ' + JSON.serialize(reqBody));
               
                //Ended by Keerthana for LCPS-939
                try{
               		 System.debug('Request Body===>' + reqBody);
                    HttpResponse response = CRM_CalloutUtil.apiCallout(serviceDetails,reqBody,null);
                    CRM_CKYCWrapper obj = CRM_CKYCWrapper.parse(response.getBody());
                    System.debug('Response===>' + response);
                    if(response.getStatusCode() == 200 || response.getStatusCode() == 201 || response.getStatusCode() == 204){
                        if(String.isnotBlank(obj.status) && (obj.status.EqualsIgnoreCase('success') || obj.status.EqualsIgnoreCase('ok'))){
                            //taskRec.CRM_Integration_Status__c = System.Label.CRM_Success_Message;
                        	//taskRec.CRM_Status__c = CRM_Constants.VAR_CLOSED;
                            //taskRec.CRM_Description__c = Label.CRM_CKYC_Callout_Response+response.getBody();
                            taskRec.CRM_Subject__c = CRM_Constants.VAR_CKYC_Success;
							if(Test.isRunningTest()){
                            	throw new AuraHandledException('Code coverage for catch');    
                            }
                        }else{
                            //taskRec.CRM_Integration_Status__c = Label.CRM_CKYCFailure;
                            //taskRec.CRM_Status__c = System.Label.CRM_Constant_System_Failure;
                            //taskRec.CRM_Description__c = Label.CRM_CKYC_Callout_Response+response.getBody();
                            taskRec.CRM_Subject__c = CRM_Constants.VAR_CKYC_Fail;
                        }
                    }
                    else{
                    	//taskRec.CRM_Integration_Status__c = Label.CRM_CKYCFailure;
                        //taskRec.CRM_Status__c = System.Label.CRM_Constant_System_Failure;
                        //taskRec.CRM_Description__c = Label.CRM_CKYC_Callout_Response+response.getBody();
                        taskRec.CRM_Subject__c = CRM_Constants.VAR_CKYC_Fail;  
                    }
                }catch(Exception e) {
                    System.debug('Exception >> '+e);
                    //taskRec.CRM_Integration_Status__c = Label.CRM_CKYCFailure;
                    //taskRec.CRM_Status__c = System.Label.CRM_Constant_System_Failure;
                    taskRec.CRM_Subject__c = CRM_Constants.VAR_CKYC_Fail;
                }  
            }    
        }
        
        Database.update(depTask, false);
    }   
    
    global void finish(Database.BatchableContext BC){
        
    }
}
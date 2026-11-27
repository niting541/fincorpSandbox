/*
Description : This batch class is used to hit the Litmus API on the basis of Status
*/
global class CRM_ELM_Data_Sync_Batch implements Schedulable, Database.Batchable <sObject>, Database.AllowsCallouts, Database.Stateful{
    
    String ELMToken = ''; //Oauth Token to post to ELM portal
    DateTime tokenInitTime;
    
    global Database.QueryLocator start(Database.BatchableContext BC) {
        ELMToken = CRM_CalloutUtil.ELMPortalTokenRequest();//Method to get oauthToken
        String query = '';
        String notPitched = CRM_Constants.VAR_NOTPITCHED;
        if(String.isNotBlank(ELMToken)){
            this.tokenInitTime = System.now();
            //SOQL added by Akash for ELM Sync Batch
            query = 'SELECT Id, CRM_Cross_Sell_Status__c, CRM_Customer__r.CRM_UCIC_Number__c, CRM_ELM_Upload_Status__c, lastModifieDdate, CRM_Remarks__c '+
            'FROM CRM_Cross_Sell__c '+
            'WHERE CRM_Cross_Sell_Status__c !=:notPitched AND CRM_ELM_Upload_Status__c != TRUE AND lastModifieDdate = LAST_N_DAYS:' + Integer.ValueOf(LABEL.CRM_ELM_Sync_Days)+
            ' LIMIT '+ Label.CRM_ELM_Daily_Data_Limit;
        }    
        return DataBase.getQueryLocator(query);
    }
    
    global void execute(SchedulableContext sc){
        Integer batchSize = Integer.ValueOf(Label.CRM_LitmusBatchSize);
        Database.executeBatch(This, batchSize);
    }

    global void execute(Database.BatchableContext BC, List<CRM_Cross_Sell__c> elmData) {
        //Check if token valid, if not get a new token.
        List<CRM_Integration_Log__c> intLogs = new List<CRM_Integration_Log__c>();
       	List<CRM_Cross_Sell__c> updateELMStatus = new List<CRM_Cross_Sell__c>();
        Map<String,CRM_Cross_Sell__c> crossELMDataMap = new Map<String,CRM_Cross_Sell__c>();
        Set<String> successFullPostSet;
        if(this.tokenInitTime.AddHours(1) < System.NOW()){
        	ELMToken = CRM_CalloutUtil.ELMPortalTokenRequest();//Method to get oauthToken 
            tokenInitTime = System.NOW();
        }
        if(String.isNotBlank(ELMToken)){
            List<CRM_CrossSellUtil.elmSyncWrapper> elmDataWrapper = new List<CRM_CrossSellUtil.elmSyncWrapper>();
            Set<Id> pitchedIntCrossSellSet = new Set<Id>();
            
            for(CRM_Cross_Sell__c csData : elmData){ 
                if(String.isNotBlank(csData.CRM_Cross_Sell_Status__c) && csData.CRM_Cross_Sell_Status__c.EqualsIgnoreCase(CRM_Constants.VAR_PITCHEDANDINTERESTED)){
                	pitchedIntCrossSellSet.add(csData.Id);  
                }
            }
            Map<Id,Case> pitchedIntCaseMap =  new Map<Id,Case>();
            for(Case caseRec : [SELECT ID, CaseNumber, CRM_App_Id__c, CRM_Cross_Sell__c
                               FROM CASE 
                               WHERE CRM_Cross_Sell__c IN :pitchedIntCrossSellSet AND
                               CRM_Sub_Query_Descriptions__c =:CRM_Constants.VAR_CROSS_SELL_SUB_QUERY_DESC ORDER BY CREATEDDATE ASC]){
                pitchedIntCaseMap.put(caseRec.CRM_Cross_Sell__c, caseRec);    
            }
            for(CRM_Cross_Sell__c crossSellSync : elmData){
            
                CRM_CrossSellUtil.elmSyncWrapper dataWrapper = new CRM_CrossSellUtil.elmSyncWrapper();
                datawrapper.ucicId = String.isNotBlank(crossSellSync.CRM_Customer__r.CRM_UCIC_Number__c) ? crossSellSync.CRM_Customer__r.CRM_UCIC_Number__c : '' ;
                
                datawrapper.crmInboundHotLead = CRM_Constants.VAR_FALSEVAL;
                datawrapper.crmStatus = CRM_Constants.VAR_PITCHEDANDNOTINTERESTEDELM;
                if(crossSellSync.CRM_Cross_Sell_Status__c != null && crossSellSync.CRM_Cross_Sell_Status__c.EqualsIgnoreCase(CRM_Constants.VAR_PITCHEDANDINTERESTED)){
                    datawrapper.crmInboundHotLead = CRM_Constants.VAR_TRUEVAL;
                    datawrapper.crmStatus = CRM_Constants.VAR_PITCHEDANDINTERESTEDELM;
                }
                
                datawrapper.crmRemarks = String.isNotBlank(crossSellSync.CRM_Remarks__c) ? crossSellSync.CRM_Remarks__c : ' ';
                datawrapper.crmPitchingTime = DateTime.now();
                datawrapper.crmCaseNumber = ' ';
                if(pitchedIntCaseMap.containsKey(crossSellSync.Id)){
                    datawrapper.crmCaseNumber = pitchedIntCaseMap.get(crossSellSync.Id).CaseNumber;
                }
                elmDataWrapper.add(dataWrapper); 
                crossELMDataMap.put(crossSellSync.CRM_Customer__r.CRM_UCIC_Number__c, crossSellSync);
            }  
            String jsonBody = JSON.Serialize(elmDataWrapper);
            CRM_WebService__mdt dataSyncConfig = CRM_WebService__mdt.getInstance(CRM_Constants.VAR_ELMAPI);
            String endPointURL = dataSyncConfig.CRM_Service_URL__c;
            String responseBody = CRM_CalloutUtil.ELMPortalPOSTRequest(jsonBody, endPointURL , dataSyncConfig, ELMToken);//Callout to POST ELM DATA
            Map<String, Object> dataWrapper = (Map<String, Object>) JSON.deserializeUntyped(responseBody);
            Map<String, Object> dataMap = (Map<String, Object>) dataWrapper.get(CRM_Constants.VAR_DATA);          
            Map<String, Object> successFulUpdateMap = (Map<String, Object>)dataMap.get(CRM_Constants.VAR_SUCCESSUPDATES);
            Map<String, Object> failedRecordMap = (Map<String, Object>)dataMap.get(CRM_Constants.VAR_FAILEDUPDATES);
            if(failedRecordMap != null){
                for(String ucicVal : failedRecordMap.keySet()){
                    if(crossELMDataMap?.containsKey(ucicVal)){
                        CRM_Cross_Sell__c csRec = crossELMDataMap?.get(ucicVal);
                        String error = (String)failedRecordMap.get(ucicVal);
                    	intLogs.add(new CRM_Integration_Log__c(CRM_Cross_Sell__c = csRec.Id, CRM_Flow_Name__c = CRM_Constants.VAR_POSTELMDATA, CRM_Description__c = error != null && error.length()> 32000 ? error.substring(0, 31999):error));		    
                    }    
                }    
            }
            if(successFulUpdateMap != null){
                for(String successFullRec : successFulUpdateMap.keySet()){
                    if(crossELMDataMap?.containsKey(successFullRec)){
                        CRM_Cross_Sell__c csRec = crossELMDataMap?.get(successFullRec);
                        csRec.CRM_ELM_Upload_Status__c = true;
                        updateELMStatus.add(csRec);
					}    
                }    
            }
          
            if(intLogs?.size()>0){
            	INSERT intLogs;    
            }
            if(updateELMStatus?.SIZE()>0){
            	UPDATE updateELMStatus;     
            }
        }     
    }
    
    global void finish(Database.BatchableContext BC) {
    }
}
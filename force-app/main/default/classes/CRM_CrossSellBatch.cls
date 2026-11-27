/*
* @description :  CRM_CrossSellBatch - This batch apex class is used to sync the LPL org cross sell records into the CRM org.
*/
global class CRM_CrossSellBatch implements Database.Batchable<Object>, Database.AllowsCallouts, Database.Stateful{

    Integer dataSizeCount = 0; //Size of datalist
    String lastRecordId = ''; //if record count greater than data limit defined in custom setting then we will capture last processed id to re-run batch
    String getAllActiveCrossSell; //custom setting string to pull entire data on first time batch sync and then based on modified date
    public CRM_CrossSellBatch(String lastRecordId, String getAllActiveCrossSell){
        /*BELOW CODE WILL BE USED TO SCHEDULE BATCH*/
        if(String.isBlank(lastRecordId))
            this.lastRecordId = '';
        else{
            this.lastRecordId = lastRecordId;
        }
        this.getAllActiveCrossSell = getAllActiveCrossSell;
    }
    global Iterable<Object> start(Database.BatchableContext bc){
        CRM_WebService__mdt crossSellDataConfig = CRM_WebService__mdt.getInstance('CRM_Cross_Sell_LPL_Get_Data_Config');
        List<Object> getNewData = new List<Object>();
        HttpRequest req = new HttpRequest();
        String strAccessToken = ''; 
        CRM_CrossSellUtil.productwrapper data = new CRM_CrossSellUtil.productwrapper(lastRecordId, crossSellDataConfig, getAllActiveCrossSell);
        Http h = new Http();
        req = CRM_CalloutUtil.getCrossSellData(data);
        HttpResponse res = h.send(req);
        if (res.getStatusCode() == Integer.valueOf(CRM_Constants.VAR_200)
            || res.getStatusCode() == Integer.valueOf(CRM_Constants.VAR_201)
            || res.getStatusCode() == Integer.valueOf(CRM_Constants.VAR_202)
            || res.getStatusCode() == Integer.valueOf(CRM_Constants.VAR_203)
            || res.getStatusCode() == Integer.valueOf(CRM_Constants.VAR_204)){
             System.debug('==='+JSON.serialize(res.getBody()));   
            getNewData = CRM_CrossSellUtil.saveCrossSellData(res.getBody());   
        }else{
            Database.Insert(new CRM_Integration_Log__c(CRM_Description__c = res.getBody() + ' AND '+CRM_Constants.VAR_RESPONSEMESSAGE+' : ' + res.getStatusCode(),
                                                       CRM_Flow_Name__c = CRM_Constants.VAR_CROSS_SELL_TOKEN_CALL), false);  
        }
        dataSizeCount = getNewData?.size();
        return getNewData;
    }
    global void execute(Database.BatchableContext bc, List<Object> crossSellData){ 
        Map<String, CRM_Cross_Sell__c> crossSellDataMap = new Map<String, CRM_Cross_Sell__c>(); 
        Set<String> appIdSet = new Set<String>();

        if(crossSellData?.size()>0){
            System.debug('CROSS SELL DATA SIZE' + crossSellData.size());
            lastRecordId = String.ValueOf(((Map<String,Object>) crossSellData[crossSellData.size() - 1]).get('Id'));
        }
        // To get the appid set
        for(Object obj : crossSellData){
            Map<String, Object> objectToMap = (Map<String, Object>) obj;
            Map<String, Object> oppNestedMap = new Map<String, Object>();
           if(String.isNotBlank((String)objectToMap.get('LoanID__c')) 
              && objectToMap.containsKey('LoanID__r') 
              && objectToMap.get('LoanID__r') != null){
                oppNestedMap = (Map<String,Object>) objectToMap.get('LoanID__r');
            }
            
            if(oppNestedMap?.containsKey('LMSApplicationID__c') 
               && objectToMap.get('Expiration_Date__c') != NULL 
               && Date.valueOf((String)objectToMap.get('Expiration_Date__c')) >= System.Today() 
               && String.isNotEmpty((String)objectToMap.get('Eligible_for_Cross_PL__c')) 
               && String.valueOf(objectToMap.get('Eligible_for_Cross_PL__c')).EqualsIgnoreCase('Eligible'))
                appIdSet.add((String)oppNestedMap.get('LMSApplicationID__c'));
        	}
        
            Map<String,Opportunity> appIdMap = new Map<String,Opportunity>();            
            for(Opportunity opp : [SELECT Id,CRM_LMS_ApplicationId__c,accountId FROM Opportunity WHERE CRM_LMS_ApplicationId__c IN :appIdSet AND Account.Recordtype.developerName =:CRM_Constants.VAR_RETAIL_VALUE]){
                appIdMap.put(opp.CRM_LMS_ApplicationId__c, opp);
            }
            for(Object obj : crossSellData){
                Map<String, Object> objectToMap = (Map<String, Object>) obj;
                Map<String, Object> lmsAppMap = new Map<String, Object>();
                
               if(String.isNotBlank((String)objectToMap.get('LoanID__c')) 
                  && objectToMap.containsKey('LoanID__r') 
                  && objectToMap.get('LoanID__r') != null){
                    lmsAppMap = (Map<String,Object>) objectToMap.get('LoanID__r');
                }
                if(appIdMap.containsKey((String)lmsAppMap.get('LMSApplicationID__c'))){
                    crossSellDataMap.put((String)lmsAppMap.get('LMSApplicationID__c'), CRM_CrossSellUtil.prepareDataMapping(objectToMap, appIdMap.get((String)lmsAppMap.get('LMSApplicationID__c'))));
                }
        	}
        if(crossSellDataMap?.size()>0){
            Schema.SObjectField externalId = CRM_Cross_Sell__c.Fields.CRM_LPL_Cross_Sell_ID__c;
            Database.UpsertResult[] crossSellDataToUpsert = Database.upsert(crossSellDataMap.values(), externalId, false);
            CRM_CrossSellUtil.updateErrorData(crossSellDataToUpsert, crossSellDataMap.values());
        }
    }
    global void finish(Database.BatchableContext BC){
        if(CRM_Cross_Sell_Config__mdt.getInstance('AutoScheduleBatch').Value__c?.equalsIgnoreCase(CRM_Constants.VAR_TRUEVAL) 
           && dataSizeCount == Integer.ValueOf(CRM_Cross_Sell_Config__mdt.getInstance('DataLimit').Value__c)){
            Database.executeBatch(new CRM_CrossSellBatch(lastRecordId, getAllActiveCrossSell), Integer.ValueOf(CRM_Cross_Sell_Config__mdt.getInstance('BatchSize').Value__c));
        }else if(getAllActiveCrossSell.equalsIgnoreCase(CRM_Constants.VAR_TRUEVAL)){
            CRM_CustomMetadataUtils.updateCustomMetadata('CRM_Cross_Sell_Config__mdt', 'GetAllActiveCrossSell', 'Value__c', CRM_Constants.VAR_FALSEVAL);
        }
        
    }
}
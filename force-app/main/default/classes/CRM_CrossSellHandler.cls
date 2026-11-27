/*
* @description :  CRM_CrossSellHandler - This apex class is used by the LWC to update the cross sell pitching status and remarks into the CRM/LPL org.
*/
public without sharing class CRM_CrossSellHandler{
    Datetime currentDT = System.now();
    @AuraEnabled
    public static CRM_CrossSellUtil.crossSellInitWrapper checkIfCrossSellAvailable(String recId){
        CRM_CrossSellUtil.crossSellInitWrapper initData = new CRM_CrossSellUtil.crossSellInitWrapper();
        Map<String,CRM_Cross_Sell_Config__mdt> crossSellMetadataMap = CRM_Cross_Sell_Config__mdt.getAll();
        initData.crossSellMetadataMap = crossSellMetadataMap;
        if(String.isNotBlank(recId)){
            List<CRM_Cross_Sell__c> crossSellRec = getCrossSellRecord(recId); 
            if(crossSellRec != null && crossSellRec.size() > 0){
                initData.status = CRM_Constants.VAR_SUCCESS;
                initData.crossSellRec = crossSellRec[0];
            }
            else{
                initData.status = CRM_Constants.VAR_FAILURE;
            }  
        } 
        Return initData;
    }

    @AuraEnabled
    public static CRM_CrossSellUtil.crossSellStatusWrapper submitCrossSellStatus(String recId, String status, String remarkInput){
        system.debug('status===================>'+status);
        system.debug('remarkInput===================>'+remarkInput);
        system.debug('recId===================>'+recId);
        Case caseObj;
        Map<String,CRM_Cross_Sell_Config__mdt> crossSellMetadataMap = CRM_Cross_Sell_Config__mdt.getAll();
        CRM_CrossSellUtil.crossSellStatusWrapper crossSellWrapper = new CRM_CrossSellUtil.crossSellStatusWrapper();
        List<CRM_Cross_Sell__c> crossSellRec = getCrossSellRecord(recId); 
        system.debug('here8');
        if(crossSellRec != null && crossSellRec.size() > 0){
            if(String.isNotBlank(remarkInput)){
                crossSellRec[0].CRM_Remarks__c = remarkInput;    
            }
            if(String.isNotBlank(status)){
                crossSellRec[0].CRM_Cross_Sell_Status__c = status;
                 system.debug('here9');
                if(status.EqualsIgnoreCase(crossSellMetadataMap.get('PitchedInterested').Value__c)){   
                    caseObj = new Case(CRM_Problem_Description__c = CRM_Constants.VAR_CROSS_SELL_PROBLEM_DESC, 
                                       CRM_Call_Back_No__c = crossSellRec[0]?.CRM_Customer__r?.Phone, 
                                       CRM_Cross_Sell__c = crossSellRec[0].Id,
                                       CRM_Query_Descriptions__c = CRM_Constants.VAR_CROSS_SELL_QUERY_DESC, 
                                       CRM_Sub_Query_Descriptions__c = CRM_Constants.VAR_CROSS_SELL_SUB_QUERY_DESC,
                                       Origin = CRM_Constants.VAR_INBOUND,
                                       CRM_Source__c = CRM_Constants.VAR_SOURCE_TYPE_CUSTOMER,
                                       CRM_Query_Type__c = CRM_Constants.VAR_QUERY_TYPE_REQUEST, 
                                       CRM_Resolution_Type__c = CRM_Constants.VAR_RESOLUTION_TYPE_FTR, 
                                       CRM_App_Id__c = recId, 
                                       CRM_Solution_Details__c = CRM_Constants.VAR_CROSS_SELL_SOLUTION_DETAILS,
                                       Status = CRM_Constants.VAR_CLOSED, 
                                       recordtypeId = Schema.Sobjecttype.Case.getRecordTypeInfosByName().get(CRM_Constants.VAR_RETAIL_VALUE).getRecordTypeId());
                                       if((crossSellRec[0])!= null && (crossSellRec[0])?.CRM_Loan_Opportunity__r?.Accountid != null){
                                            caseObj.AccountId = (crossSellRec[0]).CRM_Loan_Opportunity__r?.Accountid;   
                                        }
                    crossSellRec[0].CRM_Remarks__c = '';
                }
            }
            try{
                Update crossSellRec[0];
                crossSellWrapper.crossSellRecId = crossSellRec[0].Id;
                system.debug('here10');
                if(caseObj != null && String.isNotBlank(caseObj.CRM_Query_Descriptions__c)){
                    system.debug('here11========>'+caseObj);
                    insert caseObj;
                    crossSellWrapper.caseRecId = caseObj.Id; 
                }
                syncDataWithLPL(crossSellRec[0], caseObj);              
            }
            catch(Exception exp){
                System.debug('Inside exception @@ '+exp);
            }
        }
        return crossSellWrapper;
    }

    public static List<CRM_Cross_Sell__c> getCrossSellRecord(String recId){
        Set<String> pitchingStatusSet = new Set<String>();
        Map<String,CRM_Cross_Sell_Config__mdt> crossSellMetadataMap = CRM_Cross_Sell_Config__mdt.getAll();
        pitchingStatusSet.add(crossSellMetadataMap.get('PitchedInterested').Value__c);
        return new List<CRM_Cross_Sell__c> ([SELECT ID,CRM_Loan_Opportunity__r.Accountid, CRM_Minimum_Loan_Amount__c, CRM_LPL_Cross_Sell_ID__c, CRM_Eligible_Amount__c, CRM_Disbursal_Date__c, CRM_Remarks__c,
                                            CRM_Tenure__c, CRM_Cross_Sell_LPL_Status__c, CRM_Is_Customer_Contacted__c, CRM_Cross_Sell_Status__c, CRM_Customer__r.Phone
                                            FROM CRM_Cross_Sell__c 
                                            WHERE CRM_Loan_Opportunity__c = :recId
                                            AND CRM_Expiry_Date__c != NULL
                                            AND CRM_Expiry_Date__c >= TODAY
                                            AND CRM_Cross_Sell_Status__c NOT IN :pitchingStatusSet
											Order BY LASTMODIFIEDDATE DESC
                                            LIMIT 1]);
    }

    public static void syncDataWithLPL(CRM_Cross_Sell__c crossSellRec, Case caseRec){
        Map<String,object> dataMap = new Map<String,object>();
        dataMap.put('CrossSellRecord', crossSellRec);
        dataMap.put('CaseRecord', caseRec);
        lplDataSyncCallout(JSON.serialize(dataMap));
    }

    @future(callout=true)
    public static void lplDataSyncCallout(String dataJSON){
        System.debug('inside callout method');
        CRM_WebService__mdt crossSellConfig = CRM_WebService__mdt.getInstance('CRM_Cross_Sell_LPL_Token_Config');
        CRM_WebService__mdt dataSyncConfig = CRM_WebService__mdt.getInstance('CRM_Cross_Sell_LPL_Data_Sync_Config');
        Map <String,Object> dataMap = (Map<String,Object>) JSON.deserializeUntyped(dataJSON);
        Map<String,Object> crossSellRecMap = (Map<String,Object>)dataMap.get('CrossSellRecord');
        Map<String,Object> caseRecMap = (Map<String,Object>)dataMap.get('CaseRecord');
        String endPointURL = 'callout:CRM_Cross_Sell/services/data/v57.0/sobjects/CRM_Cross_Sell_Data__c/'+crossSellRecMap.get('CRM_LPL_Cross_Sell_ID__c');
                
        Http http = new Http();
        HttpRequest httpRequest = new HttpRequest();
        String authorizationHeader = '';
        httpRequest = CRM_CalloutUtil.patchCrossSellData(dataSyncConfig, endPointURL, authorizationHeader);
        String reqBody;
        Map<String,Object> reqBodyMap = new Map<String,Object>();
        reqBodyMap.put('CRM_Remarks__c', crossSellRecMap.get('CRM_Remarks__c'));
        reqBodyMap.put('CRM_Cross_Sell_Status__c', crossSellRecMap.get('CRM_Cross_Sell_Status__c'));
        if(caseRecMap != null && caseRecMap.containsKey('Id')){
            Id caseId = (Id)caseRecMap.get('Id');
            reqBodyMap.put('CRM_Case_Number__c', [SELECT CaseNumber FROM Case WHERE Id = :caseId].Casenumber);
        }
        reqBodyMap.put('CRM_Pitching_Date__c', DateTime.now());
        reqBody = JSON.Serialize(reqBodyMap);
        httpRequest.setBody(reqBody);
        HTTPResponse res = http.send(httpRequest);
        if (res.getStatusCode() == Integer.valueOf(CRM_Constants.VAR_200)
            || res.getStatusCode() == Integer.valueOf(CRM_Constants.VAR_201)
            || res.getStatusCode() == Integer.valueOf(CRM_Constants.VAR_202)
            || res.getStatusCode() == Integer.valueOf(CRM_Constants.VAR_203)
            || res.getStatusCode() == Integer.valueOf(CRM_Constants.VAR_204)){      
            System.debug('Cross sell synced back to LPL successfully');   
        }else{
            Database.Insert(new CRM_Integration_Log__c(CRM_Description__c = res.getBody() + ' AND '+CRM_Constants.VAR_RESPONSEMESSAGE+' : ' + res.getStatusCode(),
                                                       CRM_Flow_Name__c = CRM_Constants.VAR_CROSS_SELL_SYNC_WITH_LPL), false);  
        }
    }
}
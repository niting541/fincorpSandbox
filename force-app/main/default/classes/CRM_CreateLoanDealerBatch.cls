/*
Class Name    		:	CRM_CreateLoanDealerBatch
Created By    		:	Birlasoft(Rajesh)
Description   		:   This class is used for Upsert the from  Dealer Staging object
Change details		:
*/
global class CRM_CreateLoanDealerBatch implements Database.Batchable<sObject> {
    
    global Database.QueryLocator start(Database.BatchableContext BC) {
       
        String query = 'SELECT Id, Name, CRM_Dealer_Description__c, CRM_Lan_No__c, CRM_Unique_Id__c FROM CRM_Staging_Dealer_Detail__c WHERE CRM_Is_Upsert__c = False ';
        return Database.getQueryLocator(query);
    }
    
    global void execute(Database.BatchableContext BC, List<CRM_Staging_Dealer_Detail__c> dealerStagingList) {
        List<CRM_Dealer_Detail__c> dealerList = new List<CRM_Dealer_Detail__c>();
        
        for(CRM_Staging_Dealer_Detail__c dealerStg : dealerStagingList) {
            CRM_Dealer_Detail__c loanRel = new CRM_Dealer_Detail__c(Name = dealerStg.Name, CRM_Dealer_Description__c = dealerStg.CRM_Dealer_Description__c, CRM_Unique_Id__c = dealerStg.CRM_Unique_Id__c);
            
            
            if(dealerStg.CRM_Lan_No__c!=Null && dealerStg.CRM_Lan_No__c != ''){
                Opportunity tempOpp = new Opportunity(CRM_LAN_Loan_Account_No__c  =dealerStg.CRM_Lan_No__c);
                loanRel.CRM_Loan__r =tempOpp;
            }
            dealerList.add(loanRel);
        }
        try {
            if(dealerList.size()>0){
                Integer count = 0;
               // Database.SaveResult[] srList = Database.insert(dealerList,false);
                Schema.SObjectField externalId = CRM_Dealer_Detail__c.Fields.CRM_Unique_Id__c;
                Database.UpsertResult[] srList = Database.upsert(dealerList, externalId, false);
                for (Database.UpsertResult sr : srList) {
                    if (sr.isSuccess()) {
                        dealerStagingList[count].CRM_Error_Message__c = '';
                        dealerStagingList[count].CRM_Error_Status__c = '';
                        dealerStagingList[count].CRM_Is_Upsert__c=true;
                        dealerStagingList[count].CRM_Upsert_Date__c=system.today();
                    }else {
                        String errorMessage ='';
                        String errorStatus = '';
                        for(Database.Error err : sr.getErrors()) {
                            errorMessage += ''+err.getMessage();
                            errorStatus  += ''+err.getStatusCode();
                        }
                        dealerStagingList[count].CRM_Error_Message__c = errorMessage;
                        dealerStagingList[count].CRM_Error_Status__c = errorStatus;
                    }
                    count = count+1;
                }   
            }
            update dealerStagingList;
        } catch(Exception e) {
            System.debug(e);
        }
        
    } 
    global void finish(Database.BatchableContext BC) {
        
    }
    
}
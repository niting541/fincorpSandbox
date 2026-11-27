/*
Class Name    		:	CRM_CustomerLoanRelationBatch
Created By    		:	Birlasoft(Rajesh)
Description   		:   This class is used for Upsert the from Customer Loan Relation Staging object
Change details		:
*/
global class CRM_CustomerLoanRelationBatch implements Database.Batchable<sObject> {
    
    global Database.QueryLocator start(Database.BatchableContext BC) {
        
        String query = 'SELECT Id, Name, CRM_Customer_Id__c,CRM_Lan_No__c, CRM_Relationship_Type__c, CRM_Unique_Id__c FROM CRM_Customer_Loan_Relationship_Staging__c WHERE CRM_Is_Upsert__c = False AND CRM_Error_Status__c = null ';
        return Database.getQueryLocator(query);
    }
     
    global void execute(Database.BatchableContext BC, List<CRM_Customer_Loan_Relationship_Staging__c> CstmrloanStagingList) {
        List<CRM_Loan_Customer_Relationship__c> cstmrLoanStgList = new List<CRM_Loan_Customer_Relationship__c>();
        
        for(CRM_Customer_Loan_Relationship_Staging__c loanStg : CstmrloanStagingList) {
            CRM_Loan_Customer_Relationship__c lnCstmrRel = new CRM_Loan_Customer_Relationship__c(Name = loanStg.Name, CRM_Relationship_Type__c = loanStg.CRM_Relationship_Type__c, CRM_Unique_Id__c = loanStg.CRM_Unique_Id__c);
            
            if(loanStg.CRM_Customer_Id__c != Null && loanStg.CRM_Customer_Id__c !=''){
                Account acRef = new Account(CRM_Customer_ID__c =loanStg.CRM_Customer_Id__c);
                lnCstmrRel.CRM_Account__r = acRef;
            }
            
            if(loanStg.CRM_Lan_No__c!=Null && loanStg.CRM_Lan_No__c != ''){
                Opportunity tempOpp = new Opportunity(CRM_LAN_Loan_Account_No__c =loanStg.CRM_Lan_No__c);
                lnCstmrRel.CRM_Loan_Opportunity__r =tempOpp;
            }
            cstmrLoanStgList.add(lnCstmrRel);
        }
        try {
            if(cstmrLoanStgList.size()>0){
                Integer count = 0;
                //Database.SaveResult[] srList = Database.insert(cstmrLoanStgList,false);
                Schema.SObjectField externalId = CRM_Loan_Customer_Relationship__c.Fields.CRM_Unique_Id__c;
                Database.UpsertResult[] srList = Database.upsert(cstmrLoanStgList, externalId, false);
                for (Database.UpsertResult sr : srList) {
                    if (sr.isSuccess()) {
                        CstmrloanStagingList[count].CRM_Error_Message__c = '';
                        CstmrloanStagingList[count].CRM_Error_Status__c = '';
                        CstmrloanStagingList[count].CRM_Is_Upsert__c=true;
                    }else {
                        String errorMessage ='';
                        String errorStatus = '';
                        for(Database.Error err : sr.getErrors()) {
                            errorMessage += ''+err.getMessage();
                            errorStatus  += ''+err.getStatusCode();
                        }
                         CstmrloanStagingList[count].CRM_Error_Message__c = errorMessage;
                         CstmrloanStagingList[count].CRM_Error_Status__c = errorStatus;
                    }
                    count = count+1;
                }   
            }
            update CstmrloanStagingList;
        } catch(Exception e) {
            System.debug(e);
        }
    } 
    global void finish(Database.BatchableContext BC) {
         //Default batch size
        Integer batchSize = 200;
         
        if ( System.Label.Staging_Record_Batch_Size.isNumeric() ) {
            batchSize = Integer.ValueOf( System.Label.Staging_Record_Batch_Size);        
        }
        
        database.executeBatch(new CRM_CreateLoanDealerBatch(), batchSize);
    }
    
}
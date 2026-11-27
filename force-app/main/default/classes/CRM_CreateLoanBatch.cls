/*
Class Name          :   CRM_CreateLoanBatch
Created By          :   Birlasoft(Rajesh)
Creation date       :   25/03/2023
Description         :   This class is used for Upsert the from Loan Staging object
Change details      :
*/
global class CRM_CreateLoanBatch implements Database.Batchable < sObject > , Database.Stateful{
	global final Set<String> accCstrIds;
    
    global CRM_CreateLoanBatch(){
    	accCstrIds = new Set<String>();
    }
    
    /*****************************************************
    * Method Name: start
    * Author     : Rajesh
    * Description: This Start method is query the Loan staging data according to the Object mapping configure
    *****************************************************/
    global Database.QueryLocator start(Database.BatchableContext BC) {
        
        List < CRM_Object_Mapping__mdt > objectMapping = [SELECT MasterLabel FROM CRM_Object_Mapping__mdt WHERE(CRM_Object_Name__c =: CRM_Constants.VAR_OPPORTUNITY OR CRM_Object_Name__c =: CRM_Constants.VAR_PDD) AND CRM_Active__c = True];
        String query = 'SELECT Id, CRM_CUSTOMERID__c , CRM_Loan_sanction_Date__c, CRM_LOAN_DISBURSAL_DATE__c, ';
        for (CRM_Object_Mapping__mdt obj: objectMapping) {
            query = query + obj.MasterLabel + ',';
        }
        query = query.removeEnd(',') + '  ' + CRM_Constants.VAR_FROM + '  ' + CRM_Constants.VAR_LOAN_STAGING + ' WHERE CRM_Is_Upsert__c = False AND CRM_Error_Status__c = null ';
        //date dt = System.Today().adddays(-1);
        // query += ' AND CreatedDate > :dt ';
        return Database.getQueryLocator(query);
    }

	/*****************************************************
    * Method Name: execute
    * Author     : Rajesh
    * Description: This Execute method is process the Loan staging data and insert Laon and PDD data.
    *****************************************************/
    global void execute(Database.BatchableContext BC, List < CRM_Loan_Staging__c > loanStagingList) {
        List < CRM_Object_Mapping__mdt > objMappList = [Select MasterLabel, CRM_Object_Name__c, CRM_To_API__c FROM CRM_Object_Mapping__mdt WHERE(CRM_Object_Name__c =: CRM_Constants.VAR_OPPORTUNITY OR CRM_Object_Name__c =: CRM_Constants.VAR_PDD) AND CRM_Active__c = True];
        List < Opportunity > oppList = new List < Opportunity > ();
        List < CRM_PDD__c > pddList = new List < CRM_PDD__c > ();

        for (CRM_Loan_Staging__c loanStg: loanStagingList) {
            Opportunity opp = new Opportunity();
            CRM_PDD__c pdd = new CRM_PDD__c();
            boolean isAccount = false;
            boolean isOpportunity = false;

            if (loanStg.CRM_CUSTOMERID__c != Null && loanStg.CRM_CUSTOMERID__c != '') {
                Account acRef = new Account(CRM_Customer_ID__c = loanStg.CRM_CUSTOMERID__c);
                opp.Account = acRef;
                pdd.CRM_Account__r = acRef;
            }
            if (loanStg.CRM_LAN_NO__c != Null && loanStg.CRM_LAN_NO__c != '') {
                Opportunity tempOpp = new Opportunity(CRM_LAN_Loan_Account_No__c = loanStg.CRM_LAN_NO__c);
                pdd.CRM_Loan_Opportunity__r = tempOpp;
                pdd.CRM_LMSApplicationID__c = loanStg.CRM_App_ID__c;
            }
            opp.CloseDate=System.today().addyears(1);
            opp.CRM_Disbursal_Date__c = loanStg.CRM_LOAN_DISBURSAL_DATE__c;
            opp.CRM_Loan_sanction_Date__c =loanStg.CRM_Loan_sanction_Date__c;
            if(loanStg.CRM_Loan_sanction_Date__c==NUll){
                 opp.CRM_Loan_sanction_Date__c = loanStg.CRM_LOAN_DISBURSAL_DATE__c;
            }
            for (CRM_Object_Mapping__mdt obj: objMappList) {
                if (obj.CRM_Object_Name__c == CRM_Constants.VAR_OPPORTUNITY) {
                    opp.put(obj.CRM_To_API__c, loanStg.get(obj.MasterLabel));
                } else {
                    pdd.put(obj.CRM_To_API__c, loanStg.get(obj.MasterLabel));
                }
            }
            oppList.add(opp);
            pddList.add(pdd);
        }
        try {
            if (oppList.size() > 0) {
                Integer count = 0;
                Schema.SObjectField externalId = Opportunity.Fields.CRM_LAN_Loan_Account_No__c;
                Database.UpsertResult[] srList = Database.upsert(oppList, externalId, false);
                for (Database.UpsertResult sr: srList) {
                    if (sr.isSuccess()) {
                        loanStagingList[count].CRM_Error_Message__c = '';
                        loanStagingList[count].CRM_Error_Status__c = '';
                        loanStagingList[count].CRM_Is_Upsert__c = true;
                    } else {
                        String errorMessage = '';
                        String errorStatus = '';
                        for (Database.Error err: sr.getErrors()) {
                            errorMessage += '' + err.getMessage();
                            errorStatus += '' + err.getStatusCode();
                        }
                        accCstrIds.add(loanStagingList[count].CRM_CUSTOMERID__c);
                        loanStagingList[count].CRM_Error_Message__c = errorMessage;
                        loanStagingList[count].CRM_Error_Status__c = errorStatus;
                    }
                    count = count + 1;
                }
            }
            if (pddList.size() > 0) {
                Schema.SObjectField pdEXternalId = CRM_PDD__c.Fields.CRM_LMSApplicationID__c;
                Database.UpsertResult[] srPdList = Database.upsert(pddList, pdEXternalId, false);

                Integer count = 0;
                for (Database.UpsertResult sr: srPdList) {
                    if (sr.isSuccess()) {
                        loanStagingList[count].CRM_PDD_Error_Message__c = '';
                        loanStagingList[count].CRM_PDD_Error_Status__c = '';
                    } else {
                        String errorMessage = '';
                        String errorStatus = '';
                        for (Database.Error err: sr.getErrors()) {
                            errorMessage += '' + err.getMessage();
                            errorStatus += '' + err.getStatusCode();
                        }
                        loanStagingList[count].CRM_PDD_Error_Message__c = errorMessage;
                        loanStagingList[count].CRM_PDD_Error_Status__c = errorStatus;
                    }
                    count = count + 1;
                }
            }
            update loanStagingList;
        } catch (Exception e) {
            System.debug(e);
        }

    }
    global void finish(Database.BatchableContext BC) {
        List<account> delAccList = new  List<account>();
        for(Account acc: [Select Id , (Select id from opportunities Limit 1) from Account Where CRM_Customer_ID__c IN:accCstrIds]){
            if(acc.opportunities.size()==0){
              delAccList.add(acc);  
            }            
        }
        if(delAccList.size()>0){
            delete delAccList;
        }
        
        //Default batch size
        Integer batchSize = 200;
         
        if ( System.Label.Staging_Record_Batch_Size.isNumeric() ) {
            batchSize = Integer.ValueOf( System.Label.Staging_Record_Batch_Size);        
        }
        database.executeBatch(new CRM_CustomerLoanRelationBatch(), batchSize);
    }

}
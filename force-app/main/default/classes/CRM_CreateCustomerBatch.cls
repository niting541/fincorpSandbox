/*
Class Name          :   CRM_CreateCustomerBatch 
Created By          :   Birlasoft(Rajesh)
Creation date       :   25/03/2023 
Description         : 	This class is used for Upsert the from Customer Staging object
Change details      :
*/
global class CRM_CreateCustomerBatch implements Database.Batchable < sObject > {
	
    /*****************************************************
    * Method Name: start
    * Author     : Rajesh
    * Description: This Start method is query the Customer staging data according to the Object mapping configure
    *****************************************************/
    global Database.QueryLocator start(Database.BatchableContext BC) {
        
        String query = 'SELECT Id, CRM_INDV_CORP_FLAG__c, CRM_CUSTOMER_LAST_NAME__c, CRM_CUSTOMER_First_NAME__c, ';
        for (CRM_Object_Mapping__mdt obj: [SELECT MasterLabel FROM CRM_Object_Mapping__mdt 
                                           WHERE CRM_Object_Name__c = 'Account' AND CRM_Active__c = True]){
            query = query + obj.MasterLabel + ',';
        }
        query = query.removeEnd(',') + ' FROM CRM_Customer_Staging__c WHERE CRM_Is_Upsert__c = False AND CRM_Error_Status__c = null ';
        System.debug('query-->'+query);
        return Database.getQueryLocator(query);
    }
	
    /*****************************************************
    * Method Name: execute
    * Author     : Rajesh
    * Description: This Execute method is process the customer staging data and insert customer data.
    *****************************************************/
    global void execute(Database.BatchableContext BC, List < CRM_Customer_Staging__c > cstmrStagingList) {
        List < CRM_Object_Mapping__mdt > objMappList = [Select MasterLabel, CRM_To_API__c FROM CRM_Object_Mapping__mdt WHERE CRM_Object_Name__c = 'Account'
            											AND CRM_Active__c = True];
		
         try {
            List < Account > accList = new List < Account > ();
            for (CRM_Customer_Staging__c cstrStg: cstmrStagingList) {
                system.debug('inside the class');
                Account a = new Account();
                Boolean residentialAddress= cstrStg.CRM_Custadr3_Mailing_Address_Flag__c;
                Boolean officeAddress=cstrStg.CRM_Custadr2_Mailing_Address_Flag__c;
                Boolean permanentAddress= cstrStg.CRM_Custadr1_Mailing_Address_Flag__c ;

                a.FirstName = cstrStg.CRM_CUSTOMER_First_NAME__c;
                a.LastName = cstrStg.CRM_CUSTOMER_LAST_NAME__c;
    
                if (String.isBlank(cstrStg.CRM_CUSTOMER_LAST_NAME__c)) {
                    a.LastName = cstrStg.CRM_CUSTOMER_First_NAME__c;
                    a.FirstName = '';
                }
                
                for (CRM_Object_Mapping__mdt obj: objMappList) {

                    system.debug('obj.CRM_To_API__c==================='+obj.CRM_To_API__c);
                    system.debug('obj.CRM_To_API__c==================='+obj.MasterLabel);

                    a.put(obj.CRM_To_API__c, cstrStg.get(obj.MasterLabel));
                }
                /*  Commented By Sadanand LCPS-688
                if (cstrStg.CRM_INDV_CORP_FLAG__c != null && cstrStg.CRM_INDV_CORP_FLAG__c == 'I') {
                    a.RecordTypeId = Schema.SObjectType.Account.getRecordTypeInfosByName().get('Retail').getRecordTypeId();
					a.CRM_Retail_Corp_Customer_Type__c = CRM_Constants.VAR_RETAIL_VALUE; //Added Retail/Corporate Customer Type
                }else {
                    a.RecordTypeId = Schema.SObjectType.Account.getRecordTypeInfosByName().get('Corporate').getRecordTypeId();
					a.CRM_Retail_Corp_Customer_Type__c = CRM_Constants.VAR_CORPORATE_RECORD_TYPE_VALUE; //Added Retail/Corporate Customer Type
                
                }
                    Commented By Sadanand LCPS-688 till here
                */
                 if(residentialAddress){ 
                    a.CRM_Is_Office_Address_Mailing__c = false; 
                    a.CRM_Is_Permanent_Address_Mailing__c = false;
                }else if(officeAddress){
                    a.CRM_Is_Residential_Address_Mailing__c = false; 
                    a.CRM_Is_Permanent_Address_Mailing__c = false;
                }else if(permanentAddress){
                    a.CRM_Is_Residential_Address_Mailing__c = false; 
                    a.CRM_Is_Office_Address_Mailing__c = false;
                }
                else{
                    a.CRM_Is_Residential_Address_Mailing__c = true; 
                    a.CRM_Is_Office_Address_Mailing__c = false;
                    a.CRM_Is_Permanent_Address_Mailing__c = false;
                }

                accList.add(a);
            }
       
            Integer count = 0;
            Schema.SObjectField externalId = Account.Fields.CRM_Customer_ID__c;
            Database.UpsertResult[] srList = Database.upsert(acclist, externalId, false);
            for (Database.UpsertResult sr: srList) {
                if (sr.isSuccess()) {
                    system.debug('inside success where upser is setting trues');
                    cstmrStagingList[count].CRM_Error_Message__c = '';
                    cstmrStagingList[count].CRM_Error_Status__c = '';
                    cstmrStagingList[count].CRM_Is_Upsert__c = true;
                } else {
                    String errorMessage = '';
                    String errorStatus = '';
                    for (Database.Error err: sr.getErrors()) {
                        errorMessage += '' + err.getMessage();
                        errorStatus += '' + err.getStatusCode();
                    }
                    cstmrStagingList[count].CRM_Error_Message__c = errorMessage;
                    cstmrStagingList[count].CRM_Error_Status__c = errorStatus;
                }
                count = count + 1;
            }
            update cstmrStagingList;
        } catch (Exception e) {
            System.debug(e);
        }
    }

    global void finish(Database.BatchableContext BC) {
        //Default batch size
        Integer batchSize = 200;
         
        if ( System.Label.Staging_Record_Batch_Size.isNumeric() ) {
            batchSize = Integer.ValueOf( System.Label.Staging_Record_Batch_Size);        
        }
        
        database.executeBatch(new CRM_CreateLoanBatch(), batchSize);
    }

}
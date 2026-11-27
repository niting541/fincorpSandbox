/*
Author : Jilan
Created On : May-22-2024
JIRA : LCPS-202
* @description  Handler for the account object.
*/
public without sharing class CRM_CustomerController {
    
    @AuraEnabled (cacheable=true)
    public static List<Opportunity> getIndirectLoansOfCustomer(String customerId){
        try {
            if( String.isNotBlank(customerId) ){
                Account acc = [SELECT Id, CRM_UCIC_Number__c, RecordType.DeveloperName FROM Account WHERE ID =: customerId];
                List<Opportunity> returnIndirectLoans = new List<Opportunity>();
                
                if( acc != null && String.isNotBlank(acc.CRM_UCIC_Number__c) && acc.RecordType.DeveloperName == CRM_Constants.VAR_RETAIL_VALUE ){
                    List<Opportunity> oppRecordsLists = [SELECT Id, Name, Amount, CRM_Loan_Status__c, CRM_Product_Description__c,  Account.CRM_UCIC_Number__c FROM Opportunity WHERE Account.CRM_UCIC_Number__c =: acc.CRM_UCIC_Number__c];
                    if( oppRecordsLists.size() > 0 ){
                        for(Opportunity oppRecord : oppRecordsLists){
                            //Here We will remove the direct loans and will add only indirect loans 
                            if( oppRecord.AccountId != acc.Id ){
                                returnIndirectLoans.add(oppRecord);
                            }
                        }
                    }
                }
                
                if( returnIndirectLoans.size() > 0 ){
                    return returnIndirectLoans;
                }else{
                    return null;
                }
                
            }else{
                return null;
            }
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
        
    }
}
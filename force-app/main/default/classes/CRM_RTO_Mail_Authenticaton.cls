/*
Class Name    		:	CRM_RTO_Mail_Authenticaton
Created By    		:	Aman Kumar
Creation date 		:	23/01/2024
Description   		: 	This class is used to identify the LAN No. from the Subject of the Email which contains the Vehicle Registration Number
Change details		:
*/
public class CRM_RTO_Mail_Authenticaton {
    
    @InvocableMethod
    public static List<Case> validateRTODetails(List<Case> casList) {
        
        String regNumbers;
        list<case> updatedCase = new list<case>();
        if (!casList.isEmpty()) {
            case  casRecord =casList[0];
            if(String.isNotBlank(casRecord.Subject) ){   
                String finalString = casRecord.Subject?.replaceAll('[^a-zA-Z0-9\\s+]', '');
                String stringWithoutSpaces = finalString?.replaceAll('\\s', '');
                String UpperCaseSubject=stringWithoutSpaces?.toUpperCase();
                Pattern regNumberPattern = Pattern.compile('[A-Z]{2}[0-9]{2}[A-Z]{1,2}[0-9]{1,4}');
                Matcher regNumberMatcher = regNumberPattern?.matcher(UpperCaseSubject);
                if(regNumberMatcher?.find()) {
                    regNumbers  = regNumberMatcher.group();
                }  
            }
            // Query opportunities outside the loop
            Map<String, Opportunity> oppsMap = new Map<String, Opportunity>();
            if(regNumbers != null){
                for (Opportunity opp : [SELECT Id,CRM_Vehicle_Registration_No__c,AccountId
                                        FROM Opportunity
                                        WHERE CRM_Vehicle_Registration_No__c  =:regNumbers]) 
                {   
                    oppsMap.put(opp.CRM_Vehicle_Registration_No__c.toUpperCase(), opp);
                }
            }
            // Update casRec based on the queried opportunities
            Group EmailQueueID = [SELECT Id, name FROM Group WHERE Type='Queue' AND Name =:System.label.Email_Queue LIMIT 1];
            if(!oppsMap.isEmpty() && oppsMap != null){
                if(oppsMap.containsKey(regNumbers.toUpperCase())){
                    Opportunity ops = oppsMap.get(regNumbers?.toUpperCase());   
                    if (ops != null) {
                        casRecord.CRM_Query_Type__c = CRM_Constants.VAR_QUERY_TYPE_REQUEST;
                        casRecord.CRM_Problem_Description__c = System.label.RTO_Problem_Desscription;
                        casRecord.CRM_Source__c = CRM_Constants.VAR_SOURCE_TYPE_CUSTOMER;
                        casRecord.AccountId = ops.AccountId;
                        casRecord.CRM_App_Id__c = ops.Id;	
                        casRecord.origin=CRM_Constants.VAR_EMAIL;
                        casRecord.CRM_RTO_Mail_ID__c = casRecord.SuppliedEmail;
                        casRecord.CRM_Query_Descriptions__c =  System.label.RTO_Authentication_Mail_Request;
                        casRecord.CRM_Sub_Query_Descriptions__c =System.label.RTO_Authentication_Mail_Request ;
                        casRecord.OwnerId =EmailQueueID.ID;
                        updatedCase.add(casRecord);
                    }
                }
            } 
        }      
        return updatedCase;
    }
}
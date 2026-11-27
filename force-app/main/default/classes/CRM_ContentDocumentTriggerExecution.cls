/* 
Author : Akash Sharma   
Created On :07/10/2024
JIRA US : LCPS - 790
Purpose : Trigger to disable multiple options available for contentDocument
Dependent Test Class : CRM_ContentDocument_Helper_Test
*/
public without sharing class CRM_ContentDocumentTriggerExecution  {

    public static void deletePreventionValidation(Map<Id, ContentDocument> oldCdList){
        Boolean invalidUser = TRUE;
        List<User> userRec = [SELECT Id, name 
                              FROM User 
                              WHERE Id =:UserInfo.getUserId() LIMIT 1];

        if(userRec != null && userRec.size()>0 && userRec[0].name.equalsIgnoreCase(Label.CRM_Deployment_User)){
            invalidUser = false;    
        }
        if(invalidUser){                          
            for(ContentDocument cDList : oldCdList.Values()){
                cDList.adderror(Label.CRM_Document_Prev_Validation);
            }
        }
    }
    
    /*public static void setRestrictedSharing(List<ContentDocument> newConDocumenList){
        system.debug('inside before insert');
        
        List<ContentVersion> cvListUpdate = new List<ContentVersion>();
        Map<Id, ContentDocument> newConDocumentMap =  new Map<Id, ContentDocument>(newConDocumenList);
        
        system.debug('keySet=============>'+newConDocumentMap.keySet());
        system.debug([SELECT id, SharingOption FROM ContentVersion WHERE ContentDocumentId IN : newConDocumentMap.keySet()]);
        
        for(ContentVersion cvRec : [SELECT id, SharingOption 
                                    FROM ContentVersion 
                                    WHERE ContentDocumentId IN : newConDocumentMap.keySet()]){
            system.debug('inisde cvRec id:   '+cvRec.id);
            cvRec.SharingOption = 'R';
            cvListUpdate.add(cvRec);
        } 
        system.debug('size of updatedList==========>'+cvListUpdate);
        if(cvListUpdate !=null && cvListUpdate.size() > 0){
            Update cvListUpdate;
        }   
    }*/
}
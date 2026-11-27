/* 
Author : Shubham Puri
Created On : 13/01/2023
JIRA US :  EC20-163
Purpose : To get Email text for translation purpose
Dependent Test Class : N/A
*/
public with sharing class CRM_EmailDataController {
    
    @AuraEnabled(cacheable=true)
    public static EmailMessage getEmail(Id emailId) {
        return [
            SELECT Id, TextBody
            FROM EmailMessage
            WHERE id = :emailId
        ];
    }
    
}
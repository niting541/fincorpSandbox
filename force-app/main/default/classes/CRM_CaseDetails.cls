public without sharing class CRM_CaseDetails {
    @AuraEnabled() 
    public  static UpdateCaseOwnerResult updateCaseOwner(String recordId){
        Id UserID=UserInfo.getUserId();
        UpdateCaseOwnerResult result;
        if(recordId!=null){
            Case caseRec = [select Id,OwnerId,CRM_Query_Type__c, RecordType.DeveloperName from Case where Id=:recordId LIMIT 1];
            try {
                if(caseRec.RecordType.DeveloperName.EqualsIgnoreCase(CRM_Constants.VAR_RETAIL_VALUE)){ 
                    if(string.valueOf(caseRec.OwnerId).startsWith('00G')){
                        List<GroupMember> Login_User_Memberships =[SELECT Group.Name FROM GroupMember WHERE UserOrGroupId =:UserID and Group.Type = 'Queue'and GroupId=:caseRec.OwnerId LIMIT 1];
                        if(Login_User_Memberships.size()>0){
                            caseRec.OwnerId = UserID;
                            update caseRec;
                            result = new UpdateCaseOwnerResult(true, CRM_Constants.VAR_Case_Owner_has_been_Changed_Successfully);     
                        }
                        else
                        {
                            result = new UpdateCaseOwnerResult(false, CRM_Constants.VAR_Not_Member_of_Queue);
                        }
                    }
                    
                    else if (caseRec.OwnerId != UserID) {
                        List<GroupMember> groupMemberships = [
                            SELECT Group.Name
                            FROM GroupMember
                            WHERE UserOrGroupId IN (:UserID, :caseRec.OwnerId)
                            AND Group.Type = 'Queue'
                            LIMIT 2
                        ];
                        
                        if (groupMemberships.size() == 2 && groupMemberships[0].Group.Name == groupMemberships[1].Group.Name)
                        {
                            caseRec.OwnerId = UserID;
                            update caseRec;
                            result = new UpdateCaseOwnerResult(true, CRM_Constants.VAR_Case_Owner_has_been_Changed_Successfully);
                        } 
                        else
                        {
                            result = new UpdateCaseOwnerResult(false, CRM_Constants.VAR_Not_Member_of_Queue);
                        }
                    }
                    else
                    {
                        result = new UpdateCaseOwnerResult(false, CRM_Constants.VAR_Already_Owner);
                    }  
                } 
                else{
                    //LCPS - 283 :Assign to me Button for Corporate 
                    if(caseRec.RecordType.DeveloperName!=null && caseRec.RecordType.DeveloperName.EqualsIgnoreCase(CRM_Constants.VAR_CORPORATE_VALUE) && caseRec.CRM_Query_Type__c!=null && caseRec.CRM_Query_Type__c == CRM_Constants.VAR_QUERY_TYPE_COMPLAINT){
                        List<GroupMember> Login_User_Memberships =[SELECT Group.Name FROM GroupMember WHERE UserOrGroupId =:UserID and Group.Type = 'Queue' and Group.name=:System.label.CRM_Corporate_Complaint_Queue];
                        if(Login_User_Memberships!=null && Login_User_Memberships.size()>0){ 
                            caseRec.OwnerId = UserID;
                            update caseRec;
                            result = new UpdateCaseOwnerResult(true, CRM_Constants.VAR_Case_Owner_has_been_Changed_Successfully);     
                        }
                        else{    
                            result = new UpdateCaseOwnerResult(false, CRM_Constants.VAR_Not_Member_of_Queue);
                        }  
                    }
                    else{
                        caseRec.OwnerId = UserID; 
                        update caseRec;
                        result = new UpdateCaseOwnerResult(true, CRM_Constants.VAR_Case_Owner_has_been_Changed_Successfully);     
                    }
                }
                
            }  
            catch (Exception e) {
                
                result = new UpdateCaseOwnerResult(false,e.getMessage());
            }   
        }
        return result;
    }
    public class UpdateCaseOwnerResult {
        @AuraEnabled()
        public Boolean success;
        @AuraEnabled()
        public String message;
        
        public UpdateCaseOwnerResult(Boolean success, String message) {
            this.success = success;
            this.message = message;
        }
    }  
}
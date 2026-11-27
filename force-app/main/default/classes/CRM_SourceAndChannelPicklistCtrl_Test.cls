/*************************************
/* Class Name: fetchDependentPicklistValues
/* Author Name: 
/* Created Date: 
/* Descrition: 
*************************************/
@isTest
public class CRM_SourceAndChannelPicklistCtrl_Test {
    static  testmethod void checkSourceandPicklistValues(){
        CRM_SourceAndChannelPicklistCtrl.fetchDependentPicklistValues();
        Set<string> perName= new Set<String>{'CRM_Inbound_Channel_Assignation','CRM_Complaints_Channel_Assignation',
            'CRM_Email_Complaint_Channel_Assignation','CRM_Corporate_Channel_Assignation',
            'CRM_QRU_Channel_Assignation', 'CRM_Complaint_User_Assignation', 'CRM_Social_Media_Channel_Assignation', 'CRM_HO_Walkin_Channel_Assignation'};
            List<PermissionSet> psList = [SELECT Id,Name FROM PermissionSet WHERE Name IN: perName];
        
        Set<String> permisnAsgnd = new Set<String>();
        for(PermissionSetAssignment pset :[SELECT Id,Assignee.Name,PermissionSet.Name, PermissionSet.Label,PermissionsetId FROM PermissionSetAssignment WHERE AssigneeId= :UserInfo.getUserId()]){
            permisnAsgnd.add(pset.PermissionsetId);
        }
        Id CurrentUserId = UserInfo.getUserId();
        User usr = [SELECT id FROM User WHERE Id =: CurrentUserId];
        List<PermissionSetAssignment> perAssignList = new List<PermissionSetAssignment>();
        if(psList != null && !psList.isEmpty()){
            for(PermissionSet per : psList){
                System.debug('per >> '+per.id);
                if(!permisnAsgnd.contains(per.id)){
                    System.debug('inside for >> '+per.Name);
                    perAssignList.add(new PermissionSetAssignment(AssigneeId = usr.id, PermissionSetId = per.Id));
                }
            }
            if(!perAssignList.isEmpty()){
                insert perAssignList;
            }
            CRM_SourceAndChannelPicklistCtrl.fetchDependentPicklistValues();
        }
    }
}
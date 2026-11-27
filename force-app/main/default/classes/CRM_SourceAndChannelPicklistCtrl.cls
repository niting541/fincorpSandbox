/*************************************
/* Class Name: fetchDependentPicklistValues
/* Author Name: 
/* Created Date: 
/* Descrition: 
*************************************/
public without sharing class CRM_SourceAndChannelPicklistCtrl {
    @AuraEnabled(cacheable=true)
    public static String fetchDependentPicklistValues(){
        //Channel Source Map    
        Map<String,List<String>> MapOfDependentPicklsit = new Map<String,List<String>>();     
        String UserID=UserInfo.getUserId();    
        List<String> SourceValues= new List<String>(); 
        List<PermissionSetAssignment> UsrPermSet=[SELECT Id, PermissionSetId, PermissionSet.Name, PermissionSet.ProfileId, PermissionSet.Profile.Name, AssigneeId, Assignee.Name 
                                                  FROM PermissionSetAssignment WHERE Assignee.id =: UserID];
        System.debug('UsrPermSet : '+UsrPermSet);
        for(PermissionSetAssignment permRecord : UsrPermSet){
            System.debug('UsrPermSet : '+permRecord.PermissionSet.Name);  
            System.debug('Sourec values===>'+SourceValues);
            if(permRecord.PermissionSet.Name=='CRM_Inbound_Channel_Assignation')
            {
                SourceValues.add('Customer');
                MapOfDependentPicklsit.put('Inbound',SourceValues);
                MapOfDependentPicklsit.put('Email',SourceValues);
            }
            if(permRecord.PermissionSet.Name=='CRM_Complaints_Channel_Assignation'){
                SourceValues.add('Customer');
                MapOfDependentPicklsit.put('Inbound',SourceValues);
                MapOfDependentPicklsit.put('Email',SourceValues);
                MapOfDependentPicklsit.put('Social Media',SourceValues);
                MapOfDependentPicklsit.put('Website',SourceValues);
                MapOfDependentPicklsit.put('Walk-In',SourceValues);
                MapOfDependentPicklsit.put('Letter',SourceValues);
            }
            if(permRecord.PermissionSet.Name=='CRM_Email_Channel_Assignation')
            {
                SourceValues.add('Customer');
                SourceValues.add('Nodal Officer');
                MapOfDependentPicklsit.put('Website',SourceValues);
                MapOfDependentPicklsit.put('Email',SourceValues);
            }
            if(permRecord.PermissionSet.Name=='CRM_Email_Complaint_Channel_Assignation')
            {
                SourceValues.add('Customer');
                MapOfDependentPicklsit.put('Email',SourceValues);
                MapOfDependentPicklsit.put('Website',SourceValues);
            }
            if(permRecord.PermissionSet.Name == String.ValueOf(Label.CRM_QRU_Channel_Assignation)){
                SourceValues.add(String.ValueOf(Label.CRM_Source_Customer));
                MapOfDependentPicklsit.put(String.ValueOf(Label.CRM_Origin_Letter), SourceValues);
                MapOfDependentPicklsit.put(String.ValueOf(Label.CRM_Origin_Inbound), SourceValues);
                MapOfDependentPicklsit.put(String.ValueOf(Label.CRM_Origin_HO_WalkIn), SourceValues);
                MapOfDependentPicklsit.put(String.ValueOf(Label.CRM_Origin_WalkIn), SourceValues);
            }
            if(permRecord.PermissionSet.Name=='CRM_Walkin_Channel_Assignation'){
                SourceValues.add('Customer');
                MapOfDependentPicklsit.put('Walk-In',SourceValues);
            }
            //Added By Khuldeep
            if(permRecord.PermissionSet.Name=='CRM_HO_Walkin_Channel_Assignation'){
                SourceValues.add('Customer');
                MapOfDependentPicklsit.put('HO-Walkin',SourceValues);
                System.debug('HO-Walkin===>'+MapOfDependentPicklsit);
            }
            //Ended By Khuldeep
            if(permRecord.PermissionSet.Name=='CRM_Complaint_User_Assignation'){
                SourceValues.add('Customer');
                SourceValues.add('RBI');
                SourceValues.add('Senior Management');
                SourceValues.add('CEO desk');
                SourceValues.add('Nodal officer');
                SourceValues.add('NCH');
                SourceValues.add(String.ValueOf(Label.CRM_Source_CIC));
                SourceValues.add('CPGRAMS'); // Added by Sadanand LCPS-743
                SourceValues.add(String.ValueOf(Label.CRM_Source_Daksh));
                SourceValues.add(String.ValueOf(Label.CRM_Source_FRC_RBI)); // Added by Jyothsna LCPS-901
                MapOfDependentPicklsit.put('Inbound',SourceValues);
                MapOfDependentPicklsit.put('Email',SourceValues);
                MapOfDependentPicklsit.put('Social Media',SourceValues);
                MapOfDependentPicklsit.put('Website',SourceValues);
                MapOfDependentPicklsit.put('Walk-In',SourceValues);
                MapOfDependentPicklsit.put('Letter',SourceValues);   
                // Added by Aman LCPS 482
                MapOfDependentPicklsit.put('Mobile app',SourceValues);
                // Ended By Aman LCPS 482
                MapOfDependentPicklsit.put(String.ValueOf(Label.CRM_Origin_Portal),SourceValues);// Added by Jyothsna LCPS-901
                System.debug('HO-Walkin===>'+MapOfDependentPicklsit);
            }
            if(permRecord.PermissionSet.Name=='CRM_Social_Media_Channel_Assignation'){
                SourceValues.add('Customer');
                MapOfDependentPicklsit.put('Email',SourceValues);
                MapOfDependentPicklsit.put('Social Media',SourceValues);
                MapOfDependentPicklsit.put('Website',SourceValues); 
                System.debug('HO-Walkin===>'+MapOfDependentPicklsit);
            }
            if(permRecord.PermissionSet.Name=='CRM_Corporate_Channel_Assignation'){
                SourceValues.add('CPGRAMS'); // Added by Sadanand LCPS-743
                SourceValues.add('Customer');
                SourceValues.add('RBI');
                SourceValues.add('Senior Management');
                SourceValues.add('CEO desk');
                SourceValues.add('Nodal officer');
                SourceValues.add('NCH');
                SourceValues.add('Collections');   
                SourceValues.add('Sales');
                SourceValues.add('Branch');
                SourceValues.add('CEO escalation');
                SourceValues.add('Others');
                SourceValues.add('NeSL');
                SourceValues.add('MSME Grievance Cell');
                SourceValues.add('Social Media'); 
                SourceValues.add('Consumer Forum');  
                SourceValues.add('Bank');
                SourceValues.add(String.ValueOf(Label.CRM_Source_CIC));
                SourceValues.add('Anchor'); // Added by Sadanand 22-12-2023
                MapOfDependentPicklsit.put('Inbound',SourceValues);
                MapOfDependentPicklsit.put('Email',SourceValues);
                MapOfDependentPicklsit.put('Social Media',SourceValues);
                MapOfDependentPicklsit.put('Website',SourceValues);
                MapOfDependentPicklsit.put(String.ValueOf(Label.CRM_Origin_HO_WalkIn),SourceValues);
                MapOfDependentPicklsit.put('Letter',SourceValues);
                MapOfDependentPicklsit.put('Outbound',SourceValues);
                MapOfDependentPicklsit.put('Ingram Portal',SourceValues);
                MapOfDependentPicklsit.put('Nesl Portal',SourceValues);
                MapOfDependentPicklsit.put('Monkey Survey Portal',SourceValues);
                MapOfDependentPicklsit.put('Customer Portal',SourceValues);     // Added by Sadanand LCPS-442
                MapOfDependentPicklsit.put('CMS Portal',SourceValues);
                MapOfDependentPicklsit.put('IVR',SourceValues);
                MapOfDependentPicklsit.put(String.ValueOf(Label.CRM_Origin_Portal),SourceValues);// Added by pavan LCPS-1021
            }  
        }
        System.debug('Values : '+MapOfDependentPicklsit);
        return JSON.serialize(MapOfDependentPicklsit);
    }
    
}
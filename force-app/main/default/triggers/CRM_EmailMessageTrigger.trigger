/* 
Author : Birlasoft(Manjeet)  
Created On :08/02/2023
JIRA US : EC20-177 & EC20-205
Purpose : To handle senerios on Email Message
Dependent Test Class : 
*/
trigger CRM_EmailMessageTrigger on EmailMessage (before insert,after insert, before delete) {
    // Call the trigger dispatcher and pass it an instance of the CRM_Departmental_Task_TriggerHandler and Trigger.opperationType
      //Commented by Sadanand for LCPS-309
    // if(trigger.isbefore && trigger.isdelete){
       
       //Commented by Sadanand for LCPS-259
        /* for(EmailMessage em: newEmailMessageList){
                em.addError(System.Label.CRM_CaseErrorMsg);
            } */
        //Added by Sadanand for LCPS-259
        //Commented by Sadanand for LCPS-309
       // CRM_EmailMessage_TriggerHandler.emailMessageDeleteAllow(trigger.old);
        
  //  }
  //  else{  
    TriggerDispatcher.Run(new CRM_EmailMessage_TriggerHandler(), Trigger.operationType);
  //  }
    
}
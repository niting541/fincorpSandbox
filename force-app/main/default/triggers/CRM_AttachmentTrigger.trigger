trigger CRM_AttachmentTrigger on Attachment (before delete) {
    if(Trigger.isBefore && Trigger.isDelete){
        CRM_AttachmentTriggerExecution.deletePreventionValidation(trigger.oldMap);
    } 
}
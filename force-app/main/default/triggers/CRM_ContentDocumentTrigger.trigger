trigger CRM_ContentDocumentTrigger on ContentDocument (before delete,before Insert, before Update, after Insert, after update){

    TriggerDispatcher.Run(new CRM_ContentDocumentTriggerHandler(), Trigger.operationType);
}
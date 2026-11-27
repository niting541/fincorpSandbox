trigger CRM_File_Update_On_Case_Trigger on ContentVersion (after insert) {
    TriggerDispatcher.Run(new CRM_File_Update_On_Case_Handler(), Trigger.operationType);
}
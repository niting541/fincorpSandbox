trigger CRM_DC_EmailMessageBeforeInsert on EmailMessage (before insert) { 
    for (EmailMessage emailMsg : Trigger.new) { 
        // Check if DataArchiva_Old_Id__c is not null for the current record 
        if (emailMsg.DataArchiva_Old_Id__c != null) { 
            // Set ReplyToEmailMessageId to null before insert for records where 
            emailMsg.ReplyToEmailMessageId = null; 
        } 
    } 
}
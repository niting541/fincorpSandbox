trigger CRM_EmailIntentTrigger on EmailMessage (after insert, after update) {

    Map<Id, EmailMessage> caseToEmail = new Map<Id, EmailMessage>();
    for (EmailMessage em : Trigger.new) {
        if (em.Incoming != true) continue;
        if (em.ParentId == null || !String.valueOf(em.ParentId).startsWith('500')) continue;
        caseToEmail.put(em.ParentId, em);
    }
    if (caseToEmail.isEmpty()) return;

    Map<Id, String> caseRecordType = new Map<Id, String>();
    for (Case c : [SELECT Id, RecordType.Name FROM Case WHERE Id IN :caseToEmail.keySet()]) {
        caseRecordType.put(c.Id, c.RecordType != null ? c.RecordType.Name : null);
    }

    Map<Id, String> caseIdToSegment = new Map<Id, String>();
    for (Id caseId : caseToEmail.keySet()) {
        EmailMessage em = caseToEmail.get(caseId);
        String fromAddr = (em.FromAddress != null) ? em.FromAddress.toLowerCase().trim() : '';
        String segment;

        if (fromAddr == 'degreecloud.rohit@herofincorp.biz') {
            segment = 'Corporate';
        } else if (fromAddr == 'sejwalgeetika92@gmail.com') {
            segment = 'Retail';
        } else {
     
            String rt = caseRecordType.get(caseId);
            segment = String.isNotBlank(rt) ? rt : 'Retail'; // last fallback Retail
        }

        caseIdToSegment.put(caseId, segment);
    }

    if (!caseIdToSegment.isEmpty()) {
        System.enqueueJob(new CRM_CaseIntentQueueable(caseIdToSegment));
    }
}
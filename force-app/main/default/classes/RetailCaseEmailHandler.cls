global class RetailCaseEmailHandler implements Messaging.InboundEmailHandler {

    // Set this to the INSURANCE routing address.
    private static final String BLOCKED_ADDRESS = 'sompradhan.work@2u8yt6xb23f99uqzavkzhulmtg6rdixyuuzdsagculu33tr6g8.c4-c75lmac.ind22s.case.sandbox.salesforce.com';

    global Messaging.InboundEmailResult handleInboundEmail(
        Messaging.InboundEmail email,
        Messaging.InboundEnvelope envelope
    ) {
        system.debug('inside handleInboundEmail Email:  ' + email + ' envelope: ' + envelope);
        Messaging.InboundEmailResult result = new Messaging.InboundEmailResult();
        String blocked = BLOCKED_ADDRESS.toLowerCase();

        if (containsBlocked(email.toAddresses, blocked) ||
            containsBlocked(email.ccAddresses, blocked)) {
            // Insurance present -> insurance service handles it.
            // Skip silently: success = TRUE so the customer is NOT bounced.
            result.success = true;
                system.debug('result: ' + result);
            return result;
        }

        try {
            Case newCase = new Case();
            newCase.Subject       = email.subject;
            newCase.Description   = email.plainTextBody;
            newCase.Origin        = 'Email';
            newCase.SuppliedEmail = email.fromAddress;
            // TODO for prod: record type, EmailMessage, attachments,
            // threading, assignment rules, contact matching.
            insert newCase;
            result.success = true;
        } catch (Exception e) {
            result.success = false; // genuine failure -> bounce is appropriate here
            result.message = 'Error creating case: ' + e.getMessage();
        }
        system.debug('result: ' + result);
        return result;
    }

    private Boolean containsBlocked(String[] addrs, String blocked) {
        if (addrs == null) return false;
        for (String a : addrs) {
            if (a != null && a.toLowerCase().contains(blocked)) return true;
        }
        return false;
    }
}
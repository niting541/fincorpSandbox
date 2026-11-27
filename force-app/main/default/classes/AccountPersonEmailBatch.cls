global class AccountPersonEmailBatch implements Database.Batchable<SObject> {

    global Database.QueryLocator start(Database.BatchableContext bc) {
        return Database.getQueryLocator([
            SELECT Id, Name, PersonEmail
            FROM Account
            WHERE PersonEmail != null
              AND PersonEmail = 'xiyoy82749@moondyal.com'
        ]);
    }

    global void execute(Database.BatchableContext bc, List<SObject> scope) {
        List<Account> accounts = (List<Account>)scope;
        if (accounts.isEmpty()) return;

        List<Messaging.SingleEmailMessage> emailsToSend = new List<Messaging.SingleEmailMessage>();

        for(Integer i=1; i<=11; i++){
            if (accounts[0].PersonEmail == null) continue;

            Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
            mail.setToAddresses(new String[] { accounts[0].PersonEmail });
            mail.setSubject('Test Email from Batch Apex');
            mail.setPlainTextBody(
                'Hi ' + accounts[0].Name +
                ',\n\nThis is a test email sent from a Batch Apex job.\n\nThanks!'
            );

            emailsToSend.add(mail);
        }
		System.debug('emailsToSend: '+emailsToSend.size());
        // send remaining (<10)
        if (!emailsToSend.isEmpty()) {
            sendChunk(emailsToSend);
        }
    }

    private void sendChunk(List<Messaging.SingleEmailMessage> chunk) {
        try {
            Messaging.SendEmailResult[] results = Messaging.sendEmail(chunk, false);

            for (Integer i = 0; i < results.size(); i++) {
                if (!results[i].isSuccess()) {
                    for (Messaging.SendEmailError err : results[i].getErrors()) {
                        System.debug('Email failed: ' + err.getStatusCode() + ' - ' + err.getMessage());
                    }
                }
                if(results[i].isSuccess()){
                    System.debug('Email Success');
                }
            }
        } catch (Exception ex) {
            System.debug('sendEmail exception => ' + ex.getMessage());
        } finally {
            chunk.clear();
        }
    }

    global void finish(Database.BatchableContext bc) {
        System.debug('✅ AccountPersonEmailBatch completed');
    }
}
public class EmailMessageHandler1s {
    @InvocableMethod(label='Process Combined TextBody' description='Processes the combined TextBody from EmailMessage records.')
    public static void processCombinedTextBody(List<String> combinedTextBodyList) {
        if (!combinedTextBodyList.isEmpty()) {
            String combinedTextBody = combinedTextBodyList[0];
            // Perform your logic here, e.g., log, update, or send the combined text.
            System.debug('Combined TextBody: ' + combinedTextBody);
        }
    }
}
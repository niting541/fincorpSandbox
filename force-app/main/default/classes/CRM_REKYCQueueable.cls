public class CRM_REKYCQueueable implements Queueable, Database.AllowsCallouts {

    // Wrapper to keep payload clean
    public class SmsPayload {
        public String phoneApi;
        public String templateId;
        public Id recordId;

        public SmsPayload(String phoneApi, String templateId, Id recordId){
            this.phoneApi   = phoneApi;
            this.templateId = templateId;
            this.recordId   = recordId;
        }
    }

    private List<SmsPayload> payloadList;

    public CRM_REKYCQueueable(List<SmsPayload> payloadList){
        this.payloadList = payloadList;
    }

    public void execute(QueueableContext context){
        if(payloadList == null || payloadList.isEmpty()){
            return;
        }

        for(SmsPayload payload : payloadList){
            try {
                // 🔹 Call YOUR managed package GLOBAL method
                // tdc_tsw.GlobalSMSSender.isSyncCall = true;
                // tdc_tsw.GlobalSMSSender.sendSmsWithPhoneAPiAndTemplateId(
                //     payload.phoneApi,
                //     payload.templateId,
                //     payload.recordId
                // );
                map<String,object> params = new map<String,object>();
                params.put('recordid',payload.recordId);
                params.put('templateid',payload.templateId);
                params.put('phoneapi',payload.phoneApi);
                tdc_tsw.GlobalSMSSender.sendSmsAndReturnHistory(params);
                tdc_tsw.GlobalSMSSender.insertSmsHistory(null);
 
 
            } catch (Exception ex) {
                // ❗ Never throw – log and continue
                System.debug(
                    'SMS failed for record ' + payload.recordId +
                    ' → ' + ex.getMessage()
                );

                // Optional: custom object / platform event logging
            }
        }
    }
}
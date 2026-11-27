public with sharing class CRM_InstrumentDetails_FlowWrapper {

       public class Request {
        @InvocableVariable(required=true)
        public String loanId;
    }

    public class Response {
        @InvocableVariable public String accountNumber;
        @InvocableVariable public String ifscCode;
        @InvocableVariable public String micrCode;
        @InvocableVariable public String accountName;
        @InvocableVariable public String bankCode;
        @InvocableVariable public String branchCode;
    }
    @InvocableMethod(label='Get Instrument Details for Flow')
    public static List<Response> getInstrumentDetails(List<Request> reqList) {

        List<Response> output = new List<Response>();

        for (Request req : reqList) {

            // Call your existing controller method
            CRM_Instrument_Detail__c inst =
                CRM_InstrumentDetailsController.InstrumentDetailsCallout(req.loanId);

            Response r = new Response();

            // Map fields (ensure API names match your object)
            r.accountNumber = inst.CRM_CustomerAcNo__c;
            r.ifscCode      = inst.CRM_Ifsc_Code__c;
            r.micrCode      = inst.CRM_MICR__c;     // <-- use correct API name
            r.accountName   = inst.CRM_Account_Holder_Name__c;
            r.bankCode      = inst.CRM_Bank__c;
            r.branchCode    = inst.CRM_Bank_Branch__c;

            output.add(r);
        }

        return output;
    }
}
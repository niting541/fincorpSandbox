public without sharing class CRM_PennyDrop
{

    @InvocableMethod(label='Penny Drop Validation')
    public static List<PennyDropResult> validateAccount(List<PennyDropInputVariablesFromFlow> inputList) {
	
        CRM_WebService__mdt JsonDynamic = CRM_Utility.getWebServiceDetails(CRM_Constants.VAR_PENNYDROP);
            System.debug('JsonDynamic==='+ JsonDynamic);
        List<PennyDropResult> resultList = new List<PennyDropResult>();
		List<CRM_Integration_Log__c> intLogList = new List<CRM_Integration_Log__c>();

        for (PennyDropInputVariablesFromFlow input : inputList) {
            PennyDropResult result = new PennyDropResult();

            try {
                // 1. Prepare the request object
                Map<String, String> apiParameters = new Map<String, String>{
                'initiatedWith'  => CRM_Constants.VAR_INITIATED_WITH,
                'consent'        => CRM_Constants.VAR_CONSENT,
                'productId'      => CRM_Constants.VAR_PRODUCT_ID,
                'checkNach'      => CRM_Constants.VAR_CHECKNACH,
                'accountNumber'  => input.accountNumber,
                'accountName'    => input.accountName,
                'ifsc'           => input.ifsc,
                'micr'           => input.micr,
                'applicationId'  => input.applicationId
            };
HttpResponse response = CRM_CalloutUtil.getPennyDropResponse(JsonDynamic,apiParameters);
              System.debug('response==='+ response);
                
                if (response.getStatusCode() >= Integer.valueOf(CRM_Constants.VAR_200) && response.getStatusCode() <= Integer.valueOf(CRM_Constants.VAR_204)) {
                    PennyDropResponse resp =
                        (PennyDropResponse) JSON.deserialize(response.getBody(), PennyDropResponse.class);

                    result.isVerified = resp.isVerified;
                    System.debug('result isVerified==='+ result.isVerified);
                    result.responseMessage = resp.responseDescription;
                } else {
                    result.isVerified = false;
                    result.responseMessage = 'API Error ' + response.getStatusCode();
                }

            } catch (Exception ex) {
                result.isVerified = false;
                result.responseMessage = 'Exception: ' + ex.getMessage();
 Map<String, Object> fieldsToInsertIntLog = new Map<String, Object>{
                        CRM_Constants.VAR_CRM_FLOW_NAME   => System.Label.CRM_Penny_Drop,
                            CRM_Constants.VAR_CRM_DESCRITPION   => ex.getMessage()
                            //CRM_Constants.VAR_ApplicationId_Text => input.applicationId
                            };
                               /* if (String.isNotBlank(input.applicationId)) {
                                    fieldsToInsertIntLog.put(CRM_Constants.VAR_ApplicationId_Text,input.applicationId);
                                }*/
                    CRM_CalloutUtil.logIntegrationError(fieldsToInsertIntLog);
       
            }

            resultList.add(result);
        }

        return resultList;
    }

    // ------------------ FLOW INPUT WRAPPER ------------------
    public class PennyDropInputVariablesFromFlow {
        @InvocableVariable(label='Account Number')
        public String accountNumber;

        @InvocableVariable(label='Account Name')
        public String accountName;

        @InvocableVariable(label='IFSC')
        public String ifsc;

        @InvocableVariable(label='MICR')
        public String micr;

        @InvocableVariable(label='Application Id')
        public String applicationId;
    }

    // ------------------ FLOW OUTPUT WRAPPER ------------------
    public class PennyDropResult {
        @InvocableVariable(label='Is Verified')
        public Boolean isVerified;

        @InvocableVariable(label='Response Message')
        public String responseMessage;
    }

    // ------------------ REQUEST WRAPPER ------------------
    public class PennyDropRequest {
        public String initiatedWith;
        public String consent;
        public String productId;
        public String checkNach;
        public String accountNumber;
        public String accountName;
        public String ifsc;
        public String micr;
        public String applicationId;
    }

    // ------------------ RESPONSE WRAPPER ------------------
    public class PennyDropResponse {
        public String responseCode;
        public String accountName;
        public String dateTimeGmt;
        public String traceNumber;
        public String requestReferenceNumber;
        public String responseDescription;
        public String fpercentage;
        public String karzaNameMatchScore;
        public String receivedWith;
        public Boolean verified;
        public Boolean isVerified;
    }
  
}
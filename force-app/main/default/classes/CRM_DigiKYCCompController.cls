public class CRM_DigiKYCCompController {
    
    @InvocableMethod(label='Start KYC Process')
    public static List<ResultWrapper> digiKYCMethod(List<KycRequest> requests) {
        List<ResultWrapper> results = new List<ResultWrapper>();
        try {
            for (KycRequest request : requests) {
                KycRequest kycRequest = new KycRequest();
                kycRequest.mobile = String.isNotBlank(request.mobile) ? request.mobile : 'NA';
                kycRequest.name = request.name;
                kycRequest.applicationId = request.applicationId; 
                kycRequest.workflowId = request.workflowId;
                kycRequest.transactionId = request.transactionId;
                kycRequest.MobileOTPRequired = request.MobileOTPRequired;
                // Added by Sadanand LCPS-835
                String selfieURL = CRM_CalloutUtil.getDigiKYCSignedURL(request.recordId);
                selfieURL = String.isNotBlank(selfieURL) ? selfieURL : '';
                system.debug('selfieURL--->'+selfieURL);
                if (String.isNotBlank(selfieURL)) {
                    selfieURL = selfieURL.replace(' ', '%20');
                }
                
                kycRequest.SelfiePresent = CRM_Constants.VAR_DIGIKYC_NO;
                kycRequest.Selfiebase64format = CRM_Constants.VAR_NA;
                if(String.isNotBlank(selfieURL)){
                    kycRequest.Selfiebase64format = selfieURL;
                    kycRequest.SelfiePresent = CRM_Constants.VAR_DIGIKYC_yes;
                }
                // Ended by Sadanand LCPS-835
                Map<String, Object> result = CRM_CalloutUtil.startKycProcess(kycRequest);
                System.debug('results===='+result);
                if (result != null && result.containsKey(CRM_Constants.VAR_Status) &&  result.get(CRM_Constants.VAR_Status) == CRM_Constants.VAR_SUCCESS) {
                    String bodyString = (String) result.get(CRM_Constants.VAR_body);
                    Map<String, Object> bodyMap = (Map<String, Object>) JSON.deserializeUntyped(bodyString);
                    if (bodyMap.containsKey(CRM_Constants.VAR_Status) && (String) bodyMap.get(CRM_Constants.VAR_Status) == CRM_Constants.VAR_FAILURE && bodyMap.containsKey(CRM_Constants.VAR_ERROR)) {
                        Map<String, Object> errorMap = (Map<String, Object>) bodyMap.get(CRM_Constants.VAR_ERROR);
                        if (errorMap.containsKey(CRM_Constants.VAR_ErrorMessage)) {
                            results.add(new ResultWrapper(CRM_Constants.VAR_ERROR, String.valueOf(errorMap.get(CRM_Constants.VAR_ErrorMessage)), '', ''));
                        }
                    } else if (bodyMap.containsKey(CRM_Constants.VAR_Status) && (String) bodyMap.get(CRM_Constants.VAR_Status) == CRM_Constants.VAR_SUCCESS && bodyMap.containsKey(CRM_Constants.VAR_Result)) {
                        results.add(new ResultWrapper(CRM_Constants.VAR_SUCCESS, System.Label.CRM_DIGI_KYC_Success_Message_Label, String.Valueof(bodyMap.get(CRM_Constants.VAR_Result)), selfieURL));
                    }
                } else {
                    results.add(new ResultWrapper(CRM_Constants.VAR_ERROR, String.valueOf(result.get(System.Label.CRM_Message)), '', ''));
                }
            }
        } catch (Exception ex) {
            results.add(new ResultWrapper(CRM_Constants.VAR_ERROR, ex.getMessage(), '', ''));
        }
        System.debug('final wrapper results===='+results);
        return results;
    }
    
    public class KycRequest {
        @InvocableVariable(label = 'Mobile')
        public String mobile;
        @InvocableVariable(label = 'Name')
        public String name;
        @InvocableVariable(label = 'Application ID')
        public String applicationId;
        @InvocableVariable(label = 'Workflow ID')
        public String workflowId;
        @InvocableVariable(label = 'Transaction ID')
        public String transactionId;
        @InvocableVariable(label = 'Record ID')
        public String recordId;
        @InvocableVariable(label = 'Mobile OTP Required')
        public String MobileOTPRequired;
        @InvocableVariable(label = 'Selfie Present')
        public String SelfiePresent;
        @InvocableVariable(label = 'Selfie URL format')
        public String Selfiebase64format;
    }
    
    public class ResultWrapper {
        @InvocableVariable(label = 'Status')
        public String status;
        @InvocableVariable(label = 'Message')
        public String message;
        @InvocableVariable(label = 'Kyc Url')
        public String kycUrl;
        @InvocableVariable(label = 'KYC Selfie URL')
        public String kycSelfieUrl;
        
        public ResultWrapper(String status, String message, String kycUrl,String kycSelfieUrl) {
            this.status = status;
            this.message = message;
            this.kycUrl = kycUrl;
            this.kycSelfieUrl = kycSelfieUrl;
        }
    }
}
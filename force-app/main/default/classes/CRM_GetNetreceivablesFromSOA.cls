public without sharing class CRM_GetNetreceivablesFromSOA {
/*
 *     @AuraEnabled
    public static FCSResult getNetReceivable(String agreementId,String loanNumber,String customerName,String closureDate)
         {
        FCSResult result = new FCSResult();

        try {
           
            CRM_WebService__mdt JsonDynamic = CRM_Utility.getWebServiceDetails(CRM_Constants.CRM_SOAFORPENNYDROP); 
            System.debug('FCS JsonDynamic === ' + JsonDynamic);

          
            Map<String, Object> apiParameters = new Map<String, Object>{
                'requestId'     => 'fcs_',
                'sourceId'      => 'SFDC',
                'agreementId'   => agreementId,
                'customerName'  => customerName,
                'closureDate'   => closureDate,
                'loanNumber'    => loanNumber,
                'reportFlag'    => 'FCS',
                'viewFlag'      => 'V'
            };
HttpResponse response = CRM_CalloutUtil.getNetReceivalesFromSOAResponse(JsonDynamic,apiParameters);
           
            if (response.getStatusCode() >= Integer.valueOf(CRM_Constants.VAR_200) && response.getStatusCode() <= Integer.valueOf(CRM_Constants.VAR_204)) {
                    ) {
                CRM_FCResponseWrapper responseObj =  (CRM_FCResponseWrapper) JSON.deserialize(res.getBody(), CRM_FCResponseWrapper.class);
                    

                if (responseObj != null && responseObj.response != null) {
                    result.success = true;
                    result.netReceivable = responseObj.response.netReceivable;
                    result.message = 'Success';
                } else {
                    result.success = false;
                    result.message = 'Invalid response structure';
                }
            } else {
                result.success = false;
                result.message = 'HTTP Error: ' + res.getStatusCode();
            }

        } catch (Exception e) {
            result.success = false;
            result.message = 'Exception: ' + e.getMessage();
            System.debug('FCS Exception === ' + e);
        }

        return result;
    }
 */
}
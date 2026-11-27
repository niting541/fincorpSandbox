/*
Class Name    		:	CRM_GenAIController  
Created By    		:	Khuldeep P
Creation date 		:	26/02/2025
Description   		:   This controller class is used to get values from flow and set request paramters values for API CallOut 
                        when the new emailMessage record is inserted into CRM.
*/
public class CRM_GenAIController {

     @InvocableMethod(label='Start GenAI Process')
    public static List<ResultWrapper> genAIMethod(List<genAIRequest> requests) { 
        List<ResultWrapper> results = new List<ResultWrapper>();
        try {
            List<genAIRequest> genAIRequestList = new List<genAIRequest>();
            for (genAIRequest request : requests) {
                genAIRequest genAIRequest = new genAIRequest();
                genAIRequest.caseNumber = request.caseNumber;
                genAIRequest.fromAddresss = request.fromAddresss;
                genAIRequest.to = request.to;
                genAIRequest.cc = request.cc;
                genAIRequest.subject = request.subject;
                genAIRequest.body = request.body;
                genAIRequest.hasAttachments = request.hasAttachments;
                genAIRequest.caseSourceEmail = request.caseSourceEmail;
                genAIRequest.caseId = request.caseId;
                genAIRequest.queryDescription = request.queryDescription;
                genAIRequest.subQuerydescription = request.subQuerydescription;
                genAIRequestList.add(genAIRequest);
            }

            // One batch callout for all requests; loop below ensures results.size() == requests.size()
            Map<String, Object> result = CRM_CalloutUtil.startGenAIProcess(genAIRequestList);
            String responceBody = result != null ? (String) result.get(CRM_Constants.VAR_body) : '';
            Map<String, Object> bodyMap = (Map<String, Object>) JSON.deserializeUntyped(responceBody);
            Boolean isSuccess = bodyMap.containsKey(CRM_Constants.VAR_Status)
                && (String) bodyMap.get(CRM_Constants.VAR_Status) == CRM_Constants.VAR_SUCCESS;

            for (genAIRequest request : requests) {
                if (isSuccess) {
                    results.add(new ResultWrapper(CRM_Constants.VAR_SUCCESS, responceBody));
                } else {
                    results.add(new ResultWrapper(CRM_Constants.VAR_FAILURE, String.valueOf(result.get(System.Label.CRM_Message))));
                }
            }
        } catch (Exception ex) {
            for (genAIRequest request : requests) {
                results.add(new ResultWrapper(CRM_Constants.VAR_FAILURE, ex.getMessage()));
            }
        }
        return results;
    }
    
    
    public class genAIRequest {
        @InvocableVariable(label = 'Case Number')
        public String caseNumber;
        @InvocableVariable(label = 'From Address')
        public String fromAddresss;
        @InvocableVariable(label = 'To Address')
        public String to;
        @InvocableVariable(label = 'CC Address')
        public String cc;
        @InvocableVariable(label = 'Subject')
        public String subject;
        @InvocableVariable(label = 'Body')
        public String body;
        @InvocableVariable(label = 'Has Attachment')
        public String hasAttachments;
        @InvocableVariable(label = 'case Source Email')
        public String caseSourceEmail;
        @InvocableVariable(label = 'Case Id')
        public String caseId;
        @InvocableVariable(label = 'Query Description')
        public String queryDescription;
        @InvocableVariable(label = 'Sub Query Description')
        public String subQuerydescription;
    }
     public class ResultWrapper {
        @InvocableVariable(label = 'Status')
        public String status;
         @InvocableVariable(label = 'Message')
        public String message;

        public ResultWrapper(String status,String message) {
            this.status = status;
            this.message = message;
        }
    }

}
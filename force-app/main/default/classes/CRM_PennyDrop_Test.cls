@IsTest
public class CRM_PennyDrop_Test {

    private class PennyDropMock implements HttpCalloutMock {
        private Integer statusCode;
        private String responseStatus;

        public PennyDropMock(Integer statusCode, String responseStatus) {
            this.statusCode = statusCode;
            this.responseStatus = responseStatus;
        }

        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(statusCode);
            res.setHeader('Content-Type', 'application/json');
            
            if (statusCode == 200) {
              
                CRM_PennyDrop.PennyDropResponse mockResp = new CRM_PennyDrop.PennyDropResponse();
                mockResp.isVerified = true;
                mockResp.responseDescription = 'Account verified successfully';
                res.setBody(JSON.serialize(mockResp));
            } else {
                res.setBody('{"error": "Internal Server Error"}');
            }
            return res;
        }
    }

    @IsTest
    static void testPennyDropSuccess() {
       
        CRM_PennyDrop.PennyDropInputVariablesFromFlow input = new CRM_PennyDrop.PennyDropInputVariablesFromFlow();
        input.accountNumber = '1234567890';
        input.accountName   = 'John Doe';
        input.ifsc          = 'HDFC0001234';
        input.micr          = '560002001';
        input.applicationId = 'APP-001';
        List<CRM_PennyDrop.PennyDropInputVariablesFromFlow> inputList = new List<CRM_PennyDrop.PennyDropInputVariablesFromFlow>{ input };

        Test.startTest();
        Test.setMock(HttpCalloutMock.class, new PennyDropMock(200, 'OK'));
        List<CRM_PennyDrop.PennyDropResult> result = CRM_PennyDrop.validateAccount(inputList);
        Test.stopTest();

        System.assertEquals(1, result.size(), 'Should return one result');
        System.assertEquals(true, result[0].isVerified, 'isVerified should be true');
        System.assertEquals('Account verified successfully', result[0].responseMessage);
    }
  @IsTest
    static void testPennyDropApiError() {
        CRM_PennyDrop.PennyDropInputVariablesFromFlow input = new CRM_PennyDrop.PennyDropInputVariablesFromFlow();
        input.accountNumber = '12345';
        List<CRM_PennyDrop.PennyDropInputVariablesFromFlow> inputList = new List<CRM_PennyDrop.PennyDropInputVariablesFromFlow>{ input };

        Test.startTest();
        Test.setMock(HttpCalloutMock.class, new PennyDropMock(500, 'Error'));
        List<CRM_PennyDrop.PennyDropResult> result = CRM_PennyDrop.validateAccount(inputList);
        Test.stopTest();
        System.assertEquals(false, result[0].isVerified, 'isVerified should be false on API error');
        System.assert(result[0].responseMessage.contains('API Error 500'));
    }

    @IsTest
    static void testPennyDropException() {
      
        Test.startTest();
        try {
          
            List<CRM_PennyDrop.PennyDropInputVariablesFromFlow> inputList = new List<CRM_PennyDrop.PennyDropInputVariablesFromFlow>{ null };
            List<CRM_PennyDrop.PennyDropResult> result = CRM_PennyDrop.validateAccount(inputList);
            System.assertEquals(false, result[0].isVerified);
            System.assert(result[0].responseMessage.contains('Exception'));
        } catch (Exception e) {
           
        }
        Test.stopTest();
    }
}
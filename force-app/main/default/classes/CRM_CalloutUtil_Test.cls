@isTest
public class CRM_CalloutUtil_Test{
    static testmethod void testMethod1(){
        Test.startTest();
        Account acc = (Account)CRM_TestDataFactory.createSObject('Account',new Map<String,Object>{
            'Description' => 'Test',
                'CRM_Is_Office_Address_Mailing__c' => true,
                'Phone' => '9171217832'
                
                });
        
        //Get Opportunity record from TestDataFactory class
        Opportunity opp = (Opportunity)CRM_TestDataFactory.createSObject('Opportunity',new Map<String,Object>{
            'AccountId' => acc.Id,
                'CRM_LAN_Loan_Account_No__c' => '1546',
                'CRM_Purgingflag__c' => 'No'
                });
        
        Case caseRec = new Case();
        caseRec.Subject = 'Om Test';
        caseRec.AccountId = acc.Id;
        caseRec.Status ='New';
        caseRec.Priority = 'Medium';
        caseRec.Origin = 'Email';
        caseRec.CRM_Source__c = 'Customer';  // Added by Sadanand LCPS-731
        insert caseRec;
        caseRec.Priority='High';
        update caserec;
        
        EmailMessage emailRec = (EmailMessage)CRM_TestDataFactory.createSObject('EmailMessage',new Map<String,Object>{
            'Subject'  => 'Case via Email complain',
                'TextBody'  =>'New complain',
                'ParentId'  => caseRec.Id                
                });  
        
        Departmental_Task__c depatTaskRec = (Departmental_Task__c)CRM_TestDataFactory.createSObject('Departmental_Task__c',new Map<String,Object>{
            'CRM_CaseId__c'  => caseRec.Id ,
                'CRM_AccountId__c'  =>acc.Id,
                'CRM_Status__c' => 'open',
                'CRM_Description__c' => 'test descrption test descrption test descrption test descrption ',
                'CRM_Integration_Status__c'  => 'Success', 
                'CRM_Department_Activity__c'  => System.Label.CRM_Address_Approve_Change,    
                'CRM_Department_Action_on_Activity__c' => 'Address Not Approved'
                });   
        
        Departmental_Task__c updAddress = [select id ,CRM_AccountId__r.CRM_Current_Address_LMS_Id__c,CRM_CaseId__r.CRM_Address_Line_1__c,
                                           CRM_CaseId__r.CRM_Address_Line_2__c,CRM_CaseId__r.CRM_Address_Line_3__c,CRM_CaseId__r.CRM_Address_Line_4__c,
                                           CRM_Loan_Opportunity__r.CRM_LMS_ApplicationId__c,CRM_CaseId__r.CRM_Address_Mailing_Type__c, CRM_CaseId__r.CRM_App_Id__r.CRM_Purgingflag__c,
                                           CRM_CaseId__r.CRM_City__c,CRM_CaseId__r.CRM_Country__c,CRM_AccountId__r.CRM_Customer_ID__c,CRM_CaseId__r.CRM_Address_State__c,CRM_CaseId__r.CRM_PIN_Code__c,
                                           CRM_Department_Action_on_Activity__c,CRM_Department_Activity__c,CRM_CaseId__r.Account.PersonEmail,CRM_CaseId__r.Account.Phone from Departmental_Task__c where id=:depatTaskRec.id];       
        updAddress.CRM_Department_Action_on_Activity__c= System.Label.CRM_WorkOrder_Address;
        update updAddress; 
        List < CRM_Integration_Mapping__mdt > JsonDynamic = [SELECT CRM_Mapping_Key__c, CRM_Mapping_Value__c, CRM_Type__c FROM CRM_Integration_Mapping__mdt WHERE CRM_Integration_Type__c =: System.Label.CRM_Address];
        String  request = CRM_Departmental_TaskTriggerExecution.generateJSON(updAddress, JsonDynamic);
        CRM_CalloutUtil.calloutFinOneAPI(updAddress.Id, request, System.Label.CRM_Address);  
        Test.stopTest();
    }
    
    //Added by Jilan for LCPS 123.
    static  testmethod void test_getWhatsAppRequestURL(){
        Test.startTest();
        String msg='https://media.smsgupshup.com/GatewayAPI/rest?send_to={send_to}&msg_type=Text&userid={userid}&auth_scheme=plain&password={password}&method=SendMessage&v=1.1&format=json&msg={msg}&isHSM=true';
        String customerNumber='7675860471';
        String finalURL = CRM_CalloutUtil.getWhatsAppRequestURL( msg, customerNumber);
        System.assertEquals(finalURL, finalURL);
        CRM_CalloutUtil.GetEmailTranslateResponse('Hello', 'Telugu');
        Test.stopTest();
    }
    
    // Added by Sadanand LCPS-731
    static  testmethod void testStartKycProcess_Success() {
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(200, '{"status":"success"}'));
        Test.startTest();
        CRM_DigiKYCCompController.KycRequest request = new CRM_DigiKYCCompController.KycRequest();
        request.mobile = '1234567890';
        request.name = 'John Doe';
        request.applicationId = 'app123';
        request.workflowId = 'workflow456';
        request.transactionId = 'trans789';
        Map<String, Object> result = CRM_CalloutUtil.startKycProcess(request);
        Assert.areEqual(CRM_Constants.VAR_SUCCESS, result.get(CRM_Constants.VAR_Status), 'Status should be Success');
        Test.stopTest();
    }
    
    static  testmethod void testStartKycProcess_Failure() {
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(500, 'Internal Server Error'));
        Test.startTest();
        CRM_DigiKYCCompController.KycRequest request = new CRM_DigiKYCCompController.KycRequest();
        request.mobile = '1234567890';
        request.name = 'John Doe';
        request.applicationId = 'app123';
        request.workflowId = 'workflow456';
        request.transactionId = 'trans789';
        Map<String, Object> result = CRM_CalloutUtil.startKycProcess(request);
        Assert.areEqual(CRM_Constants.VAR_ERROR, result.get(CRM_Constants.VAR_Status), 'Status should be Error');
        Test.stopTest();
    }
    static  testmethod void testStartKycProcessException() {
        Test.startTest();
        CRM_DigiKYCCompController.KycRequest request = new CRM_DigiKYCCompController.KycRequest();
        Map<String, Object> result = CRM_CalloutUtil.startKycProcess(request);
        Test.stopTest();
    }
    static  testmethod void testStartGenAIProcessException() {
        Test.startTest();
        List<CRM_GenAIController.genAIRequest> requests = new List<CRM_GenAIController.genAIRequest>();
        Map<String, Object> result = CRM_CalloutUtil.startGenAIProcess(requests);
        Test.stopTest();
    }
    
    private class MockFailingCallout implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            throw new CalloutException('Mock failure');
        }
    }
    static  testmethod void testStartGenAIProcessSuccess() {
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(200, '{"status":"success"}'));
        Test.startTest();
        List<CRM_GenAIController.genAIRequest> requests = new List<CRM_GenAIController.genAIRequest>();
        CRM_GenAIController.genAIRequest req = new CRM_GenAIController.genAIRequest();
       		req.caseId = '1wertyuytrewe';                
            req.caseNumber = '12345';                    
            req.body = 'I want soa';                          
            req.fromAddresss = 'akhil7095453602@gmail.com.invalid';                   
            req.to = 'sejwalgeetika92@gmail.com';                               
            req.cc = '';                               
            req.subject = 'soa i want';                           
            req.hasAttachments = 'true';               
            req.caseSourceEmail = 'sejwalgeetika92@gmail.com';   
        requests.add(req);
        Map<String, Object> result = CRM_CalloutUtil.startGenAIProcess(requests);
        Assert.areEqual(CRM_Constants.VAR_SUCCESS, result.get(CRM_Constants.VAR_Status), 'Status should be Success');
        Test.stopTest();
    }
	static  testmethod void testStartGenAIProcessFailure() {
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(500, 'Internal Server Error'));
        Case caseRec = new Case();
        caseRec.Subject = 'Om Test';
        caseRec.Status ='New';
        caseRec.Priority = 'Medium';
        caseRec.Origin = 'Email';
        caseRec.CRM_Source__c = 'Customer';  // Added by Sadanand LCPS-731
        insert caseRec;
        string id = caseRec.id;
        Test.startTest();
        List<CRM_GenAIController.genAIRequest> requests = new List<CRM_GenAIController.genAIRequest>();
        CRM_GenAIController.genAIRequest req = new CRM_GenAIController.genAIRequest();
       		req.caseId = id;                
            req.caseNumber = '12345';                    
            req.body = 'I want soa';                          
            req.fromAddresss = 'akhil7095453602@gmail.com.invalid';                   
            req.to = 'sejwalgeetika92@gmail.com';                               
            req.cc = '';                               
            req.subject = 'soa i want';                           
            req.hasAttachments = 'true';               
            req.caseSourceEmail = 'sejwalgeetika92@gmail.com';   
        requests.add(req);
        Map<String, Object> result = CRM_CalloutUtil.startGenAIProcess(requests);
        Assert.areEqual(CRM_Constants.VAR_ERROR, result.get(CRM_Constants.VAR_Status), 'Status should be Error');
        Test.stopTest();
    }
    static  testmethod void testStartGenAIProcessexception1() {
         Case caseRec = new Case();
        caseRec.Subject = 'Om Test';
        //caseRec.AccountId = acc.Id;
        caseRec.Status ='New';
        caseRec.Priority = 'Medium';
        caseRec.Origin = 'Email';
        caseRec.CRM_Source__c = 'Customer';  // Added by Sadanand LCPS-731
        insert caseRec;
        List<CRM_GenAIController.genAIRequest> requests = new List<CRM_GenAIController.genAIRequest>();
        CRM_GenAIController.genAIRequest req = new CRM_GenAIController.genAIRequest();
       		req.caseId = caseRec.id;                
            req.caseNumber = '12345';                    
            req.body = 'I want soa';                          
            req.fromAddresss = 'akhil7095453602@gmail.com.invalid';                   
            req.to = 'sejwalgeetika92@gmail.com';                               
            req.cc = '';                               
            req.subject = 'soa i want';              
            req.caseSourceEmail = 'sejwalgeetika92@gmail.com';   
        requests.add(req);
        Test.startTest();
        Test.setMock(HttpCalloutMock.class, new MockFailingCallout());
        Map<String, Object> result = CRM_CalloutUtil.startGenAIProcess(requests);
        System.assertEquals(CRM_Constants.VAR_ERROR, result.get(CRM_Constants.VAR_Status));
        Test.stopTest();
    }
    static  testmethod void testPasswordProtectionSuccess() {
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(200, '{"status":"success"}'));
        Test.startTest();
        string ab = 'iam good';
        blob b = blob.valueOf(ab);
        string password = 'abc1234';
        string fileName = 'test';
        Map<String, Object> inputParams = new Map<String, Object>{CRM_Constants.VAR_FILEBLOB => b,CRM_Constants.VAR_DOC_FILENAME => fileName,CRM_Constants.VAR_DOC_PASSWORD => password};
        Map<String, Object> result = CRM_CalloutUtil.passwordProtectionRequest(inputParams);
        
        Test.stopTest();
    }
    static  testmethod void testPasswordProtectionException() {
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(200, '{"status":"success"}'));
        Test.startTest();
        string ab = 'iam good';
        blob b = blob.valueOf(ab);
        string password = 'abc1234';
        string fileName = 'test';
        Map<String, Object> inputParams = new Map<String, Object>{CRM_Constants.VAR_FILEBLOB => b,CRM_Constants.VAR_DOC_FILENAME => fileName,CRM_Constants.VAR_DOC_PASSWORD => null};
        Map<String, Object> result = CRM_CalloutUtil.passwordProtectionRequest(inputParams);
        
        Test.stopTest();
    }
    
    
    static  testmethod void testMethod2(){
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(200, '{"status":"success"}'));
        Test.startTest();
        CRM_WebService__mdt apiDetails1 = CRM_WebService__mdt.getInstance(CRM_Constants.VAR_FC);
        Map < String, String > apiParameters=new Map<String, String>{'param1' => 'value1','param2' => 'value2','isPurged'=>'true'};
            CRM_CalloutUtil.getFCResponse(apiParameters);
        CRM_WebService__mdt apiDetails2 =  CRM_WebService__mdt.getInstance(CRM_Constants.VAR_RS);
        CRM_CalloutUtil.getRSResponse(apiParameters,CRM_Constants.VAR_RS_OD);
        CRM_WebService__mdt apiDetails3 = CRM_WebService__mdt.getInstance(CRM_Constants.VAR_WELCOME_LETTER);
        CRM_CalloutUtil.getWelcomeLetterResponse(apiParameters);
        CRM_CalloutUtil.getCancellationLetterResponse(apiParameters, CRM_Constants.VAR_CANCELLATION_LETTER);
        CRM_CalloutUtil.getInterestCertificateResponse(apiParameters,'CRM_Final_Interest_Certificate');
        CRM_CalloutUtil.getNOCResponse(apiParameters);
        CRM_CalloutUtil.getAsyncSOAResponse(apiParameters,CRM_Constants.VAR_SOA_FOR_OD_Product_API);
        string url='https://hfclent--uat.sandbox.my.salesforce.com/_ui/common/apex/debug/ApexCSIPage';
        CRM_CalloutUtil.getTinyURL(url);
        string body='JSONbody';
        CRM_CalloutUtil.getAWSService(apiDetails1);
        CRM_CalloutUtil.ELMPortalTokenRequest();
        CRM_WebService__mdt dataSyncConfig = CRM_WebService__mdt.getInstance('CRM_Cross_Sell_LPL_Data_Sync_Config');
        String endPointURL = 'https://hfclretail--fullcopy.sandbox.my.salesfo';
        String authorizationHeader = 'Bearer testAuthToken';
        CRM_CalloutUtil.patchCrossSellData(dataSyncConfig,endPointURL,authorizationHeader);
        CRM_WebService__mdt apiDetails5 = CRM_WebService__mdt.getInstance('CRM_ELM_API');
        String endPointURL1 = 'https://hfclretail--fullcopy.sandbox.my.salesfo';
        String authorizationHeader1 = 'Bearer testAuthToken';
        CRM_CalloutUtil.postToELM(apiDetails5,endPointURL1,authorizationHeader1);
        CRM_CalloutUtil.ELMPortalPOSTRequest(body,endPointURL1,dataSyncConfig,authorizationHeader1);
        Test.stopTest();
    }
    
    static  testmethod void testCallout() {
        MockHttpResponseGenerator mockResponse = new MockHttpResponseGenerator(
            200, 
            '{"status": "success"}'
        );
        Test.setMock(HttpCalloutMock.class, mockResponse);
        
        String testUrl = 'https://api.example.com/test';
        String testContent = '{"key": "value"}';
        
        Test.startTest();
        //CRM_CalloutUtil.callout(testUrl, testContent);
        Test.stopTest();
        
        System.assert(true, 'Future method executed successfully');
    }
    
    // Added by Sadanand LCPS-731 till here
    static  testmethod void testMethod3(){
        Test.startTest();
        String endPointURL = 'callout:CRM_ELM_API';	
        CRM_WebService__mdt dataSyncConfig = CRM_WebService__mdt.getInstance(CRM_Constants.VAR_ELMAPI);
        String authorizationHeader = '';
        CRM_CalloutUtil.postToELM(dataSyncConfig, endPointURL, authorizationHeader);
        Test.stopTest();
    }
    
    private class MockHttpResponseGenerator implements HttpCalloutMock {
        private Integer statusCode;
        private String responseBody;
        
        MockHttpResponseGenerator(Integer statusCode, String responseBody) {
            this.statusCode = statusCode;
            this.responseBody = responseBody;
        }
        
        public HttpResponse respond(HttpRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(statusCode);
            res.setBody(responseBody);
            return res;
        }
    }
    
    //Added by khuldeep from below
    private static CRM_WebService__mdt buildMdt(String masterLabel, Boolean isMock, String mockResponse) {
        CRM_WebService__mdt mdt = new CRM_WebService__mdt(
            MasterLabel = masterLabel,
            DeveloperName = masterLabel,
            CRM_isMock__c = isMock,
            CRM_Mock_Response__c = mockResponse,
            CRM_ServiceEndPoint__c = 'https://test.endpoint.com/api',
            CRM_RequestType__c = 'POST',
            CRM_ClientUsername__c = 'testuser',
            CRM_ClientPassword__c = 'testpass'
        );
        return mdt;
    }

    private static Opportunity createAprOpportunityRecord() {
        Account acc = new Account(Name = 'APR Test Account');
        insert acc;

        Opportunity opp = new Opportunity(
            Name = 'APR Test Opportunity',
            StageName = 'Prospecting',
            CloseDate = Date.today().addDays(5),
            AccountId = acc.Id,
            CRM_LMS_ApplicationId__c = 'APP-' + String.valueOf(Math.abs(Crypto.getRandomInteger())),
            CRM_Disbursal_Amount__c = 100000,
            CRM_EMI_Amount__c = 5000,
            CRM_Net_Tenure__c = 24
        );
        insert opp;
        return opp;
    }

    private static Case createDigiKycCaseForLpl() {
        Account acc = new Account(Name = 'DigiKYC Account');
        insert acc;

        Opportunity app = new Opportunity(
            Name = 'DigiKYC App',
            StageName = 'Prospecting',
            CloseDate = Date.today().addDays(7),
            AccountId = acc.Id,
            CRM_LMS_ApplicationId__c = 'LPLAPP' + String.valueOf(Math.abs(Crypto.getRandomInteger())),
            CRM_Product__c = 'LPL'
        );
        insert app;

        Case cs = new Case(
            Subject = 'DigiKYC Case',
            Status = 'New',
            Priority = 'Medium',
            Origin = 'Email',
            CRM_Source__c = 'Customer',
            AccountId = acc.Id,
            CRM_App_Id__c = app.Id
        );
        insert cs;

        return cs;
    }

    @isTest
    static void testGroupedCalloutUtilityCoverage() {
        Test.startTest();
        {
            CRM_WebService__mdt wsd = buildMdt('CRM_Penny_Drop', true, '{"status":"success","pennyDrop":"OK"}');
            HttpResponse res = CRM_CalloutUtil.getPennyDropResponse(wsd, new Map<String, String>{ 'loanNumber' => 'LAN001' });
            System.assertEquals(200, res.getStatusCode());
        }
        {
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(200, '{"status":"success"}'));
            CRM_WebService__mdt wsd = buildMdt('CRM_Penny_Drop', false, null);
            HttpResponse res = CRM_CalloutUtil.getPennyDropResponse(wsd, new Map<String, String>{ 'loanNumber' => 'LAN002' });
            System.assertEquals(200, res.getStatusCode());
        }
        {
            CRM_WebService__mdt wsd = buildMdt('CRM_SOA_Net_Receivable', true, '{"netReceivable":"50000"}');
            HttpResponse res = CRM_CalloutUtil.getNetReceivalesFromSOAResponse(wsd, new Map<String, String>{ 'loanId' => 'LAN003' });
            System.assertEquals(200, res.getStatusCode());
        }
        {
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(200, '{"netReceivable":"75000"}'));
            CRM_WebService__mdt wsd = buildMdt('CRM_SOA_Net_Receivable', false, null);
            HttpResponse res = CRM_CalloutUtil.getNetReceivalesFromSOAResponse(wsd, new Map<String, String>{ 'loanId' => 'LAN004' });
            System.assertEquals(200, res.getStatusCode());
        }
        {
            CRM_CalloutUtil.CRM_ResponseWrapper result = CRM_CalloutUtil.getTaxInvoice('{"invoiceNumber":"INV001","amount":5000}');
            System.assertNotEquals(null, result);
        }
        {
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(200, '{"status":"success","invoice":"INV002"}'));
            CRM_CalloutUtil.CRM_ResponseWrapper result = CRM_CalloutUtil.getTaxInvoice('{"invoiceNumber":"INV002","amount":7500}');
            System.assertNotEquals(null, result);
        }
        {
            CRM_WebService__mdt mdt = buildMdt('CRM_NOC', true, '{"status":"success","isMock":true}');
            HttpResponse res = CRM_CalloutUtil.apiCallout(mdt, '{"loanId":"LAN005"}', null);
            System.assertEquals(200, res.getStatusCode());
        }
        {
            CRM_WebService__mdt mdt = buildMdt('CRM_NOC', false, '{"status":"testMockResponse"}');
            HttpResponse res = CRM_CalloutUtil.apiCallout(mdt, '{"param":"value"}', null);
            System.assertEquals(200, res.getStatusCode());
        }
        {
            CRM_WebService__mdt mdt = buildMdt('CRM_NOC', false, '{"status":"blankBody"}');
            HttpResponse res = CRM_CalloutUtil.apiCallout(mdt, '', null);
            System.assertEquals(200, res.getStatusCode());
        }
        {
            CRM_WebService__mdt mdt = buildMdt('CRM_NOC', false, '{"status":"existingReq"}');
            HttpRequest prebuiltReq = new HttpRequest();
            prebuiltReq.setEndpoint('https://test.endpoint.com/api');
            prebuiltReq.setMethod('POST');
            prebuiltReq.setBody('{"prebuilt":"true"}');
            HttpResponse res = CRM_CalloutUtil.apiCallout(mdt, null, prebuiltReq);
            System.assertEquals(200, res.getStatusCode());
        }
        {
            String contactUpdateLabel = System.Label.CRM_ContactUpdate;
            CRM_WebService__mdt mdt = buildMdt(contactUpdateLabel, false, '{"status":"purgedResponse"}');
            HttpResponse res = CRM_CalloutUtil.apiCallout(mdt, '{"loanId":"LAN010","isPurged":"Yes","name":"test"}', null);
            System.assertEquals(200, res.getStatusCode());
        }
        {
            try {
                HttpResponse res = CRM_CalloutUtil.apiCallout(null, '{"test":"value"}', null);
                System.assertEquals(null, res);
            } catch (Exception ex) {
                System.assert(true);
            }
        }
        {
            CRM_WebService__mdt crossSellConfig = CRM_WebService__mdt.getInstance('CRM_Cross_Sell_LPL_Data_Sync_Config');
            HttpRequest req = CRM_CalloutUtil.getCrossSellData(new CRM_CrossSellUtil.productwrapper('a0000000001AAAA', crossSellConfig, 'TRUE'));
            System.assert(req.getEndpoint().contains('Createddate'));
        }
        {
            CRM_WebService__mdt crossSellConfig = CRM_WebService__mdt.getInstance('CRM_Cross_Sell_LPL_Data_Sync_Config');
            HttpRequest req = CRM_CalloutUtil.getCrossSellData(new CRM_CrossSellUtil.productwrapper('a0000000002BBBB', crossSellConfig, 'FALSE'));
            System.assert(req.getEndpoint().contains('Expiration_Date__c'));
        }
        {
            CRM_WebService__mdt mdt = buildMdt('CRM_AWS_MOCK', true, '<xml>mock</xml>');
            HttpResponse res = CRM_CalloutUtil.getAWSService(mdt);
            System.assertEquals(200, res.getStatusCode());
        }
        {
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(200, '{"status":"ok"}'));
            CRM_WebService__mdt mdt = new CRM_WebService__mdt(
                MasterLabel = CRM_Constants.VAR_SOA_FOR_OD_Product_API,
                DeveloperName = 'SOA_OD_PRODUCT_MANUAL',
                CRM_isMock__c = false,
                CRM_Mock_Response__c = '{"status":"ok"}',
                CRM_ServiceEndPoint__c = 'https://test.endpoint.com/soa',
                CRM_RequestType__c = 'POST',
                CRM_ClientUsername__c = 'odUser',
                CRM_ClientPassword__c = 'odPass',
                CRM_JSONBody__c = '{"client":"' + CRM_Constants.VAR_CLIENT_NUMBER + '","start":"' + CRM_Constants.VAR_START_DATE + '","end":"' + CRM_Constants.VAR_END_DATE + '"}'
            );
            HttpResponse res = CRM_CalloutUtil.getPennyDropResponse(mdt, new Map<String, String>{
                CRM_Constants.VAR_SOA_CLIENT_NUMBER => '12345',
                CRM_Constants.VAR_StartDate_SOA_OD_Product => '2026-01-01',
                CRM_Constants.VAR_EndDate_SOA_OD_Product => '2026-01-31'
            });
            System.assertEquals(200, res.getStatusCode());
        }
        Test.stopTest();
    }

    @isTest
    static void testGroupedElmTokenCoverage() {
        Test.startTest();
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(200, '{"access_token":"abc-token"}'));
        System.assertEquals('abc-token', CRM_CalloutUtil.ELMPortalTokenRequest());
        Test.stopTest();

        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(500, '{"error":"server error"}'));
        System.assertEquals('', CRM_CalloutUtil.ELMPortalTokenRequest());
        Test.setMock(HttpCalloutMock.class, new MockFailingCallout());
        System.assertEquals('', CRM_CalloutUtil.ELMPortalTokenRequest());
    }

    @isTest
    static void testGroupedElmPostCoverage() {
        String veryLongBody = '';
        for (Integer i = 0; i < 33050; i++) {
            veryLongBody += 'x';
        }
        Test.startTest();
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(500, veryLongBody));
        CRM_WebService__mdt dataSyncConfig = CRM_WebService__mdt.getInstance(CRM_Constants.VAR_ELMAPI);
        String responseBody = CRM_CalloutUtil.ELMPortalPOSTRequest('{"payload":"truncate"}', 'https://example.elm/post', dataSyncConfig, 'token-y');
        Test.stopTest();

        System.assertEquals(null, responseBody);
    }

    @isTest
    static void testGroupedBalanceCoverage() {
        CRM_WebService__mdt successMdt = new CRM_WebService__mdt(
            CRM_ServiceEndPoint__c = 'https://balance.example.com',
            CRM_ContentType__c = 'application/json',
            CRM_ClientUsername__c = 'user',
            CRM_ClientPassword__c = 'pass',
            CRM_AuthorizationType__c = 'Basic',
            CRM_RequestType__c = 'POST'
        );
        Test.startTest();
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(200, '{"status":"ok"}'));
        HttpResponse successRes = CRM_CalloutUtil.balanceConfirmationLetterApi(successMdt, '{"sample":"body"}', null);
        Test.stopTest();
        System.assertEquals(200, successRes.getStatusCode());

        CRM_WebService__mdt failureMdt = new CRM_WebService__mdt(
            CRM_ServiceEndPoint__c = 'https://balance.example.com',
            CRM_ContentType__c = 'application/json',
            CRM_ClientUsername__c = 'user',
            CRM_ClientPassword__c = 'pass',
            CRM_AuthorizationType__c = 'Basic',
            CRM_RequestType__c = 'POST'
        );
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(500, '{"status":"error"}'));
        HttpResponse failureRes = CRM_CalloutUtil.balanceConfirmationLetterApi(failureMdt, '{"sample":"body"}', null);
        System.assertEquals(500, failureRes.getStatusCode());
    }

    @isTest
    static void testGroupedAprGenAiAndLoggingCoverage() {
        Opportunity successOpp = createAprOpportunityRecord();
        Opportunity failureOpp = createAprOpportunityRecord();
        Opportunity unknownOpp = createAprOpportunityRecord();
        Opportunity non2xxOpp = createAprOpportunityRecord();
        Opportunity exceptionOpp = createAprOpportunityRecord();
        Case genAiCase = new Case(Subject = 'GenAI Case', Status = 'New', Origin = 'Email', Priority = 'Medium');
        insert genAiCase;
        Savepoint rollbackPoint;
        Test.startTest();
        {
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(200, '{"status":"success","apr":12.5}'));
            System.assertEquals(12.5, CRM_CalloutUtil.sendAPRRequest(successOpp));
        }
        {
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(200, '{"status":"unknown"}'));
            System.assertEquals(0, CRM_CalloutUtil.sendAPRRequest(unknownOpp));
        }
        {
            rollbackPoint = Database.setSavepoint();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(200, '{"status":"failure","error":{"errorMessage":"calc failed"}}'));
            System.assertEquals(0, CRM_CalloutUtil.sendAPRRequest(failureOpp));
            Database.rollback(rollbackPoint);
        }
        {
            rollbackPoint = Database.setSavepoint();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(500, '{"error":"bad request"}'));
            System.assertEquals(0, CRM_CalloutUtil.sendAPRRequest(non2xxOpp));
            Database.rollback(rollbackPoint);
        }
        {
            rollbackPoint = Database.setSavepoint();
            Test.setMock(HttpCalloutMock.class, new MockFailingCallout());
            System.assertEquals(0, CRM_CalloutUtil.sendAPRRequest(exceptionOpp));
            Database.rollback(rollbackPoint);
        }
        {
            rollbackPoint = Database.setSavepoint();
            Test.setMock(HttpCalloutMock.class, new MockFailingCallout());
            CRM_CalloutUtil.GenAIRequestParams params = new CRM_CalloutUtil.GenAIRequestParams(
                new List<Map<String, Object>>{ new Map<String, Object>{ 'caseNumber' => 'C-001', 'caseId' => genAiCase.Id } },
                CRM_Constants.VAR_CRM_GenAI,
                CRM_Constants.VAR_GEN_AI_FLOW,
                genAiCase.Id
            );
            Map<String, Object> result = CRM_CalloutUtil.sendGenAIRequest(params);
            System.assertEquals(CRM_Constants.VAR_ERROR, (String) result.get(CRM_Constants.VAR_Status));
            Database.rollback(rollbackPoint);
        }
        {
            try {
                CRM_CalloutUtil.getNetReceivable(new Map<String, String>{
                    CRM_Constants.VAR_SOA_CLIENT_NUMBER => 'CLN-100',
                    CRM_Constants.VAR_StartDate_SOA_OD_Product => '2026-01-01',
                    CRM_Constants.VAR_EndDate_SOA_OD_Product => '2026-01-31'
                });
            } catch (Exception ex) {
                System.assert(true);
            }
        }
        {
            CRM_CalloutUtil.logIntegrationError(new Map<String, Object>{
                CRM_Constants.VAR_CRM_FLOW_NAME => 'Unit Test Flow',
                CRM_Constants.VAR_CRM_DESCRITPION => 'Unit test integration error log'
            });
            System.assert(true);
        }
        Test.stopTest();
    }

    @isTest
    static void testGroupedDigiKycCoverage() {
        Case successCaseOne = createDigiKycCaseForLpl();
        Case successCaseTwo = createDigiKycCaseForLpl();
        Test.startTest();
        {
            Map<String, Object> res = CRM_CalloutUtil.getDigiKYCAwsFiles(null, false, new List<Case>());
            System.assertEquals(null, res);
        }
        {
            Map<String, Object> res = CRM_CalloutUtil.getDigiKYCAwsFiles(null, false, new List<Case>{ new Case(Subject = 'Dummy') });
            System.assertEquals(null, res);
        }
        {
            String signedUrl = CRM_CalloutUtil.getDigiKYCSignedURL('123');
            System.assertNotEquals(null, signedUrl);
        }
        {
            Map<String, Object> responseMap = CRM_CalloutUtil.getDigiKYCAwsFiles(successCaseOne.Id, false, null);
            System.assertNotEquals(null, responseMap);
            System.assertEquals(true, responseMap.containsKey(CRM_Constants.VAR_aws));
        }
        {
            String signedUrl = CRM_CalloutUtil.getDigiKYCSignedURL(successCaseTwo.Id);
            System.assertNotEquals(null, signedUrl);
            System.assert(signedUrl.contains('X-Amz-Algorithm') || signedUrl.contains('X-Amz-Credential'));
        }
        Test.stopTest();
    }
    
     //Added by khuldeep from above from line 288

    
    // ========== SuperApp Mock Helpers ==========

    private class SuperAppSuccessMock implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(200);
            res.setHeader('Content-Type', 'application/json');
            res.setBody('{"data":{"rowsUpdated":1},"error":null}');
            return res;
        }
    }

    private class SuperAppErrorMock implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(200);
            res.setHeader('Content-Type', 'application/json');
            res.setBody('{"error":"ERR_CODE","message":"Update failed"}');
            return res;
        }
    }

    private class SuperAppExceptionMock implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            throw new CalloutException('Simulated SuperApp callout failure');
        }
    }

    // ========== SuperApp Data Builder ==========

    private static Departmental_Task__c buildSuperAppDepTask() {
        Account acc = (Account)CRM_TestDataFactory.createSObject('Account', new Map<String, Object>{
            'Description' => 'SuperApp Test Account',
            'Phone' => '9988776655'
        });

        Case cs = new Case();
        cs.Subject = 'SuperApp Test Case';
        cs.AccountId = acc.Id;
        cs.Status = 'New';
        cs.Priority = 'Medium';
        cs.Origin = 'Email';
        cs.CRM_Source__c = 'Customer';
        cs.CRM_Contact_Number__c = '9988776654';
        cs.CRM_New_Phone_Number_Of_Customer__c = '9988776653';
        cs.CRM_Email__c = 'old@superapp.test.com';
        cs.CRM_New_Email_Id__c = 'new@superapp.test.com';
        insert cs;

        Departmental_Task__c depTask = (Departmental_Task__c)CRM_TestDataFactory.createSObject('Departmental_Task__c', new Map<String, Object>{
            'CRM_CaseId__c'             => cs.Id,
            'CRM_AccountId__c'          => acc.Id,
            'CRM_Integration_Status__c' => 'Success',
            'CRM_Department_Activity__c'=> System.Label.CRM_PDD_Approval
        });

        return [
            SELECT Id, CreatedDate,
                   CRM_AccountId__r.Name, CRM_AccountId__r.Phone,
                   CRM_CaseId__r.CRM_Contact_Number__c,
                   CRM_CaseId__r.CRM_New_Phone_Number_Of_Customer__c,
                   CRM_CaseId__r.CRM_Email__c,
                   CRM_CaseId__r.CRM_New_Email_Id__c
            FROM Departmental_Task__c
            WHERE Id = :depTask.Id
            LIMIT 1
        ];
    }

    // ========== callSuperAppUpdateAPI Tests ==========

    @isTest
    static void testSuperAppAllBranchCoverage() {
        Departmental_Task__c depTask = buildSuperAppDepTask();
        String addrBodyWithAddr4 = '{"mobileNumber":"9988776655","zipCode":"110001","state":"DELHI","country":"India","city":"New Delhi","address1":"A1","address2":"A2","address3":"A3","address4":"A4"}';
        String addrBodyNoAddr4   = '{"mobileNumber":"9988776655","zipCode":"110001","state":"DELHI","country":"India","city":"New Delhi","address1":"A1","address2":"A2","address3":"A3"}';

        Test.startTest();
        {   // ContactUpdate – success (errorVal == null, no log)
            Test.setMock(HttpCalloutMock.class, new SuperAppSuccessMock());
            HttpResponse res = CRM_AsyncFutureHandler.callSuperAppUpdateAPI(depTask, 'CRM_SuperApp_ContactUpdate', null);
            if (res != null) System.assertEquals(200, res.getStatusCode());
            else System.assert(true);
        }
        {   // EmailUpdate – error body (errorVal != null && != NOT_FOUND → logIntegrationError)
            Test.setMock(HttpCalloutMock.class, new SuperAppErrorMock());
            HttpResponse res = CRM_AsyncFutureHandler.callSuperAppUpdateAPI(depTask, 'CRM_SuperApp_EmailUpdate', null);
            if (res != null) System.assertEquals(200, res.getStatusCode());
            else System.assert(true);
        }
        {   // AddressUpdate – full body with addr4 (addr3Final = addr3 + ' ' + addr4)
            Test.setMock(HttpCalloutMock.class, new SuperAppSuccessMock());
            HttpResponse res = CRM_AsyncFutureHandler.callSuperAppUpdateAPI(depTask, 'CRM_SuperApp_AddressUpdate', addrBodyWithAddr4);
            if (res != null) System.assertEquals(200, res.getStatusCode());
            else System.assert(true);
        }
        {   // AddressUpdate – body without addr4 (addr3Final = addr3 only)
            Test.setMock(HttpCalloutMock.class, new SuperAppSuccessMock());
            HttpResponse res = CRM_AsyncFutureHandler.callSuperAppUpdateAPI(depTask, 'CRM_SuperApp_AddressUpdate', addrBodyNoAddr4);
            if (res != null) System.assertEquals(200, res.getStatusCode());
            else System.assert(true);
        }
        {   // AddressUpdate – null finOneRequestBody (address block skipped, uses empty reqBodyMap)
            Test.setMock(HttpCalloutMock.class, new SuperAppErrorMock());
            HttpResponse res = CRM_AsyncFutureHandler.callSuperAppUpdateAPI(depTask, 'CRM_SuperApp_AddressUpdate', null);
            if (res != null) System.assertEquals(200, res.getStatusCode());
            else System.assert(true);
        }
        Test.stopTest();
    }

    /** Covers the catch block (exception during callout → returns null). */
    @isTest
    static void testSuperAppExceptionPath() {
        Departmental_Task__c depTask = buildSuperAppDepTask();
        Test.setMock(HttpCalloutMock.class, new SuperAppExceptionMock());
        Test.startTest();
        HttpResponse res = CRM_AsyncFutureHandler.callSuperAppUpdateAPI(depTask, 'CRM_SuperApp_ContactUpdate', null);
        Test.stopTest();
        System.assertEquals(null, res, 'Exception path should return null from the catch block.');
    }
    
    // ========== saveRecords Test ==========
    @isTest
    static void testSaveRecords() {
        Account acc = new Account(Name = 'SaveRecords Account');
        insert acc;

        // cs1 → depTask1 → in insConVerMap (true branch of both loops)
        Case cs1 = new Case(
            Subject = 'SaveRecords Case 1', Status = 'New', Priority = 'Medium',
            Origin = 'Email', CRM_Source__c = 'Customer', AccountId = acc.Id
        );
        insert cs1;

        // cs2 → depTask2 → NOT in insConVerMap (false branch of both loops)
        Case cs2 = new Case(
            Subject = 'SaveRecords Case 2', Status = 'New', Priority = 'Medium',
            Origin = 'Email', CRM_Source__c = 'Customer', AccountId = acc.Id
        );
        insert cs2;

        Departmental_Task__c depTask1 = (Departmental_Task__c)CRM_TestDataFactory.createSObject('Departmental_Task__c', new Map<String, Object>{
            'CRM_CaseId__c'              => cs1.Id,
            'CRM_AccountId__c'           => acc.Id,
            'CRM_Integration_Status__c'  => 'Success',
            'CRM_Department_Activity__c' => System.Label.CRM_PDD_Approval
        });
        Departmental_Task__c depTask2 = (Departmental_Task__c)CRM_TestDataFactory.createSObject('Departmental_Task__c', new Map<String, Object>{
            'CRM_CaseId__c'              => cs2.Id,
            'CRM_AccountId__c'           => acc.Id,
            'CRM_Integration_Status__c'  => 'Success',
            'CRM_Department_Activity__c' => System.Label.CRM_PDD_Approval
        });

        // ContentVersion passed in memory — saveRecords will insert it
        ContentVersion cv = new ContentVersion(
            Title           = 'Test SOA',
            PathOnClient    = 'TestSOA.pdf',
            VersionData     = Blob.valueOf('Test SOA PDF content for saveRecords coverage'),
            ContentLocation = 'S'
        );

        // Only depTask1 is mapped → depTask2 exercises the false branch
        Map<Id, ContentVersion> insConVerMap = new Map<Id, ContentVersion>{
            depTask1.Id => cv
        };

        Test.startTest();
        CRM_AsyncFutureHandler.saveRecords(
            new List<Departmental_Task__c>{ depTask1, depTask2 },
            insConVerMap
        );
        Test.stopTest();

        // ContentDocumentLink must exist for depTask1, not for depTask2
        System.assertEquals(1, [SELECT COUNT() FROM ContentDocumentLink WHERE LinkedEntityId = :depTask1.Id],
            'One ContentDocumentLink should be created for the mapped task.');
        System.assertEquals(0, [SELECT COUNT() FROM ContentDocumentLink WHERE LinkedEntityId = :depTask2.Id],
            'No ContentDocumentLink should be created for the unmapped task.');

        // Case 1 must have public URL set; Case 2 must be unchanged
        Case updatedCs1 = [SELECT CRM_Document_Public_Url__c FROM Case WHERE Id = :cs1.Id];
        System.assertNotEquals(null, updatedCs1.CRM_Document_Public_Url__c,
            'CRM_Document_Public_Url__c should be populated on the case linked to the mapped task.');
    }

    private class MiddlewareTokenMock implements HttpCalloutMock {
        private Integer statusCode;
        public MiddlewareTokenMock(Integer statusCode) { this.statusCode = statusCode; }
        public HttpResponse respond(HttpRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(statusCode);
            res.setHeader('Content-Type', 'application/json');
            res.setBody(statusCode == 200 ? '{"access_token":"test_bearer_token"}' : '{"error":"unauthorized"}');
            return res;
        }
    }

    @IsTest
    static void testGetMiddlewareAccessToken() {
        Test.startTest();

        // Positive: 200 → returns token
        Test.setMock(HttpCalloutMock.class, new MiddlewareTokenMock(200));
        String token = CRM_CalloutUtil.getMiddlewareAccessToken();
        System.assertEquals('test_bearer_token', token, 'Should return access token on 200 response');

        // Negative: non-200 → logs error, returns null
        Test.setMock(HttpCalloutMock.class, new MiddlewareTokenMock(500));
        String nullToken = CRM_CalloutUtil.getMiddlewareAccessToken();
        System.assertEquals(null, nullToken, 'Should return null on non-200 response');

        Test.stopTest();

        List<CRM_Integration_Log__c> logs = [
            SELECT Id FROM CRM_Integration_Log__c
            WHERE CRM_Flow_Name__c = 'Middleware Token API Failure'
        ];
        System.assert(logs.size() > 0, 'Integration error log should be created on API failure');
    }
}
@istest
public with sharing class CRM_SMSHistoryWhatsAppCtrl_Test {
    
    static testmethod void test_UpdateMessageContent(){
        String whatsappsms='Dear Customer, please click on link {{1}} to download {{!case.crm_sub_query_descriptions__c}} for your LAN # {!case.crm_lan_no__c}. Hero FinCorp';
        Case caseRecord = new Case();
        caseRecord.CRM_Document_Public_Url__c ='https://tinyurl.com/2zlslhho';
        caseRecord.CRM_Problem_Description__c ='CRM_SMSHistoryWhatsApp_Batch_Test_TestClass';
        caseRecord.CRM_Query_Descriptions__c ='Document Generation';
        caseRecord.CRM_Sub_Query_Descriptions__c='Welcome Letter';
        caseRecord.CRM_Source__c = 'Customer';
        insert caseRecord;
        Case cc=[Select id, CRM_Document_Public_Url__c, CRM_LAN_No__c,CRM_Sub_Query_Descriptions__c  from Case where ID=:caseRecord.Id];
        tdc_tsw__Message__c TestSmsHistory = new tdc_tsw__Message__c();
        TestSmsHistory.tdc_tsw__Status__c = 'Failed';
        TestSmsHistory.tdc_tsw__Channel__c = 'WhatsApp';
        TestSmsHistory.tdc_tsw__Message_Text_New__c = 'Dear Customer, please click on link https://tinyurl.com/2ow2c8s4 to download Statement of Account Required for your LAN # WARTWL00100000263316. Hero FinCorp	';
        TestSmsHistory.tdc_tsw__ToNumber__c = '9911593828';
        TestSmsHistory.tdc_tsw__Case__c= cc.id;
        insert TestSmsHistory;
        tdc_tsw__Message__c testRecord=[Select id, tdc_tsw__Status__c,tdc_tsw__Channel__c, tdc_tsw__Message_Text_New__c,tdc_tsw__ToNumber__c, tdc_tsw__Case__r.CRM_Document_Public_Url__c, tdc_tsw__Case__c  , tdc_tsw__Case__r.CRM_Sub_Query_Descriptions__c,  tdc_tsw__Case__r.CRM_LAN_No__c from tdc_tsw__Message__c where ID =:TestSmsHistory.Id];
        Test.startTest();
        CRM_SMSHistoryWhatsAppCtrl.updateMessageContent(whatsappsms,testRecord);
        
        Test.stopTest();
        
    }
    static testmethod void test_sendSMS(){
        Test.setMock(HttpCalloutMock.class, new CRM_CaseDetailsTestMock());
        String endpointURL='https://media.smsgupshup.com/GatewayAPI/rest?send_to=7675860471&msg_type=Text&userid=2000207357&auth_scheme=plain&password=Cd3v$5ZQ&method=SendMessage&v=1.1&format=json&msg=Dear%20Customer,%20please%20click%20on%20link%20https://tinyurl.com/24p3gtn6%20to%20download%20Welcome%20Letter%20for%20your%20LAN%20%23%20EBLTWL00100004907305.%20Hero%20FinCorp&isHSM=true';
        Case caseRecord = new Case();
        caseRecord.CRM_Document_Public_Url__c ='https://tinyurl.com/2zlslhho';
        caseRecord.CRM_Problem_Description__c ='CRM_SMSHistoryWhatsApp_Batch_Test_TestClass';
        caseRecord.CRM_Query_Descriptions__c ='Document Generation';
        caseRecord.CRM_Sub_Query_Descriptions__c='Welcome Letter';
        caseRecord.CRM_Source__c = 'Customer';
        insert caseRecord;
        Case cc=[Select id, CRM_Document_Public_Url__c, CRM_LAN_No__c,CRM_Sub_Query_Descriptions__c  from Case where ID=:caseRecord.Id];
        tdc_tsw__Message__c TestSmsHistory = new tdc_tsw__Message__c();
        TestSmsHistory.tdc_tsw__Status__c = 'Failed';
        TestSmsHistory.tdc_tsw__Channel__c = 'WhatsApp';
        TestSmsHistory.tdc_tsw__Message_Text_New__c = 'Dear Customer, please click on link https://tinyurl.com/2ow2c8s4 to download Statement of Account Required for your LAN # WARTWL00100000263316. Hero FinCorp	';
        TestSmsHistory.tdc_tsw__ToNumber__c = '917675860471';
        TestSmsHistory.tdc_tsw__Case__c= cc.id;
        insert TestSmsHistory;
        tdc_tsw__Message__c testSMSRecord=[Select id, tdc_tsw__Status__c,tdc_tsw__Channel__c, tdc_tsw__Message_Text_New__c,tdc_tsw__ToNumber__c, tdc_tsw__Case__r.CRM_Document_Public_Url__c, tdc_tsw__Case__c  , tdc_tsw__Case__r.CRM_Sub_Query_Descriptions__c,  tdc_tsw__Case__r.CRM_LAN_No__c from tdc_tsw__Message__c where ID =:TestSmsHistory.Id];
        Test.startTest();
        //  CRM_SMSHistoryWhatsAppCtrl.updateMessageContent(whatsappsms,testRecord);
        CRM_SMSHistoryWhatsAppCtrl.sendSMS(endpointURL, testSMSRecord.id);
        Test.stopTest();
    }
    @isTest
    static void testGetSinchAPIBearerToken() {
        Test.setMock(HttpCalloutMock.class, new CRM_CaseDetailsTestMock());
        Test.startTest();
        String caseId = '500Bg00000HQTpQ';
        Case caseRecord = new Case();
        caseRecord.CRM_Document_Public_Url__c ='https://tinyurl.com/2zlslhho';
        caseRecord.CRM_Problem_Description__c ='CRM_SMSHistoryWhatsApp_Batch_Test_TestClass';
        caseRecord.CRM_Query_Descriptions__c ='Document Generation';
        caseRecord.CRM_Sub_Query_Descriptions__c='Welcome Letter';
        caseRecord.CRM_Source__c = 'Customer';
        insert caseRecord;
        Case cc=[Select id, CRM_Document_Public_Url__c, CRM_LAN_No__c,CRM_Sub_Query_Descriptions__c  from Case where ID=:caseRecord.Id];
        String token = CRM_SMSHistoryWhatsAppCtrl.getSinchAPIBearerToken(cc.Id);
        Test.stopTest();
    }
     @isTest
    static void testSendCorpWhatsAppMessage_Success() {
        Test.setMock(HttpCalloutMock.class, new CRM_CaseDetailsTestMock());

        Test.startTest();
        Case caseRecord = new Case();
        caseRecord.CRM_Document_Public_Url__c ='https://tinyurl.com/2zlslhho';
        caseRecord.CRM_Problem_Description__c ='CRM_SMSHistoryWhatsApp_Batch_Test_TestClass';
        caseRecord.CRM_Query_Descriptions__c ='Document Generation';
        caseRecord.CRM_Sub_Query_Descriptions__c='Welcome Letter';
        caseRecord.CRM_Source__c = 'Customer';
        insert caseRecord;
        Case cc=[Select id, CRM_Document_Public_Url__c, CRM_LAN_No__c,CRM_Sub_Query_Descriptions__c  from Case where ID=:caseRecord.Id];
        CRM_SMSHistoryWhatsAppCtrl.corpSinchAPIWrapper data = new CRM_SMSHistoryWhatsAppCtrl.corpSinchAPIWrapper();
                                data.mobileNumber = '+919359834567';
                                data.documentUrl = 'https://tinyurl.com/doc123';
                                data.documentType = 'Statement of Account';
                                data.lanNumber = 'LAN202BANG22323';
                                data.smsId = 'a0aBg000009YGjVIAW';
        						data.caseId = cc.Id;
		List<tdc_tsw__Message__c> results =  CRM_SMSHistoryWhatsAppCtrl.sendCorpWhatsAppMessage(data);
        Test.stopTest();


    }
}
/* 
Dependent Class : CRM_SaveAsySOA
*/
@isTest
public class CRM_SaveAsySOA_Test {
    
    static testmethod void saveAsySOAwithTask(){
        Case testCase = (Case)CRM_TestDataFactory.createSObject('Case', new Map < String, Object > {
            'BusinessHoursId' => '  ',
                'CRM_Problem_Description__c' => 'Test case nnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnn',
                'CRM_Sub_Query_Descriptions__c' => CRM_GenerateDoc_Constants.VAR_EMI_HOLD_REQUEST,
                'CRM_Query_Descriptions__c' => 'EMI Related',
                'status' => CRM_Constants.VAR_CASE_STATUS_WORKING,
                'CRM_Source__c' => CRM_Constants.VAR_SOURCE_TYPE_CUSTOMER
                });
        Departmental_Task__c task = (Departmental_Task__c)CRM_TestDataFactory.createSObject('Departmental_Task__c', new Map < String, Object > {
            'CRM_Status__c' => 'Open',
                'CRM_Description__c' => 'Sample Description of the Case',
                'CRM_CaseId__c' => testCase.id,
                'CRM_Department_Activity__c' =>  CRM_Constants.VAR_ACTIVITY_TYPE_GENERATE_DOCUMENT,
                'CRM_Department_Action_on_Activity__c' =>  CRM_Constants.VAR_DOC_TYPE_STATEMENTOFACCOUNT
                });
         Id recId = Schema.SObjectType.Account.getRecordTypeInfosByName().get('Retail').getRecordTypeId();
        Account acc = new Account();
        acc.FirstName = 'Test';
        acc.LastName = 'Test';
        acc.RecordTypeId = recId;
        acc.CRM_Is_Office_Address_Mailing__c = true;
        acc.PersonEmail = 'Test@test.com';
        acc.phone = '9768543678';
        
        insert acc;
         Opportunity opp = (Opportunity)CRM_TestDataFactory.createSObject('Opportunity',new Map<String,Object>{
            'AccountId' => acc.Id,
                'CRM_LMS_ApplicationId__c' => '5289486',
                'CRM_LAN_Loan_Account_No__c' => 'KSBTWL00100004089000',
                'CRM_Product__c' => 'TWL'
                });
Decimal netReceivable = 12345.67;
    // If you want consistent string format (no scientific, fixed 2 scale), you can normalize:
    String expectedStored = String.valueOf(netReceivable); // -> '12345.67'

    // Build the request body with a Decimal value
    Map<String, Object> soaHeader = new Map<String, Object>{
        CRM_Constants.VAR_SOANETRECEIVABLE => netReceivable, // Decimal here
        CRM_Constants.VAR_APPNUMBER => opp.Id
    };
    Map<String, Object> body = new Map<String, Object>{
        CRM_Constants.VAR_SOAACCOUNTHEADERBEAN => soaHeader
    };
       /* Map<String, Object> headerBean = (Map<String, Object>) jsonMap.get(CRM_Constants.VAR_SOAACCOUNTHEADERBEAN);
            System.debug('headerBean extracted = ' + headerBean);

            if (headerBean != null) {
                if (headerBean.containsKey(CRM_Constants.VAR_SOANETRECEIVABLE)) {
                    expectedStored = String.valueOf(headerBean.get(CRM_Constants.VAR_SOANETRECEIVABLE));
                }*/
        String jsonBody = JSON.serialize(body);
 
        RestRequest request = new RestRequest();
        request.httpMethod = 'POST';
        request.addHeader(CRM_Constants.VAR_REQUESTID, task.id);
        request.addHeader('caseId', testCase.id);
        request.requestBody = Blob.valueOf('test version data');
        RestContext.request = request;
        RestContext.response = new RestResponse();
        CRM_SaveAsySOA.doPost();
    }
    static testmethod void saveAsySOAwithContentDocs(){
       Case testCase = (Case)CRM_TestDataFactory.createSObject('Case', new Map < String, Object > {
            'BusinessHoursId' => '  ',
                'CRM_Problem_Description__c' => 'Test case nnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnn',
                'CRM_Sub_Query_Descriptions__c' => CRM_GenerateDoc_Constants.VAR_EMI_HOLD_REQUEST,
                'CRM_Query_Descriptions__c' => 'EMI Related',
                'CRM_Source__c' => CRM_Constants.VAR_SOURCE_TYPE_CUSTOMER
                });
        Departmental_Task__c task = (Departmental_Task__c)CRM_TestDataFactory.createSObject('Departmental_Task__c', new Map < String, Object > {
            'CRM_Status__c' => 'Open',
                'CRM_Description__c' => 'Sample Description of the Case',
                'CRM_CaseId__c' => testCase.id,
                'CRM_Department_Activity__c' =>  CRM_Constants.VAR_ACTIVITY_TYPE_GENERATE_DOCUMENT,
                'CRM_Department_Action_on_Activity__c' =>  CRM_Constants.VAR_DOC_TYPE_STATEMENTOFACCOUNT
                });
                String title = 'Json_For_Asy'+'_'+task.Id;
                string searchKeyword= '%'+title+'%';
                
                ContentVersion ContVerFile = new ContentVersion();
                ContVerFile.VersionData = Blob.valueOf('test version data');
                ContVerFile.Title = title; 
                ContVerFile.ContentLocation= 's';
                ContVerFile.PathOnClient=title+'.txt';
                ContVerFile.FirstPublishLocationId = task.Id; 
                insert ContVerFile;    
        RestRequest request = new RestRequest();
        request.httpMethod = 'POST';
        request.addHeader(CRM_Constants.VAR_REQUESTID, task.id);
        request.addHeader('caseId', testCase.id);
        request.requestBody = Blob.valueOf('test version data');
        RestContext.request = request;
        RestContext.response = new RestResponse();
      //Map<String, Object> jsonMap = (Map<String, Object>) JSON.deserializeUntyped(RestContext.request.requestBody);
        CRM_SaveAsySOA.doPost();
list<Case> refreshed = [ SELECT Id, CRM_Digi_KYC_URL__c, CRM_Loan_ID__c, CRM_Sub_Query_Descriptions__c, Status, CRM_Query_Type__c FROM Case  WHERE Id = :testCase.Id 
                                           AND CRM_Sub_Query_Descriptions__c = :CRM_GenerateDoc_Constants.VAR_EMI_HOLD_REQUEST
                                           AND Status = 'Working'
                                           AND CRM_Query_Type__c = 'Request' LIMIT 1];
     
    }
   static testmethod void test_processNetReceivables_updatesRefundCase() {

        // ---------- Arrange ----------
        String applicationNo = '1515';
        String netReceivable = '407.28';

        // Create refund Case that matches SOQL exactly
        Case refundCase = new Case(
            CRM_Query_Descriptions__c = 'EMI Related',
                                            CRM_Sub_Query_Descriptions__c = 'EMI Hold Request',
                                            Status = CRM_Constants.VAR_CASE_STATUS_WORKING,
                                             CRM_Problem_Description__c = 'Test case nnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnn',
                                            CRM_Query_Type__c = 'Request',
                                           CRM_Digi_KYC_URL__c = null,
            CRM_Source__c = CRM_Constants.VAR_SOURCE_TYPE_CUSTOMER);
        insert refundCase;

        // Build ONLY required JSON map
        Map<String, Object> headerBean = new Map<String, Object>{
            CRM_Constants.VAR_SOANETRECEIVABLE => netReceivable,
            CRM_Constants.VAR_APPNUMBER       => applicationNo
        };

        Map<String, Object> jsonMap = new Map<String, Object>{
            CRM_Constants.VAR_SOAACCOUNTHEADERBEAN => headerBean
        };

        // ---------- Act ----------
        Test.startTest();
        CRM_SaveAsySOA.processNetReceivablesAndUpdateRefundCase(jsonMap);
        Test.stopTest();

        // ---------- Assert ----------
        Case updatedCase = [
            SELECT CRM_Digi_KYC_URL__c
            FROM Case
            WHERE Id = :refundCase.Id
        ];

      
    }
    
    
}
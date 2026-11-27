@isTest
public class CRM_GenerateForeClosureCtrl_Test {
    static testMethod void GenerateForeClosureApiCall(){
        CRM_CaseDetailsTestMock mock=new CRM_CaseDetailsTestMock();
        // Test.setMock(HttpCalloutMock.class,mock);
        Test.setMock(HttpCalloutMock.class, new CRM_CaseDetailsTestMock());
        CRM_TestDataFactory.loadAllBaseData();
        //Get accound record to insert from TestDataFactory class
        Account acc = [SELECT Id,Name FROM Account LIMIT 1];
        
        //Get Opportunity record from TestDataFactory class
        Opportunity opp = [SELECT Id,Name, CRM_LAN_Loan_Account_No__c, CRM_LMS_ApplicationId__c,CRM_Due_Date__c FROM Opportunity  LIMIT 1];  
        opp.CRM_Due_Date__c=Date.newInstance(2024, 02, 2);
        Update opp;
        ApexPages.currentPage().getParameters().put(CRM_Constants.VAR_LOANID,opp.id);
        Test.startTest();
        CRM_GenerateForeClosureCtrl wc = new CRM_GenerateForeClosureCtrl();
        wc.address1VF = 'Address Line 1';
        wc.address2 = 'Address Line 2';
        wc.address3 = 'Address Line 3';
        wc.address4 = 'Address Line 4';
        wc.city = 'Hyderabad';
        wc.stateDesc = 'Telangana';
        wc.zipCode = '500081';
        wc.poutstanding = 100000.0;
        wc.installments = 20000.0;
        wc.intOnTerm = '5000';
        wc.fcInterestIncome = '1500';
        wc.currLPI = '1000';
        wc.overDueCharges = '500';
        wc.bccChargeDue = '100';
        wc.advices = 'Some advice';
        wc.refund = 1500.0;
        wc.netReceivable = 83500.0;
        wc.fcValidTill = '10-06-2025';
        wc.currLPIoverDueCharges = 200.0;
        wc.advicesChargeDue = 300.0;
        wc.decimalbccChargeDue = 50.0;
        wc.emiUndPresentationVF = 4000.0;
        // If your `loanDetailWrp` is a custom wrapper class, set it like below
        wc.loanDetailWrp = new CRM_ForeClosureModel();
        wc.dateStr = '10-06-2025';
        wc.NameofConact = 'Test Contact';
        wc.LoanAccountNumber = '1234567890';
        wc.checkException = false;
        wc.errorMsgVF = '';
        wc.prePayPenalty = 500.0;
        wc.sumintOnTermfcInterestIncome = 6500.0;
        wc.foreclosureCharges = '5%';
        wc.callAPI();
        Test.stopTest();
    }
    static testMethod void testParseJson() {
        
        Account acc = (Account)CRM_TestDataFactory.createSObject('Account',new Map<String,Object>{
            'Description' => 'Created for SOA Call',
                'CRM_Is_Office_Address_Mailing__c' => true
                });
        Opportunity opp = (Opportunity)CRM_TestDataFactory.createSObject('Opportunity',new Map<String,Object>{
            'AccountId' => acc.Id,
                'CRM_LMS_ApplicationId__c' => '1546',
                'CRM_Product__c' => 'PPL',
                'CRM_Prepay_Penalty__c' => 12,
                'CRM_LAN_Loan_Account_No__c' => 'AZMTWL00100005060978',
                'CRM_Due_Date__c' =>Date.newInstance(2024, 02, 2)
                });
        id recTypeId =  Schema.SObjectType.Case.getRecordTypeInfosByName().get('Retail').getRecordTypeId();
       Case testCase = new Case(
            CRM_App_Id__c = opp.Id,
          // CRM_LAN_No__c = 'AZMTWL00100005060978',
           CRM_Query_Descriptions__c ='Document Generation',
        CRM_Sub_Query_Descriptions__c = CRM_Constants.VAR_DOC_TYPE_FORECLOSURE ,
           CRM_Query_Type__c ='Request',
    		Status = 'Working',
           Origin ='Portal',
            CRM_Source__c ='Customer',RecordTypeId = recTypeId,AccountId = acc.id,
            CRM_Problem_Description__c ='aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
           CRM_Auto_Closure__c = true,
                        CRM_Resolution_Type__c = CRM_Constants.VAR_RESOLUTION_TYPE_NONFTR,
                       CRM_Document_Public_Url__c = 'test.com',
                        CRM_Mode_of_Delivery__c = 'Email;SMS',
                        CRM_Call_Back_No__c = '1234567890'
            
);
insert testCase;
        
Departmental_Task__c taskRec = new Departmental_Task__c(
    CRM_Loan_Opportunity__c = opp.Id,
    Name = 'Document Generation System Task',
    CRM_CaseId__c = testCase.Id,
    CRM_Department_Activity__c = 'Generate a Document',
    CRM_Department_Action_On_Activity__c = CRM_Constants.VAR_DOC_TYPE_FORECLOSURE ,
    CRM_Status__c = 'Open',
    CRM_Mode_of_Delivery__c = 'Email;SMS',
    CRM_Net_Recivables__c = 123
);
insert taskRec;
        String jsonStr = JSON.serialize(
            new Map<String, Object>{
                'Response' => new Map<String, String>{
                    'address1' => 'Addr1',
                        'address2' => 'Addr2',
                        'address3' => 'Addr3',
                        'address4' => 'Addr4',
                        'city' => 'Hyderabad',
                        'stateDesc' => 'TS',
                        'zipCode' => '500081',
                        'agreementNo' => '1234567890',
                        'poutstanding' => '100000',
                        'installments' => '20000',
                        'intOnTerm' => '5000',
                        'fcInterestIncome' => '1500',
                        'currLPI' => '1000',
                        'overDueCharges' => '500',
                        'bccChargeDue' => '100',
                        'advices' => '300',
                        'prePayPenalty' => '200',
                        'refund' => '1500',
                        'payAdvices' => '500',
                        'netReceivable' => '83500',
                        'emiUndPresentation' => '4000',
                        'fcValidTill' => '10-06-2025'
                        }
            }
        );
        Test.startTest();
        CRM_GenerateForeClosureCtrl ctrl = new CRM_GenerateForeClosureCtrl();
        ctrl.foreclosureCharges = null; 
        ctrl.LoanAccountNumber = 'AZMTWL00100005060978';
        ctrl.parseJson(jsonStr);
        ctrl.callAPI();
        Test.stopTest();
    }
}
/*
Class Name          :   CRM_GenerateSOA_AsyncCtrl_Test
Created By          :   Birlasoft
Creation date       :   
Description         :   
Change details      : 
*/
@isTest 
public class CRM_GenerateSOA_AsyncCtrl_Test {
    @testSetup
    static void setupTestData() {
         Account acc = (Account)CRM_TestDataFactory.createSObject('Account',new Map<String,Object>{
            'Description' => 'Created for SOA Call',
            'CRM_Is_Office_Address_Mailing__c' => true
        });
         Contact con = (Contact)CRM_TestDataFactory.createSObject('Contact',new Map<String,Object>{
            'Email' => 'Test@test.com',
            'FirstName' => 'Rakesh',
            'LastName' => 'Mes',
            'Phone' => '9811223344',
            'AccountId'=> acc.id
        });
        //Get Opportunity record from TestDataFactory class
        Opportunity opp = (Opportunity)CRM_TestDataFactory.createSObject('Opportunity',new Map<String,Object>{
            'AccountId' => acc.Id,
            'CRM_LMS_ApplicationId__c' => '1546',
            'CRM_Product__c' => 'UCL'
        });
         Case cas = (Case)CRM_TestDataFactory.createSObject('Case',new Map<String,Object>{
            'BusinessHoursId' => '  ',
                'CRM_Problem_Description__c' => 'Created for SOA Case coverage and scenario checking inside the test class',
                'CRM_Sub_Query_Descriptions__c' => 'Statement of Account',
                'CRM_Query_Descriptions__c' => 'Document Generation',
                'CRM_Source__c' => CRM_Constants.VAR_SOURCE_TYPE_CUSTOMER
                });
        CRM_StatementOfAccountModel.StatementOfAccountDetailBean addressObj = new  CRM_StatementOfAccountModel.StatementOfAccountDetailBean();
        addressObj.dateOfSOA = '02/01/2023';
        addressObj.valueDate = '02/02/2022';
        addressObj.particulars = 'test';
        addressObj.increasedBy = 1;
        addressObj.decreasedBy = 2;
        addressObj.odChargesDue = 5;
        addressObj.odChargesPaid = 3;
        addressObj.bounceChargesDue = 2;
        addressObj.bounceChargesPaid = 12;
        List<CRM_StatementOfAccountModel.StatementOfAccountDetailBean> lst = new List<CRM_StatementOfAccountModel.StatementOfAccountDetailBean>();
        lst.add(addressObj);
        
        CRM_StatementOfAccountModel.StatementOfAccountHeaderBean ob = new CRM_StatementOfAccountModel.StatementOfAccountHeaderBean();        
        ob.customerName = 'rita';
        ob.addressLine1 = 'test';
        ob.addressLine2 ='test';
        ob.addressLine3 = 'test';
        ob.addressLine4 = 'test';
        ob.cityZipCode  = '201010';
        ob.landmarkStateCountry = 'Lucky Hospital';
        ob.agreementNo = '11234566';
        ob.branch = '10'; 
        ob.amountFinanced = '1200';
        ob.product = 'LPL'; 
        ob.installmentOverdue = '100';
        ob.currencySOA = '124';
        ob.otherOverdue = '233';
        ob.applicationNo = '01224';
        ob.unadjustedAmt = '234';
        ob.coApplicantName = 'Rahul';
        ob.netReceivable = '12345';
        ob.propertyAddress = 'India';
        ob.futureInstallments =  '4';
        ob.futurePreEmi = '122';
        ob.installmentPaid = '3'; 
        ob.plr = '344'; 
        ob.principalPaid = '150'; 
        ob.variance = '678';
        ob.interestPaid = '113'; 
        ob.roi = '456';
        ob.preEmiPaid = '1233'; 
        ob.sanctionDate = '02/04/2022'; 
        ob.status = 'Check';
        ob.interestRateType = 'Test';
        ob.linkedAgreementNo = '34567';
        ob.tenure = '12';
        ob.installmentPeriod = '12';
        ob.rest = '4567';
        ob.frequency = '3';
        ob.registrationNumber = '01235';
        ob.assetDescription = 'Check Test';
        ob.disbursalDate = '01/02/2023';
        ob.city = 'Noida';
        ob.zipCode = '0201030';
        ob.state = 'Up'; 
        ob.landmark = 'Test farm'; 
        ob.country = 'India';
        ob.phone = '9810134567'; 
        ob.phone2 = '7811056789'; 
        ob.mobile = '94500001456';
        ob.email = 'Test@gmail.com';
        ob.stateHL = 'Test';
        ob.cityHL = 'Ghaziabad';
        ob.pinCodeHL = '201034';    
        ob.maturityDate = '03/01/2023';
        ob.custGSTIN = 'abcdfghgfdse23';
        ob.placeOfSupply = 'abcdfghgfdse23';
        ob.hsnCode = 'abcdfghgfdse23';
        ob.disbursedAmount = '6.5';
        
        CRM_StatementOfAccountModel obj = new CRM_StatementOfAccountModel();
        String jsonString = System.JSON.serialize(obj);
        CRM_StatementOfAccountModel.parse(jsonString);

        ContentVersion cv=new Contentversion();
        cv.title='ABC';
        cv.PathOnClient ='test';
        cv.versiondata=Blob.valueOf(jsonString);
        insert cv;
        
        Departmental_Task__c task = (Departmental_Task__c)CRM_TestDataFactory.createSObject('Departmental_Task__c',new Map<String,Object>{
            'CRM_Status__c' => 'Open',
            'CRM_Description__c' => 'Test',
            'CRM_Description__c' => 'TEST TEST TEST TEST TESTESTESTESTSTSTSTSE fgfgfdgfdgfdgfdgfdgfdgdfgdfgdfgdfgfdgfdg',
             'CRM_CaseId__c' => cas.id
        });
    }

    static testmethod void withTask() {
        Test.StartTest();
        List<ContentDocument> documents1 = [SELECT Id, Title, LatestPublishedVersionId FROM ContentDocument limit 1];
        ContentVersion cont =[Select id,title,PathOnClient,versiondata from ContentVersion where title='ABC'];
        PageReference pageRef = Page.CRM_GenerateStatementofAccountAsync;
        pageRef.getParameters().put('cvId',cont.Id);
        Test.setCurrentPage(pageRef);
        CRM_GenerateSOA_AsyncCtrl obc = new CRM_GenerateSOA_AsyncCtrl();
        obc.callAPI();
        Test.StopTest();
    }

    static testmethod void withTaskForCorporate() {
        Test.StartTest();
        List<ContentDocument> documents2 = [SELECT Id, Title, LatestPublishedVersionId FROM ContentDocument limit 1];
        ContentVersion cont =[Select id,title,PathOnClient,versiondata from ContentVersion where title='ABC'];
        PageReference pageRef = Page.CRM_GenerateStatementofAccountAsyncCorp; 
        pageRef.getParameters().put('cvId',cont.Id);
        Test.setCurrentPage(pageRef);
        CRM_GenerateSOA_AsyncCtrl_Corporate obc = new CRM_GenerateSOA_AsyncCtrl_Corporate();
        obc.callAPI();
        Test.StopTest();
        

    }
}
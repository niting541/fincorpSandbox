@isTest
public class CRM_GenerateInterestCertificateCtrl_Test {
    @testSetup static void setup() {
        Account acc = (Account)CRM_TestDataFactory.createSObject('Account',new Map<String,Object>{
            'Description' => 'Test',
                'CRM_Is_Office_Address_Mailing__c' => true,
                'RecordtypeId' => Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName().get('Corporate').getRecordTypeId()
                });
        //Get Opportunity record from TestDataFactory class
        Opportunity opp = (Opportunity)CRM_TestDataFactory.createSObject('Opportunity',new Map<String,Object>{
            'AccountId' => acc.Id,
                'CRM_LAN_Loan_Account_No__c' => 'HCFIDJUBL00012811914',
                'CRM_Deal_Id__c' => 'DEAL1234',
                'CRM_Product__c' => 'LAP'
                });    
    }
    public static testMethod void generateInterestCertificateApiCall1(){
        Test.setMock(HttpCalloutMock.class, new CRM_CaseDetailsTestMock());
       // CRM_TestDataFactory.loadAllBaseData();
        Account acc = [Select Id, CRM_Is_Residential_Address_Mailing__c, CRM_Is_Office_Address_Mailing__c, CRM_Is_Permanent_Address_Mailing__c  from account Limit 1];      
        //Get Opportunity record from TestDataFactory class
        Opportunity opp = [SELECT Id, Name, CRM_LAN_Loan_Account_No__c, CRM_LMS_ApplicationId__c FROM Opportunity where AccountId =: acc.Id LIMIT 1];
        
        ApexPages.currentPage().getParameters().put(CRM_Constants.VAR_LOANID,opp.id);
        ApexPages.currentPage().getParameters().put(CRM_Constants.VAR_STARTDATE,'2023-01-01');
        ApexPages.currentPage().getParameters().put(CRM_Constants.VAR_ENDDATE,'2024-07-07');

        Test.StartTest();
        CRM_GenerateProvisionalCertificateCtrl itp = new CRM_GenerateProvisionalCertificateCtrl();
        itp.callAPI();
        CRM_GenerateFinalInterestCertificateCtrl itf = new CRM_GenerateFinalInterestCertificateCtrl();
        itf.callAPI();
        Test.StopTest();
    }
    public static testMethod void generateInterestCertificateApiCall2(){
        Test.setMock(HttpCalloutMock.class, new CRM_CaseDetailsTestMock());
        Account acc = [Select Id, CRM_Is_Office_Address_Mailing__c, CRM_Is_Residential_Address_Mailing__c, CRM_Residential_Address_Line_1__c, CRM_Residential_Address_Line_2__c, CRM_Residential_Address_Line_3__c from account Limit 1];
        acc.CRM_Is_Office_Address_Mailing__c = false;
        acc.CRM_Is_Residential_Address_Mailing__c = true;
        acc.CRM_Residential_Address_Line_1__c = 'testing';
        acc.CRM_Residential_Address_Line_2__c = 'testing';
        acc.CRM_Residential_Address_Line_3__c = 'Testing House';
        update acc;
        
        //Get Opportunity record from TestDataFactory class
        Opportunity opp = [SELECT Id, CRM_Disbursal_Date__c, CRM_Product__c, CRM_LMS_ApplicationId__c, CRM_LAN_Loan_Account_No__c, Account.Name, AccountId, Account.Phone, 
                           Account.CRM_Is_Permanent_Address_Mailing__c, Account.CRM_Permanent_Address_Line_1__c, Account.CRM_Permanent_Address_Line_2__c, Account.CRM_Permanent_Address_Line_3__c, Account.BillingCity, Account.BillingState, Account.BillingPostalCode, 
                           Account.CRM_Is_Office_Address_Mailing__c, Account.CRM_Office_Address_Line_1__c, Account.CRM_Office_Address_Line_2__c, Account.CRM_Office_Address_Line_3__c, Account.PersonMailingCity, Account.PersonMailingPostalCode, Account.PersonMailingState, 
                           Account.CRM_Is_Residential_Address_Mailing__c, Account.CRM_Residential_Address_Line_1__c, Account.CRM_Residential_Address_Line_2__c, Account.CRM_Residential_Address_Line_3__c, Account.ShippingCity, Account.ShippingPostalCode, Account.ShippingState 
                           FROM Opportunity WHERE AccountId =: acc.Id LIMIT 1];
        
        ApexPages.currentPage().getParameters().put(CRM_Constants.VAR_LOANID,opp.id);
        ApexPages.currentPage().getParameters().put(CRM_Constants.VAR_STARTDATE,'2023-01-01');
        ApexPages.currentPage().getParameters().put(CRM_Constants.VAR_ENDDATE,'2024-07-07');
        Test.StartTest();
        CRM_GenerateProvisionalCertificateCtrl wc = new CRM_GenerateProvisionalCertificateCtrl();
        wc.callAPI();
        CRM_GenerateFinalInterestCertificateCtrl itf = new CRM_GenerateFinalInterestCertificateCtrl();
        itf.callAPI();
        Test.StopTest();
    }
    public static testMethod void generateInterestCertificateApiCall3(){
        Test.setMock(HttpCalloutMock.class, new CRM_CaseDetailsTestMock());
        Account acc = [Select Id,CRM_Is_Office_Address_Mailing__c, CRM_Is_Permanent_Address_Mailing__c, CRM_Permanent_Address_Line_1__c, CRM_Permanent_Address_Line_2__c, CRM_Permanent_Address_Line_3__c From account Limit 1];
        acc.CRM_Is_Office_Address_Mailing__c = false;
        acc.CRM_Is_Permanent_Address_Mailing__c = true;
        acc.CRM_Permanent_Address_Line_1__c = 'Testing House';
        acc.CRM_Permanent_Address_Line_2__c = 'testing';
        acc.CRM_Permanent_Address_Line_3__c = 'testing';
        update acc;
        //Get Opportunity record from TestDataFactory class
        Opportunity opp = [SELECT Id, CRM_Disbursal_Date__c, CRM_Product__c, CRM_LMS_ApplicationId__c, CRM_LAN_Loan_Account_No__c, Account.Name, AccountId, Account.Phone, 
                           Account.CRM_Is_Permanent_Address_Mailing__c, Account.CRM_Permanent_Address_Line_1__c, Account.CRM_Permanent_Address_Line_2__c, Account.CRM_Permanent_Address_Line_3__c, Account.BillingCity, Account.BillingState, Account.BillingPostalCode, 
                           Account.CRM_Is_Office_Address_Mailing__c, Account.CRM_Office_Address_Line_1__c, Account.CRM_Office_Address_Line_2__c, Account.CRM_Office_Address_Line_3__c, Account.PersonMailingCity, Account.PersonMailingPostalCode, Account.PersonMailingState, 
                           Account.CRM_Is_Residential_Address_Mailing__c, Account.CRM_Residential_Address_Line_1__c, Account.CRM_Residential_Address_Line_2__c, Account.CRM_Residential_Address_Line_3__c, Account.ShippingCity, Account.ShippingPostalCode, Account.ShippingState 
                           FROM Opportunity WHERE AccountId =: acc.Id LIMIT 1];
          
        ApexPages.currentPage().getParameters().put(CRM_Constants.VAR_LOANID,opp.id);
        ApexPages.currentPage().getParameters().put(CRM_Constants.VAR_STARTDATE,'2023-01-01');
        ApexPages.currentPage().getParameters().put(CRM_Constants.VAR_ENDDATE,'2024-07-07');
        Test.StartTest();
        CRM_GenerateProvisionalCertificateCtrl wc = new CRM_GenerateProvisionalCertificateCtrl();
        wc.callAPI();
        CRM_GenerateFinalInterestCertificateCtrl itf = new CRM_GenerateFinalInterestCertificateCtrl();
        itf.callAPI();
        Test.StopTest();
    }

    public static testMethod void generateDocument(){

        String apiResponse ='{ "PRO_ZIPCODE": null, "BRANCHID": 473, "PRIN_EMI_AMT": 612673, "PRODUCTFLAG": "UBL_CORP", "PAID_INTCOMP":88, "PAID_PRE_EMI":90, "CITY": "INDORE", "BULK_REFUND_AMT": 0, "CUST_MOBILE": "9899999999", "PROPERTY_DESC": null, "INT_EMI_AMT": 373205, "CUST_LANDMARK": "NR MAHINDRA SHOWROOM", "TO_DATE": "13-03-2024", "AGREEMENTNO": "HCFIDJUBL00012811914", "PEMI_AMT": 0, "ADDRESS4": null, "CUSTOMERNAME": "CUSTOMERNAME", "PRO_STATEDESC": null, "PEMI_WAIVER": 0, "PRO_CITY": null, "LOAN_STATUS": "ACTIVE", "PRODUCT": "UNSECURED BUSINESS LOAN_CORP", "SEQNO": 1, "FROM_DATE": "01-01-2020", "ADDRESS3": null, "ADDRESS2": "KUNJ", "ITCERT_TYPE": "1", "PRO_ADDRESS1": null, "ADDRESS1": "VASANT", "PEMI_MANUAL_ADVICE": 15150, "CUST_PHONE1": "9999999999", "CUST_MOBILE2": null, "DISBURSED_AMT": 3030000, "TEMPLATE_CODE": "CORP_IT_PROV_UBL_CORP_A", "ZIPCODE": "452010", "COAPP_NAMES": null, "INTRATE": 18, "CUST_PHONE2": null, "CUST_EMAIL": "ABC@ABC.COM", "CUSTID": 53990422, "AGREEMENTID": 50652114, "PRO_ADDRESS3": null, "PRO_ADDRESS2": null, "CURRENTDATE": "29-05-2024", "SALUTATION": "SALUTATION", "APP_FORMNO": null, "PRO_LANDMARK": null, "CUST_STATEDESC": null }';
        Date startDate = System.Today() - 200;
        Date endDate = System.Today();
        Blob b = CRM_Utility.generateDocument(System.Label.CRM_GenerateProvisionalIntrestCertficate_Page , apiResponse, startDate, endDate, 'Testing');
        Blob b1 = CRM_Utility.generateDocument(System.Label.CRM_GenerateFinalInterestCertificate_Page , apiResponse, startDate, endDate, 'Testing1');
    }
}
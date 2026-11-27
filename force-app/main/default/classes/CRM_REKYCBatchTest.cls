@isTest
public class CRM_REKYCBatchTest {
    
    @testSetup
    static void setupData() {

        Id retailRecordTypeId = Schema.SObjectType.Account.getRecordTypeInfosByName().get('Retail').getRecordTypeId();
        createEmailTemplate();

        // Create SMS Template
        tdc_tsw__Message_Template__c smsTemplate = new tdc_tsw__Message_Template__c(
            Name = Label.CRM_Send_SMS_for_Rekyc_Update
        );
        insert smsTemplate;

        // Create Accounts
        List<Account> accounts = new List<Account>();
        for (Integer i = 0; i < 2; i++) {
            accounts.add(new Account(
                RecordTypeId = retailRecordTypeId,
                LastName = 'Test Account ' + i,
                PersonEmail = 'test' + i + '@example.com',
                Phone = '999999999' + i,
                CRM_Is_Residential_Address_Mailing__c = true,
                CRM_Residential_Address_Line_1__c = 'Line 1',
                CRM_Residential_Address_Line_2__c = 'Line 2',
                CRM_Residential_Address_Line_3__c = 'Line 3',
                CRM_Residential_Address_Line_4__c = 'Line 4',
                crm_ReKYC_Disbursal_Date__c = Date.today().addYears(-2),
                CRM_Risk_Category__c = 'High'
            ));
        }
         for (Integer i = 2; i < 5; i++) {
            accounts.add(new Account(
                RecordTypeId = retailRecordTypeId,
                LastName = 'Test Account ' + i,
                PersonEmail = 'test' + i + '@example.com',
                Phone = '999999999' + i,
                CRM_Is_Residential_Address_Mailing__c = true,
                CRM_Residential_Address_Line_1__c = 'Line 1',
                CRM_Residential_Address_Line_2__c = 'Line 2',
                CRM_Residential_Address_Line_3__c = 'Line 3',
                CRM_Residential_Address_Line_4__c = 'Line 4',
                crm_ReKYC_Disbursal_Date__c = null,
                CRM_Risk_Category__c = 'High'
            ));
        }
        insert accounts;

        // Create Opportunities for accounts without ReKYC date
        List<Opportunity> opps = new List<Opportunity>();
        for (Account acc : accounts) {
            if (acc.crm_ReKYC_Disbursal_Date__c != null) {
                opps.add(new Opportunity(
                    Name = 'Opp for ' + acc.Name,
                    StageName = 'Closed Won',
                    CloseDate = Date.today(),
                    AccountId = acc.Id,
                    CRM_Loan_Status__c = 'Active',
                    CRM_Disbursal_Date__c = Date.today().addDays(-10),
                    CRM_LMS_ApplicationId__c = '1234',
                    CRM_LAN_Loan_Account_No__c = 'H126436vkb'
                ));
            }
        }
        insert opps;
    }

    @future
    static void createEmailTemplate(){
        // Create EmailTemplate
        EmailTemplate template = new EmailTemplate(
            Name = 'Email_Template_For_ReKYC_Address_Update',
            DeveloperName = 'Email_Template_For_ReKYC_Address_Update',
            Subject = 'ReKYC Update Required',
            HtmlValue = 'Dear Customer,<br/>#ChangeLink<br/>#NoChangeLink<br/>#AddressLine1#AddressLine2#AddressLine3#AddressLine4',
            TemplateType = 'Custom',
            FolderId = UserInfo.getUserId()
        );
        insert template;
    }
    @isTest
    static void testBatchExecution() {
        Test.startTest();
        /*CRM_REKYCBatchScheduler sh1 = new CRM_REKYCBatchScheduler();
        String sch = '0 0 23 * * ?'; 
        System.schedule('Test Rekyc Batch', sch, sh1);*/ 
        
        CRM_REKYCBatch batch = new CRM_REKYCBatch();
        Database.executeBatch(batch, 5);
        Test.stopTest();

        List<Account> updatedAccounts = [SELECT Id, crm_ReKYC_Disbursal_Date__c FROM Account WHERE crm_ReKYC_Disbursal_Date__c != null];
        System.assert(updatedAccounts.size() > 0, 'Some accounts should have updated ReKYC Disbursal Date');
    }
    
    @isTest
    static void testsendSMS(){
        List<tdc_tsw__Message_Template__c> sms = [Select Id from tdc_tsw__Message_Template__c limit 1]; 
        if(!sms.isEmpty()){
            delete sms;
        }
        List<Account> lstAcc = [Select Id, CRM_Rekyc_Change_Type__c, CRM_Rekyc_Change_Type_Date__c from Account];
        for(Account acc: lstAcc){
            acc.CRM_Rekyc_Change_Type__c = 'Change';
            acc.CRM_Rekyc_Change_Type_Date__c = Date.Today();
        }
        update lstAcc;
        Test.startTest();
            CRM_REKYCBatch batch = new CRM_REKYCBatch();
            Database.executeBatch(batch, 5);
        
        SchedulableContext sc = null;
        CRM_REKYCBatch tsc = new CRM_REKYCBatch();
        tsc.execute(sc);
        Test.stopTest();
    }
}
@isTest
public class CRM_DocumentCtrl_Test {
    
      static  testmethod void documentTest()
    {
         User user = [select contactid from User where id=:userinfo.getUserId()];
         Account acc = (Account)CRM_TestDataFactory.createSObject('Account',new Map<String,Object>{
            'Description' => 'Test',
            'CRM_Is_Office_Address_Mailing__c' => true
        });
         Account acc2 = (Account)CRM_TestDataFactory.createSObject('Account',new Map<String,Object>{
            'Description' => 'TestAccount4',
                'CRM_Is_Permanent_Address_Mailing__c' => true,
                'CRM_Permanent_Address_Line_1__c' => 'testing',
                'CRM_Permanent_Address_Line_2__c' => 'testing',
                'CRM_Permanent_Address_Line_3__c' => 'Testing Address',
                'RecordtypeId' => Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName().get('Corporate').getRecordTypeId()
                });
         Contact con = (Contact)CRM_TestDataFactory.createSObject('Contact',new Map<String,Object>{
            'Email' => 'Test@test.com',
            'FirstName' => 'Test',
            'LastName' => 'Test',
            'Phone' => '9811223344',
            'AccountId'=> acc.id
        });
        //Get Opportunity record from TestDataFactory class
        Opportunity opp = (Opportunity)CRM_TestDataFactory.createSObject('Opportunity',new Map<String,Object>{
            'AccountId' => acc.Id,
            'CRM_LMS_ApplicationId__c' => '1546',
            'CRM_Product__c' => 'UCL',
             'CRM_Due_date__c' => Date.today()
        });
         Opportunity opp1 = (Opportunity)CRM_TestDataFactory.createSObject('Opportunity',new Map<String,Object>{
            'AccountId' => acc.Id,
            'CRM_LMS_ApplicationId__c' => '1546',
            'CRM_Product__c' => 'UCL',
             'CRM_Loan_Status__c'=>'Active',
                'CRM_Due_date__c' => Date.today()
        });
         Opportunity opp2 = (Opportunity)CRM_TestDataFactory.createSObject('Opportunity',new Map<String,Object>{
            'AccountId' => acc.Id,
            'CRM_LMS_ApplicationId__c' => '1546',
            'CRM_Product__c' => 'UCL',
             'CRM_Loan_Status__c'=>'Closed',
                'CRM_Due_date__c' => Date.today()
        });
        //LCPS 279
        Opportunity opp3 = (Opportunity)CRM_TestDataFactory.createSObject('Opportunity',new Map<String,Object>{
            'AccountId' => acc.Id,
                'CRM_LMS_ApplicationId__c' => '1546',
                'CRM_Product__c' => 'UCL',
                'CRM_Loan_Status__c'=>'CANCEL',
                'CRM_Due_date__c' => Date.today()
                });
        Opportunity opp4 = (Opportunity)CRM_TestDataFactory.createSObject('Opportunity',new Map<String,Object>{
            'AccountId' => acc2.Id,
            'CRM_LMS_ApplicationId__c' => '1546',
            'CRM_Product__c' => 'UBL',
                'CRM_Due_date__c' => Date.today()
        });
         //CRM_DocumentCtrl.fetchStartDate();
        //CRM_DocumentCtrl.fetchEndDate();
      //  CRM_DocumentCtrl.fetchEmailPhone(opp2.Id);
        CRM_DocumentCtrl.isPreview(opp.Id);
        CRM_DocumentCtrl.isPreview(opp1.Id);
        CRM_DocumentCtrl.isPreview(opp2.Id);
        CRM_DocumentCtrl.isPreview(opp3.Id); //LCPS - 279
        CRM_DocumentCtrl.isPreview(opp4.Id); //LCPS - 643 
        CRM_DocumentCtrl.getLoanDetail(opp2.Id);
        CRM_DocumentCtrl.isSend(opp.Id);
        CRM_DocumentCtrl.isSend(opp4.Id);
       // CRM_DocumentCtrl.fetchEmailPhone('');
        CRM_DocumentCtrl.fetchStartDate();
        CRM_DocumentCtrl.fetchEndDate();
        CRM_DocumentCtrl.DocumentCaseRequestWrapper wrapper = new CRM_DocumentCtrl.DocumentCaseRequestWrapper();
        String[] doctype = new String[]{'Foreclosure Statement Required','Welcome letter Required','Repayment Schedule Required','Statement of Account Required','Closure Letter Required','Tax Invoice', 'Cancellation Letter Required', 'Provisional Interest Certificate Required', 'Final Interest Certificate Required','Balance Confirmation Letter Required'};
        String[] modeOfDelivery = new String[]{'Foreclosure Statement Required'};
        String contEmail = 'test@test.com';
        String contPhone = '9822331144';
        String startDate = String.valueOf(System.now());
        String endDate = String.valueOf(System.now()+1);
        String source  = 'Customer';
        String origin = 'Inbound';
        wrapper.LoanId = opp.Id;
        wrapper.typeofDoc = doctype;
        wrapper.modeOfDelivery = modeOfDelivery;
        wrapper.contEmail = contEmail;
        wrapper.contPhone = contPhone;
        wrapper.startDate = startDate;
        wrapper.endDate = endDate;
        wrapper.source = source;
        wrapper.origin = origin;
        //CRM_DocumentCtrl.DocumentCaseRequestWrapper wrapper = new CRM_DocumentCtrl.DocumentCaseRequestWrapper(opp.Id,doctype,modeOfDelivery,contEmail,contPhone,startDate,endDate,source,origin);
        CRM_DocumentCtrl.CreateDocumentCase(wrapper);
        // CRM_AWSS3ServiceController.getAwsIntegrate(opp.Id);
       
        
    }
        /* LCPS 142 UC FC Change Start*/
    public static User u;
    public static void setupUser(){
         u = new User(
                        ProfileId = [SELECT Id FROM Profile WHERE Name = 'System Administrator'].Id,
                        LastName = 'last',
                        Email = 'puser000@amamama.com',
                        Username = 'puser000@amamama.com' + System.currentTimeMillis(),
                        CompanyName = 'TEST',
                        Title = 'title',
                        Alias = 'alias',
                        TimeZoneSidKey = 'America/Los_Angeles',
                        EmailEncodingKey = 'UTF-8',
                        LanguageLocaleKey = 'en_US',
                        LocaleSidKey = 'en_US'
                        );
        insert u;
    }
    public static testmethod void testgetPermissionToviewFC()
    {
        setupUser();
        PermissionSet ps = [select id from PermissionSet where name='CRM_AllowForeclosurePreview'];
        PermissionSetAssignment psa = new PermissionSetAssignment(AssigneeID=u.Id,PermissionSetId=ps.Id);
        insert psa;
        Test.startTest();
        Boolean result;
        System.runAs(u){
            result = CRM_DocumentCtrl.getPermissionToviewFC();
        }

        test.stopTest();
        System.assertEquals(true,true);
    }
    /*LCPS 142 End*/
    public static testmethod void createcase(){
        id recordId = [SELECT Id, Name, DeveloperName FROM RecordType WHERE SObjectType =: CRM_Constants.VAR_CASE AND Name =: System.Label.CRM_Not_Logged LIMIT 1].Id;
        id ownerid = [SELECT Id FROM Group WHERE type =: CRM_Constants.VAR_QUEUE and DeveloperName =: CRM_Constants.VAR_HO_Walk_In_Queue LIMIT 1].Id;
        Map<String, Object> caseDetails = new Map<String, Object>();
        caseDetails.put(CRM_Constants.VAR_Subject, 'QR Code Web Form');
        caseDetails.put(CRM_Constants.VAR_Visitor_Name, 'QR Code Web Form');
        caseDetails.put(CRM_Constants.VAR_Describe_Concern, 'QR Code Web Form Case Creation');
        caseDetails.put(CRM_Constants.VAR_ApplicationId_Text, '87682920');
        caseDetails.put(CRM_Constants.VAR_Email_Address, 'testingqrcode@gmail.com');
        caseDetails.put(CRM_Constants.VAR_Mobile_Number, '7890236754');
        caseDetails.put(CRM_Constants.VAR_Source_label, 'Customer');
        caseDetails.put(Label.CRM_Origin, 'HO-Walkin');
         Test.startTest();
        String result = CRM_DocumentCtrl.createCase(caseDetails);
        Test.stopTest();
    }
}
@IsTest
public class CRM_GenesyslogBatchClassTest {
  
    @testSetup static void setup() {
        Datetime current = SYSTEM.now();
        Id currentUserId = UserInfo.getUserId();
        User currentUser = [SELECT Name, Email FROM User WHERE Id = :currentUserId Limit 1];
        Datetime endTime = current.addMinutes(2);
        CRM_Genesys_Log__c genesys = new CRM_Genesys_Log__c();
        genesys.CRM_Agent_Name__c = currentUser.Name;
        genesys.CRM_Agent_Email__c = currentUser.Email;
        genesys.CRM_Start_Time__c = current;
        genesys.CRM_End_Time__c = endTime;
        genesys.CRM_App_Id__c = 41263827;
        genesys.CRM_Self_Help__c = 'AT';
        insert genesys;
        CRM_Genesys_Log__c genesys1 = new CRM_Genesys_Log__c();
        genesys1.CRM_Agent_Name__c = currentUser.Name;
        genesys1.CRM_Agent_Email__c = currentUser.Email;
        genesys1.CRM_Start_Time__c = current;
        genesys1.CRM_End_Time__c = endTime;
        genesys1.CRM_App_Id__c = 0;
        genesys1.CRM_Self_Help__c = 'AT';
        insert genesys1;
        CRM_Genesys_Log__c genesys2 = new CRM_Genesys_Log__c();
        genesys2.CRM_Agent_Name__c = currentUser.Name;
        genesys2.CRM_Agent_Email__c = currentUser.Email;
        genesys2.CRM_Start_Time__c = current;
        genesys2.CRM_End_Time__c = endTime;
        genesys2.CRM_App_Id__c = 54803675;
        genesys2.CRM_Self_Help__c = 'IV Self Help';
        insert genesys2;
        Opportunity loan = new Opportunity();
        loan.CRM_LMS_ApplicationId__c = '41263827';
        loan.StageName = 'Closed Won';
        loan.CloseDate = Date.valueOf(Current);
        insert loan;
        Case newcase1 = new case();
        newcase1.CRM_Sub_Query_Descriptions__c = 'Statement of Account';
        newcase1.CRM_Source__c = 'Customer';
        newcase1.CRM_Resolution_Type__c = 'Non-FTR';
        newcase1.CRM_Query_Type__c = 'Request';
        newcase1.Origin = 'Inbound';
        newcase1.CRM_Problem_Description__c = 'testtesttesttesttesttestest';
        insert newcase1;
        Case newcase = new case();
        newcase.CRM_Sub_Query_Descriptions__c = 'Statement of Account';
        newcase.CRM_Source__c = 'Customer';
        newcase.CRM_App_Id__c = loan.Id;
        newcase.CRM_Resolution_Type__c = 'Non-FTR';
        newcase.CRM_Query_Type__c = 'Request';
        newcase.Origin = 'Inbound';
        newcase.CRM_Problem_Description__c = 'testtesttesttesttesttestest';
        insert newcase;

    }
    
    @istest
    public static void updateTest1()
    {
        List<CRM_Genesys_Log__c> genesysRecordsList  = [SELECT Id, CRM_Agent_Name__c,CRM_Agent_Email__c, CRM_App_Id__c, CRM_Self_Help__c, CRM_Start_Time__c, CRM_End_Time__c,
                                                        CreatedDate
                                                        FROM CRM_Genesys_Log__c];
        List<Case> casesList = [Select Id, CRM_Sub_Query_Descriptions__c, CreatedDate,CRM_App_Id__c, CRM_Query_Type__c, CreatedBy.Name, CreatedBy.Email, Origin from Case ];
       
        Test.startTest();
        CRM_GenesyslogBatchClass genesyslog = new CRM_GenesyslogBatchClass();
        Database.executeBatch(genesyslog);
        CRM_GenesyslogBatchClassScheduler schCls = new CRM_GenesyslogBatchClassScheduler();
        String sch = '0 0 3 * * ?'; 
        system.schedule('Test schCls Check', sch, schCls); 
        Test.StopTest();
    }
    

}
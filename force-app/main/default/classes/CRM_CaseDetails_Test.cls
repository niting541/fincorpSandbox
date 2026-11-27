@isTest
public class CRM_CaseDetails_Test {
    @istest
    public static void setup() {
        Account acc = (Account)CRM_TestDataFactory.createSObject('Account',new Map<String,Object>{
            'Description' => 'Test',
                'CRM_Is_Office_Address_Mailing__c' => true
                });
        
        //Get Opportunity record from TestDataFactory class
        Opportunity opp = (Opportunity)CRM_TestDataFactory.createSObject('Opportunity',new Map<String,Object>{
            'AccountId' => acc.Id,
                'CRM_LAN_Loan_Account_No__c' => '1546'
                });
        Id UserID = UserInfo.getUserId();
        List<GroupMember> Login_User_Memberships =[SELECT Group.Name, GroupId FROM GroupMember WHERE UserOrGroupId =:UserID and Group.Type = 'Queue' LIMIT 1];
        id recordId = [select id, name  from RecordType  where SobjectType = 'Case' and name ='Retail'].id;
        String ownerId = UserID;
        Case caseRec = new Case();
        caseRec.CRM_Query_Descriptions__c='Charge Related Information';
        caseRec.CRM_Sub_Query_Descriptions__c='Processing of Refund';
        caseRec.Subject = 'Om Test';
        caseRec.RecordTypeId = recordId;
        caseRec.AccountId = acc.Id;
        caseRec.Status ='New';
        caseRec.Priority = 'Medium';
        caseRec.Origin = 'Email';
        caseRec.CRM_App_Id__c=opp.Id;
        caseRec.OwnerId=Login_User_Memberships[0].GroupId;
        insert caseRec;       
        Test.startTest();
        CRM_CaseDetails.updateCaseOwner(caseRec.Id);
        Test.stopTest();            
    }
    @istest
    public static void setup2() {
        Account acc = (Account)CRM_TestDataFactory.createSObject('Account',new Map<String,Object>{
            'Description' => 'Test',
                'CRM_Is_Office_Address_Mailing__c' => true
                });
        
        //Get Opportunity record from TestDataFactory class
        Opportunity opp = (Opportunity)CRM_TestDataFactory.createSObject('Opportunity',new Map<String,Object>{
            'AccountId' => acc.Id,
                'CRM_LAN_Loan_Account_No__c' => '1546'
                });
        
        Id UserID = UserInfo.getUserId();
        List<GroupMember> Login_User_Memberships1 =[SELECT Group.Name, GroupId FROM GroupMember WHERE UserOrGroupId =:UserID and Group.Type = 'Queue' LIMIT 1];
        List<GroupMember> Login_User_Memberships =[SELECT Group.Name, UserOrGroupId ,GroupId FROM GroupMember WHERE GroupId =:Login_User_Memberships1[0].GroupId and Group.Type = 'Queue' LIMIT 3];
        id recordId = [select id, name  from RecordType  where SobjectType = 'Case' and name ='Retail'].id;
        Case caseRec = new Case();
        caseRec.CRM_Query_Descriptions__c='Charge Related Information';
        caseRec.CRM_Sub_Query_Descriptions__c='Processing of Refund';
        caseRec.Subject = 'Om Test';
        caseRec.AccountId = acc.Id;
        caseRec.Status ='Old';
        caseRec.RecordTypeId = recordId;
        caseRec.Priority = 'Medium';
        caseRec.Origin = 'Email';
        caseRec.CRM_App_Id__c=opp.Id;
        caseRec.OwnerId=Login_User_Memberships[0].UserOrGroupId;
        insert caseRec;       
        Test.startTest();
        CRM_CaseDetails.updateCaseOwner(caseRec.Id);
        Test.stopTest();            
    }
    @istest
    public static void setup3() {
        Account acc = (Account)CRM_TestDataFactory.createSObject('Account',new Map<String,Object>{
            'Description' => 'Test',
                'CRM_Is_Office_Address_Mailing__c' => true
                });
        
        //Get Opportunity record from TestDataFactory class
        Opportunity opp = (Opportunity)CRM_TestDataFactory.createSObject('Opportunity',new Map<String,Object>{
            'AccountId' => acc.Id,
                'CRM_LAN_Loan_Account_No__c' => '1546'
                });
        Id UserID = UserInfo.getUserId();
        List<GroupMember> Login_User_Memberships =[SELECT Group.Name, GroupId FROM GroupMember WHERE UserOrGroupId =:UserID and Group.Type = 'Queue' LIMIT 1];
        id recordId = [select id, name  from RecordType  where SobjectType = 'Case' and name ='Retail'].id;
        String ownerId = UserID;
        Case caseRec = new Case();
        caseRec.CRM_Query_Descriptions__c='Charge Related Information';
        caseRec.CRM_Sub_Query_Descriptions__c='Processing of Refund';
        caseRec.Subject = 'Om Test';
        caseRec.AccountId = acc.Id;
        caseRec.Status ='New';
        caseRec.RecordTypeId = recordId;
        caseRec.Priority = 'Medium';
        caseRec.Origin = 'Email';
        caseRec.CRM_App_Id__c=opp.Id;
        caseRec.OwnerId=UserID;
        insert caseRec;       
        Test.startTest();
        CRM_CaseDetails.updateCaseOwner(caseRec.Id);
        Test.stopTest();            
    }
    @istest
    public static void setup4() {
        id accountrecordtypeId =[select id, name  from RecordType  where SobjectType = 'Account' and name ='Corporate'].id;
        Account acc = (Account)CRM_TestDataFactory.createSObject('Account',new Map<String,Object>{
            'Description' => 'Test',
                'RecordtypeId' => Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName().get('Corporate').getRecordTypeId(),
                'CRM_Is_Office_Address_Mailing__c' => true
                });
        system.debug(acc.RecordTypeId);
        //Get Opportunity record from TestDataFactory class
        Opportunity opp = (Opportunity)CRM_TestDataFactory.createSObject('Opportunity',new Map<String,Object>{
            'AccountId' => acc.Id,
                'CRM_LAN_Loan_Account_No__c' => '1546'
                });
        Id UserID = UserInfo.getUserId();
        
        List<GroupMember> Login_User_Memberships =[SELECT Group.Name, GroupId FROM GroupMember WHERE UserOrGroupId =:UserID and Group.Type = 'Queue' LIMIT 1];
        id recordId = [select id, name  from RecordType  where SobjectType = 'Case' and name ='Corporate'].id;
        String ownerId = UserID;
        Case caseRec = new Case();
        caseRec.CRM_Query_Descriptions__c='Charge Related Information';
        caseRec.CRM_Sub_Query_Descriptions__c='Processing of Refund';
        caseRec.Subject = 'Om Test';
        caseRec.CRM_Query_Type__c = 'Complaint';
        caseRec.RecordTypeId = recordId;
        caseRec.AccountId = acc.Id;
        caseRec.Status ='New';
        caseRec.Priority = 'Medium';
        caseRec.Origin = 'Email';
        caseRec.CRM_App_Id__c=opp.Id;
        caseRec.OwnerId=Login_User_Memberships[0].GroupId;
        insert caseRec;       
        Test.startTest();
        CRM_CaseDetails.updateCaseOwner(caseRec.Id);
        Test.stopTest();
    }
    @istest
    public static void setup5() {
        id accountrecordtypeId =[select id, name  from RecordType  where SobjectType = 'Account' and name ='Corporate'].id;
        Account acc = (Account)CRM_TestDataFactory.createSObject('Account',new Map<String,Object>{
            'Description' => 'Test',
                'RecordtypeId' => Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName().get('Corporate').getRecordTypeId(),
                'CRM_Is_Office_Address_Mailing__c' => true
                });
        system.debug(acc.RecordTypeId);
        //Get Opportunity record from TestDataFactory class
        Opportunity opp = (Opportunity)CRM_TestDataFactory.createSObject('Opportunity',new Map<String,Object>{
            'AccountId' => acc.Id,
                'CRM_LAN_Loan_Account_No__c' => '1546'
                });
        Id UserID = UserInfo.getUserId();
        id complaintqueue = [select id, name  from Group where DeveloperName = 'CRM_Corp_Complaint_Queue'].id;
        List<GroupMember> Login_User_Memberships =[SELECT Group.Name, GroupId FROM GroupMember WHERE UserOrGroupId =:complaintqueue and Group.Type = 'Queue' LIMIT 1];
        id recordId = [select id, name  from RecordType  where SobjectType = 'Case' and name ='Corporate'].id;
        String ownerId = UserID;
        Case caseRec = new Case();
        caseRec.CRM_Query_Descriptions__c='Charge Related Information';
        caseRec.CRM_Sub_Query_Descriptions__c='Processing of Refund';
        caseRec.Subject = 'Om Test';
        caseRec.CRM_Query_Type__c = 'Request';
        caseRec.RecordTypeId = recordId;
        caseRec.AccountId = acc.Id;
        caseRec.Status ='New';
        caseRec.Priority = 'Medium';
        caseRec.Origin = 'Email';
        caseRec.CRM_App_Id__c=opp.Id;
        caseRec.OwnerId= userId;
        insert caseRec;       
        Test.startTest();
        CRM_CaseDetails.updateCaseOwner(caseRec.Id);
        Test.stopTest();
    }
    @istest
    public static void setup7() {
        id accountrecordtypeId =[select id, name  from RecordType  where SobjectType = 'Account' and name ='Corporate'].id;
        Account acc = (Account)CRM_TestDataFactory.createSObject('Account',new Map<String,Object>{
            'Description' => 'Test',
                'RecordtypeId' => Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName().get('Corporate').getRecordTypeId(),
                'CRM_Is_Office_Address_Mailing__c' => true
                });
        system.debug(acc.RecordTypeId);
        //Get Opportunity record from TestDataFactory class
        Opportunity opp = (Opportunity)CRM_TestDataFactory.createSObject('Opportunity',new Map<String,Object>{
            'AccountId' => acc.Id,
                'CRM_LAN_Loan_Account_No__c' => '1546'
                });
        Id UserID = UserInfo.getUserId();
        
        id complaintqueue = [select id, name  from Group where DeveloperName = 'CRM_Corp_Complaint_Queue'].id;
        List<GroupMember> Login_User_Memberships =[SELECT Group.Name, GroupId FROM GroupMember WHERE GroupId =:complaintqueue and Group.Type = 'Queue' LIMIT 1];
        id recordId = [select id, name  from RecordType  where SobjectType = 'Case' and name ='Corporate'].id;
        String ownerId = UserID;
        Case caseRec = new Case();
        caseRec.CRM_Query_Descriptions__c='Charge Related Information';
        caseRec.CRM_Sub_Query_Descriptions__c='Processing of Refund';
        caseRec.Subject = 'Om Test';
        caseRec.CRM_Query_Type__c = 'Complaint';
        caseRec.RecordTypeId = recordId;
        caseRec.AccountId = acc.Id;
        caseRec.Status ='New';
        caseRec.Priority = 'Medium';
        caseRec.Origin = 'Email';
        caseRec.CRM_App_Id__c=opp.Id;
        caseRec.OwnerId= complaintqueue;
        insert caseRec;       
        Test.startTest();
        CRM_CaseDetails.updateCaseOwner(caseRec.Id);
        Test.stopTest();
    }
   
}
@isTest
public class CRM_RTO_Mail_Authenticaton_Test {
    @isTest
    static void RTOEmail() {
        // Create test data
        Account acc = (Account)CRM_TestDataFactory.createSObject('Account',new Map<String,Object>{
            'Description' => 'Test',
                'CRM_Is_Office_Address_Mailing__c' => true
                });
        
        //Get Opportunity record from TestDataFactory class
        Opportunity opp = (Opportunity)CRM_TestDataFactory.createSObject('Opportunity',new Map<String,Object>{
            'AccountId' => acc.Id,
                'CRM_Vehicle_Registration_No__c'=>'MH17AQ6688',
                'CRM_LAN_Loan_Account_No__c' => '1546'
                });
        Id UserID = UserInfo.getUserId();
        List<GroupMember> Login_User_Memberships =[SELECT Group.Name, GroupId FROM GroupMember WHERE UserOrGroupId =:UserID and Group.Type = 'Queue' LIMIT 1];
        
        String ownerId = UserID;
        Case caseRec = new Case();
        caseRec.CRM_Query_Descriptions__c='RTO_Authentication_Mail_Request';
        caseRec.CRM_Sub_Query_Descriptions__c='RTO_Authentication_Mail_Request';
        caseRec.Subject = 'Om Test MH17AQ6688';
        caseRec.AccountId = acc.Id;
        caseRec.Status ='New';
        caseRec.Priority = 'Medium';
        caseRec.Origin = 'Email';
        caseRec.CRM_App_Id__c=opp.Id;
        caseRec.OwnerId=Login_User_Memberships[0].GroupId;
        insert caseRec;   
        
        List<Case> testCases = new List<Case>{caseRec};
            
            // Test the SaveEmailData method
            Test.startTest();
        List<Case> resultCases = CRM_RTO_Mail_Authenticaton.validateRTODetails(testCases);
        Test.stopTest();
        
        // Verify the results
        
    }
   
}
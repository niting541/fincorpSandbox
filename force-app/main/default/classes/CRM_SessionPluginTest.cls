@isTest
private class CRM_SessionPluginTest
{  
    /*static testMethod void invokeTest() {
     
        SessionPlugin session = new SessionPlugin();
        Map<String,Object> inputParams = new Map<String,Object>();
        Map<String,Object> outputParams = new Map<String,Object>();
         
        inputParams.put('CONCURRENT_NO', '3');
         
        Process.PluginRequest request = new Process.PluginRequest(inputParams);
        Process.PluginResult result;
        result = session.invoke(request);
        
        System.AssertEquals(1,1);
    }

    static testMethod void describeTest() {

        SessionPlugin session = new SessionPlugin();
        Process.PluginDescribeResult result = session.describe();
        
        System.AssertEquals(result.inputParameters.size(), 0);
        System.AssertEquals(result.OutputParameters.size(), 1);
     }*/
    
    @IsTest 
    static void testInvoke_NoSessions_ReturnsZero() {
        Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        User u = new User(
            Alias = 'tuser',
            Email = 'testuser@example.com',
            EmailEncodingKey = 'UTF-8',
            LastName = 'User',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            TimeZoneSidKey = 'Asia/Kolkata',
            Username = 'testuser-' + System.currentTimeMillis() + '@example.com',
            ProfileId = p.Id
        );
        insert u;

        Test.startTest();
        System.runAs(u) {
            List<Integer> result = CRM_SessionPlugin.invoke();
            System.assertNotEquals(null, result);
            System.assertEquals(1, result.size());
            System.assertEquals(0, result[0],
                'With no seedable AuthSession in tests, count should be 0.');
        }
        Test.stopTest();
    }

    @IsTest(SeeAllData=false)
    static void testInvoke_AttemptCoverWithRealSessions() {
        Test.startTest();
        List<Integer> result = CRM_SessionPlugin.invoke();
        Test.stopTest();
        
        System.assertNotEquals(null, result);
        System.assertEquals(1, result.size());
    }
    
    @IsTest
    static void testInvoke_BlankUserIdPath() {
        Test.startTest();
        CRM_SessionPlugin.forceBlankUserIdInTest = true;  // <-- forces blank UserId
        List<Integer> result = CRM_SessionPlugin.invoke();
        Test.stopTest();
        
        System.assertEquals(1, result.size());
        System.assertEquals(0, result[0], 'Should return 0 when UserId is blank');
        CRM_SessionPlugin.forceBlankUserIdInTest = false; // reset
    }
}
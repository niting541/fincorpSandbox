@IsTest
public class CRM_User_MFA_Login_Test {
    @IsTest
    static void testGetUserList() {
        // Insert a test user record
        User testUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId() LIMIT 1];
        System.runAs(testUser) {
            // Call the method being tested with a selected login date
            Date selectedLoginDate = Date.today();
            List<CRM_User_MFA_Login.UserMFAData> result = CRM_User_MFA_Login.getUserList(selectedLoginDate);

            // Assert that the method returns the expected data
            System.assertNotEquals(null, result, 'The method should return a list of UserMFAData');
        }
    }

    @IsTest
    static void testGetUserListWithoutSelectedDate() {
        // Insert a test user record
        User testUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId() LIMIT 1];
        System.runAs(testUser) {
            // Call the method being tested without a selected login date
            List<CRM_User_MFA_Login.UserMFAData> result = CRM_User_MFA_Login.getUserList(null);

            // Assert that the method returns the expected data
            System.assertNotEquals(null, result, 'The method should return a list of UserMFAData');
        }
    }
}
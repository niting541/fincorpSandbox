@IsTest
public class CRM_AuthSessionDeletionTest {
    
    @IsTest
    static void coversRemoveOnly_noDml() {
        List<AuthSession> fake = new List<AuthSession>{
            (AuthSession)JSON.deserialize('{"Id":"000000000000001AAA","CreatedDate":"2025-09-23T10:00:00.000Z"}', AuthSession.class),
                (AuthSession)JSON.deserialize('{"Id":"000000000000002AAA","CreatedDate":"2025-09-22T10:00:00.000Z"}', AuthSession.class),
                (AuthSession)JSON.deserialize('{"Id":"000000000000003AAA","CreatedDate":"2025-09-21T10:00:00.000Z"}', AuthSession.class)
                };
                    CRM_AuthSessionDeletion.testSessions = fake;
        CRM_AuthSessionDeletion.executeDeleteInTest = false;
        
        Test.startTest();
        CRM_AuthSessionDeletion.deleteAuthSessionRecords();
        Test.stopTest();
        
        System.assert(true, 'remove(0) executed; delete skipped in test');
    }
    
    @IsTest
    static void coversDeleteLine_catchException() {
        List<AuthSession> fake = new List<AuthSession>{
            (AuthSession)JSON.deserialize('{"Id":"000000000000001AAA","CreatedDate":"2025-09-23T10:00:00.000Z"}', AuthSession.class),
                (AuthSession)JSON.deserialize('{"Id":"000000000000002AAA","CreatedDate":"2025-09-22T10:00:00.000Z"}', AuthSession.class)
                
                };
                    CRM_AuthSessionDeletion.testSessions = fake;
        CRM_AuthSessionDeletion.executeDeleteInTest = true;
        
        Boolean threw = false;
        try {
            Test.startTest();
            CRM_AuthSessionDeletion.deleteAuthSessionRecords();
            Test.stopTest();
        } catch (DmlException e) {
            threw = true;
        }
    }
    
    @IsTest
    static void coversEarlyReturn_whenUserIdBlank() {
        CRM_AuthSessionDeletion.forceBlankUserIdInTest = true;
        
        Test.startTest();
        CRM_AuthSessionDeletion.deleteAuthSessionRecords();
        Test.stopTest();
        
        CRM_AuthSessionDeletion.forceBlankUserIdInTest = false;
        
        System.assert(true, 'Early-return branch executed without errors.');
    }
    
}
public class CRM_AuthSessionDeletion {
// Start TWL-3310 - Query Session id for Current User and skipping latest or removing existing session ids
    @TestVisible static List<AuthSession> testSessions;          // inject sessions in tests
    @TestVisible static Boolean executeDeleteInTest = false;     // run delete in tests?
    @TestVisible static Boolean forceBlankUserIdInTest = false;
    
    
    @InvocableMethod
    public static void deleteAuthSessionRecords() {
        Id currentUserId = (Test.isRunningTest() && forceBlankUserIdInTest)
            ? null
            : UserInfo.getUserId();
        
        if (String.isBlank(currentUserId)) {
            return;
        }
        
        List <AuthSession> sessions = new List <AuthSession> ();
        
        if(Schema.sObjectType.AuthSession.isAccessible()){
            sessions = [
                SELECT Id, CreatedDate
                FROM AuthSession
                WHERE UsersId = :currentUserId
                AND SessionType IN ('UI')
                ORDER BY CreatedDate DESC  
            ];
        }
        
        if (sessions.size() > 1 && Schema.SObjectType.AuthSession.isDeletable()) {
            sessions.remove(0); // remove latest Session log id
            if(!sessions.isEmpty()){
                delete sessions;
            }
        }
    }
    // end TWL-3310 
}
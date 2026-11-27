public class CRM_SessionPlugin {
//Start TWL-3310 - Passing Current User No of Sessions to Apex Action  - Concurrent Session
    
    @TestVisible static Boolean forceBlankUserIdInTest = false;
    @InvocableMethod
    public static List<Integer> invoke()
    {   
        List<Integer> result = new List<Integer>();
        Integer nofSessions = 0;
        
        String userid = (Test.isRunningTest() && forceBlankUserIdInTest)
            ? null
            : UserInfo.getUserId();
        
        if (String.isBlank(userid)) {
            result.add(0);
            return result;
        }
        
        List<AuthSession> sessions = new List<AuthSession>();
        
        if(Schema.sObjectType.AuthSession.isAccessible()){
            sessions = [
                SELECT Id, ParentId, SessionType,CreatedDate
                FROM AuthSession
                WHERE UsersId = :userid ORDER BY CreatedDate DESC 
                LIMIT 200
            ];
        }
        
        for (AuthSession s : sessions){
            if(s.SessionType == 'UI') {
                nofSessions++;
            }
        }
        result.add(nofSessions);
        return result;
    }
    //End TWL-3310 
}
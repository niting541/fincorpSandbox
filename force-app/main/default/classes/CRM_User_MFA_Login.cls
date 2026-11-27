public without sharing class CRM_User_MFA_Login {

    @AuraEnabled(cacheable=true)
    public static List<UserMFAData> getUserList(Date selectedLoginDate) {

        List<UserMFAData> dataWrapperList = new List<UserMFAData>(); 
        List<LoginHistory> userLoginDate = new List<LoginHistory>();

        Map<ID, User> userData = new Map<ID, User>([SELECT id,FirstName, LastName, Profile.name,UserRole.name,IsActive, LastLoginDate, Email
                                                    FROM USER]);
        if(selectedLoginDate != null){
            DateTime startDT = (dateTime)selectedLoginDate;
            DateTime endDT = startDT.addDays(CRM_Constants.VAR_MFADAYS);
            
            userLoginDate = [SELECT id,Status,LoginTime,userID 
                            FROM LoginHistory 
                            WHERE LoginTime >=:startDT and LoginTime<:endDT 
                            ORDER BY LoginTime DESC 
                            LIMIT 50000];
        }
        
        else{
            userLoginDate = [SELECT id,Status,LoginTime,userID 
                            from LoginHistory 
                            WHERE LoginTime =LAST_N_DAYS:0 
                            ORDER BY LoginTime DESC 
                            LIMIT 50000];
        }

        for(LoginHistory loginData : userLoginDate){
            if(loginData.Status.EqualsIgnoreCase(CRM_Constants.VAR_MFA) && userData.containsKey(loginData.userID)){
                UserMFAData data = new UserMFAData();
                User userDetails = userData.get(loginData.userID);
                data.firstName = userDetails.firstName;
                data.lastName = userDetails.LastName;
                data.email = userDetails.email;
                data.loginTime = loginData.LoginTime;
                data.profileName = userDetails.Profile.name;
                data.roleName = userDetails.UserRole.name;
                dataWrapperList.add(data);
            }
        }
        return dataWrapperList;  
    }

    public class UserMFAData{
        @AuraEnabled
        public String firstName {get; set;}
        @AuraEnabled
        public String lastName {get; set;}
        @AuraEnabled
        public String profileName {get; set;}
        @AuraEnabled
        public String roleName {get; set;}
        @AuraEnabled
        public Datetime loginTime {get; set;}
        @AuraEnabled
        public String status {get; set;}
        @AuraEnabled
        public String email {get; set;}
    }
}
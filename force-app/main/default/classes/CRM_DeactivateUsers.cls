public class CRM_DeactivateUsers implements Schedulable{
    public static List<User> userToDeactivate;
    public static Integer lastLoginDays;
    public void execute(SchedulableContext ctx) {
        userDeactivation();    
    }
    public static void userDeactivation(){
        lastLoginDays = Integer.valueOf(Label.CRM_LastLoginDays);
        Date lastLoginDateDiff = Date.today().addDays(-Integer.valueOf(lastLoginDays)); 
        userToDeactivate = new List<User>();
        List<String> profileList = new List<String>{CRM_Constants.VAR_CASEWORKFLOW, CRM_Constants.VAR_CORPORATECASEWORKFLOW};
        List<User> inactiveUserCheck = [SELECT Id, createDdate, lastLoginDate, IsActive, userName 
                                        FROM User 
                                        WHERE Profile.name IN:profileList AND
                                        IsActive = TRUE AND
                                        (lastLoginDate <: lastLoginDateDiff OR lastLoginDate = null)];
                                        
        for(User usr : inactiveUserCheck){
            if((usr.lastLoginDate != null && usr.lastLoginDate < lastLoginDateDiff) || (usr.lastLoginDate == null && usr.createdDate < lastLoginDateDiff)){
                userToDeactivate.add(new User(id = usr.id, IsActive = false));    
            }   
        }
        
        if(userToDeactivate != null && userToDeactivate.size() > 0){
            Database.Update(userToDeactivate, false);
        }
    }
}
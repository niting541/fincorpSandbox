public class countBusinessDays{
    
    public static Integer count = 0;
    public static List<User> userToDeactivate;
    
    public static void userDeactivation(){
    
        userToDeactivate = new List<User>();
        
        BusinessHours b = [SELECT Id 
                           FROM BusinessHours 
                           WHERE IsDefault = true limit 1];
                           
        List<User> inactiveUserCheck = [SELECT id, createDdate, lastLoginDate, IsActive, userName 
                                        FROM User 
                                        WHERE IsActive = TRUE LIMIT 2];
                                        
        for(User u: inactiveUserCheck){
            dataProcess(u, b);    
        }
        
        system.debug('userToDeactivate====================>'+userToDeactivate);
        
        if(userToDeactivate != null && userToDeactivate.size() > 0){
            Database.Update(userToDeactivate, false);
        }
        
    }
    
    public static void dataProcess(User u, BusinessHours b){  
        //Datetime startDate = DateTime.newInstance(2024, 8, 13, 12, 30, 0).addDays(1);
        system.debug('laslogindate of user============'+u.lastLoginDate);
        system.debug('createdDate==============='+u.createDdate);
        system.debug('userName'+u.username);
        UserDataWrapper data = new UserDataWrapper();
        data.count = 0;
        system.debug('count========'+data.count);
        Datetime startDate;
        
        if(u.lastLoginDate != null){
            data.startDate = DateTime.newInstance(u.lastLoginDate.year(), u.lastLoginDate.month(), u.lastLoginDate.day(), 12, 30, 0).addDays(1);    
        }
        else if(u.createdDate != null){
            data.startDate = DateTime.newInstance(u.createDdate.year(), u.createDdate.month(), u.createDdate.day(), 12, 30, 0).addDays(1);
        }
        
        system.debug('startDate====================>'+data.startDate);
        data.endDate = data.startDate.addDays(10);
        system.debug('EndDate====================>'+data.endDate);
        data.bHours = b; 
        data.u = u;
        data = calculation(data);
        //count = data.count;
        
        system.debug('count========'+data.count);
        
        if(data.count != 10){
            data.endDate = data.endDate.addDays(10-data.Count);  
            data.check = true;
            calculation(data);            
        } 
                
    }
    
    public static UserDataWrapper calculation(UserDataWrapper userData){
        count = userData.count;
        while(userData.startDate <= userData.endDate){
            if(BusinessHours.isWithin(userData.bHours.Id, userData.startDate)){
                count++;
            }
            userData.startDate = userData.startDate.addDays(1);  
        }
        
       /* while(count != 10){
            if(BusinessHours.isWithin(userData.bHours.Id, userData.startDate)){
                count++;
                userData.startDate = userData.startDate.addDays(1);
            }
        }   */ 
        
         
        //UserDataWrapper u = new UserDataWrapper();
        if(userData.check != null && userData.check == TRUE && userData.startDate < dateTime.now()){
            system.debug('10th working day is ========>'+userData.startDate);
            userToDeactivate.add(new User(id = userData.u.id, IsActive = false));
        }
        userData.count = count;
        return userData;    
    }
    
    public class UserDataWrapper {
        public Integer count = 0;
        public Boolean check;
        public DateTime startDate;
        public DateTime endDate;
        public BusinessHours bHours;
        public User u;
        
    }
    
}
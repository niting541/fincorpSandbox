@isTest
public class CRM_EmailDataController_Test {
    private static testMethod void TestforCRM_CreateEmail_Message(){
        EmailMessage msg = new EmailMessage();
        msg.TextBody = 'Test Email';
        msg.Subject = 'Test Email';
        insert msg;
        CRM_EmailDataController.getEmail(msg.Id);
        try{
            delete msg;
        }
        catch(exception e){
            
        }
    }
    
}
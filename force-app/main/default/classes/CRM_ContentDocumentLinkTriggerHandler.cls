public class CRM_ContentDocumentLinkTriggerHandler implements ITriggerHandler {

    public static Boolean TriggerDisabled = false;
    public static Boolean recursiveCheck = true;
    /*****************************************************
    * Method Name: IsDisabled 
    * Author     : 
    * Description: This method is used to disable trigger as per custom setting
    * Created Date: 07/10/2024
    * Related Component : 
    *****************************************************/
    public Boolean IsDisabled() {
       //String profileId = userinfo.getProfileId();
       //CRM_Trigger_Execution_Handler__c isDisabled = CRM_Trigger_Execution_Handler__c.getInstance(profileId);
       return false;
    }

    /*****************************************************
    * Method Name: BeforeInsert
    * Author     : 
    * Description: This method is used to run on before insert trigger context
    * Created Date: 07/10/2024
    * Related Component : 
    *****************************************************/
    public void BeforeInsert(List < SObject > newItems) {
        CRM_ContentDocumentLinkTriggerExecution.filePermission((ContentDocumentLink[]) newItems);
    }

   /* ****************************************************
    * Method Name: BeforeUpdate
    * Author     : 
    * Description: This method is used to run on before update trigger context
    * Created Date: 07/10/2024
    * Related Component : 
    **************************************************** */

    public void BeforeUpdate(Map < Id, SObject > newItems, Map < Id, SObject > oldItems) {
        CRM_ContentDocumentLinkTriggerExecution.filePermission(Trigger.new);    
    }
    /*****************************************************
    * Method Name: BeforeDelete
    * Author     : 
    * Description: This method is used to run on before delete trigger context
    * Created Date: 07/10/2024
    * Related Component : 
    *****************************************************/

    public void BeforeDelete(Map < Id, SObject > oldItems) {



    }
    /*****************************************************
    * Method Name: AfterInsert
    * Author     : 
    * Description: This method is used to run on after insert trigger context
    * Created Date: 07/10/2024
    * Related Component : 
    *****************************************************/

    public void AfterInsert(Map < Id, SObject > newItems) {
           
    }
    /*****************************************************
    * Method Name: AfterUpdate
    * Author     : 
    * Description: This method is used to run on after update trigger context
    * Created Date: 07/10/2024
    * Related Component : 
    *****************************************************/
    public void AfterUpdate(Map < Id, SObject > newItems, Map < Id, SObject > oldItems) {
          
    }
    /*****************************************************
    * Method Name: AfterDelete
    * Author     : 
    * Description: This method is used to run on after delete trigger context
    * Created Date: 07/10/2024
    * Related Component : 
    *****************************************************/   
    public void AfterDelete(Map < Id, SObject > oldItems) {

    }
    /*****************************************************
* Method Name: AfterUndelete
* Author     : 
* Description: This method is used to run on after undelete trigger context
* Created Date: 07/10/2024
* Related Component : 
*****************************************************/ 
    public void AfterUndelete(Map < Id, SObject > oldItems) {

    }  
}
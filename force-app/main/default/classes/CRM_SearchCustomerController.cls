/*************************************
Class Name: CRM_SearchCustomer
Author Name: Ritesh Jaiswal
Created Date: 21 May
Descrition: To search the customer on the basis of phone
*************************************/
public class CRM_SearchCustomerController {
  @AuraEnabled(cacheable=true)
  public static List<Account> SearchCustomerByPhone(String TelephoneNumber) {
    List<Account> accountList = new List<Account>();  
    accountList = [Select Id, Phone,name From Account where Phone=:TelephoneNumber]; 
    return accountList;
  }
}
@istest
public class Update_Attachment_On_Case_ExecutionTest {
    @istest
    public static void updateParentOnEmailMessageTest() {
        Account acc = (Account)CRM_TestDataFactory.createSObject('Account',new Map<String,Object>{
            	'Description' => 'Test',
                'CRM_Is_Office_Address_Mailing__c' => true,
                'RecordtypeId' => Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName().get('Retail').getRecordTypeId()
          });
        acc.PersonEmail='test@gmail.com';
        update acc;
        //Get Opportunity record from TestDataFactory class
        Opportunity opp = (Opportunity)CRM_TestDataFactory.createSObject('Opportunity',new Map<String,Object>{
            	'AccountId' => acc.Id,
                'CRM_LAN_Loan_Account_No__c' => '1546',
                'CRM_Deal_Id__c' => 'DEAL1234'
                });
        Case caseRec = (Case)CRM_TestDataFactory.createSObject('Case',new Map<String,Object>{
            	'BusinessHoursId' => '  ',
                'CRM_Problem_Description__c' => CRM_Constants.VAR_DESCRIPTION_WELCOME_LETTER,
                'CRM_Sub_Query_Descriptions__c' => CRM_Constants.VAR_DOC_TYPE_WELCOME,
                'CRM_Query_Descriptions__c' => CRM_Constants.VAR_ACTIVITY_TYPE_GENERATE_DOCUMENT,
                'Status' => CRM_Constants.VAR_LOAN_STATUS_WORKING,
                'CRM_Source__c' => CRM_Constants.VAR_SOURCE_TYPE_CUSTOMER,
                'CRM_Query_Type__c' => CRM_Constants.VAR_QUERY_TYPE_REQUEST,
                'CRM_App_Id__c' => opp.Id ,
                'AccountId' => acc.Id,
                'Origin' => 'Email',
                'CRM_Auto_Closure__c' => true,
                'CRM_Resolution_Type__c' => CRM_Constants.VAR_RESOLUTION_TYPE_NONFTR,
                'CRM_Document_Public_Url__c'=>'test.com',
                'CRM_Mode_of_Delivery__c'=>'Email;SMS',
                'CRM_Call_Back_No__c'=>'1234567890'
                });
        EmailMessage emailRec = (EmailMessage)CRM_TestDataFactory.createSObject('EmailMessage',new Map<String,Object>{
            'Subject'  => 'Case via Email complain',
                'TextBody'  =>'New complain',
                'ParentId'  => caseRec.Id                
                });
        EmailMessage emailRecChild = (EmailMessage)CRM_TestDataFactory.createSObject('EmailMessage',new Map<String,Object>{
            	'Subject'  => 'Case via Email complain',
                'TextBody'  =>'New complain',
                'ParentId'  => caseRec.Id,
                'CRM_Past_Message_Id__c'  => emailRec.Id
                });
        
        Attachment testAttachment = new Attachment();
        testAttachment.Name = 'Test Attachment';
        testAttachment.Body = Blob.valueOf('Test attachment content');
        testAttachment.ParentId = emailRec.Id; // Assign the parent record's Id
        testAttachment.ContentType = 'text/plain';
        insert testAttachment;
        
        Update_Attachment_On_Case_Handler handlerCls = new Update_Attachment_On_Case_Handler();
        handlerCls.BeforeUpdate(null,null);
        handlerCls.BeforeDelete(null);
        handlerCls.AfterInsert(null);
        handlerCls.AfterUpdate(null,null);
        handlerCls.AfterDelete(null);
        handlerCls.AfterUndelete(null);
        
        List<EmailMessage> emailList = [SELECT Id FROM EmailMessage WHERE Id = :emailRec.Id];
        Assert.areEqual(0, emailList.size(), 'emailList size should be equal to 0');
    }
    
}
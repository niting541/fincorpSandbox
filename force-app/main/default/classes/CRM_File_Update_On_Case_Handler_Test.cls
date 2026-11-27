@istest
public class CRM_File_Update_On_Case_Handler_Test {
    @istest
    public static void updateParentOnEmailMessageTest() {
        // Added by Sadanand LCPS-794
        Account acc = (Account)CRM_TestDataFactory.createSObject('Account',new Map<String,Object>{
            'Description' => 'Test',
                'CRM_Is_Office_Address_Mailing__c' => true
                });
        //Get Opportunity record from TestDataFactory class
        Opportunity opp = (Opportunity)CRM_TestDataFactory.createSObject('Opportunity',new Map<String,Object>{
            'AccountId' => acc.Id,
            'CRM_LMS_ApplicationId__c' => '5289486',
                'CRM_LAN_Loan_Account_No__c' => 'KSBTWL00100004089000'
                });
        Contact con = (Contact)CRM_TestDataFactory.createSObject('Contact',new Map<String,Object>{
            'Email' => 'Test@test.com',
                'FirstName' => 'Test',
                'LastName' => 'Test',
                'Phone' => '9811223344',
                'AccountId'=> acc.id
                });
        Case caseRec = (Case)CRM_TestDataFactory.createSObject('Case',new Map<String,Object>{
            'BusinessHoursId' => '  ',
                'Status' => 'New',
                'CRM_Query_Type__c' => 'Request',
                'CRM_Problem_Description__c' => 'Test case Test caseTest caseTest caseTest caseTest caseTest caseTest ',
                'AccountId' => acc.Id,
                'ContactId' => con.Id,
                'RecordTypeId'=> Schema.SObjectType.Case.getRecordTypeInfosByName().get(System.Label.CRM_Corp_Not_Logged).getRecordTypeId()
                });
        // Added by Sadanand LCPS-794 till here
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
        ContentVersion cv = new ContentVersion();
        cv.Title = 'Test Document';
        cv.PathOnClient = 'TestDocument.pdf';
        cv.VersionData = Blob.valueOf('Test Content');
        cv.IsMajorVersion = true;
        Insert cv;
        
        //Get Content Documents
        Id conDocId = [SELECT ContentDocumentId FROM ContentVersion WHERE Id =:cv.Id].ContentDocumentId;
        
        //Create ContentDocumentLink 
        ContentDocumentLink cdl = New ContentDocumentLink();
        cdl.LinkedEntityId = emailRec.Id;
        cdl.ContentDocumentId = conDocId;
        cdl.shareType = 'V';
        Insert cdl;
        ContentVersion cv2 = new ContentVersion();
        cv2.Title = 'Test Document';
        cv2.PathOnClient = 'TestDocument.pdf';
        cv2.VersionData = Blob.valueOf('Test Content');
        cv2.IsMajorVersion = true;
        cv2.ContentDocumentId = conDocId;
        Insert cv2;
        
        CRM_File_Update_On_Case_Handler handlerCls = new CRM_File_Update_On_Case_Handler();
        handlerCls.BeforeUpdate(null,null);
        handlerCls.BeforeDelete(null);
        handlerCls.BeforeInsert(null);
        handlerCls.AfterUpdate(null,null);
        handlerCls.AfterDelete(null);
        handlerCls.AfterUndelete(null);
        CRM_ContentVersionTriggerHandler handlerCls2 = new CRM_ContentVersionTriggerHandler();

        handlerCls2.BeforeDelete(null);
        handlerCls2.BeforeInsert(null);
        handlerCls2.AfterUpdate(null,null);
        handlerCls2.AfterDelete(null);
        handlerCls2.AfterUndelete(null);
    }
}
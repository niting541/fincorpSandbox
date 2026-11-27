@isTest
public class CRM_Update_PDD_Details_Test {
    
    @testSetup static void setupMethod() {
        Id userID = UserInfo.getUserId();
        String ownerId = userID;
        Case cas = (Case)CRM_TestDataFactory.createSObject('Case',new Map<String,Object>{
            'BusinessHoursId' => '  ',
                'CRM_Problem_Description__c' => 'Test case 1.........',
                'CRM_Sub_Query_Descriptions__c' => 'NOC Required',
                'CRM_Query_Descriptions__c' => 'NOC',
                'Status' => 'Customer Pending',
                'Subject' => 'Om Test MH17AQ6688',
                'CRM_Source__c' => 'Email',
                'Origin' => 'Email',
                'CRM_Query_Type__c' => 'Request',
                'CRM_Case_Action__c' => ' ',
                'CRM_PDD_Link_Updated__c' => false
                });
        
    }
    static testMethod void method1(){
         Test.startTest();
        
        Case cas1 = [SELECT id, CreatedDate, CRM_Case_Action__c, CRM_PDD_Link_Updated__c  from Case where CRM_Sub_Query_Descriptions__c = 'NOC Required' limit 1];
        string casid = cas1.id;
        String stringToPass = '{"chesNo": "1234","engNO": "564747","regNo": "5363737","caseid": "' + casid + '", "fileName": "Test", "base64Data": "test"}';
        
       
        CRM_Update_PDD_Details.updateCase(stringToPass);
        Test.stopTest();       
    }
    static testMethod void method2(){
        Case cas1 = [SELECT id, CreatedDate, CRM_Case_Action__c, CRM_PDD_Link_Updated__c  from Case where CRM_Sub_Query_Descriptions__c = 'NOC Required' limit 1];
        cas1.CRM_PDD_Link_Updated__c = true;
        update cas1;
        string casid = cas1.id;
        String stringToPass = '{"chesNo": "1234","engNO": "564747","regNo": "5363737","caseid": "' + casid + '", "fileName": "Test", "base64Data": "test"}';
        
        Test.startTest();
        CRM_Update_PDD_Details.updateCase(stringToPass);
        Test.stopTest();         
    }
    static testMethod void method3(){
        Case cas1 = [SELECT id, CreatedDate, CRM_Case_Action__c, CRM_PDD_Link_Updated__c  from Case where CRM_Sub_Query_Descriptions__c = 'NOC Required' limit 1];
        String stringToPass = '{"chesNo": "1234","engNO": "564747","regNo": "5363737","caseid": "67876789", "fileName": "Test", "base64Data": "test"}';
        
        Test.startTest();
        CRM_Update_PDD_Details.updateCase(stringToPass);
        Test.stopTest(); 
    }
}
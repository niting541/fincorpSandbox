@isTest
public class CRM_LoggerUtil_Test {
    
      static  testmethod void LoggerTest(){
       
        Account acc = (Account)CRM_TestDataFactory.createSObject('Account',new Map<String,Object>{
            'Description' => 'Test',
            'CRM_Is_Office_Address_Mailing__c' => true
        });
        //Get Opportunity record from TestDataFactory class
        Opportunity opp = (Opportunity)CRM_TestDataFactory.createSObject('Opportunity',new Map<String,Object>{
            'AccountId' => acc.Id,
            'CRM_LAN_Loan_Account_No__c' => '1546'
        });
        Case caseRec = new Case();
        caseRec.Subject = 'Om Test';
        caseRec.AccountId = acc.Id;
        caseRec.Status ='New';
        caseRec.Priority = 'Medium';
        caseRec.Origin = 'Email';
        insert caseRec;
       
        Departmental_Task__c depatTaskRec = (Departmental_Task__c)CRM_TestDataFactory.createSObject('Departmental_Task__c',new Map<String,Object>{
                'CRM_CaseId__c'  => caseRec.Id ,
                'CRM_AccountId__c'  =>acc.Id,
                'CRM_Integration_Status__c'  => 'Success'           
                });  
          
      List<CRM_WebService__mdt> serviceDetails = [SELECT Id, CRM_AuthorizationType__c, CRM_Call_Back_URL__c, CRM_ClientPassword__c,
                                                       CRM_ClientUsername__c, CRM_Client_Id__c, CRM_Client_Secret_Key__c, CRM_ContentType__c,
                                                       CRM_Field_Name__c, CRM_Header__c, CRM_JSONBody2__c, CRM_JSONBody__c, CRM_Login_Domain_URL__c, 
                                                       CRM_Mock_Response__c, CRM_RequestType__c, CRM_ServiceEndPoint__c, CRM_Service_URL__c, CRM_TimeOutPeriod__c, 
                                                       CRM_WebService_Grant_Type__c, CRM_DateFormat__c, CRM_isLogEnabled__c, CRM_isMock__c, CRM_isRequestId__c, MasterLabel, DeveloperName 
                                                    FROM CRM_WebService__mdt WHERE MasterLabel ='CRM_Loan_Insurance_Detail'];
       HttpResponse response = new HttpResponse();
       response.setBody('{"dummyResponse":"response"}');
       CRM_LoggerUtil.CRM_ApiParameterModel obj = new CRM_LoggerUtil.CRM_ApiParameterModel();   
       obj.flowName = 'Dummy Flow Name';   
       obj.apiDetails  = serviceDetails[0];
       obj.response = response;
       obj.loanId = opp.Id;
       obj.caseId = caseRec.Id;
       obj.deptTaskId = depatTaskRec.Id;
       CRM_LoggerUtil.apiIntegrationLog(obj,true);
       Map<String,String> apiParameters = new Map<String,String>();
       apiParameters.put('test', '1');
  
      CRM_LoggerUtil.CRM_ApiParameterModel obj1 = new CRM_LoggerUtil.CRM_ApiParameterModel(obj.response.getBody(),obj.flowName,apiParameters,obj.response,serviceDetails[0],opp.Id,caseRec.Id,depatTaskRec.Id );  
      CRM_LoggerUtil.CRM_ApiParameterModel obj2 = new CRM_LoggerUtil.CRM_ApiParameterModel(obj.response.getBody(),obj.flowName,apiParameters,obj.response,serviceDetails[0]);  
       
        
    }

}
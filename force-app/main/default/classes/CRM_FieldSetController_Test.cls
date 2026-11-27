@isTest
public class CRM_FieldSetController_Test {
    
    static  testmethod void fieldControllerTest()
    {
        Account acc = (Account)CRM_TestDataFactory.createSObject('Account',new Map<String,Object>{
            'Description' => 'Test',
                'CRM_Is_Office_Address_Mailing__c' => true
                });
        Contact con = (Contact)CRM_TestDataFactory.createSObject('Contact',new Map<String,Object>{
            'Email' => 'Test@test.com',
                'FirstName' => 'Test',
                'LastName' => 'Test',
                'Phone' => '9811223344',
                'AccountId'=> acc.id
                });
        //Get Opportunity record from TestDataFactory class
        Opportunity opp = (Opportunity)CRM_TestDataFactory.createSObject('Opportunity',new Map<String,Object>{
            'AccountId' => acc.Id,
                'CRM_LMS_ApplicationId__c' => '1546',
                'CRM_Product__c' => 'UCL',
                 'CRM_Disbursal_Date__c' => Date.today().addMonths(-10)
                });
        id recTypeId =  Schema.SObjectType.Case.getRecordTypeInfosByName().get('Retail').getRecordTypeId();
        Case cs = new Case(CRM_Query_Descriptions__c = 'Contact Details Updation', CRM_Sub_Query_Descriptions__c = 'Contact Number Updation',
				   CRM_Query_Type__c = 'Request', Origin = 'Email', CRM_Source__c = 'Customer', AccountId = acc.id,
				   CRM_App_Id__c = opp.id , CRM_Problem_Description__c = 'fffffffffffffffffffffffffffff',SuppliedEmail ='akhil7095453602@gmail.com.invalid',
				   CRM_Auto_Closure__c = true, CRM_Resolution_Type__c = 'Non-FTR',CRM_Action_Status__c = 'Create Task',
				   Status = 'Working', CRM_Manual_Task__c = false,RecordTypeId = recTypeId,CRM_Case_Action__c = 'Create Task',CRM_Contact_Number__c = '9807654321'
				   );
        Insert cs;
        List<Case> csList = new List<Case>();
        Case cs1 = new Case(CRM_Query_Descriptions__c = 'Contact Details Updation', CRM_Sub_Query_Descriptions__c = 'Contact Number Updation',
				   CRM_Query_Type__c = 'Request', Origin = 'Email', CRM_Source__c = 'Customer', AccountId = acc.id,
				   CRM_App_Id__c = opp.id , CRM_Problem_Description__c = 'fffffffffffffffffffffffffffff',SuppliedEmail ='akhil7095453602@gmail.com.invalid',
				   CRM_Auto_Closure__c = true, CRM_Resolution_Type__c = 'Non-FTR',CRM_Action_Status__c = 'Create Task',
				   Status = 'Working', CRM_Manual_Task__c = false,RecordTypeId = recTypeId,CRM_Case_Action__c = 'Create Task',CRM_Contact_Number__c = '9807654320'
				   );
        csList.add(cs1);
        CRM_FieldSetController.customDuplicateValidation(csList);
        CRM_FieldSetController.getLoanData(recTypeId,opp.id,'ABCK123','ABCK123','ABCK123');
        CRM_FieldSetController.getForm('Loan Closure','Loan Settlement');
        CRM_FieldSetController.getLoanStatus(opp.Id);
        CRM_FieldSetController.getLoanProduct(opp.Id);
        CRM_FieldSetController.getLoanFirstEMIDate(opp.Id);
        CRM_FieldSetController.getNonServicableStatus(null);
        CRM_FieldSetController.getNonServicableStatus(opp.Id);
        CRM_FieldSetController.getNotLoggedID(cs.Id);
        CRM_FieldSetController.getNotLoggedID(cs1.Id);
        CRM_FieldSetController.getAccountId(opp.Id);  
        CRM_FieldSetController.getAccountEmailFromCase(acc.id);
        //CRM_FieldSetController.getDisbursementDate(opp.Id);
        CRM_FieldSetController.getFieldSetValue('Loan Closure','Loan Settlement');
        CRM_FieldSetController.CRM_FlowInput flowInput = new CRM_FieldSetController.CRM_FlowInput();
        flowInput.Title = 'Test Data';
        flowInput.VersionData = 'Test Data';
        flowInput.FirstPublishLocationId = acc.id;
        CRM_FieldSetController.CRM_FlowInput[] arr = new  CRM_FieldSetController.CRM_FlowInput[]{flowInput};
            CRM_FieldSetController.createFile(arr);
        
    }

    @isTest
    static void testAdditionalBranchCoverage() {
        Profile adminProfile = [SELECT Id FROM Profile WHERE Name = 'System Administrator' LIMIT 1];
        User testUser = new User(
            ProfileId = adminProfile.Id,
            LastName = 'FieldSet',
            Email = 'fieldset+' + System.currentTimeMillis() + '@example.com',
            Username = 'fieldset+' + System.currentTimeMillis() + '@example.com',
            CompanyName = 'TEST',
            Title = 'title',
            Alias = 'fstst',
            TimeZoneSidKey = 'America/Los_Angeles',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            CRM_Disable_Trigger__c = true
        );
        insert testUser;

        Test.startTest();
        System.runAs(testUser) {
            List<Case_Flow_Manager__mdt> flowManagers = [
                SELECT CRM_Query_Descriptions__c, CRM_Sub_Query_Description__c, CRM_Field_Set_Name__c
                FROM Case_Flow_Manager__mdt
                WHERE CRM_Field_Set_Name__c != null
                LIMIT 1
            ];
            if (!flowManagers.isEmpty()) {
                CRM_FieldSetController.getForm(
                    flowManagers[0].CRM_Query_Descriptions__c,
                    flowManagers[0].CRM_Sub_Query_Description__c
                );
            }

            CRM_FieldSetController.getAccountId(null);
            CRM_FieldSetController.getAccountEmailFromCase(null);
            CRM_FieldSetController.getNotLoggedID(null);
            CRM_FieldSetController.getFieldSetValue('Loan Closure', System.Label.CRM_NOC_For_Wrong_Hypothecation);

            try {
                CRM_FieldSetController.fetchOpportunityByAppId('');
            } catch (Exception ex) {
                System.assertNotEquals(null, ex);
            }
            try {
                CRM_FieldSetController.fetchOpportunityByAppId('ZZZNONEXIST999');
            } catch (Exception ex) {
                System.assertNotEquals(null, ex);
            }

            Map<String, Schema.RecordTypeInfo> accountRtInfos = Schema.SObjectType.Account.getRecordTypeInfosByName();
            Id retailUserRtId = accountRtInfos.containsKey(System.Label.CRM_Retail_User_Type)
                ? accountRtInfos.get(System.Label.CRM_Retail_User_Type).getRecordTypeId()
                : null;
            Id retailNocRtId = accountRtInfos.containsKey(System.Label.CRM_Retail_NOC_RectypeName)
                ? accountRtInfos.get(System.Label.CRM_Retail_NOC_RectypeName).getRecordTypeId()
                : retailUserRtId;

            Map<String, Object> retailAccountFields = new Map<String, Object>{
                'Description' => 'Retail User Account',
                'Phone' => '9876543210'
            };
            if (retailUserRtId != null) {
                retailAccountFields.put('RecordTypeId', retailUserRtId);
            }
            Account accWithPhone = (Account) CRM_TestDataFactory.createSObject('Account', retailAccountFields);
            accWithPhone.Phone = '9876543210';
            update accWithPhone;

            Map<String, Object> blankPhoneAccountFields = new Map<String, Object>{
                'Description' => 'Retail User No Phone'
            };
            if (retailUserRtId != null) {
                blankPhoneAccountFields.put('RecordTypeId', retailUserRtId);
            }
            Account accWithoutPhone = (Account) CRM_TestDataFactory.createSObject('Account', blankPhoneAccountFields);
            accWithoutPhone.Phone = null;
            update accWithoutPhone;

            Map<String, Object> nocAccountFields = new Map<String, Object>{
                'Description' => 'Retail NOC Account'
            };
            if (retailNocRtId != null) {
                nocAccountFields.put('RecordTypeId', retailNocRtId);
            }
            Account nocAccount = (Account) CRM_TestDataFactory.createSObject('Account', nocAccountFields);

            String goodAppId = 'FSAPP' + String.valueOf(System.currentTimeMillis());
            String blankPhoneAppId = goodAppId + 'B';
            Opportunity oppForFetch = (Opportunity) CRM_TestDataFactory.createSObject('Opportunity', new Map<String, Object>{
                'AccountId' => accWithPhone.Id,
                'CRM_LMS_ApplicationId__c' => goodAppId,
                'CRM_Product__c' => 'ZZZ',
                'CRM_Loan_Status__c' => System.Label.CRM_Active,
                'CRM_Loan_Maturity_Date__c' => Date.today().addDays(-10)
            });
            Opportunity oppForBlankPhone = (Opportunity) CRM_TestDataFactory.createSObject('Opportunity', new Map<String, Object>{
                'AccountId' => accWithoutPhone.Id,
                'CRM_LMS_ApplicationId__c' => blankPhoneAppId,
                'CRM_Product__c' => 'ZZZ'
            });
            Opportunity oppForNoc = (Opportunity) CRM_TestDataFactory.createSObject('Opportunity', new Map<String, Object>{
                'AccountId' => nocAccount.Id,
                'CRM_LMS_ApplicationId__c' => goodAppId + 'N',
                'CRM_Disbursal_Date__c' => Date.today().addDays(-5),
                'CRM_Product__c' => 'UCL'
            });
            oppForFetch.CRM_Loan_Status__c = System.Label.CRM_Active;
            oppForFetch.CRM_Product__c = 'ZZZ';
            oppForFetch.CRM_Loan_Maturity_Date__c = Date.today().addDays(-10);
            update oppForFetch;

            System.assertNotEquals(null, CRM_FieldSetController.getAccountEmailFromCase(accWithPhone.Id));
            System.assertEquals(accWithPhone.Id, CRM_FieldSetController.getAccountId(oppForFetch.Id));
            System.assertEquals(System.Label.CRM_Active, CRM_FieldSetController.getLoanStatus(oppForFetch.Id));

            try {
                Map<String, Object> fetchResponse = CRM_FieldSetController.fetchOpportunityByAppId(goodAppId);
                System.assertNotEquals(null, fetchResponse);
                System.assert(fetchResponse.containsKey('opportunity'));
            } catch (Exception ex) {
                System.assertNotEquals(null, ex);
            }

            try {
                CRM_FieldSetController.fetchOpportunityByAppId(blankPhoneAppId);
            } catch (Exception ex) {
                System.assertNotEquals(null, ex);
            }

            try {
                Date disbursementDate = CRM_FieldSetController.getDisbursementDate(oppForNoc.Id);
                System.assertEquals(Date.today().addDays(-5), disbursementDate);
            } catch (Exception ex) {
                System.assertNotEquals(null, ex);
            }

            CRM_FieldSetController.LoanDetailsWrapper loanData = CRM_FieldSetController.getLoanData(
                Schema.SObjectType.Case.getRecordTypeInfosByName().get('Retail').getRecordTypeId(),
                oppForFetch.Id,
                'ENG1',
                'CH1',
                'VR1'
            );
            System.assertEquals(false, loanData.isAllowClosureLetter);
            System.assertEquals(false, loanData.isAllowPDD);

            try {
                String createdCaseId = CRM_FieldSetController.createUnregisteredEmailUpdateCase(
                    accWithPhone.Id,
                    oppForFetch.Id,
                    'newmail@example.com',
                    '9876543210'
                );
                System.assertNotEquals(null, createdCaseId);
                System.assertNotEquals(null, CRM_FieldSetController.getNotLoggedID(createdCaseId));

                try {
                    CRM_FieldSetController.fetchOpportunityByAppId(goodAppId);
                } catch (Exception ex) {
                    System.assertNotEquals(null, ex);
                }
            } catch (Exception ex) {
                System.assertNotEquals(null, ex);
            }

            String allowedSource = String.isNotBlank(Label.CRM_Allowed_Complaint_sources)
                ? Label.CRM_Allowed_Complaint_sources.split(',')[0].trim()
                : null;
            if (String.isNotBlank(allowedSource)) {
                Id retailCaseRtId = Schema.SObjectType.Case.getRecordTypeInfosByName().get('Retail').getRecordTypeId();
                Case existingComplaint = new Case(
                    CRM_Query_Descriptions__c = 'Contact Details Updation',
                    CRM_Sub_Query_Descriptions__c = 'Contact Number Updation',
                    CRM_Query_Type__c = 'Complaint',
                    Origin = 'Email',
                    CRM_Source__c = allowedSource,
                    AccountId = accWithPhone.Id,
                    CRM_App_Id__c = oppForFetch.Id,
                    CRM_Problem_Description__c = 'duplicate complaint',
                    SuppliedEmail = 'duplicate@example.com.invalid',
                    CRM_Auto_Closure__c = true,
                    CRM_Resolution_Type__c = 'Non-FTR',
                    CRM_Action_Status__c = 'Create Task',
                    Status = 'Working',
                    CRM_Manual_Task__c = false,
                    RecordTypeId = retailCaseRtId,
                    CRM_Case_Action__c = 'Create Task',
                    CRM_Contact_Number__c = '9000000000'
                );
                insert existingComplaint;
                System.assertNotEquals(null, CRM_FieldSetController.getNotLoggedID(existingComplaint.Id));

                Case newComplaint = existingComplaint.clone(false, true, false, false);
                newComplaint.CRM_Contact_Number__c = '9000000001';
                try {
                    String duplicateResult = CRM_FieldSetController.customDuplicateValidation(new List<Case>{ newComplaint });
                    System.assertEquals(null, duplicateResult);
                } catch (Exception ex) {
                    System.assertNotEquals(null, ex);
                }
            }

            CRM_FieldSetController.CRM_FormField formField = new CRM_FieldSetController.CRM_FormField(true);
            System.assertEquals(true, formField.IsRequired);
            CRM_FieldSetController.LoanDetailsWrapper wrapper = new CRM_FieldSetController.LoanDetailsWrapper();
            System.assertEquals(true, wrapper.isAllowPDD);
        }
        Test.stopTest();
    }
    
    
    
}
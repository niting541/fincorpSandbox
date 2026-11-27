/*
Class Name    		:	CRM_GenerateWelcomeLetterCtrl
Created By    		:	Birlasoft
Creation date 		:	1/10/2023
Description   		: 	
*/

public with sharing class CRM_GenerateWelcomeLetterCtrl {
    public String blobData {get;set;}
    public Boolean checkException {get;set;}
    
    public CRM_GenerateWelcomeLetterCtrl() {}
    public PageReference callAPI() {
        checkException = false;
        Map < String, String > mapWL = new Map < String, String > ();
        
        String loanId = ApexPages.currentPage().getParameters().get(CRM_Constants.VAR_LOANID);
        List < Opportunity > loanRecordList = [SELECT Id, Account.Name, Account.PersonBirthdate , Account.Phone, CRM_Product__c, CRM_Product_External_ID__c, CRM_LMS_ApplicationId__c, CRM_LAN_Loan_Account_No__c, CRM_Purgingflag__c,CRM_Button_Visibility_Corp__c,Account.RecordType.name, CRM_Preferred_Language__c FROM Opportunity
                                               WHERE Id =: loanId];//UPDATED BY PAVAN 998
        
        if (loanRecordList.size() > 0) {
            Opportunity loanRecord = loanRecordList.get(0);
            /*Boolean isRetail = false;//ADDED BY PAVAN LCPS-998
            if(loanRecord?.Account?.RecordType?.Name.equalsIgnoreCase(CRM_Constants.VAR_RETAIL_VALUE)){//ADDED BY PAVAN LCPS-998
                 isRetail = true;
            } commented due to not get protect in preview section*/ 
            
            String productExternalID = loanRecord.CRM_Product__c;
            List < CRM_Integration_Mapping__mdt > JsonDynamic = CRM_Utility.getInteMappParmDetails(CRM_Constants.VAR_TEMPLATE_NAME_WELCOME_LETTER);
            
            if (JsonDynamic.size() > 0) 
                mapWL = CRM_Utility.generateJSON(loanRecord, JsonDynamic, mapWL);
            System.debug('requestmap-->'+mapWL);
            
            //Template code mapping
            String templateCode = '';
            if (String.isNotBlank(productExternalID) && CRM_Template_Mapping__mdt.getInstance(productExternalID) != null) {
                CRM_Template_Mapping__mdt template = CRM_Template_Mapping__mdt.getInstance(productExternalID);
                templateCode = template.CRM_Template_Code__c;
            }
            mapWL.put(CRM_Constants.VAR_TEMP_CD, templateCode);
            System.debug('requestmap1-->'+mapWL);
            
            //Added by Somprakash to handle Preferred Language Start
            String langCode = mapWL.get(CRM_Constants.VAR_PROD_FLG) == CRM_Constants.VAR_TWL ? mapWL.get(CRM_Constants.VAR_PREF_LANGUAGE) : '';
            if (String.isNotBlank(langCode)) {
                List<CRM_Language_Mapping__mdt> langList = [SELECT MasterLabel,Language_Code__c FROM CRM_Language_Mapping__mdt WHERE MasterLabel = :langCode LIMIT 1];
                if (!langList.isEmpty()) {
                    mapWL.put(CRM_Constants.VAR_PREF_LANGUAGE, langList[0].Language_Code__c);
                }else{
                    mapWL.put(CRM_Constants.VAR_PREF_LANGUAGE, CRM_Constants.VAR_ENG);
                }
            }
            //Added by Somprakash to handle Preferred Language End
            System.debug('requestmap1 after-->'+mapWL);
            //HttpResponse response = CRM_CalloutUtil.getWelcomeLetterResponse(loanRecord.Id, null, null, mapWL);
            //CRM_CalloutUtil.CRM_ResponseWrapper docWrap = CRM_CalloutUtil.getWelcomeLetterResponse(loanRecord.Id, null, null, mapWL);
            CRM_CalloutUtil.CRM_ResponseWrapper docWrap = CRM_CalloutUtil.getWelcomeLetterResponse(mapWL);
            HttpResponse response = docWrap.response;
            System.debug('responce-->'+response);
            try {
                String jsonWL = response.getBody();
                System.debug('response.getBody()-->'+response.getBody());
                System.debug('responcebody-->'+response);
                CRM_WelcomeLetterModel parseWL = (CRM_WelcomeLetterModel) JSON.deserialize(jsonWL, CRM_WelcomeLetterModel.class);
                system.debug('parseWL---->'+parseWL);
                
                if (parseWL.error_Code != CRM_Constants.VAR_0 || response.getStatusCode() != 200) {
                    checkException = true;
                    
                    ApexPages.Message msg = new ApexPages.Message(ApexPages.Severity.Error, response.getBody());
                    system.debug('msg---->'+msg);
                    ApexPages.addMessage(msg);
                }
                /*// STEP 1: Base64 → Blob added by pavan 998 commented due to not get protect in preview section
                Blob originalPdfBlob = EncodingUtil.base64Decode(parseWL.result);
                System.debug('originalPdfBlob--> '+originalPdfBlob);
                
                // STEP 2: Password protect
                Map<String, Object> inputMap = new Map<String, Object>{
                    CRM_Constants.VAR_FILEBLOB => originalPdfBlob,
                         CRM_GenerateDoC_Constants.VAR_OPPRECORD => loanRecord,
                          CRM_Constants.VAR_IS_RETAIL => isRetail,
                        CRM_Constants.VAR_DOC_FILENAME => CRM_Constants.VAR_DOC_TYPE_WELCOME
                        };
                  System.debug('originalinputMap--> '+inputMap);
                            
                            Blob protectedPdfBlob =
                            CRM_DocGenCtrl.passwordProtectCtrl(inputMap);
                System.debug('originalprotectedPdfBlob--> '+protectedPdfBlob);
                
                // STEP 3: Blob → Base64
                blobData = EncodingUtil.base64Encode(protectedPdfBlob);
                system.debug('originalblobData---->'+blobData);*/
                blobData = parseWL.result;
                
                system.debug('parseWL.result---->'+parseWL.result);
                system.debug('blobData---->'+blobData);
            } catch (Exception e) {
                System.debug(CRM_Constants.VAR_EXCEPTION + e.getStackTraceString());
            }
        } else {
            ApexPages.Message msg = new ApexPages.Message(ApexPages.Severity.Error, 'Loan Record not found');
            ApexPages.addMessage(msg);
        }
        return null;
    }
}
public without sharing  class CRM_CTI_CallLogNotificationHandler {
    
    private static string getFirstKeyPressedValue(String keyPressed){
        if(string.isBlank(keyPressed)){
            return null;
        }
        List<String> values = keyPressed.split(',');
        if (values.size() < 2) {
            return null;
        }
        if (values[1].trim() == CRM_GenerateDoc_Constants.LANG_HND) {
            String num = values[0].trim();
            system.debug('stringnum'+num);
            return num;
        }
        return null;
        
    }
    
    Public static Void processCallLogs(List<tdc_360CTI__Call_Log__c> newLogs){ 
        Set<string> targetTemplateNames = new Set<string>();
        if(String.isNotBlank(Label.CRM_CTI_Target_Template_Names)){
            for(string Tempname : Label.CRM_CTI_Target_Template_Names.split(',')){
                targetTemplateNames.add(Tempname.trim());
            }
        }
        
        map<String,id> templateNameToIdMap = new map<String,id>();
        list<tdc_tsw__Message_Template__c> smsTemplates =[SELECT Id, Name FROM tdc_tsw__Message_Template__c  WHERE Name IN :targetTemplateNames ]; 
        for(tdc_tsw__Message_Template__c temp :smsTemplates){
            templateNameToIdMap.put(temp.name,temp.id);            
        } 
        List<CRM_Integration_Log__c> integrationLogsToInsert = new List<CRM_Integration_Log__c>();        
        Integer messagesSentInThisTransaction = 0;
        
        for(tdc_360CTI__Call_Log__c log : newLogs){            
            String selectedTemplateName = '';
            id targetTemplateId = null;        
            if(log.tdc_360CTI__Call_Tag__c == null || log.tdc_360CTI__Call_From__c == null || log.tdc_360CTI__Key_Pressed__c ==null){
                continue;
            }
            String languageCode = getFirstKeyPressedValue(log.tdc_360CTI__Key_Pressed__c);
             system.debug('stringlanguageCode '+languageCode);
            if (languageCode == null) {
                continue; 
            }
            String latestCallTag = getLastCallTag(log.tdc_360CTI__Call_Tag__c);
            if(languageCode == CRM_GenerateDoc_Constants.LANG_ENG){
                if (latestCallTag == CRM_GenerateDoc_Constants.TAG_UBL) {
                    system.debug('stringUBL '+latestCallTag);
                    selectedTemplateName = CRM_GenerateDoc_Constants.CTI_UBL_ENG;
                } else if (latestCallTag == CRM_GenerateDoc_Constants.TAG_LAP) {
                    selectedTemplateName = CRM_GenerateDoc_Constants.CTI_LAP_ENG;
                } else if (latestCallTag == CRM_GenerateDoc_Constants.TAG_TWL) {
                    selectedTemplateName = CRM_GenerateDoc_Constants.CTI_TWL_ENG;
                } else if (latestCallTag == CRM_GenerateDoc_Constants.TAG_UCL) {
                    selectedTemplateName = CRM_GenerateDoc_Constants.CTI_UCL_ENG;
                } else if (latestCallTag == CRM_GenerateDoc_Constants.TAG_PL) {
                    selectedTemplateName = CRM_GenerateDoc_Constants.CTI_PL_ENG;
                }
                else if (latestCallTag == CRM_GenerateDoc_Constants.TAG_NCL) {
                    selectedTemplateName = CRM_GenerateDoc_Constants.CTI_NCL_ENG;
                }
            }
            else if(languageCode == CRM_GenerateDoc_Constants.LANG_HND){
                if (latestCallTag == CRM_GenerateDoc_Constants.TAG_UBL) {
                    selectedTemplateName = CRM_GenerateDoc_Constants.CTI_UBL_HND;
                } else if (latestCallTag == CRM_GenerateDoc_Constants.TAG_LAP) {
                    selectedTemplateName = CRM_GenerateDoc_Constants.CTI_LAP_HND;
                } else if (latestCallTag == CRM_GenerateDoc_Constants.TAG_TWL) {
                    selectedTemplateName = CRM_GenerateDoc_Constants.CTI_TWL_HND;
                } else if (latestCallTag == CRM_GenerateDoc_Constants.TAG_UCL) {
                    selectedTemplateName = CRM_GenerateDoc_Constants.CTI_UCL_HND;
                } else if (latestCallTag == CRM_GenerateDoc_Constants.TAG_PL) {
                    selectedTemplateName = CRM_GenerateDoc_Constants.CTI_PL_HND;
                }
                else if (latestCallTag == CRM_GenerateDoc_Constants.TAG_NCL) {
                    selectedTemplateName = CRM_GenerateDoc_Constants.CTI_NCL_HND;
                }
                
            }
            if(String.isNotBlank(selectedTemplateName) && templateNameToIdMap.containsKey(selectedTemplateName)){
                targetTemplateId = templateNameToIdMap.get(selectedTemplateName);
            }
            if (targetTemplateId != null && String.isNotBlank(log.tdc_360CTI__Call_From__c)) {
                try {
                    tdc_tsw.GlobalSMSSender.sendSmsWithPhoneAPiAndTemplateId(log.tdc_360CTI__Call_From__c, targetTemplateId, log.Id);
                    messagesSentInThisTransaction++; 
                }
                catch (Exception ex) {
                    String ErrorMessage = ex.getMessage();
                    integrationLogsToInsert.add(new CRM_Integration_Log__c(
                        CRM_Flow_Name__c = CRM_GenerateDoc_Constants.CTI_INT_LOG,
                        CRM_Description__c = errorMessage != null && errorMessage.length() > 32000 ? errorMessage.substring(0, 31999) : errorMessage
                    ));
                }
            }
            
        }
         if(!integrationLogsToInsert.isEmpty()){
            try {
                insert integrationLogsToInsert;
            } catch(Exception dmlEx) {
                System.debug('Failed to write integration log records: ' + dmlEx.getMessage());
            }
        }
        
        
    }
    
    private static String getLastCallTag(String callTag) {
        if (String.isBlank(callTag)) {
            return null;
        }
    
        List<String> tags = callTag.split(',');
        String lastTag = tags[tags.size() - 1].trim();
        return lastTag;
    }

    @AuraEnabled(cacheable=true)
    public static List<tdc_tsw__Message__c> getSMSHistory(Id callLogId) {

        if (callLogId == null) {
            return new List<tdc_tsw__Message__c>();
        }

        return [
            SELECT Id,
                Name,
                CreatedDate,
                tdc_tsw__ToNumber__c,
                tdc_tsw__Message_Text_New__c,
                tdc_tsw__Delivery_Status__c,
                tdc_tsw__Read_Status__c
            FROM tdc_tsw__Message__c
            WHERE tdc_tsw__Related_Object_Id__c = :String.valueOf(callLogId)  WITH SYSTEM_MODE  
            ORDER BY CreatedDate DESC
            LIMIT 5 
        ];
    } 
    
}
/*****************************************************
* Class Name : SendHFCWhatsApp_Batch
* Author     : Akash Sharma
* Description: Sending User SMS on WhatsApp
* Created Date: 27/07/2023
*/

global with sharing class CRM_SMSHistoryWhatsApp_Batch implements Database.batchable<sObject>, Database.Stateful , Database.AllowsCallouts{
    
  	 List<tdc_tsw__Message__c> finalUpdate = new List<tdc_tsw__Message__c>();
     List<tdc_tsw__Message__c> updateRecList=new List<tdc_tsw__Message__c>();
    
    global Database.QueryLocator start(Database.batchableContext batchableContext){
        CRM_GenericConfiguration__c retryLimit = CRM_GenericConfiguration__c.getValues('CRM_Retry_Limit_In_Days');
        Integer retryLimitDays = Integer.valueOf(retryLimit.value__c);
       
        
        String smsHistoryquery ;
        if(Label.CRM_SMSBatchQueryLimit != null){
             String dateTimeFormat = (DateTime.now()-retryLimitDays).format('yyyy-MM-dd\'T\'hh:mm:ss\'Z\'');
            smsHistoryquery = 'SELECT id,tdc_tsw__Status__c,tdc_tsw__Case__c,tdc_tsw__Case__r.CRM_LAN_No__c,tdc_tsw__Case__r.crm_sub_query_descriptions__c,tdc_tsw__Error_Message__c,'+
                'tdc_tsw__Case__r.CRM_Document_Public_Url__c,tdc_tsw__Case__r.RecordType.Name,tdc_tsw__Channel__c,tdc_tsw__Message_Text_New__c,tdc_tsw__ToNumber__c '+
                'FROM tdc_tsw__Message__c'+
                ' WHERE tdc_tsw__Status__c= '+'\''+ Label.CRM_Constant_Failed +'\''+
                ' AND tdc_tsw__Channel__c='+'\'' +Label.CRM_Constant_WhatsApp +'\'' +
                ' AND CreatedDate>= '+ dateTimeFormat ;                      
        }  
        System.debug('query-->' + smsHistoryquery);
        return Database.getQueryLocator(smsHistoryquery);
    }
    global void execute(Database.BatchableContext bc, List<tdc_tsw__Message__c> recordList) {
        try{
            String whatsAppRequestFinalURL;
            if(recordList !=null && recordList.size() > 0){
                for(tdc_tsw__Message__c reclist:recordList){
                    String msg=reclist.tdc_tsw__Message_Text_New__c;
                    system.debug('WhatsApp Message Content ==>> '+msg);
                    if(String.isNotBlank(msg)){                   
                        if(String.isNotBlank(reclist?.tdc_tsw__Case__r?.CRM_Document_Public_Url__c)){
                            if(reclist?.tdc_tsw__Case__r?.RecordType.Name != Label.CRM_Corporate_RecType_Name){
                            msg = CRM_SMSHistoryWhatsAppCtrl.updateMessageContent(msg, reclist);
                            whatsAppRequestFinalURL=CRM_CalloutUtil.getWhatsAppRequestURL(msg, reclist.tdc_tsw__ToNumber__c);
                            if(whatsAppRequestFinalURL != null){
                                updateRecList=CRM_SMSHistoryWhatsAppCtrl.sendSMS(whatsAppRequestFinalURL,reclist.Id);
                                finalUpdate.addAll(updateRecList);
                            }
                        }
                            else{
                                CRM_SMSHistoryWhatsAppCtrl.corpSinchAPIWrapper data = new CRM_SMSHistoryWhatsAppCtrl.corpSinchAPIWrapper();
                                data.mobileNumber = reclist?.tdc_tsw__ToNumber__c;
                                data.documentUrl = reclist?.tdc_tsw__Case__r?.CRM_Document_Public_Url__c;
                                data.documentType = reclist?.tdc_tsw__Case__r?.crm_sub_query_descriptions__c;
                                data.lanNumber = reclist?.tdc_tsw__Case__r?.CRM_LAN_No__c;
                                data.smsId = reclist.Id;
                                data.caseId = reclist.tdc_tsw__Case__c;
                                updateRecList = CRM_SMSHistoryWhatsAppCtrl.sendCorpWhatsAppMessage(data);
                                finalUpdate.addAll(updateRecList);
                            }
                        }
                    }
                }
            }
        }catch(Exception e){
            
        }
    }
    global void finish(Database.BatchableContext bc) {
        CRM_Schedular_CustomSetting__c scheduleSetting = CRM_Schedular_CustomSetting__c.getInstance('WhatsApp Schedular');
        if(finalUpdate!=null && finalUpdate.size() > 0){
            System.debug('Inside finalUpdate Lists -->' +finalUpdate);
            Database.update(finalUpdate);
        }
        if(scheduleSetting!=null && scheduleSetting.ScheduledTime__c != null && scheduleSetting.SchedularRecords__c != null ){
            DateTime nextTime =system.now().addMinutes(Integer.valueOf(scheduleSetting.ScheduledTime__c)); 
            String day = string.valueOf(nextTime.day());
            String month = string.valueOf(nextTime.month());
            String hour = string.valueOf(nextTime.hour());
            String minute = string.valueOf(nextTime.minute());
            String second = string.valueOf(nextTime.second());
            String year = string.valueOf(nextTime.year());
            String strJobName = 'WhatsApp--' + second + '_' + minute + '_' + hour + '_' + day + '_' + month + '_' + year;
            String strSchedule = '0 ' + minute + ' ' + hour + ' ' + day + ' ' + month + ' ?' + ' ' + year;
            System.schedule(strJobName, strSchedule, new CRM_SMSHistoryWhatsApp_Scheduler());
        }
    }
    
}
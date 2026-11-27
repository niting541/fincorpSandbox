/*
Class Name          :   CRM_ContentVersionTriggerExecution
Created By          :   Birlasoft(Manjeet)
Creation date       :   21/03/2023
Description         :   This Class is used to Handle Content Version Trigger related functionality.
Change details      : 
*/
public class CRM_ContentVersionTriggerExecution {   
    
    /*
Method Name         :   handleContentVersionInsertion
Created By          :   Birlasoft(Manjeet)
Creation date       :   21/03/2023
Description         :   This Method is used to Call CRM_AadharMasking in order to execute Masking of Adhar Card.
Change details      : 
*/
    public static void handleContentVersionInsertion(List <ContentVersion> newConverList){  
        
        if(newConverList != null && !newConverList.isEmpty()){
            System.debug('Inside method'+newConverList);
            Set<id> cverIdSet = new Set<id>();
            Map<id,id> conVerVsConDocMap = new Map<id,id>();//ContentVersionId and ContentDocumentId Mapping
            Map<id,id> conDocVsConVerMap = new Map<id,id>();//ContentDocumentId and ContentVersionId Mapping
            Map<id,id> conVerVsConDocLinkMap = new Map<id,id>();//ContentVersionId and ContentDocumentLinkId Mapping
            integer recCount = 0;
            boolean callFut = false;
            List<map<string, string>> listArgMap = new List<map<string, string>>();
            
            List<ContentDocument> docListUpdate = new List<ContentDocument>();
            Id userId = Id.ValueOf(Label.CRM_DefaultFileOwner);
            
             // Titles for which Aadhar masking/Hyperverge callout is not applicable.
            Set<String> bypassTitleSet = new Set<String>{
                CRM_Constants.VAR_NOC_REQUIRED.toLowerCase(), CRM_Constants.VAR_DOC_NAME_CLOSURE.toLowerCase(),
                CRM_Constants.VAR_DOC_TYPE_WELCOME.toLowerCase(), CRM_Constants.VAR_DOC_TYPE_REPAYMENT.toLowerCase(),
                CRM_Constants.VAR_DOC_TYPE_FORECLOSURE.toLowerCase(), CRM_Constants.VAR_DOC_TYPE_TAX_INVOICE.toLowerCase(),
                CRM_Constants.VAR_DOC_TYPE_CANCEL.toLowerCase(), CRM_GenerateDoc_Constants.VAR_DOC_TYPE_PROVISIONAL.toLowerCase(),
                CRM_GenerateDoc_Constants.VAR_DOC_TYPE_FINAL.toLowerCase(), CRM_GenerateDoc_Constants.VAR_DOC_TYPE_BALANCECONFIRMATION.toLowerCase(),
                CRM_Constants.VAR_SOA.toLowerCase(),CRM_Constants.VAR_C2_signature_screenshot.toLowerCase(),CRM_Constants.VAR_C2_signature_hero.toLowerCase(),
                CRM_Constants.VAR_C2_Outlook_cid.toLowerCase(),CRM_Constants.VAR_C2_Outlook_Screenshot.toLowerCase(),CRM_Constants.VAR_C2_Outlook_Hero.toLowerCase()
            };
            String bypassTitlePrefix = CRM_Constants.VAR_ASY_FILENAME.toLowerCase();
            Set<String> bypassExtensionSet = new Set<String>{CRM_Constants.VAR_EML, CRM_Constants.VAR_MP3, CRM_Constants.VAR_MP4,
                CRM_Constants.VAR_MSG, CRM_Constants.VAR_MPEG, CRM_Constants.VAR_M4A, CRM_Constants.VAR_AAC,
                CRM_Constants.VAR_MHT, CRM_Constants.VAR_AMR, CRM_Constants.VAR_OPUS, CRM_Constants.VAR_HTML};
            
            List<ContentDocumentLink> ConDocL  = new List<ContentDocumentLink>();
            for(ContentVersion cvers: newConverList){
                conVerVsConDocMap.put(cvers.id,cvers.ContentDocumentId);
                conDocVsConVerMap.put(cvers.ContentDocumentId,cvers.id);
                //Added by Akash 
                System.debug('Inside method cvte');
                //ContentDocument cd = new ContentDocument(Id = cvers.ContentDocumentId, ownerid = userId);//Added by Akash for LCPS - 804
                //docListUpdate.add(cd);
                
            }
            if(!conVerVsConDocMap.isempty()){
                System.debug('Inside method cvte2');
                ConDocL = [SELECT id, LinkedEntityId, ContentDocumentId  from ContentDocumentLink where ContentDocumentId =: conVerVsConDocMap.values()];
                System.debug('****Inside method'+ConDocL);
                if(!ConDocL.isempty()){
                    for(ContentDocumentLink cdl: ConDocL){
                        //Added by Akash for Task level masking LCPS-934
                        System.debug('Inside method cvte3');
                        if(String.valueof(cdl.LinkedEntityId).startsWith(CRM_Constants.VAR_500) || String.valueof(cdl.LinkedEntityId).startsWith(CRM_Constants.VAR_02s) || String.valueof(cdl.LinkedEntityId).startsWith(CRM_Constants.VAR_DEPTASKIDPREFIX)){
                            conVerVsConDocLinkMap.put(conDocVsConVerMap.get(cdl.ContentDocumentId),cdl.LinkedEntityId);
                        }
                        if(String.valueof(cdl.LinkedEntityId).startsWith(CRM_Constants.VAR_500) || String.valueof(cdl.LinkedEntityId).startsWith(CRM_Constants.VAR_DEPTASKIDPREFIX)){
                            ContentDocument cd = new ContentDocument(Id = cdl.ContentDocumentId, ownerid = userId);//Added by Akash for LCPS - 804
                            docListUpdate.add(cd);
                        }                       
                        
                    }
                }
            }
            for(ContentVersion convers: newConverList){
                // Bypass Hyperverge callout for configured file extensions or non-Aadhar document titles/title-prefixes.
                Boolean isMaskingBypassed = (String.isNotBlank(convers.FileExtension) && bypassExtensionSet.contains(convers.FileExtension.toLowerCase()))
                    || (String.isNotBlank(convers.Title) && (bypassTitleSet.contains(convers.Title.toLowerCase()) || convers.Title.toLowerCase().startsWith(bypassTitlePrefix)));
                
                if(!isMaskingBypassed && !convers.Title.endsWith(CRM_Constants.VAR_MASKED) && !conVerVsConDocLinkMap.isempty()){
                    System.debug('****Inside method2'+ConDocL);
                    map<string, string> argMap = new map<string, string>{CRM_Constants.VAR_FILETYPE => convers.FileType, CRM_Constants.VAR_FILENAME => convers.Title,
                        CRM_Constants.VAR_ID => String.valueOf(convers.id), CRM_Constants.VAR_TITLE => convers.Title,
                        CRM_Constants.VAR_VCASEID => conVerVsConDocLinkMap.get(convers.id), CRM_Constants.VAR_CONDOC => conVerVsConDocMap.get(convers.id)};
                            
                            if(!System.isFuture() && !System.isBatch()){
                                if(recCount == 0)
                                    listArgMap.clear(); 
                                listArgMap.add(argMap); 
                                recCount++;
                                if(newConverList.size() > 25){
                                    if(recCount == 25){
                                        callFuture(listArgMap);
                                        recCount = 0 ;
                                    }
                                    
                                }
                                else{
                                   callFut = true; 
                                }
                            }
                    
                }
            }
            if(callFut)
              callFuture(listArgMap);  
           // CRM_Constants.ISCONTENTVERTRIGGEREXECUTED = false;
            
            if(docListUpdate != null && docListUpdate.size() > 0){
                system.debug('inside docListUpdate');
                Database.Update(docListUpdate, false);
            } 
        }
    }
    
    public static void handleContentVersionAfterInsertion(List <ContentVersion> newContentVersions){  
        Set<Id> caseIds = new Set<Id>();
        Map<Id, Case> caseMap = new Map<Id, Case>();
        Integer maxFileSize = Integer.ValueOf(Label.CRM_MaxFileSize) ;
        
        //LCPS-904 Get file extension from PathOnClient
        Set<String> allowedMediaTypes = new Set<String>(Label.CRM_Allowed_Media_Types.split(','));
        System.debug('allowedMediaTypes===='+allowedMediaTypes);
        for (ContentVersion cv : newContentVersions) {
            if (cv.FirstPublishLocationId != null && String.valueOf(cv.FirstPublishLocationId).startsWith(CRM_Constants.VAR_500)) {
                caseIds.add(cv.FirstPublishLocationId);
            }
        }
        
        if (!caseIds.isEmpty()) {
            caseMap = new Map<Id, Case>([
                SELECT Id, Status FROM Case WHERE Id IN :caseIds
            ]);
            
        }
        
        for (ContentVersion cv : newContentVersions) {
            Id caseId = cv.FirstPublishLocationId;
            Integer fileSize = cv.ContentSize;
            
            //LCPS-904 Get file extension from PathOnClient
           
            if (caseId != null && caseMap?.containsKey(caseId) == true) {
                Case relatedCase = caseMap?.get(caseId);
                if (relatedCase?.Status == CRM_Constants.VAR_CASE_STATUS_WORKING &&
                    cv?.ContentSize != null && 
                    cv.ContentSize > maxFileSize && cv?.FileType != null && 
                    !allowedMediaTypes.contains(cv.FileType)) {
                        
                        cv?.addError(Label.CRM_Add_Error_File_Upload);
                    }
            }
            
        }
        
    }
    public Static void callFuture(List<map<string, string>> listParamMap){
        System.debug('callFuture>> '+listParamMap);
        CRM_AadharMasking.adhaarMaskIntegration(JSON.serialize(listParamMap));
    }
    
}
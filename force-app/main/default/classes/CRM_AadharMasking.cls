/*
Class Name    		:	CRM_AadharMasking
Created By    		:	Birlasoft(Manjeet)
Creation date 		:	24/03/2023
Description   		: 	This Class is used to Handle Aadhar Masking Functionality from Hyperverg.
Change details		: 
*/
public class CRM_AadharMasking {
    
    /*Call Async Method to handle Adhar Masking functionality
*/
    public static void adhaarMaskIntegration(string listArg) {
         
         system.debug('****lstArg '+listArg);
         CRM_AsyncFutureHandler.adhaarMaskIntegration(listArg);
    }
    
    /*This method(linkNewContentDocLink) Creates new Content Document link and attach Case and content document in it.
It also delete old content document.*/
    
    public static void linkNewContentDocLink(list<CRM_AadharMasking.CRM_MaskedAadharDocumentWrapper> listwrp){
                System.debug('Current User Id:4->' + UserInfo.getUserName());

        System.debug('linkNewContentDocLink >>'+listwrp);
        list<ContentVersion> contVerToInsrtList = new list<ContentVersion>();
        Map<String,String> titleAndIdContentVMap = new Map<String,String>();
        for(CRM_AadharMasking.CRM_MaskedAadharDocumentWrapper wrp: listwrp){
            if(wrp.filesToInsertList != null){
                contVerToInsrtList.addall(wrp.filesToInsertList);
            }
        }
        if(!contVerToInsrtList.isEmpty()){
            CRM_ContentDocumentLinkTriggerExecution.bypassVisibilityOverride = true; //NEED TO UNCOMMENT FOR AADHAR MASKING
            insert contVerToInsrtList;
            for(ContentVersion cnver: [Select id,Title, ContentDocumentId from ContentVersion where id in:contVerToInsrtList]){
                titleAndIdContentVMap.put(cnver.Title, cnver.ContentDocumentId);
            }
            List<ContentDocumentLink> lstcdl = new List<ContentDocumentLink>();
            list<String> unMaskedConDocIdList = new list<String>();

            for(CRM_AadharMasking.CRM_MaskedAadharDocumentWrapper wrp: listwrp){
					unMaskedConDocIdList.add(wrp.docId);
                    ContentDocumentLink cdl = New ContentDocumentLink();
                    cdl.LinkedEntityId = wrp.caseId;
                    cdl.ContentDocumentId = titleAndIdContentVMap.get(wrp.Title);
                    cdl.shareType = CRM_Constants.VAR_I; //NEED TO UNCOMMENT FOR AADHAR MASKING AND MAKE AS V
                    cdl.Visibility = CRM_Constants.VAR_CONTENTDOC_VISIBILITY;
                    lstcdl.add(cdl);   
            }
            	 

            
            system.debug('LinkedEnt'+lstcdl);
            if(!lstcdl.isEmpty()){
                //insert lstcdl; //NEED TO COMMENT FOR AADHAR MASKING
            }
            if(!unMaskedConDocIdList.isEmpty()){
                list<ContentDocument> unMaskedCdList = [Select id from ContentDocument where id in:unMaskedConDocIdList ];
                if(!unMaskedCdList.isEmpty()){
                    delete unMaskedCdList;
                }
            }
        }
    }
    
    // Method to Map ContentType as per doc Extension.
    public static string ContentType(string fileType){
        switch on fileType.toLowerCase()
        {
            when 'docx'
            {
                return CRM_Constants.VAR_APPDOC;
            }
            when 'doc'
            {
                return CRM_Constants.VAR_APPWOR;
            }
            when 'gif'
            {
                return CRM_Constants.VAR_IMGIF;
            }
            when 'csv'
            {
                return CRM_Constants.VAR_APPEXL;
            }
            when 'wav'
            {
                return CRM_Constants.VAR_AUDWAV;
            }
            when 'wmv'
            {
                return CRM_Constants.VAR_VIDWMV;
            }
            when 'mp3'
            {
                return CRM_Constants.VAR_AUDMPEG;
            }
            when 'mp4'
            {
                return CRM_Constants.VAR_VIDMP4;
            }
            when 'png'
            {
                return CRM_Constants.VAR_IMGJPG;//Added by Akash for LCPS-296   
            }
            when 'pdf'
            {
                return CRM_Constants.VAR_APPPDF;
                
            }
            
            when else {
                return CRM_Constants.VAR_IMGJPG;
            }
        }
    }
    
    // Wrapper Class.
    public class CRM_MaskedAadharDocumentWrapper{
        public List<ContentVersion> filesToInsertList;
        public String documentType;
        public String caseId;
        public String docId;
        public String Title;
    }
}
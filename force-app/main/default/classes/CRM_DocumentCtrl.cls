/*
Class Name    		:	CRM_DocumentCtrl
Created By    		:	Birlasoft
Creation date 		:	1/10/2023
Description   		: 	This Class used for Preview, Download, Generate document and
Used on CRM_DocumentGeneration Component as a Controller
*/
public without sharing class CRM_DocumentCtrl {
    
    /*****************************************************
* Method Name: isPreview
* Author     : 
* Description: Used for Enable and Disable radio button in  Preview(For Inernal User) based 
*****************************************************/    
    @AuraEnabled(cacheable = true)
    public static map < String, boolean > isPreview(String loanId) {
        map < String, boolean > isPreviewDisable = new map < String, boolean > {
            System.label.CRM_PreviewForeClosure => false,
                System.label.CRM_PreviewSOA => true,
                System.label.CRM_PreviewRepaymentSchedule => false,
                System.label.CRM_PreviewWelcomeLetter => false,
                System.label.CRM_PreviewIsRetail => false,
                System.label.CRM_PreviewClosureLetter => false,
                System.label.CRM_PreviewCancellationLetter => true,
                System.Label.CRM_PreviewInterestCertificateProvision => true, 
                System.Label.CRM_PreviewInterestCertificateFinal => true,
                System.Label.CRM_PreviewBalanceConfirmationLetter => true
                };
                    
                    List<Opportunity> oppRecordLst = [SELECT Id, CRM_Loan_Status__c, CRM_Product__c, Account.Recordtype.Name, CRM_Loan_Maturity_Date__c, CRM_Due_date__c
                                                      FROM Opportunity WHERE Id =: LoanId LIMIT 1];
        
        List<String> rpsODProductList = String.isNotBlank(Label.CRM_RPS_OD_Product) ? Label.CRM_RPS_OD_Product.split(',') : null;
        
        if(oppRecordLst.size() > 0 ) {
            Opportunity oppRecord = oppRecordLst.get(0);
            isPreviewDisable.Put(System.label.CRM_DisableFC_ManualCaseCreation, false); //LCPS 142
            if(oppRecord.CRM_Loan_Status__c == System.label.CRM_Active) {
                System.debug('loan status active===');
                Date dToday = Date.today();
                integer dateStr = dToday.day();
                Date emiDueDate = oppRecord.CRM_Due_date__c;
                //LCPS-863 - Send-To-Customer
                // LCPS 1033 Added by Keerthana // Allow foreclosure statement on any date
                
                Date startRangeDay;
                Date endRangeDay;
                if(emiDueDate != null){
                    //startRangeDay = emiDueDate.addDays(-Integer.valueOf(Label.CRM_ForeClosure_BusinessDate));
                    endRangeDay = emiDueDate;
                }
                //LCPS-863 - Send-To-Customer
                //LCPS 142 - UC FC Change     
                if(dToday == endRangeDay){
                    isPreviewDisable.Put(System.label.CRM_PreviewForeClosure, true);
                    isPreviewDisable.Put(System.label.CRM_DisableFC_ManualCaseCreation, true);   
                }else{
                    if(oppRecord.CRM_Product__c == CRM_Constants.VAR_UC || oppRecord.CRM_Product__c == CRM_Constants.VAR_UCL || oppRecord.CRM_Product__c == CRM_Constants.VAR_RUC || oppRecord.CRM_Product__c == CRM_Constants.VAR_NCLPRODUCT ) {//LCPS-908 ) {
                        Boolean allowFCStatementPreview = getPermissionToviewFC();
                        if(!allowFCStatementPreview){
                            isPreviewDisable.Put(System.label.CRM_PreviewForeClosure, true);
                        }  
                    } 
                } 
            } 
            //Added by Sadanand for LCPS-127 
            List<String> loanProductList = System.Label.CRM_Loan_Case_Validation_Product.split(',');
            if(oppRecordLst != null && oppRecordLst.size() > 0 && String.isNotBlank(oppRecordLst.get(0).CRM_Loan_Status__c) && oppRecordLst.get(0).CRM_Loan_Status__c == System.label.CRM_Active  && loanProductList!=null && loanProductList.size()>0 && oppRecordLst.get(0).CRM_Product__c != null &&! loanProductList.contains(oppRecordLst.get(0).CRM_Product__c.toUpperCase())){
                isPreviewDisable.Put(System.label.CRM_PreviewClosureLetter, True);
            }else if(oppRecordLst != null && oppRecordLst.size() > 0 &&  String.isNotBlank(oppRecordLst.get(0).CRM_Loan_Status__c) && loanProductList!=null && loanProductList.size()>0 && (oppRecordLst.get(0).CRM_Loan_Status__c == System.label.CRM_Active || (oppRecordLst.get(0).CRM_Loan_Status__c == System.label.CRM_Closed_Loan_Status && loanProductList.contains(oppRecordLst.get(0).CRM_Product__c.toUpperCase())))){ //CRM_Closed_Loan_Status , CRM_Active and ! Added by Sadanand LCPS-274
                isPreviewDisable.Put(System.label.CRM_PreviewClosureLetter, True);
            } 
            //Ended by Sadanand for LCPS-127 
            // Added By Aman for LCPS-143
            
            if(oppRecordLst != null && oppRecordLst.size() > 0 && oppRecordLst.get(0).Account.Recordtype.Name == CRM_Constants.VAR_CORPORATE_RECORD_TYPE_VALUE ){
                System.debug('corporate loan===');
                isPreviewDisable.put(Label.CRM_PreviewForeClosure, True);
                isPreviewDisable.put(Label.CRM_PreviewWelcomeLetter, True);
                isPreviewDisable.put(Label.CRM_PreviewClosureLetter, True);
                isPreviewDisable.put(Label.CRM_PreviewSOA, FALSE);
                isPreviewDisable.put(Label.CRM_PreviewRepaymentSchedule, False);
                //LCPS 643
                isPreviewDisable.put(Label.CRM_PreviewInterestCertificateProvision, False);
                isPreviewDisable.put(Label.CRM_PreviewInterestCertificateFinal, False);
                isPreviewDisable.put(Label.CRM_PreviewBalanceConfirmationLetter, False); //LCPS-756
                //Added By Aman for LCPS 143
                if(oppRecord.CRM_Loan_Status__c ==  CRM_Constants.VAR_LOAN_STATUS_CLOSED){
                    isPreviewDisable.put(Label.CRM_PreviewRepaymentSchedule, True);
                    //Ended By Aman LCPS 143
                }
            }
            
            if(oppRecord.CRM_Loan_Status__c == CRM_Constants.VAR_LOAN_STATUS_CLOSED) {
                System.debug('loan status closed===');
                isPreviewDisable.Put(System.label.CRM_PreviewForeClosure, True);
                isPreviewDisable.Put(System.label.CRM_DisableFC_ManualCaseCreation, true);//LCPS 142
            }else{
                System.debug('loan status not closed===');
                isPreviewDisable.Put(System.label.CRM_PreviewClosureLetter, True);
            }
            
            //To block Preview of Document For OD products
            if(String.isNotBlank(oppRecord.CRM_Product__c) && rpsODProductList.contains(oppRecord.CRM_Product__c.toUppercase()) ){
                isPreviewDisable.Put(System.label.CRM_PreviewForeClosure, True);
                isPreviewDisable.Put(System.label.CRM_PreviewWelcomeLetter, True);
            }
            
            //Added by Jilan Cancellation Letter
            if(oppRecord.CRM_Loan_Status__c == CRM_Constants.VAR_LOAN_STATUS_CANCEL) {
                System.debug('loan status cancel===');
                isPreviewDisable.Put(System.label.CRM_PreviewCancellationLetter, False);
            }
        }
        return isPreviewDisable;
    }
    
    /*****************************************************
* Method Name: isSend
* Author     : 
* Description:Used for Enable and Disable radio button in  Send to Customer based on Retail Customer with some Condition
*****************************************************/  
    @AuraEnabled(cacheable = true)
    public static map < String, boolean > isSend(String loanId) {
        map < String, boolean > isSendDisable = new map < String, boolean > {
            CRM_Constants.VAR_SENDFORECLOSURELETTER => false,
                CRM_Constants.VAR_SENDSOA => false,
                CRM_Constants.VAR_SENDREPAYMENTSCHEDULE => false,
                CRM_Constants.VAR_SENDWELCOMELETTER => false,
                CRM_Constants.VAR_SENDISRETAIL => false,
                CRM_Constants.VAR_SENDCLOSURELETTER => false,
                CRM_Constants.VAR_SENDCANCELLATIONLETTER => true,
                CRM_GenerateDoc_Constants.VAR_SENDPROVISIONALLETTER => true,
                CRM_GenerateDoc_Constants.VAR_SENDFINALLETTER => true,
                CRM_GenerateDoc_Constants.VAR_SENDBALANCECONFIRMATIONLETTER => true
                };
                    List<Opportunity> oppRecordLst = [SELECT Id, CRM_Loan_Status__c, CRM_Product__c, Account.Recordtype.Name, CRM_Loan_Maturity_Date__c, CRM_Due_date__c
                                                      FROM Opportunity WHERE Id =: loanId LIMIT 1];
        List<String> rpsODProductList = String.isNotBlank(Label.CRM_RPS_OD_Product) ? Label.CRM_RPS_OD_Product.split(',') : null;
        if(oppRecordLst.size() > 0) {
            Opportunity oppRecord = oppRecordLst.get(0);
            Date dToday = Date.today();
            integer dateStr = dToday.day();
            Date emiDueDate = oppRecord.CRM_Due_date__c;
            //LCPS-863 - Send-To-Customer
            // LCPS-1033
            Date startRangeDay;
            Date endRangeDay;
            if(emiDueDate != null){
                //startRangeDay = emiDueDate.addDays(-Integer.valueOf(Label.CRM_ForeClosure_BusinessDate));
                endRangeDay = emiDueDate;
            }
            //LCPS-863 - Send-To-Customer
            //LCPS 142-UC FC Change
            if ((oppRecord.CRM_Product__c == CRM_Constants.VAR_UC || oppRecord.CRM_Product__c == CRM_Constants.VAR_UCL || oppRecord.CRM_Product__c == CRM_Constants.VAR_RUC || oppRecord.CRM_Product__c == CRM_Constants.VAR_NCLPRODUCT ) && endRangeDay != NULL && dToday == endRangeDay) {
                isSendDisable.Put(CRM_Constants.VAR_SENDFORECLOSURELETTER, True);
            } 
            if(oppRecord.CRM_Loan_Status__c == CRM_Constants.VAR_LOAN_STATUS_CANCEL) {
                System.debug('entered product status cancel');
                isSendDisable.Put(CRM_Constants.VAR_SENDCANCELLATIONLETTER, false);
            }
            
            if(oppRecord.CRM_Loan_Status__c == CRM_Constants.VAR_LOAN_STATUS_CLOSED) {
                System.debug('entered product status closed');
                isSendDisable.Put(CRM_Constants.VAR_SENDFORECLOSURELETTER, True);
            }else{
                isSendDisable.Put(CRM_Constants.VAR_SENDCLOSURELETTER, True);
            }
            
            //To block SendToCustomer of Document For OD products
            if(String.isNotBlank(oppRecord.CRM_Product__c) && rpsODProductList.contains(oppRecord.CRM_Product__c.toUppercase()) ){
                isSendDisable.Put(CRM_Constants.VAR_SENDFORECLOSURELETTER, True);
                isSendDisable.Put(CRM_Constants.VAR_SENDWELCOMELETTER, True);
            }
        }
        //Added by Sadanand for LCPS-127 
        List<String> loanProductList = System.Label.CRM_Loan_Case_Validation_Product.split(',');
        if(oppRecordLst != null && oppRecordLst.size() > 0 && String.isNotBlank(oppRecordLst.get(0).CRM_Loan_Status__c) && oppRecordLst.get(0).CRM_Loan_Status__c == System.label.CRM_Active  && loanProductList!=null && loanProductList.size()>0 && oppRecordLst.get(0).CRM_Product__c != null &&! loanProductList.contains(oppRecordLst.get(0).CRM_Product__c.toUpperCase())){
            isSendDisable.Put(CRM_Constants.VAR_SENDCLOSURELETTER, True);
        }else if(oppRecordLst != null && oppRecordLst.size() > 0 &&  String.isNotBlank(oppRecordLst.get(0).CRM_Loan_Status__c) && loanProductList!=null && loanProductList.size()>0 && loanProductList.contains(oppRecordLst.get(0).CRM_Product__c.toUpperCase())){
            isSendDisable.Put(CRM_Constants.VAR_SENDCLOSURELETTER, True);
        } 
        //Ended by Sadanand for LCPS-127 
        //Added By Aman for LCPS - 143 And Khuldeep for LCPS :481 CORPORATE Use
        if(oppRecordLst != null && oppRecordLst.size() > 0 && oppRecordLst.get(0).Account?.Recordtype?.Name == CRM_Constants.VAR_CORPORATE_RECORD_TYPE_VALUE){
            isSendDisable.put(CRM_Constants.VAR_SENDWELCOMELETTER, boolean.valueOf(Label.CRM_WelComeLetter_Visibility));
            isSendDisable.put(CRM_Constants.VAR_SENDFORECLOSURELETTER, boolean.valueOf(Label.CRM_ForClosureLetter_Visibility));
            isSendDisable.put(CRM_Constants.VAR_SENDCLOSURELETTER, boolean.valueOf(Label.CRM_ClosureLetter_Visibility));
            isSendDisable.put(CRM_Constants.VAR_SENDSOA, boolean.valueOf(Label.CRM_SOAButton_Visibility));
            isSendDisable.put(CRM_Constants.VAR_SENDREPAYMENTSCHEDULE, boolean.valueOf(Label.CRM_RepayLetter_Visibility));
            isSendDisable.put(CRM_GenerateDoc_Constants.VAR_SENDPROVISIONALLETTER, boolean.valueOf(Label.CRM_ProvisionalInterestCertificate_Visibility));
            isSendDisable.put(CRM_GenerateDoc_Constants.VAR_SENDFINALLETTER, boolean.valueOf(Label.CRM_FinalInterestCertificate_Visibility));
            isSendDisable.put(CRM_GenerateDoc_Constants.VAR_SENDBALANCECONFIRMATIONLETTER, boolean.valueOf(Label.CRM_BalanceConfirmationLetter_Visibility));
            
            //Added By Aman for LCPS 143
            if(oppRecordLst.get(0).CRM_Loan_Status__c ==  CRM_Constants.VAR_LOAN_STATUS_CLOSED){
                isSendDisable.put(CRM_Constants.VAR_SENDREPAYMENTSCHEDULE, True);
                //Ended By Aman LCPS 143
            }
            
            
            
        }
        
        return isSendDisable;
    }
    
    /*****************************************************
* Method Name: getLoanDetail
* Author     : 
* Description: Return the Loan Detaill based on Loan Id(Opportunity Id)
*****************************************************/  
    @AuraEnabled(cacheable = true)
    public static Opportunity getLoanDetail(String loanId) {
        List<Opportunity> oppRecordList = [SELECT Id, CRM_Loan_Status__c, CRM_Product__c
                                           FROM Opportunity WHERE Id =: LoanId];
        if(oppRecordList.size() > 0)
            return oppRecordList.get(0);
        else
            return null;
    }
    
    
    /*****************************************************
* Method Name: fetchEmailPhone
* Author     : 
* Description: Return the Email / Phone for Send Email / SMS
*****************************************************/  
    @AuraEnabled(cacheable = true)
    public static Contact fetchEmailPhone(String LoanId) {
        Contact contactRecord = new Contact();
        Opportunity oppRecord = [SELECT id, CRM_Loan_Status__c, Account.PersonContactid FROM Opportunity WHERE Id =: LoanId];
        if (oppRecord != null) {
            contactRecord = [SELECT Id, Email, Phone, MobilePhone FROM Contact WHERE id =: oppRecord.Account.PersonContactId];
        } else{ 
            contactRecord = null;
        }
        return contactRecord;
    }
    
    /*****************************************************
* Method Name: CreateDocumentCase
* Author     : 
* Description: This method is used to create a case for the customer
*****************************************************/  
    @AuraEnabled
    public static String CreateDocumentCase(DocumentCaseRequestWrapper wrapper) {
        List < Case > caseRecordList = new List < Case > ();
        List<Opportunity> oppRecordList = [SELECT ID, AccountId, Account.PersonMobilePhone,Account.Phone, Account.PersonEmail, Account.PersonContactId,Account.RecordType.Name FROM Opportunity
                                           WHERE ID =: wrapper.LoanId LIMIT 1];
        Set<String> docTypeSet = new Set<String>{CRM_Constants.VAR_DOC_TYPE_STATEMENTOFACCOUNTREQ, CRM_Constants.VAR_DOC_TYPE_Tax_Invoice, 
            CRM_GenerateDoc_Constants.VAR_DOC_TYPE_PROVISIONREQ, CRM_GenerateDoc_Constants.VAR_DOC_TYPE_FINALREQ, CRM_GenerateDoc_Constants.VAR_DOC_TYPE_BALANCECONFIRMATIONREQ};
                
                if(oppRecordList.size() > 0){
                    Opportunity oppRecord = oppRecordList.get(0);
                    
                    //Added by LCPS 196
                    String supplyEmail=null;
                    if(String.isNotBlank(wrapper.contEmail)){
                        supplyEmail = wrapper.contEmail;
                    }
                    //End LCPS 196
                    Date startDateDt = null;
                    if (String.isNotBlank(wrapper.startDate))
                        startDateDt = Date.valueOf(wrapper.startDate);
                    
                    Date endDateDt = null;
                    if (String.isNotBlank(wrapper.endDate))
                        endDateDt = Date.valueOf(wrapper.endDate);
                    
                    for (Integer index = 0; index < wrapper.typeofDoc.size(); index++) {
                        if (wrapper.typeofDoc[index] == null) 
                            wrapper.typeofDoc.remove(index);
                    }
                    for (Integer index = 0; index < wrapper.modeOfDelivery.size(); index++) {
                        if (wrapper.modeOfDelivery[index] == null) 
                            wrapper.modeOfDelivery.remove(index);
                    }
                    String concatvaluesMod = String.join(wrapper.modeOfDelivery, ';');
                    Date foreClosureDateForQD;
                    Id docGenRecordtypeId = Schema.SObjectType.Case.getRecordTypeInfosByName().get(System.label.CRM_Document_Generation).getRecordTypeId();   
                    List < String > lstErrorMsg = new List < String > ();
                    String problemDescription;
                    for (String docType: wrapper.typeofDoc) {
                        Case caseRecord = fillCase(docType, oppRecord);
                        caseRecord.RecordTypeId = docGenRecordtypeId;
                        caseRecord.CRM_App_Id__c = wrapper.LoanId;                
                        caseRecord.CRM_Mode_of_Delivery__c = concatvaluesMod;
                        caseRecord.CRM_Call_back_no__c = oppRecord.Account.Phone;
                        caseRecord.SuppliedEmail = supplyEmail; //LCPS 196
                        if (docTypeSet.contains(docType)) {
                            caseRecord.CRM_Start_Date__c = startDateDt;
                            caseRecord.CRM_End_Date__c = endDateDt;
                            if(String.isNotBlank(wrapper.origin)){
                                caseRecord.Origin = wrapper.origin;
                            }
                            if(String.isNotBlank(wrapper.source)){
                                caseRecord.CRM_Source__c = wrapper.source;
                            }
                            
                        }
                        
                        caseRecordList.add(caseRecord);
                    }
                    
                    Database.SaveResult[] srList = Database.insert(caseRecordList,false);
                    
                    //LCPS 1033 start
                   Set<Id> foreclosureCaseIds = new Set<Id>();
                    
                    for (Integer recordIndex = 0; recordIndex < srList.size(); recordIndex++) {
                        
                        if (srList[recordIndex].isSuccess() && caseRecordList[recordIndex].CRM_Sub_Query_Descriptions__c == CRM_Constants.VAR_QUERY_DESCRIPTION_FORECLOSURE) {
                            
                            foreclosureCaseIds.add(srList[recordIndex].getId());
                        }
                    }
                    
                    if (!foreclosureCaseIds.isEmpty()) {
                        System.enqueueJob(new CRM_ForeclosureTaskQueueable(foreclosureCaseIds));
                    }
                    
                /*    List<Case> foreclosureCases = new List<Case>();

for (Integer i = 0; i < srList.size(); i++) {

    if (srList[i].isSuccess() &&
        caseRecordList[i].CRM_Sub_Query_Descriptions__c ==
            CRM_Constants.VAR_QUERY_DESCRIPTION_FORECLOSURE) {

        foreclosureCases.add(caseRecordList[i]);
    }
}

if (!foreclosureCases.isEmpty()) {
    CRM_FCTaskCreationCtrl.processCases(foreclosureCases);
}*/
                    
                    //LCPS 1033 end
                    Map<Id,Case> caseMap = new Map<Id,Case>();
                    for (Database.SaveResult sr : srList) {
                        if (sr.isSuccess()) {
                            caseMap.put(sr.getId(), null);
                        }
                    }
                    
                    if(caseMap.size() > 0)
                        caseMap = new Map<Id,Case>([SELECT Id,CaseNumber FROM Case WHERE Id IN: caseMap.keySet()]);
                    
                    Integer count = 0;
                    for (Database.SaveResult sr : srList) {
                        String querydescName = caseRecordList.get(count).CRM_Sub_Query_Descriptions__c; 
                        
                        if (sr.isSuccess()) {
                            String csNumber = caseMap.get(sr.getId()).CaseNumber;
                            lstErrorMsg.add(CRM_Constants.VAR_DOCUMENTCTRL_SUCCESS + csNumber + CRM_Constants.VAR_DOCUMENTCTRL_QUERY + querydescName + CRM_Constants.VAR_DOCUMENTCTRL_CASEID + sr.getId());
                        }else {
                            String errorMessage ='';
                            String errorStatus = '';
                            for(Database.Error err : sr.getErrors()) {
                                errorMessage += ''+err.getMessage();
                                errorStatus  += ''+err.getStatusCode();
                            }
                            
                            lstErrorMsg.add(CRM_Constants.VAR_DOCUMENTCTRL_ERROR + querydescName + CRM_Constants.VAR_DOCUMENTCTRL_ERRORMESSAGE + errorMessage);
                        }    
                        count = count+1;
                    }
                    
                    String commaSepratedList = '';
                    for (String msgDisplay: lstErrorMsg) {
                        msgDisplay = msgDisplay.replace('[]', '');
                        commaSepratedList += msgDisplay + CRM_Constants.VAR_LINE_BREAK;
                    }
                    return commaSepratedList;
                }else{
                    return 'Error: Loan not found.';
                }
    }
    
    /*****************************************************
* Method Name: fetchStartDate
* Author     : 
* Description: Return Start Date for SOA Letter
*****************************************************/  
    @AuraEnabled(cacheable = true)
    public static String fetchStartDate() {
        String configStartDate = String.valueOf(System.label.CRM_Doc_GEN_STARTDate);
        return configStartDate;
    }
    
    /*****************************************************
* Method Name: fetchEndDate
* Author     : 
* Description: Return End Date for SOA Letter
*****************************************************/  
    @AuraEnabled(cacheable = true)
    public static String fetchEndDate() {
        String endDate = system.now().format(CRM_Constants.VAR_DATE_FORMAT3);
        return endDate;
    }
    
    /*****************************************************
* Method Name: fillCase
* Author     : 
* Description: This method is used to fill the the case record
*****************************************************/  
    public static Case fillCase(String docType, Opportunity oppRecord){
        Case caseRecord = new Case();    
        if(oppRecord.Account.RecordType.Name == CRM_Constants.VAR_RETAIL_VALUE)
        {
            caseRecord.CRM_Query_Descriptions__c = CRM_Constants.VAR_QUERY_DESCRIPTION_DOCUMENTGENERATION;  
        }
        else if(oppRecord.Account.RecordType.Name == CRM_Constants.VAR_CORPORATE_VALUE)
        {
            caseRecord.CRM_Query_Descriptions__c = CRM_Constants.VAR_QUERY_DESCRIPTION_CORP_DOCUMENTGENERATION; 
        }        
        caseRecord.CRM_Source__c = CRM_Constants.VAR_SOURCE_TYPE_CUSTOMER;
        caseRecord.CRM_Auto_Closure__c = true;
        caseRecord.CRM_Query_Type__c = CRM_Constants.VAR_QUERY_TYPE_REQUEST;
        caseRecord.CRM_Resolution_Type__c = CRM_Constants.VAR_RESOLUTION_TYPE_NONFTR;       
        caseRecord.CRM_Case_Action__c = CRM_Constants.VAR_CASE_ACTION_CREATE_TASK;        
        //caseRecord.Origin = CRM_Constants.VAR_CASE_ORIGIN_WALKIN;//Commented by Sadanand 
        //Added by Sadanand 
        String caseOrgin ;
        //LCPS 622 Case Origin should be Walk-in When UserRole is QRU User
        String userRoleId = UserInfo.getUserRoleId(); 
        if(String.IsNotBlank(userRoleId) && userRoleId == System.Label.CRM_QRU_UserRole_Id){
            caseOrgin = CRM_Constants.VAR_CASE_ORIGIN_WALKIN;
        }else{
            
            String UserID=UserInfo.getUserId();    
            List<PermissionSetAssignment> UsrPermSet=[SELECT Id, PermissionSetId, PermissionSet.Name, PermissionSet.ProfileId, PermissionSet.Profile.Name, AssigneeId, Assignee.Name 
                                                      FROM PermissionSetAssignment WHERE Assignee.id =: UserID];
            System.debug('UsrPermSet : '+UsrPermSet);
            for(PermissionSetAssignment permRecord : UsrPermSet){
                if(permRecord.PermissionSet.Name=='CRM_Inbound_Channel_Assignation'){  
                    caseOrgin = CRM_Constants.VAR_INBOUND; 
                    break;
                } else if(permRecord.PermissionSet.Name=='CRM_Email_Channel_Assignation' || permRecord.PermissionSet.Name=='CRM_Complaint_User_Assignation'){
                    caseOrgin = CRM_Constants.VAR_EMAIL;
                    break;
                } else if(permRecord.PermissionSet.Name == 'CRM_Walkin_Channel_Assignation' || permRecord.PermissionSet.Name == String.ValueOf(Label.CRM_QRU_Channel_Assignation)){
                    caseOrgin = CRM_Constants.VAR_CASE_ORIGIN_WALKIN;
                    break;
                }else{
                    caseOrgin = Label.CRM_Origin_HO_WalkIn;
                }
            }
            
        }
        caseRecord.Origin = caseOrgin;
        //Ended by Sadanand 
        caseRecord.AccountId = oppRecord.AccountId;
        caseRecord.ContactId = oppRecord.Account.PersonContactId;
        caseRecord.Status = CRM_Constants.VAR_LOAN_STATUS_WORKING;
        
        String querydescName;
        Date foreClosureDateForQD;
        String problemDescription;        
        if (docType == CRM_Constants.VAR_DOC_TYPE_FORECLOSUREREQ) {
            querydescName = CRM_Constants.VAR_QUERY_DESCRIPTION_FORECLOSURE;
            foreClosureDateForQD = date.today();
            problemDescription = CRM_Constants.VAR_DESCRIPTION_FORECLOSURE;
        } else if (docType == CRM_Constants.VAR_DOC_TYPE_WELCOMEREQ) {
            querydescName = CRM_Constants.VAR_QUERY_DESCRIPTION_WELCOMELETTER;
            problemDescription = CRM_Constants.VAR_DESCRIPTION_WELCOME_LETTER;
        } else if (docType == CRM_Constants.VAR_DOC_TYPE_REPAYMENTREQ) {
            querydescName = CRM_Constants.VAR_QUERY_DESCRIPTION_REPAYMENT;
            problemDescription = CRM_Constants.VAR_DESCRIPTION_REPAYMENT;
        } else if (docType == CRM_Constants.VAR_DOC_TYPE_STATEMENTOFACCOUNTREQ) {
            querydescName = CRM_Constants.VAR_QUERY_DESCRIPTION_STATEMENTOFACCOUNT;
            problemDescription = CRM_Constants.VAR_DESCRIPTION_STATEMENTOFACCOUNT;
        } else if (docType == CRM_Constants.VAR_DOC_TYPE_CLOSUREREQ) {
            querydescName = CRM_Constants.VAR_QUERY_DESCRIPTION_CLOSURELETTER;
            problemDescription = CRM_Constants.VAR_DESCRIPTION_CLOSURE;
        }	else if (docType == CRM_Constants.VAR_DOC_TYPE_Tax_Invoice) {
            querydescName = CRM_Constants.VAR_DOC_TYPE_Tax_Invoice;
            problemDescription = CRM_Constants.VAR_DESCRIPTION_Tax_Invoice;
        } else if (docType == CRM_Constants.VAR_DOC_TYPE_CANCELREQ) {
            querydescName = CRM_Constants.VAR_QUERY_DESCRIPTION_CANCELLATIONLETTER;
            problemDescription = CRM_Constants.VAR_DESCRIPTION_CANCELLATIONLETTER;
        }//LCPS 643 
        else if (docType.equalsIgnoreCase(CRM_GenerateDoc_Constants.VAR_DOC_TYPE_PROVISIONREQ)) {
            querydescName = CRM_GenerateDoc_Constants.VAR_QUERY_DESCRIPTION_PROVISIONALINTERESTCERTIFICATE;
            problemDescription = CRM_GenerateDoc_Constants.VAR_DESCRIPTION_PROVISIONALCERTIFICATE;
        }
        else if (docType.equalsIgnoreCase(CRM_GenerateDoc_Constants.VAR_DOC_TYPE_FINALREQ)) {
            querydescName = CRM_GenerateDoc_Constants.VAR_QUERY_DESCRIPTION_FINALINTERESTCERTIFICATE;
            problemDescription = CRM_GenerateDoc_Constants.VAR_DESCRIPTION_FINALCERTIFICATE;
        }
        //LCPS-756
        else if (docType.equalsIgnoreCase(CRM_GenerateDoc_Constants.VAR_DOC_TYPE_BALANCECONFIRMATIONREQ)) {
            querydescName = CRM_GenerateDoc_Constants.VAR_QUERY_DESCRIPTION_BALANCECONFIRMATIONLETTER;
            problemDescription = CRM_GenerateDoc_Constants.VAR_DESCRIPTION_BALANCECONFIRMATION;
        }
        //Added to populate TAT while send to Customer from Document Generation  	
        Case_Flow_Manager__mdt docGenRecord=[Select Id,CRM_TAT__c from Case_Flow_Manager__mdt where (CRM_Query_Descriptions__c = : CRM_Constants.VAR_QUERY_DESCRIPTION_DOCUMENTGENERATION and CRM_Sub_Query_Description__c =:querydescName) OR (CRM_Query_Descriptions__c = : CRM_Constants.VAR_QUERY_DESCRIPTION_CORP_DOCUMENTGENERATION and CRM_Sub_Query_Description__c =:querydescName) Limit 1 ];
        if(docGenRecord != null){
            caseRecord.CRM_TAT__c = String.ValueOf(docGenRecord.CRM_TAT__c).substringBefore('.');
            
        }
        caseRecord.CRM_Sub_Query_Descriptions__c = querydescName;
        caseRecord.CRM_Problem_Description__c = problemDescription;
        caseRecord.CRM_Fore_Closure_Date__c = foreClosureDateForQD;
        
        return caseRecord;
    }
    /*****************************************************
* Method Name: getPermissionToviewFC
* Author     : Jilan
* Description: LCPS 142
*****************************************************/ 
    public static boolean getPermissionToviewFC(){
        boolean allowFCStatementPreview = false;
        
        Set<Id> permissionSetRecord = new Map<Id, PermissionSet>([SELECT Id FROM PermissionSet
                                                                  WHERE Id IN (
                                                                      SELECT PermissionSetId
                                                                      FROM PermissionSetAssignment
                                                                      WHERE AssigneeId = :UserInfo.getUserId()
                                                                  )]).keySet();      
        
        List<CustomPermission> customPermissionRecord=[SELECT DeveloperName FROM CustomPermission
                                                       WHERE DeveloperName IN ('CRM_AllowForeclosurePreview') and Id IN (
                                                           SELECT SetupEntityId
                                                           FROM SetupEntityAccess
                                                           WHERE SetupEntityType = 'CustomPermission'
                                                           AND ParentId IN:permissionSetRecord
                                                       )];   
        
        if(customPermissionRecord.size() >0) {
            allowFCStatementPreview = true;
        } 
        return allowFCStatementPreview;
    }
    
    public class DocumentCaseRequestWrapper {
        @AuraEnabled public String LoanId{get;set;}
        @AuraEnabled public String[] typeofDoc{get;set;}
        @AuraEnabled public String[] modeOfDelivery{get;set;}
        @AuraEnabled public String contEmail{get;set;}
        @AuraEnabled public String contPhone{get;set;}
        @AuraEnabled public String startDate{get;set;}
        @AuraEnabled public String endDate{get;set;}
        @AuraEnabled public String source{get;set;}
        @AuraEnabled public String origin{get;set;}
    }
    //LCPS-844 Started
    @AuraEnabled
    public static String createCase(Map<String, Object> caseDetails) {
        Case newCase = new Case();
        newCase.Subject = (String) caseDetails.get(CRM_Constants.VAR_Subject);
        newCase.CRM_Visitor_Name__c = (String) caseDetails.get(CRM_Constants.VAR_Visitor_Name);
        newCase.CRM_Tracking_Notes_Remarks__c = (String) caseDetails.get(CRM_Constants.VAR_Describe_Concern);
        newCase.CRM_Application_Id__c = (String) caseDetails.get(CRM_Constants.VAR_ApplicationId_Text); 
        newCase.SuppliedEmail = (String) caseDetails.get(CRM_Constants.VAR_Email_Address);
        newCase.CRM_Call_Back_No__c = (String) caseDetails.get(CRM_Constants.VAR_Mobile_Number);
        newCase.CRM_Source__c = (String) caseDetails.get(CRM_Constants.VAR_Source_label); 
        newCase.Origin = (String) caseDetails.get(Label.CRM_Origin);
        newCase.CRM_Problem_Description__c = (String) caseDetails.get(CRM_Constants.VAR_Describe_Concern); 
        newCase.RecordTypeId = [SELECT Id, Name, DeveloperName FROM RecordType WHERE SObjectType =: CRM_Constants.VAR_CASE AND Name =: System.Label.CRM_Not_Logged LIMIT 1].Id;
        newCase.OwnerId = [SELECT Id FROM Group WHERE type =: CRM_Constants.VAR_QUEUE and DeveloperName =: CRM_Constants.VAR_HO_Walk_In_Queue LIMIT 1].Id;
        insert newCase;
        String caseId = newCase.Id;
        String caseNumber;
        String recordTypeId;
        List<Case> caseRecordList = [SELECT Id, CaseNumber, RecordTypeId FROM Case WHERE Id =: caseId LIMIT 1];
        if(!caseRecordList.isEmpty()){
            caseNumber = caseRecordList[0].CaseNumber;
            recordTypeId = caseRecordList[0].RecordTypeId;
        }
        return caseNumber;
    }//LCPS-844 Ended
    @AuraEnabled
    public static String downloadProtectedPdf(
        Id loanId,
        String documentType,
        Date startDate,
        Date endDate
    ) {
        System.debug('loanId---'+loanId);
        System.debug('documentType---'+documentType);
        
        PageReference pageRef;
        
        // Decide VF page dynamically
        if(documentType == label.CRM_GenerateWelcomeLetter_Page){
            pageRef = Page.CRM_GenerateWelcomeLetter;
        }
        else if(documentType == 'FORECLOSURE'){
            pageRef = Page.CRM_GenerateWelcomeLetter;
        }
        else if(documentType == 'REPAYMENT'){
            pageRef = Page.CRM_GenerateWelcomeLetter;
        }
        
        pageRef.getParameters().put('loanId', loanId);
        
        if(startDate != null)
            pageRef.getParameters().put('startDate', String.valueOf(startDate));
        
        if(endDate != null)
            pageRef.getParameters().put('endDate', String.valueOf(endDate));
        
        // ⭐ Generate PDF from VF
        Blob pdfBlob = pageRef.getContentAsPDF();
        
        // ⭐ Prepare input map (your existing logic)
        Map<String,Object> inputMap = new Map<String,Object>{
            CRM_Constants.VAR_FILEBLOB => pdfBlob,
                CRM_Constants.VAR_IS_RETAIL => true
                };
                    
                    // add opp/task if needed
                    Opportunity opp =
                    [SELECT Id, Account.Name, Account.PersonBirthdate, Account.Phone
                     FROM Opportunity WHERE Id = :loanId LIMIT 1];
        
        inputMap.put(CRM_GenerateDoC_Constants.VAR_OPPRECORD, opp);
        
        // ⭐ Password protect
        Blob protectedBlob =
            CRM_DocGenCtrl.passwordProtectCtrl(inputMap);
        
        // ⭐ Return Base64 to LWC
        return EncodingUtil.base64Encode(protectedBlob);
        
    }
}
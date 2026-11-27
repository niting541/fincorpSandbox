/*
Class Name          :   CRM_GenericPdfPreviewCtrl
Created By          :   Pavan
Creation date       :   20/01/2026
Description         :  password protection for Generate Document
*/

public class CRM_GenericPdfPreviewCtrl {

    public String base64Pdf { get; private set; }
    public Boolean hasError { get; private set; }
    public String errorMsg { get; private set; }

    // STATIC mapping: document → VF
    private static final Map<String, PageReference> DOC_TO_VF = new Map<String, PageReference>{
        'REPAYMENT'      => Page.CRM_GenerateRepaymentSchedule,
        //'WELCOME'        => Page.CRM_GenerateWelcomeLetter,
        //'CLOSURE'        => Page.CRM_GenerateClosureLetter,
        //'CANCELLATION'   => Page.CRM_GenerateCancellationLetter,
        'FORECLOSURE'    => Page.CRM_GenerateForeClosure,
        'PROVISIONAL_IC' => Page.CRM_GenerateProvisionalIntrestCertficate,
        'FINAL_IC'       => Page.CRM_GenerateFinalInterestCertificate,
        'BALANCE_CONF'   => Page.CRM_GenerateBalanceConfirmationLetter
    };

    public CRM_GenericPdfPreviewCtrl() {
         Boolean isRetail = false;
        String loanRecordId;
        try {
            Map<String, String> params = ApexPages.currentPage().getParameters();
            
            loanRecordId = params.get(CRM_Constants.VAR_LOAN_ID);
            if (String.isBlank(loanRecordId)) {
                throw new AuraHandledException('Loan Record Id is missing');
            }
           
            Opportunity opp = [SELECT Id,Name, Account.Name, Account.PersonBirthdate , Account.Phone, Account.RecordType.Name FROM Opportunity WHERE Id = :loanRecordId LIMIT 1];
            if(opp?.Account?.RecordType?.Name.equalsIgnoreCase(CRM_Constants.VAR_RETAIL_VALUE)){
                 isRetail = true;
            }
           

            // Read document code
            String docType = params.get(CRM_GenerateDoc_Constants.VAR_DOC);
            if (String.isBlank(docType) || !DOC_TO_VF.containsKey(docType)) {
                throw new AuraHandledException('Invalid or missing document type');
            }
            
            //PageReference fileName = DOC_TO_VF.containsKey(docType) ? DOC_TO_VF.get(docType) : Page.CRM_GenericPdfPreview;
            //String basefileName = docType + '_' + Date.today().format();


          	//Resolve VF (compile-time safe)
            PageReference pdfPage = DOC_TO_VF.get(docType);

            // Forward ALL params except doc
            for (String key : params.keySet()) {
                if (key != CRM_GenerateDoc_Constants.VAR_DOC) {
                    pdfPage.getParameters().put(key, params.get(key));
                }
            }

           
            Blob pdfBlob = pdfPage.getContentAsPDF();
           // String finalFileName = baseFileName + '_' + Date.today().format();

            // Password protect
            Blob protectedBlob =
                CRM_DocGenCtrl.passwordProtectCtrl(
                    new Map<String, Object>{
                        CRM_Constants.VAR_FILEBLOB => pdfBlob,
                        CRM_GenerateDoC_Constants.VAR_OPPRECORD => opp,
                         CRM_Constants.VAR_IS_RETAIL => isRetail
                    }
                );

            //Encode for UI
            base64Pdf = EncodingUtil.base64Encode(protectedBlob);
            hasError = false;

        } catch (Exception e) {
            hasError = true;
            errorMsg = e.getMessage();
             Map<String, Object> fieldsToInsertIntLog = new Map<String, Object>{
                               CRM_Constants.VAR_CRM_FLOW_NAME     => CRM_GenerateDoc_Constants.VAR_PREVIEW_DOC,
                                   CRM_Constants.VAR_CRM_DESCRITPION   => errorMsg ,
                                    CRM_Constants.VAR_LOANAPP => loanRecordId
                                   };
            
            CRM_CalloutUtil.logIntegrationError(fieldsToInsertIntLog);
            System.debug('Generic PDF Preview Error: ' + e);
        }
    }
    
    /*public static Blob passwordProtectCtrl(Map<String, Object> inputMap) {
    Blob fileBlob = (Blob)inputMap.get(CRM_Constants.VAR_FILEBLOB);
    // Extract Opportunity and the Retail flag from inputMap
    Opportunity oppRecord = (Opportunity)inputMap.get('opportunityRecord'); // Ensure this key matches what you pass
    Boolean isRetail = (Boolean)inputMap.get(CRM_Constants.VAR_IS_RETAIL);
    
    String password;	
    CRM_DocGenCtrl.PasswordRequestWrapper request;

    // Null check to prevent errors
    if (oppRecord != null && oppRecord.Account != null) {
        if (isRetail) {
            // RETAIL: Dynamic Name and PersonBirthdate
            request = new CRM_DocGenCtrl.PasswordRequestWrapper(
                oppRecord.Account.Name,
                oppRecord.Account.PersonBirthdate,
                null,
                true
            );
        } else {
            // CORPORATE: Dynamic Name and Phone
            request = new CRM_DocGenCtrl.PasswordRequestWrapper(
                oppRecord.Account.Name,
                null,
                oppRecord.Account.Phone,
                false
            );
        }

        password = CRM_DocGenCtrl.generatePassword(request);
        
        Map<String, Object> inputParams = new Map<String, Object>{
            CRM_Constants.VAR_FILEBLOB      => fileBlob,
            CRM_Constants.VAR_DOC_FILENAME  => oppRecord.Name, // Using Opp Name as filename dynamically
            CRM_Constants.VAR_DOC_PASSWORD  => password
        };
                            
        Map<String, Object> result = CRM_CalloutUtil.passwordProtectionRequest(inputParams);
        
        if (result != null && 
            (String)result.get(CRM_Constants.VAR_Status) == CRM_Constants.VAR_SUCCESS && 
            result.get(CRM_Constants.VAR_BLOB) != null) {
            
            fileBlob = (Blob)result.get(CRM_Constants.VAR_BLOB);
        } 
    }
    
    return fileBlob;
}*/
}
public without sharing class CRM_ProtectedDownloadService {

    @AuraEnabled
    public static String getProtectedDocument(String targetPage, String loanId) {

        if(String.isBlank(targetPage) || String.isBlank(loanId)) {
            throw new AuraHandledException('Missing parameters');
        }

        if(targetPage == 'CRM_GenerateWelcomeLetter') {
            return processWelcomeLetter(loanId);
        } else {
            return processRenderAsPdf(targetPage, loanId);
        }
    }

    /* ===============================
       WELCOME LETTER
       =============================== */

    private static String processWelcomeLetter(String loanId) {

        Opportunity loanRecord = [
            SELECT Id, Account.Name, Account.PersonBirthdate, Account.Phone, 
                                      Account.RecordType.Name
            FROM Opportunity
            WHERE Id = :loanId
            LIMIT 1
        ];

        Boolean isRetail =
            loanRecord.Account.RecordType.Name
                .equalsIgnoreCase(CRM_Constants.VAR_RETAIL_VALUE);

        Map<String,String> mapWL = new Map<String,String>();

        List<CRM_Integration_Mapping__mdt> jsonDynamic =
            CRM_Utility.getInteMappParmDetails(
                CRM_Constants.VAR_TEMPLATE_NAME_WELCOME_LETTER
            );

        if(!jsonDynamic.isEmpty()) {
            mapWL = CRM_Utility.generateJSON(
                loanRecord,
                jsonDynamic,
                mapWL
            );
        }

        CRM_CalloutUtil.CRM_ResponseWrapper docWrap =
            CRM_CalloutUtil.getWelcomeLetterResponse(mapWL);

        CRM_WelcomeLetterModel parseWL =
            (CRM_WelcomeLetterModel)
            JSON.deserialize(
                docWrap.response.getBody(),
                CRM_WelcomeLetterModel.class
            );

        Blob originalBlob =
            EncodingUtil.base64Decode(parseWL.result);

        Map<String,Object> inputMap =
            new Map<String,Object>{
                CRM_Constants.VAR_FILEBLOB => originalBlob,
                CRM_GenerateDoC_Constants.VAR_OPPRECORD => loanRecord,
                CRM_Constants.VAR_IS_RETAIL => isRetail,
                CRM_Constants.VAR_DOC_FILENAME => 'WelcomeLetter'
            };

        Blob protectedBlob =
            CRM_DocGenCtrl.passwordProtectCtrl(inputMap);

        return EncodingUtil.base64Encode(protectedBlob);
    }

    /* ===============================
       renderAs PDF PAGES
       =============================== */

    private static String processRenderAsPdf(String targetPage,
                                             String loanId) {

        PageReference pdfPage =
            new PageReference('/apex/' + targetPage);

        pdfPage.getParameters()
            .put(CRM_Constants.VAR_LOANID, loanId);

        Blob pdfBlob =
            pdfPage.getContentAsPDF();

        Opportunity opp =
            [SELECT Id,
                    Account.RecordType.Name
             FROM Opportunity
             WHERE Id = :loanId
             LIMIT 1];

        Boolean isRetail =
            opp.Account.RecordType.Name
                .equalsIgnoreCase(CRM_Constants.VAR_RETAIL_VALUE);

        Map<String,Object> inputMap =
            new Map<String,Object>{
                CRM_Constants.VAR_FILEBLOB => pdfBlob,
                CRM_GenerateDoC_Constants.VAR_OPPRECORD => opp,
                CRM_Constants.VAR_IS_RETAIL => isRetail,
                CRM_Constants.VAR_DOC_FILENAME => targetPage
            };

        Blob protectedBlob =
            CRM_DocGenCtrl.passwordProtectCtrl(inputMap);

        return EncodingUtil.base64Encode(protectedBlob);
    }
}
public without sharing class CRM_CrossSellOffersController {


    private static final String STATUS_INTERESTED     = CRM_ElmCrossSellPostWrapper.STATUS_INTERESTED;
    private static final String STATUS_NOT_INTERESTED = CRM_ElmCrossSellPostWrapper.STATUS_NOT_INTERESTED;
    private static final String STATUS_NOT_PITCHED    = CRM_ElmCrossSellPostWrapper.STATUS_NOT_PITCHED;

    // ── 1. GET TOKEN ──────────────────────────────────────────────────────────
    @AuraEnabled(cacheable=false)
    public static String CRM_getAuthToken() {
        // Config from custom metadata (DeveloperName: CRM_Get_ELM_Offer_Token)
        CRM_WebService__mdt tokenConfig = CRM_WebService__mdt.getInstance(CRM_ElmCrossSellPostWrapper.MDT_TOKEN_CONFIG);

        HttpRequest req = new HttpRequest();
        req.setEndpoint(tokenConfig.CRM_ServiceEndPoint__c);
        req.setMethod(tokenConfig.CRM_RequestType__c);
        req.setHeader(CRM_ElmCrossSellPostWrapper.HEADER_CONTENT_TYPE, tokenConfig.CRM_ContentType__c);
        req.setBody(
            CRM_ElmCrossSellPostWrapper.PARAM_GRANT_TYPE + EncodingUtil.urlEncode(tokenConfig.CRM_AuthorizationType__c, CRM_ElmCrossSellPostWrapper.ENCODING_UTF8)
            + CRM_ElmCrossSellPostWrapper.PARAM_CLIENT_ID     + EncodingUtil.urlEncode(tokenConfig.CRM_Client_Id__c,         CRM_ElmCrossSellPostWrapper.ENCODING_UTF8)
            + CRM_ElmCrossSellPostWrapper.PARAM_CLIENT_SECRET + EncodingUtil.urlEncode(tokenConfig.CRM_Client_Secret_Key__c, CRM_ElmCrossSellPostWrapper.ENCODING_UTF8)
            + CRM_ElmCrossSellPostWrapper.PARAM_SCOPE         + EncodingUtil.urlEncode(tokenConfig.CRM_Service_URL__c,        CRM_ElmCrossSellPostWrapper.ENCODING_UTF8)
        );
        req.setTimeout(CRM_ElmCrossSellPostWrapper.HTTP_CALLOUT_TIMEOUT);
        HttpResponse res;
        try {
            res = new Http().send(req);
        } catch (Exception calloutEx) {
            // Connection / timeout failure — log details, show clean message.
            logIntegration(null, CRM_ElmCrossSellPostWrapper.FLOW_ELM_GET,
                CRM_ElmCrossSellPostWrapper.MSG_TOKEN_FETCH_FAILED + CRM_ElmCrossSellPostWrapper.SUFFIX_CALLOUT_BRACKET + calloutEx.getMessage());
            throw new AuraHandledException(CRM_ElmCrossSellPostWrapper.MSG_SERVICE_UNAVAILABLE);
        }
        if (res.getStatusCode() < CRM_ElmCrossSellPostWrapper.HTTP_SUCCESS_MIN
            || res.getStatusCode() > CRM_ElmCrossSellPostWrapper.HTTP_SUCCESS_MAX) {
            // Full body goes to the log for debugging; user sees a clean message.
            logIntegration(null, CRM_ElmCrossSellPostWrapper.FLOW_ELM_GET,
                CRM_ElmCrossSellPostWrapper.MSG_TOKEN_FETCH_FAILED + res.getStatusCode() + CRM_ElmCrossSellPostWrapper.SUFFIX_BRACKET_COLON + res.getBody());
            throw new AuraHandledException(CRM_ElmCrossSellPostWrapper.MSG_SERVICE_UNAVAILABLE);
        }
        String token;
        try {
            Map<String, Object> tokenMap = (Map<String, Object>) JSON.deserializeUntyped(res.getBody());
            token = (String) tokenMap.get(CRM_ElmCrossSellPostWrapper.KEY_ACCESS_TOKEN);
        } catch (Exception parseEx) {
            logIntegration(null, CRM_ElmCrossSellPostWrapper.FLOW_ELM_GET,
                CRM_ElmCrossSellPostWrapper.MSG_JSON_PARSE_FAILED + CRM_ElmCrossSellPostWrapper.SEP_TOKEN_TAG + parseEx.getMessage()
                + CRM_ElmCrossSellPostWrapper.SEP_PIPE_BODY + res.getBody());
            throw new AuraHandledException(CRM_ElmCrossSellPostWrapper.MSG_SERVICE_UNAVAILABLE);
        }
        if (String.isBlank(token)) throw new AuraHandledException(CRM_ElmCrossSellPostWrapper.MSG_ACCESS_TOKEN_MISSING);
        return token;
    }

    // ── 2. FETCH OFFERS FROM ELM ──────────────────────────────────────────────
    @AuraEnabled(cacheable=false)
    public static String CRM_getCrossSellOffers(String applicationId, String bearerToken) {
        if (String.isBlank(applicationId)) throw new AuraHandledException(CRM_ElmCrossSellPostWrapper.MSG_APPID_BLANK);
        if (String.isBlank(bearerToken))   throw new AuraHandledException(CRM_ElmCrossSellPostWrapper.MSG_TOKEN_BLANK);

        // Config from custom metadata (DeveloperName: CRM_Get_ELM_Data)
        // Endpoint is a template containing {appId}, replaced at runtime.
        CRM_WebService__mdt offersConfig = CRM_WebService__mdt.getInstance(CRM_ElmCrossSellPostWrapper.MDT_OFFERS_CONFIG);
        String endpoint = offersConfig.CRM_ServiceEndPoint__c.replace(
            CRM_ElmCrossSellPostWrapper.APPID_PLACEHOLDER, EncodingUtil.urlEncode(applicationId.trim(), CRM_ElmCrossSellPostWrapper.ENCODING_UTF8)
        );

        HttpRequest req = new HttpRequest();
        req.setEndpoint(endpoint);
        req.setMethod(offersConfig.CRM_RequestType__c);
        req.setHeader(CRM_ElmCrossSellPostWrapper.HEADER_ACCEPT, offersConfig.CRM_ContentType__c);
        req.setHeader(CRM_ElmCrossSellPostWrapper.HEADER_CONTENT_TYPE, offersConfig.CRM_ContentType__c);
        req.setHeader(CRM_ElmCrossSellPostWrapper.HEADER_AUTH, CRM_ElmCrossSellPostWrapper.BEARER_PREFIX + bearerToken);
        req.setTimeout(CRM_ElmCrossSellPostWrapper.HTTP_CALLOUT_TIMEOUT);
        HttpResponse res;
        try {
            res = new Http().send(req);
        } catch (Exception calloutEx) {
            // Connection / timeout failure — log details, show clean message.
            logIntegration(null, CRM_ElmCrossSellPostWrapper.FLOW_ELM_GET,
                CRM_ElmCrossSellPostWrapper.MSG_OFFERS_API_FAILED + CRM_ElmCrossSellPostWrapper.SUFFIX_CALLOUT_APPID + applicationId + CRM_ElmCrossSellPostWrapper.SEP_COLON_SPACE + calloutEx.getMessage());
            throw new AuraHandledException(CRM_ElmCrossSellPostWrapper.MSG_SERVICE_UNAVAILABLE);
        }
        
        if (res.getStatusCode() < CRM_ElmCrossSellPostWrapper.HTTP_SUCCESS_MIN
            || res.getStatusCode() > CRM_ElmCrossSellPostWrapper.HTTP_SUCCESS_MAX) {
            // Full body goes to the log for debugging; user sees a clean message.
            logIntegration(null, CRM_ElmCrossSellPostWrapper.FLOW_ELM_GET,
                CRM_ElmCrossSellPostWrapper.MSG_OFFERS_API_FAILED + res.getStatusCode() + CRM_ElmCrossSellPostWrapper.SUFFIX_BRACKET_APPID + applicationId + CRM_ElmCrossSellPostWrapper.SEP_COLON_SPACE + res.getBody());
            throw new AuraHandledException(CRM_ElmCrossSellPostWrapper.MSG_SERVICE_UNAVAILABLE);
        }
        return res.getBody();
    }

    // ── 3. UPSERT CROSS SELL RECORDS ──────────────────────────────────────────
    @AuraEnabled(cacheable=false)
    public static List<CRM_Cross_Sell__c> CRM_upsertAndGetOffers(
        String rawJson,
        Id     loanOpportunityId,
        Id     caseId,
        Id     customerId
    ) {
        if (String.isBlank(rawJson)) throw new AuraHandledException(CRM_ElmCrossSellPostWrapper.MSG_NO_JSON);

        Map<String, Object> response;
        List<Object> dataList;
        try {
            response = (Map<String, Object>) JSON.deserializeUntyped(rawJson);
            dataList = (List<Object>) response.get(CRM_ElmCrossSellPostWrapper.KEY_DATA);
        } catch (Exception parseEx) {
            // Malformed / unexpected JSON — log the raw issue, show a clean message.
            logIntegration(null, CRM_ElmCrossSellPostWrapper.FLOW_ELM_UPSERT,
                CRM_ElmCrossSellPostWrapper.MSG_JSON_PARSE_FAILED + CRM_ElmCrossSellPostWrapper.SEP_PIPE + parseEx.getMessage()
                + CRM_ElmCrossSellPostWrapper.SEP_PIPE_RAWJSON + rawJson);
            throw new AuraHandledException(CRM_ElmCrossSellPostWrapper.MSG_JSON_PARSE_FAILED);
        }
        if (dataList == null || dataList.isEmpty()) throw new AuraHandledException(CRM_ElmCrossSellPostWrapper.MSG_NO_OFFERS_IN_API);

        // Existing records for this loan — keep status + know which are already uploaded to ELM
        Map<String, String> existingStatusMap  = new Map<String, String>();
        Set<String>         alreadyUploadedIds = new Set<String>();
        for (CRM_Cross_Sell__c existingRecord : [
            SELECT Id, CRM_Cross_SellOffer_Id__c, CRM_Cross_Sell_Status__c, CRM_ELM_Upload_Status__c
            FROM   CRM_Cross_Sell__c
            WHERE  CRM_Loan_Opportunity__c = :loanOpportunityId
              AND  CRM_Is_Source_ELM__c    = true
            WITH SYSTEM_MODE
        ]) {
            existingStatusMap.put(existingRecord.CRM_Cross_SellOffer_Id__c, existingRecord.CRM_Cross_Sell_Status__c);
            if (existingRecord.CRM_ELM_Upload_Status__c == true) {
                // Already pitched + pushed to ELM → work done, never touch again
                alreadyUploadedIds.add(existingRecord.CRM_Cross_SellOffer_Id__c);
            }
        }
        List<CRM_Cross_Sell__c> toUpsert = new List<CRM_Cross_Sell__c>();

        for (Object item : dataList) {
            Map<String, Object> offerMap = (Map<String, Object>) item;

            String offerIdStr = String.valueOf(offerMap.get(CRM_ElmCrossSellPostWrapper.FLD_OFFER_ID));

            // Skip offers already uploaded to ELM — covered, no re-pitch
            if (alreadyUploadedIds.contains(offerIdStr)) {
                
                continue;
            }

            // Filter: only offerEndDate > today
            String endDateStr = strVal(offerMap, CRM_ElmCrossSellPostWrapper.FLD_OFFER_END_DATE);
            if (String.isBlank(endDateStr)) {
                
                continue;
            }
            Date endDate;
            try { endDate = Date.valueOf(endDateStr); }
            catch(Exception ex) {
                System.debug(CRM_ElmCrossSellPostWrapper.DBG + CRM_ElmCrossSellPostWrapper.DBG_SKIP_BAD_END_OPEN + endDateStr + CRM_ElmCrossSellPostWrapper.DBG_SKIP_BAD_END_CLOSE + offerIdStr);
                continue;
            }
            if (endDate <= Date.today()) {
                continue;
            }

            CRM_Cross_Sell__c record = new CRM_Cross_Sell__c();
            record.CRM_Cross_SellOffer_Id__c      = offerIdStr;
            record.CRM_Is_Source_ELM__c           = true;
            record.CRM_Loan_Opportunity__c        = loanOpportunityId;
            record.CRM_Customer__c                = customerId;   // Account (Customer) — required field

            // Preserve existing pitching status — default only on first insert
            String existingStatus = existingStatusMap.get(offerIdStr);
            record.CRM_Cross_Sell_Status__c = String.isNotBlank(existingStatus)
                                              ? existingStatus : STATUS_NOT_PITCHED;

            // ── Field mappings (logic-relevant only) ──
            record.CRM_Agency__c                  = strVal(offerMap, CRM_ElmCrossSellPostWrapper.FLD_AGENCY_NAME);
            record.CRM_Agreement_ID__c            = strVal(offerMap, CRM_ElmCrossSellPostWrapper.FLD_LOAN_AGREEMENT_NO); // field length increased
            record.CRM_App_ID__c                  = strVal(offerMap, CRM_ElmCrossSellPostWrapper.FLD_APPLICATION_ID);
            record.CRM_Customer_Name__c           = strVal(offerMap, CRM_ElmCrossSellPostWrapper.FLD_CUSTOMER_NAME);
            record.CRM_Cross_Sell_Product_Name__c = strVal(offerMap, CRM_ElmCrossSellPostWrapper.FLD_TARGET_PRODUCT);
            record.CRM_Disposition__c             = strVal(offerMap, CRM_ElmCrossSellPostWrapper.FLD_DISPOSITION);
            record.CRM_Expiry_Date__c             = endDate;
            record.CRM_Extraction_Date__c         = String.isNotBlank(strVal(offerMap, CRM_ElmCrossSellPostWrapper.FLD_BUSINESS_DATE))
                                                    ? Date.valueOf(strVal(offerMap, CRM_ElmCrossSellPostWrapper.FLD_BUSINESS_DATE)) : null;
            record.CRM_Location__c                = strVal(offerMap, CRM_ElmCrossSellPostWrapper.FLD_STATE_NAME);
            record.CRM_City_of_Purchase__c        = strVal(offerMap, CRM_ElmCrossSellPostWrapper.FLD_CITY_NAME);
            record.CRM_LPL_Cross_Sell_ID__c       = offerMap.get(CRM_ElmCrossSellPostWrapper.FLD_CROSS_SELL_ID) != null
                                                    ? String.valueOf(offerMap.get(CRM_ElmCrossSellPostWrapper.FLD_CROSS_SELL_ID)) : null;
            record.CRM_ELM_Cross_Sell_Id__c       = offerMap.get(CRM_ElmCrossSellPostWrapper.FLD_CROSS_SELL_ID) != null
                                                    ? String.valueOf(offerMap.get(CRM_ElmCrossSellPostWrapper.FLD_CROSS_SELL_ID)) : null;
            record.CRM_Eligible_Amount__c         = decVal(offerMap, CRM_ElmCrossSellPostWrapper.FLD_MAX_OFFER_AMOUNT);
            record.CRM_Minimum_Loan_Amount__c     = decVal(offerMap, CRM_ElmCrossSellPostWrapper.FLD_MIN_OFFER_AMOUNT);
            record.CRM_LPL_MaturityDate__c        = String.isNotBlank(strVal(offerMap, CRM_ElmCrossSellPostWrapper.FLD_BASE_MATURITY_DATE))
                                                    ? Date.valueOf(strVal(offerMap, CRM_ElmCrossSellPostWrapper.FLD_BASE_MATURITY_DATE)) : null;
            record.CRM_Tenure_12_Months__c        = decVal(offerMap, CRM_ElmCrossSellPostWrapper.FLD_OFFER_AMOUNT_12M);
            record.CRM_Tenure_24_Months__c        = decVal(offerMap, CRM_ElmCrossSellPostWrapper.FLD_OFFER_AMOUNT_24M);
            record.CRM_Tenure_30_Months__c        = decVal(offerMap, CRM_ElmCrossSellPostWrapper.FLD_OFFER_AMOUNT_30M);
            record.CRM_Tenure_36_Months__c        = decVal(offerMap, CRM_ElmCrossSellPostWrapper.FLD_OFFER_AMOUNT_36M);
            record.CRM_Tenure_48_Months__c        = decVal(offerMap, CRM_ElmCrossSellPostWrapper.FLD_OFFER_AMOUNT_48M);

            // ── Additional ELM fields (all Text(50) — safe-capped) ──
            record.CRM_Element_Value__c           = strValCapped(offerMap, CRM_ElmCrossSellPostWrapper.FLD_ELEMENT_VALUE,        CRM_ElmCrossSellPostWrapper.TEXT_FIELD_MAX_LEN);
            record.CRM_Element_Type__c            = strValCapped(offerMap, CRM_ElmCrossSellPostWrapper.FLD_ELEMENT_TYPE,         CRM_ElmCrossSellPostWrapper.TEXT_FIELD_MAX_LEN);
            record.CRM_Customer_Add_Mobile__c     = strValCapped(offerMap, CRM_ElmCrossSellPostWrapper.FLD_CUSTOMER_ADD_MOBILE,  CRM_ElmCrossSellPostWrapper.TEXT_FIELD_MAX_LEN);
            record.CRM_Target_Product_Group__c    = strValCapped(offerMap, CRM_ElmCrossSellPostWrapper.FLD_TARGET_PRODUCT_GROUP, CRM_ElmCrossSellPostWrapper.TEXT_FIELD_MAX_LEN);
            record.CRM_Bureau_Score__c            = strValCapped(offerMap, CRM_ElmCrossSellPostWrapper.FLD_BUREAU_SCORE,         CRM_ElmCrossSellPostWrapper.TEXT_FIELD_MAX_LEN);
            record.CRM_Eligible_Loan_Amount__c    = strValCapped(offerMap, CRM_ElmCrossSellPostWrapper.FLD_ELIGIBLE_LOAN_AMOUNT, CRM_ElmCrossSellPostWrapper.TEXT_FIELD_MAX_LEN);
            record.CRM_Risk_Decile__c             = strValCapped(offerMap, CRM_ElmCrossSellPostWrapper.FLD_RISK_DECILE,          CRM_ElmCrossSellPostWrapper.TEXT_FIELD_MAX_LEN);
            record.CRM_Cif_No__c                  = strValCapped(offerMap, CRM_ElmCrossSellPostWrapper.FLD_CIF_NO,               CRM_ElmCrossSellPostWrapper.TEXT_FIELD_MAX_LEN);
            record.CRM_Base_Product__c            = strValCapped(offerMap, CRM_ElmCrossSellPostWrapper.FLD_BASE_PRODUCT,         CRM_ElmCrossSellPostWrapper.TEXT_FIELD_MAX_LEN);
            record.CRM_Campaign_Type__c           = strValCapped(offerMap, CRM_ElmCrossSellPostWrapper.FLD_CAMPAIGN_TYPE,        CRM_ElmCrossSellPostWrapper.TEXT_FIELD_MAX_LEN);
            record.CRM_Bureau_Category__c         = strValCapped(offerMap, CRM_ElmCrossSellPostWrapper.FLD_BUREAU_CATEGORY,      CRM_ElmCrossSellPostWrapper.TEXT_FIELD_MAX_LEN);
            record.CRM_Offer_Category__c          = strValCapped(offerMap, CRM_ElmCrossSellPostWrapper.FLD_OFFER_CATEGORY,       CRM_ElmCrossSellPostWrapper.TEXT_FIELD_MAX_LEN);
            record.CRM_Customer_Segment__c        = strValCapped(offerMap, CRM_ElmCrossSellPostWrapper.FLD_CUSTOMER_SEGMENT,     CRM_ElmCrossSellPostWrapper.TEXT_FIELD_MAX_LEN);
            record.CRM_Medium_Of_Comm__c          = strValCapped(offerMap, CRM_ElmCrossSellPostWrapper.FLD_MEDIUM_OF_COMM,       CRM_ElmCrossSellPostWrapper.TEXT_FIELD_MAX_LEN);

            toUpsert.add(record);
        }

        

        if (!toUpsert.isEmpty()) {
            try {
                // allOrNone = false so partial success is allowed, but we
                // collect every row-level error and surface it for debugging.
                List<Database.UpsertResult> results = Database.upsert(
                    toUpsert, CRM_Cross_Sell__c.Fields.CRM_Cross_SellOffer_Id__c, false, AccessLevel.SYSTEM_MODE
                );

                Integer okCount = 0;
                List<String> errMsgs = new List<String>();
                for (Integer idx = 0; idx < results.size(); idx++) {
                    if (results[idx].isSuccess()) {
                        okCount++;
                    } else {
                        for (Database.Error err : results[idx].getErrors()) {
                            String line = CRM_ElmCrossSellPostWrapper.ERR_OFFERID_PREFIX + toUpsert[idx].CRM_Cross_SellOffer_Id__c +
                                CRM_ElmCrossSellPostWrapper.ERR_ARROW + err.getStatusCode() + CRM_ElmCrossSellPostWrapper.SEP_COLON_SPACE + err.getMessage() +
                                CRM_ElmCrossSellPostWrapper.ERR_FIELDS_OPEN + String.join(err.getFields(), CRM_ElmCrossSellPostWrapper.ERR_FIELDS_DELIM) + CRM_ElmCrossSellPostWrapper.ERR_FIELDS_CLOSE;
                            errMsgs.add(line);
                            System.debug(CRM_ElmCrossSellPostWrapper.DBG + CRM_ElmCrossSellPostWrapper.DBG_UPSERT_FAIL + line);
                        }
                    }
                }
                
                if (!errMsgs.isEmpty()) {
                    String joined = String.join(errMsgs, CRM_ElmCrossSellPostWrapper.SEP_DOUBLE_PIPE);
                    logIntegration(null, CRM_ElmCrossSellPostWrapper.FLOW_ELM_UPSERT, joined);
                    throw new AuraHandledException(CRM_ElmCrossSellPostWrapper.MSG_UPSERT_ERRORS + joined);
                }
            } catch(DmlException dmlError) {
                
                logIntegration(null, CRM_ElmCrossSellPostWrapper.FLOW_ELM_UPSERT, dmlError.getMessage());
                throw new AuraHandledException(CRM_ElmCrossSellPostWrapper.MSG_UPSERT_DML_FAILED + dmlError.getMessage());
            }
        }

        List<CRM_Cross_Sell__c> finalList = CRM_getExistingOffers(loanOpportunityId);
        System.debug(CRM_ElmCrossSellPostWrapper.DBG + CRM_ElmCrossSellPostWrapper.DBG_GET_EXISTING_RET + finalList.size());
        return finalList;
    }

    // ── 4. GET EXISTING RECORDS (not expired) ─────────────────────────────────
    @AuraEnabled(cacheable=false)
    public static List<CRM_Cross_Sell__c> CRM_getExistingOffers(Id loanOpportunityId) {
        return [
            SELECT Id,
                   CRM_Cross_SellOffer_Id__c,
                   CRM_Cross_Sell_Product_Name__c,
                   CRM_Agreement_ID__c,
                   CRM_App_ID__c,
                   CRM_Customer_Name__c,
                   CRM_Customer__c,
                   CRM_Customer__r.Phone,
                   CRM_Customer__r.CRM_UCIC_Number__c,
                   CRM_Agency__c,
                   CRM_Eligible_Amount__c,
                   CRM_Minimum_Loan_Amount__c,
                   CRM_Expiry_Date__c,
                   CRM_Extraction_Date__c,
                   CRM_LPL_MaturityDate__c,
                   CRM_Location__c,
                   CRM_City_of_Purchase__c,
                   CRM_Cross_Sell_Status__c,
                   CRM_Disposition__c,
                   CRM_LPL_Cross_Sell_ID__c,
                   CRM_ELM_Cross_Sell_Id__c,
                   CRM_Tenure_12_Months__c,
                   CRM_Tenure_24_Months__c,
                   CRM_Tenure_30_Months__c,
                   CRM_Tenure_36_Months__c,
                   CRM_Tenure_48_Months__c,
                   CRM_Remarks__c,
                   CRM_ELM_Upload_Status__c,
                   CRM_ELM_CrossSell_Expired__c,
                   CRM_Is_Source_ELM__c,
                   CRM_Loan_Opportunity__c,
                   CRM_Loan_Opportunity__r.AccountId,
                   CRM_Pitching_Time__c,
                   LastModifiedDate
            FROM   CRM_Cross_Sell__c
            WHERE  CRM_Loan_Opportunity__c = :loanOpportunityId
              AND  CRM_Is_Source_ELM__c    = true
              AND  CRM_Expiry_Date__c      > TODAY
            WITH SYSTEM_MODE
            ORDER BY CreatedDate DESC
            // NOTE: switch back to CRM_ELM_CrossSell_Expired__c = false
            //       once basic display is verified.
        ];
    }

    // ── 5. UPDATE PITCHING STATUS (+ ELM POST via future) ─────────────────────
    @AuraEnabled(cacheable=false)
    public static String CRM_updatePitchingStatus(
        Id     crossSellId,
        String status,
        String remarks,
        Id     loanOpportunityId,
        Boolean isEmailInterest,
        String suppliedEmail
    ) {
        if (String.isBlank(status)) throw new AuraHandledException(CRM_ElmCrossSellPostWrapper.MSG_STATUS_REQUIRED);

        // Server-side: Not Interested requires remarks
        if (status.equalsIgnoreCase(STATUS_NOT_INTERESTED) && String.isBlank(remarks)) {
            throw new AuraHandledException(CRM_ElmCrossSellPostWrapper.MSG_REMARKS_MANDATORY);
        }

        List<CRM_Cross_Sell__c> recs = [
            SELECT Id, CRM_Cross_Sell_Status__c, CRM_Remarks__c,
                   CRM_ELM_Upload_Status__c,
                   CRM_Customer__c,
                   CRM_Customer__r.Phone,
                   CRM_Customer__r.CRM_UCIC_Number__c,
                   CRM_Customer__r.CRM_Is_Cross_Sell_Checked__c,
                   CRM_Loan_Opportunity__r.AccountId,
                   CRM_App_ID__c
            FROM   CRM_Cross_Sell__c
            WHERE  Id = :crossSellId
            WITH SYSTEM_MODE
            LIMIT  1
        ];
        if (recs.isEmpty()) throw new AuraHandledException(CRM_ElmCrossSellPostWrapper.MSG_RECORD_NOT_FOUND);

        CRM_Cross_Sell__c record = recs[0];

        // Server-side guard: lock once pitched
        if (record.CRM_Cross_Sell_Status__c != null &&
            !record.CRM_Cross_Sell_Status__c.equalsIgnoreCase(STATUS_NOT_PITCHED)) {
            throw new AuraHandledException(
                CRM_ElmCrossSellPostWrapper.MSG_ALREADY_SUBMITTED + record.CRM_Cross_Sell_Status__c
            );
        }

        record.CRM_Cross_Sell_Status__c = status;
        record.CRM_Remarks__c           = status.equalsIgnoreCase(STATUS_INTERESTED) ? CRM_ElmCrossSellPostWrapper.VAL_EMPTY : remarks;
        record.CRM_ELM_Upload_Status__c = false;
        // Stamp the pitch time once — this drives the 30-day pitched window
        // in the LWC and is never touched by the upsert flow.
        record.CRM_Pitching_Time__c     = System.now();

        Id newCaseId = null;

        try {
            if (status.equalsIgnoreCase(STATUS_INTERESTED)) {

                // Mark the related Account (Customer) as cross-sell checked BEFORE
                // creating the Case, otherwise an Account validation blocks the insert.
                if (record.CRM_Customer__c != null &&
                    record.CRM_Customer__r.CRM_Is_Cross_Sell_Checked__c != true) {
                    Database.update(new Account(
                        Id = record.CRM_Customer__c,
                        CRM_Is_Cross_Sell_Checked__c = true
                    ), AccessLevel.SYSTEM_MODE);
                }
                 
                String caseOrigin = isEmailInterest == true ? 'Email' : CRM_Constants.VAR_INBOUND;//added by pavan cross sell

                Case caseObj = new Case(
                    CRM_Problem_Description__c    = CRM_Constants.VAR_CROSS_SELL_PROBLEM_DESC,
                    CRM_Call_Back_No__c           = record.CRM_Customer__r?.Phone,
                    CRM_Cross_Sell__c             = record.Id,
                    CRM_Query_Descriptions__c     = CRM_Constants.VAR_CROSS_SELL_QUERY_DESC,
                    CRM_Sub_Query_Descriptions__c = CRM_Constants.VAR_CROSS_SELL_SUB_QUERY_DESC,
                    Origin                        = caseOrigin,//updated by pavan crosssell
                    CRM_Source__c                 = CRM_Constants.VAR_SOURCE_TYPE_CUSTOMER,
                    CRM_Query_Type__c             = CRM_Constants.VAR_QUERY_TYPE_REQUEST,
                    CRM_Resolution_Type__c        = CRM_Constants.VAR_RESOLUTION_TYPE_FTR,
                    CRM_App_Id__c                 = loanOpportunityId,
                    CRM_Solution_Details__c       = CRM_Constants.VAR_CROSS_SELL_SOLUTION_DETAILS,
                    Status                        = CRM_Constants.VAR_CLOSED,
                    RecordTypeId = Schema.SObjectType.Case.getRecordTypeInfosByName()
                                        .get(CRM_Constants.VAR_RETAIL_VALUE).getRecordTypeId()
                );
                if (isEmailInterest == true && !String.isBlank(suppliedEmail)) {
                    caseObj.SuppliedEmail = suppliedEmail;
                }
                if (record.CRM_Loan_Opportunity__r?.AccountId != null) {
                    caseObj.AccountId = record.CRM_Loan_Opportunity__r.AccountId;
                }
                Database.insert(caseObj, AccessLevel.SYSTEM_MODE);
                newCaseId = caseObj.Id;
            }

            Database.update(record, AccessLevel.SYSTEM_MODE);

        } catch (Exception dmlEx) {
            // SF update / Case creation failed — log and surface to the user.
            logIntegration(record.Id, CRM_ElmCrossSellPostWrapper.FLOW_ELM_UPDATE, dmlEx.getMessage());
            throw new AuraHandledException(CRM_ElmCrossSellPostWrapper.MSG_SF_UPDATE_FAILED + dmlEx.getMessage());
        }

        // ELM POST runs asynchronously (separate transaction) so the user gets
        // an immediate response. On success the future marks
        // CRM_ELM_Upload_Status__c = true, which excludes the offer from re-pitch.
        CRM_postToELMFuture(record.Id, newCaseId);

        return newCaseId != null ? String.valueOf(newCaseId) : null;
    }

    // ── ELM SYNC (POST) — async future, callout enabled ───────────────────────
    @future(callout=true)
    public static void CRM_postToELMFuture(Id crossSellId, Id caseId) {
        try {
            List<CRM_Cross_Sell__c> recs = [
                SELECT Id, CRM_Cross_Sell_Status__c, CRM_Remarks__c,
                       CRM_Customer__r.CRM_UCIC_Number__c,
                       CRM_ELM_Cross_Sell_Id__c
                FROM   CRM_Cross_Sell__c
                WHERE  Id = :crossSellId
                WITH SYSTEM_MODE
                LIMIT  1
            ];
            if (recs.isEmpty()) return;
            CRM_Cross_Sell__c record = recs[0];

            String elmToken = ELMPortalTokenRequest();
            if (String.isBlank(elmToken)) {
                logIntegration(crossSellId, CRM_ElmCrossSellPostWrapper.FLOW_ELM_POST, CRM_ElmCrossSellPostWrapper.MSG_ELM_TOKEN_FAILED);
                return;
            }

            String caseNumber = CRM_ElmCrossSellPostWrapper.SPACE;
            if (caseId != null) {
                List<Case> cases = [SELECT CaseNumber FROM Case WHERE Id = :caseId WITH SYSTEM_MODE LIMIT 1];
                if (!cases.isEmpty()) caseNumber = cases[0].CaseNumber;
            }

            CRM_ElmCrossSellPostWrapper dataWrapper = new CRM_ElmCrossSellPostWrapper();
            dataWrapper.crossSellId       = String.isNotBlank(record.CRM_ELM_Cross_Sell_Id__c)
                                             ? record.CRM_ELM_Cross_Sell_Id__c : CRM_ElmCrossSellPostWrapper.VAL_EMPTY;
            dataWrapper.crmInboundHotLead = CRM_Constants.VAR_FALSEVAL;
            dataWrapper.crmStatus         = CRM_Constants.VAR_PITCHEDANDNOTINTERESTEDELM;

            if (record.CRM_Cross_Sell_Status__c != null &&
                record.CRM_Cross_Sell_Status__c.equalsIgnoreCase(STATUS_INTERESTED)) {
                dataWrapper.crmInboundHotLead = CRM_Constants.VAR_TRUEVAL;
                dataWrapper.crmStatus         = CRM_Constants.VAR_PITCHEDANDINTERESTEDELM;
            }

            dataWrapper.crmRemarks      = String.isNotBlank(record.CRM_Remarks__c) ? record.CRM_Remarks__c : CRM_ElmCrossSellPostWrapper.SPACE;
            dataWrapper.crmPitchingTime = DateTime.now();
            dataWrapper.crmCaseNumber   = caseNumber;

            String jsonBody = JSON.serialize(new List<CRM_ElmCrossSellPostWrapper>{ dataWrapper });
            CRM_WebService__mdt config = CRM_WebService__mdt.getInstance(CRM_Constants.VAR_ELMAPI);
            String responseBody = ELMPortalPOSTRequest(
                jsonBody, config.CRM_Service_URL__c, config, elmToken
            );

            Map<String, Object> respMap    = (Map<String, Object>) JSON.deserializeUntyped(responseBody);
            Map<String, Object> dataMap    = (Map<String, Object>) respMap.get(CRM_Constants.VAR_DATA);
            Map<String, Object> successMap = (Map<String, Object>) dataMap?.get(CRM_Constants.VAR_SUCCESSUPDATES);
            Map<String, Object> failMap    = (Map<String, Object>) dataMap?.get(CRM_Constants.VAR_FAILEDUPDATES);
            String matchKey = record.CRM_ELM_Cross_Sell_Id__c;

            if (successMap != null && successMap.containsKey(matchKey)) {
                // ELM accepted → mark uploaded so it is never re-pitched
                try {
                    Database.update(new CRM_Cross_Sell__c(Id = record.Id, CRM_ELM_Upload_Status__c = true), AccessLevel.SYSTEM_MODE);
                } catch (Exception upEx) {
                    logIntegration(record.Id, CRM_ElmCrossSellPostWrapper.FLOW_ELM_UPDATE,
                        CRM_ElmCrossSellPostWrapper.MSG_UPLOAD_FLAG_FAILED + upEx.getMessage());
                }
            } else if (failMap != null && failMap.containsKey(matchKey)) {
                logIntegration(record.Id, CRM_ElmCrossSellPostWrapper.FLOW_ELM_POST, String.valueOf(failMap.get(matchKey)));
            } else {
                logIntegration(record.Id, CRM_ElmCrossSellPostWrapper.FLOW_ELM_POST,
                    CRM_ElmCrossSellPostWrapper.MSG_ELM_NO_KEY + matchKey + CRM_ElmCrossSellPostWrapper.MSG_IN_SUCCESS_FAILED + responseBody);
            }
        } catch (Exception ex) {
            logIntegration(crossSellId, CRM_ElmCrossSellPostWrapper.FLOW_ELM_POST, ex.getMessage());
        }
    }

    // ── ELM PORTAL CALLOUTS (moved in from CRM_CalloutUtil) ───────────────────
    // POST the cross sell sync payload to ELM. Config (request type, content
    // type) comes from the passed CRM_WebService__mdt record.
    public static String ELMPortalPOSTRequest(String jsonBody, String endPointURL, CRM_WebService__mdt dataSyncConfig, String accessToken) {
        // Create and configure HTTP request
        HttpRequest httpRequest = new HttpRequest();
        httpRequest.setMethod(dataSyncConfig.CRM_RequestType__c);
        httpRequest.setEndpoint(endPointURL);
        httpRequest.setHeader(CRM_Constants.VAR_HEADER_CONTENT_TYPE, dataSyncConfig.CRM_ContentType__c);
        httpRequest.setHeader(CRM_Constants.VAR_HEADER_AUTHORIZATION, CRM_Constants.VAR_BEARER + accessToken);
        httpRequest.setBody(jsonBody);

        

        Http http = new Http();
        HttpResponse res = http.send(httpRequest);

        Integer statusCode   = res.getStatusCode();
        String  responseBody = res.getBody();

        Set<Integer> successStatusCodes = new Set<Integer>{
            Integer.valueOf(CRM_Constants.VAR_200),
            Integer.valueOf(CRM_Constants.VAR_201),
            Integer.valueOf(CRM_Constants.VAR_202),
            Integer.valueOf(CRM_Constants.VAR_203),
            Integer.valueOf(CRM_Constants.VAR_204)
        };

        String resBody;
        if (successStatusCodes.contains(statusCode)) {
            resBody = responseBody;
        } else {
            String errorMessage = CRM_Constants.VAR_ERROR_DESCRIPTION + CRM_ElmCrossSellPostWrapper.SEP_COLON_SPACE + statusCode + CRM_ElmCrossSellPostWrapper.SEP_DASH
                                  + (responseBody != null ? responseBody : CRM_ElmCrossSellPostWrapper.MSG_NO_RESPONSE_BODY);
            logIntegration(null, CRM_Constants.VAR_POSTELMDATA, errorMessage);
        }

        return resBody;
    }

    // Fetch an ELM access token using the VAR_ELMAPI metadata config.
    public static String ELMPortalTokenRequest() {
        String elmToken = CRM_ElmCrossSellPostWrapper.VAL_EMPTY;

        CRM_WebService__mdt elmAPIConfig = CRM_WebService__mdt.getInstance(CRM_Constants.VAR_ELMAPI);
        if (elmAPIConfig == null) {
            logIntegration(null, CRM_ElmCrossSellPostWrapper.FLOW_ELM_POST,
                CRM_ElmCrossSellPostWrapper.MSG_MISSING_WS_CONFIG + CRM_Constants.VAR_ELMAPI);
            return elmToken;
        }

        HttpRequest req = new HttpRequest();
        req.setEndpoint(elmAPIConfig.CRM_ServiceEndPoint__c);
        req.setMethod(elmAPIConfig.CRM_RequestType__c);
        req.setHeader(CRM_Constants.VAR_HEADER_CONTENT_TYPE, CRM_Constants.VAR_HEADER_APP_URLENCODED);

        Map<String, String> requestParams = new Map<String, String>{
            CRM_Constants.VAR_CLIENTID     => elmAPIConfig.CRM_Client_Id__c,
            CRM_Constants.VAR_CLIENTSECRET => elmAPIConfig.CRM_Client_Secret_Key__c,
            CRM_Constants.VAR_GRANTTYPE    => elmAPIConfig.CRM_WebService_Grant_Type__c,
            CRM_Constants.VAR_SCOPE        => elmAPIConfig.CRM_AuthorizationType__c
        };

        List<String> encodedPairs = new List<String>();
        for (String key : requestParams.keySet()) {
            encodedPairs.add(
                EncodingUtil.urlEncode(key, CRM_Constants.VAR_UTF) + CRM_ElmCrossSellPostWrapper.SEP_EQUALS +
                EncodingUtil.urlEncode(requestParams.get(key), CRM_Constants.VAR_UTF)
            );
        }
        String requestBody = String.join(encodedPairs, CRM_Constants.VAR_AMP);
        req.setBody(requestBody);


        Http http = new Http();
        HttpResponse res;
        try {
            res = http.send(req);
        } catch (Exception ex) {
            logIntegration(null, CRM_ElmCrossSellPostWrapper.FLOW_ELM_POST, CRM_ElmCrossSellPostWrapper.MSG_ELM_CONN_FAILED + ex.getMessage());
            return elmToken;
        }

        if (res.getStatusCode() >= CRM_ElmCrossSellPostWrapper.HTTP_SUCCESS_MIN && res.getStatusCode() <= CRM_ElmCrossSellPostWrapper.HTTP_SUCCESS_MAX) {
            Map<String, Object> responseMap = (Map<String, Object>) JSON.deserializeUntyped(res.getBody());
            elmToken = (String) responseMap.get(CRM_Constants.VAR_ACCESSTOKEN);
        } else {
            logIntegration(null, CRM_ElmCrossSellPostWrapper.FLOW_ELM_POST,
                CRM_ElmCrossSellPostWrapper.MSG_ERROR_PREFIX + res.getStatusCode() + CRM_ElmCrossSellPostWrapper.SEP_DASH + res.getBody());
        }

        return elmToken;
    }

    // ── INTEGRATION LOG HELPER (non-blocking, never throws) ───────────────────
    private static void logIntegration(Id crossSellId, String flowName, String msg) {
        try {
            if (String.isBlank(msg))      msg      = CRM_ElmCrossSellPostWrapper.MSG_UNKNOWN_ERROR;
            if (String.isBlank(flowName)) flowName = CRM_ElmCrossSellPostWrapper.FLOW_DEFAULT;
            Database.insert(new CRM_Integration_Log__c(
                CRM_Cross_Sell__c  = crossSellId,
                CRM_Flow_Name__c   = flowName,
                CRM_Description__c = msg.length() > CRM_ElmCrossSellPostWrapper.LOG_DESC_MAX_LEN ? msg.substring(0, CRM_ElmCrossSellPostWrapper.LOG_DESC_SUBSTR_END) : msg
            ), AccessLevel.SYSTEM_MODE);
        } catch (Exception logEx) {
            System.debug(CRM_ElmCrossSellPostWrapper.DBG + CRM_ElmCrossSellPostWrapper.DBG_LOG_INSERT_FAILED + logEx.getMessage());
        }
    }

    @AuraEnabled(cacheable=true)
    public static CRM_CaseContext CRM_getCaseContext(Id recordId, String objectApiName) {
        
        if (objectApiName == CRM_ElmCrossSellPostWrapper.OBJ_OPPORTUNITY) {
            return getOpportunityContext(recordId);
        }
        return getCaseContext(recordId);
    }

    // -- Opportunity (loan) page: recordId is the loan opportunity itself --
    private static CRM_CaseContext getOpportunityContext(Id opportunityId) {
        CRM_CaseContext context = new CRM_CaseContext();
        try {
            List<Opportunity> opps = [
                SELECT Id, CRM_LMS_ApplicationId__c, AccountId
                FROM   Opportunity
                WHERE  Id = :opportunityId
                WITH SYSTEM_MODE
                LIMIT  1
            ];
            if (opps.isEmpty()) {
                context.hasLoan      = false;
                context.errorMessage = CRM_ElmCrossSellPostWrapper.MSG_OPP_NOT_FOUND;
                logIntegration(null, CRM_ElmCrossSellPostWrapper.FLOW_CONTEXT,
                    CRM_ElmCrossSellPostWrapper.MSG_OPP_NOT_FOUND + CRM_ElmCrossSellPostWrapper.DBG_OPPORTUNITYID + opportunityId);
                return context;
            }
            Opportunity opp = opps[0];
            if (String.isBlank(opp.CRM_LMS_ApplicationId__c)) {
                context.hasLoan      = false;
                context.errorMessage = CRM_ElmCrossSellPostWrapper.MSG_OPP_LMS_MISSING;
            } else {
                context.hasLoan           = true;
                context.applicationId     = opp.CRM_LMS_ApplicationId__c;
                context.loanOpportunityId = opp.Id;            // the loan itself
                context.customerId        = opp.AccountId;     // Account = Customer
            }
        } catch (Exception ex) {
            context.hasLoan      = false;
            context.errorMessage = CRM_ElmCrossSellPostWrapper.MSG_OPP_RETRIEVE_ERR + ex.getMessage();
            logIntegration(null, CRM_ElmCrossSellPostWrapper.FLOW_CONTEXT,
                CRM_ElmCrossSellPostWrapper.MSG_OPP_RETRIEVE_ERR + CRM_ElmCrossSellPostWrapper.DBG_OPPORTUNITYID + opportunityId + CRM_ElmCrossSellPostWrapper.SEP_PIPE + ex.getMessage());
        }
        return context;
    }

    // -- Case page: original flow via CRM_App_Id__c (loan tagged on Case) --
    private static CRM_CaseContext getCaseContext(Id caseId) {
        CRM_CaseContext context = new CRM_CaseContext();
        try {
            List<Case> caseRecords = [
                SELECT Id, CRM_App_Id__c,
                       CRM_App_Id__r.CRM_LMS_ApplicationId__c,
                       CRM_App_Id__r.AccountId
                FROM   Case
                WHERE  Id = :caseId
                WITH SYSTEM_MODE
                LIMIT  1
            ];
            if (caseRecords.isEmpty()) {
                context.hasLoan      = false;
                context.errorMessage = CRM_ElmCrossSellPostWrapper.MSG_CASE_NOT_FOUND;
                logIntegration(null, CRM_ElmCrossSellPostWrapper.FLOW_CONTEXT,
                    CRM_ElmCrossSellPostWrapper.MSG_CASE_NOT_FOUND + CRM_ElmCrossSellPostWrapper.DBG_CASEID_SPACE + caseId);
                return context;
            }
            Case caseRecord = caseRecords[0];
            if (caseRecord.CRM_App_Id__c == null) {
                context.hasLoan      = false;
                context.errorMessage = CRM_ElmCrossSellPostWrapper.MSG_LOAN_NOT_TAGGED;
            } else if (String.isBlank(caseRecord.CRM_App_Id__r.CRM_LMS_ApplicationId__c)) {
                context.hasLoan      = false;
                context.errorMessage = CRM_ElmCrossSellPostWrapper.MSG_LMS_ID_MISSING;
            } else {
                context.hasLoan           = true;
                context.applicationId     = caseRecord.CRM_App_Id__r.CRM_LMS_ApplicationId__c;
                context.loanOpportunityId = caseRecord.CRM_App_Id__c;
                context.customerId        = caseRecord.CRM_App_Id__r.AccountId;   // Account = Customer
            }
        } catch (Exception ex) {
            context.hasLoan      = false;
            context.errorMessage = CRM_ElmCrossSellPostWrapper.MSG_CASE_RETRIEVE_ERR + ex.getMessage();
            logIntegration(null, CRM_ElmCrossSellPostWrapper.FLOW_CONTEXT,
                CRM_ElmCrossSellPostWrapper.MSG_CASE_RETRIEVE_ERR + CRM_ElmCrossSellPostWrapper.DBG_CASEID_SPACE + caseId + CRM_ElmCrossSellPostWrapper.SEP_PIPE + ex.getMessage());
        }
        return context;
    }

    // ── HELPERS ───────────────────────────────────────────────────────────────
    private static String strVal(Map<String, Object> fieldMap, String key) {
        Object val = fieldMap.get(key);
        return (val != null && String.valueOf(val) != CRM_ElmCrossSellPostWrapper.LITERAL_NULL) ? String.valueOf(val) : null;
    }

    // Safe text for Text(N) fields: null/blank-safe, trims, and caps length so a
    // long value never throws STRING_TOO_LONG. Pass the field's max length.
    private static String strValCapped(Map<String, Object> fieldMap, String key, Integer maxLen) {
        String val = strVal(fieldMap, key);
        if (String.isBlank(val)) return null;
        val = val.trim();
        if (val.length() > maxLen) val = val.substring(0, maxLen);
        return val;
    }

    private static Decimal decVal(Map<String, Object> fieldMap, String key) {
        Object val = fieldMap.get(key);
        if (val == null) return null;
        try { return Decimal.valueOf(String.valueOf(val)); } catch (Exception ex) { return null; }
    }
    //added by Pavan Crossell LCPS-1093
        @AuraEnabled
    public static CRM_Cross_Sell__c CRM_getOfferById(Id crossSellId) {

        if (crossSellId == null) {
            throw new AuraHandledException('Cross Sell Offer Id is required.');
        }

        List<CRM_Cross_Sell__c> offers = [
            SELECT Id,
                CRM_Cross_SellOffer_Id__c,
                CRM_Cross_Sell_Product_Name__c,
                CRM_Agency__c,
                CRM_Customer_Name__c,
                CRM_Minimum_Loan_Amount__c,
                CRM_Eligible_Amount__c,
                CRM_Expiry_Date__c,
                CRM_Disposition__c,
                CRM_City_of_Purchase__c,
                CRM_Location__c,
                CRM_Agreement_ID__c,
                CRM_LPL_MaturityDate__c,
                CRM_Extraction_Date__c,
                CRM_Tenure_12_Months__c,
                CRM_Tenure_24_Months__c,
                CRM_Tenure_30_Months__c,
                CRM_Tenure_36_Months__c,
                CRM_Tenure_48_Months__c,
                CRM_Cross_Sell_Status__c,
                CRM_Pitching_Time__c,
                CRM_Remarks__c,
                LastModifiedDate,
                CRM_Loan_Opportunity__c,
                CRM_App_ID__c,
                CRM_Loan_Opportunity__r.Account.PersonEmail,
                CRM_Customer__c
            FROM CRM_Cross_Sell__c
            WHERE Id = :crossSellId
            WITH SYSTEM_MODE
            LIMIT 1
        ];

        if (offers.isEmpty()) {
            throw new AuraHandledException(
                CRM_ElmCrossSellPostWrapper.MSG_RECORD_NOT_FOUND
            );
        }

        return offers[0];
    }

    public class CRM_CaseContext {
        @AuraEnabled public Boolean hasLoan = false;
        @AuraEnabled public String  applicationId;
        @AuraEnabled public Id      loanOpportunityId;
        @AuraEnabled public Id      customerId;
        @AuraEnabled public String  errorMessage;
    }
}
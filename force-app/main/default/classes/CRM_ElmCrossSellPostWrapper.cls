/**
 * Wrapper + text constants for the Cross Sell ELM integration.
 */
public class CRM_ElmCrossSellPostWrapper {

    // ── POST payload (do NOT rename — used by JSON.serialize) ─────────────────
    public String   crossSellId;
    public String   crmInboundHotLead;
    public String   crmStatus;
    public String   crmRemarks;
    public DateTime crmPitchingTime;
    public String   crmCaseNumber;

    // ── Pitching status picklist values ───────────────────────────────────────
    public static final String STATUS_INTERESTED     = 'Pitched and Interested';
    public static final String STATUS_NOT_INTERESTED = 'Pitched and Not Interested';
    public static final String STATUS_NOT_PITCHED    = 'Not Pitched';

    // ── Query string param for the offers GET (endpoint itself untouched) ─────
    public static final String OFFERS_SOURCE_PARAM = '?source=CRM';

    // ── Integration log flow names ────────────────────────────────────────────
    public static final String FLOW_ELM_GET    = 'ELM Data Get';
    public static final String FLOW_ELM_UPSERT = 'ELM Update Cross Sell';
    public static final String FLOW_ELM_UPDATE = 'ELM Data Update in Salesforce';
    public static final String FLOW_ELM_POST   = 'Post ELM Data';
    public static final String FLOW_CONTEXT    = 'Cross Sell Context';
    public static final String FLOW_DEFAULT    = 'ELM';

    // ── User / error messages ─────────────────────────────────────────────────
    public static final String MSG_NO_JSON              = 'No JSON data.';
    public static final String MSG_APPID_BLANK          = 'applicationId is blank.';
    public static final String MSG_TOKEN_BLANK          = 'bearerToken is blank.';
    public static final String MSG_ACCESS_TOKEN_MISSING = 'access_token missing.';
    public static final String MSG_STATUS_REQUIRED      = 'Status is required.';
    public static final String MSG_REMARKS_MANDATORY    = 'Remarks are mandatory for "Pitched and Not Interested".';
    public static final String MSG_RECORD_NOT_FOUND     = 'Cross Sell record not found.';
    public static final String MSG_NO_OFFERS_IN_API     = 'No offers in API response.';
    public static final String MSG_JSON_PARSE_FAILED    = 'Could not read the offer response. Please try again.';
    public static final String MSG_UNKNOWN_ERROR        = 'Unknown error.';
    public static final String MSG_ELM_TOKEN_FAILED     = 'Could not retrieve ELM token.';

    public static final String MSG_ALREADY_SUBMITTED  = 'This offer has already been submitted with status: ';
    public static final String MSG_SF_UPDATE_FAILED   = 'Failed to update in Salesforce: ';
    public static final String MSG_UPLOAD_FLAG_FAILED = 'ELM accepted but failed to set upload flag: ';
    public static final String MSG_UPSERT_ERRORS      = 'Upsert errors: ';
    public static final String MSG_UPSERT_DML_FAILED  = 'Upsert DML failed: ';
    public static final String MSG_TOKEN_FETCH_FAILED = 'Token fetch failed [';
    public static final String MSG_OFFERS_API_FAILED  = 'Offers API failed [';
    public static final String MSG_ELM_NO_KEY         = 'ELM response did not contain crossSellId ';
    public static final String MSG_SERVICE_UNAVAILABLE = 'Offer service is temporarily unavailable. Please try again in a few minutes.';

    // Case context messages
    public static final String MSG_LOAN_NOT_TAGGED   = 'Loan is not tagged on this Case. Please check where the loan is tagged and try again.';
    public static final String MSG_LMS_ID_MISSING    = 'Loan is tagged but LMS Application ID is missing. Please verify the Loan record.';
    public static final String MSG_CASE_RETRIEVE_ERR = 'Unable to retrieve Case details: ';
    public static final String MSG_OPP_LMS_MISSING   = 'LMS Application ID is missing on this Loan. Please verify the Loan record.';
    public static final String MSG_OPP_RETRIEVE_ERR  = 'Unable to retrieve Loan details: ';
    public static final String MSG_OPP_NOT_FOUND     = 'Loan record not found.';
    public static final String MSG_CASE_NOT_FOUND    = 'Case record not found.';

    // ── Custom Metadata developer names (CRM_WebService__mdt) ─────────────────
    public static final String MDT_TOKEN_CONFIG  = 'CRM_Get_ELM_Offer_Token';
    public static final String MDT_OFFERS_CONFIG = 'CRM_Get_ELM_Data';

    // ── HTTP header names / values ────────────────────────────────────────────
    public static final String HEADER_CONTENT_TYPE = 'Content-Type';
    public static final String HEADER_AUTH         = 'Authorization';
    public static final String HEADER_ACCEPT       = 'accept';
    public static final String BEARER_PREFIX       = 'Bearer ';
    public static final String ENCODING_UTF8       = 'UTF-8';

    // ── Token request body parts ──────────────────────────────────────────────
    public static final String PARAM_GRANT_TYPE    = 'grant_type=';
    public static final String PARAM_CLIENT_ID     = '&client_id=';
    public static final String PARAM_CLIENT_SECRET = '&client_secret=';
    public static final String PARAM_SCOPE         = '&scope=';

    // ── Endpoint template placeholder ─────────────────────────────────────────
    public static final String APPID_PLACEHOLDER = '{appId}';

    // ── Object API name (component context routing) ───────────────────────────
    public static final String OBJ_OPPORTUNITY = 'Opportunity';

    // ── JSON response keys ────────────────────────────────────────────────────
    public static final String KEY_ACCESS_TOKEN = 'access_token';
    public static final String KEY_DATA         = 'data';

    // ── ELM offer JSON field keys ─────────────────────────────────────────────
    public static final String FLD_OFFER_ID            = 'offerId';
    public static final String FLD_AGENCY_NAME         = 'agencyName';
    public static final String FLD_LOAN_AGREEMENT_NO   = 'loanAggrementNo';
    public static final String FLD_APPLICATION_ID      = 'applicationId';
    public static final String FLD_CUSTOMER_NAME       = 'customerName';
    public static final String FLD_TARGET_PRODUCT      = 'targetProduct';
    public static final String FLD_DISPOSITION         = 'disposition';
    public static final String FLD_OFFER_END_DATE      = 'offerEndDate';
    public static final String FLD_BUSINESS_DATE       = 'businessDate';
    public static final String FLD_STATE_NAME          = 'stateName';
    public static final String FLD_CITY_NAME           = 'cityName';
    public static final String FLD_CROSS_SELL_ID       = 'crossSellId';
    public static final String FLD_MAX_OFFER_AMOUNT    = 'maxOfferLoanAmount';
    public static final String FLD_MIN_OFFER_AMOUNT    = 'minOfferLoanAmount';
    public static final String FLD_BASE_MATURITY_DATE  = 'baseProdLoanMaturDt';
    public static final String FLD_OFFER_AMOUNT_12M    = 'offerLoanAmount12m';
    public static final String FLD_OFFER_AMOUNT_24M    = 'offerLoanAmount24m';
    public static final String FLD_OFFER_AMOUNT_30M    = 'offerLoanAmount30m';
    public static final String FLD_OFFER_AMOUNT_36M    = 'offerLoanAmount36m';
    public static final String FLD_OFFER_AMOUNT_48M    = 'offerLoanAmount48m';

    // ── ELM offer JSON field keys (additional Text(50) fields) ────────────────
    public static final String FLD_ELEMENT_VALUE        = 'elementValue';
    public static final String FLD_ELEMENT_TYPE         = 'elementType';
    public static final String FLD_CUSTOMER_ADD_MOBILE  = 'customerAddMobile';
    public static final String FLD_TARGET_PRODUCT_GROUP = 'targetProductGroup';
    public static final String FLD_BUREAU_SCORE         = 'bureauScore';
    public static final String FLD_ELIGIBLE_LOAN_AMOUNT = 'eligibleLoanAmount';
    public static final String FLD_RISK_DECILE          = 'riskDecile';
    public static final String FLD_CIF_NO               = 'cifNo';
    public static final String FLD_BASE_PRODUCT         = 'baseProduct';
    public static final String FLD_CAMPAIGN_TYPE        = 'campaignType';
    public static final String FLD_BUREAU_CATEGORY      = 'bureauCategory';
    public static final String FLD_OFFER_CATEGORY       = 'offerCategory';
    public static final String FLD_CUSTOMER_SEGMENT     = 'customerSegment';
    public static final String FLD_MEDIUM_OF_COMM       = 'mediumOfComm';

    // ── HTTP success range (2xx: 200–204 all treated as success) ──────────────
    public static final Integer HTTP_SUCCESS_MIN = 200;
    public static final Integer HTTP_SUCCESS_MAX = 204;

    // ── Misc literals ─────────────────────────────────────────────────────────
    public static final String LITERAL_NULL = 'null';
    public static final Integer TEXT_FIELD_MAX_LEN = 50;

    // ── Debug prefix ──────────────────────────────────────────────────────────
    public static final String DBG = '### CXS DEBUG';

    // ══════════════════════════════════════════════════════════════════════════
    //  Constants moved over from CRM_CrossSellOffersController (hard-coding)
    // ══════════════════════════════════════════════════════════════════════════

    // ── Callout config ────────────────────────────────────────────────────────
    public static final Integer HTTP_CALLOUT_TIMEOUT = 20000;

    // ── Integration log truncation limits ─────────────────────────────────────
    public static final Integer LOG_DESC_MAX_LEN  = 32000;
    public static final Integer LOG_DESC_SUBSTR_END = 31999;

    // ── Generic glue / separator literals ─────────────────────────────────────
    public static final String SUFFIX_CALLOUT_BRACKET   = 'callout]: ';
    public static final String SUFFIX_CALLOUT_APPID     = 'callout] appId=';
    public static final String SUFFIX_BRACKET_COLON     = ']: ';
    public static final String SUFFIX_BRACKET_APPID     = '] appId=';
    public static final String SEP_COLON_SPACE          = ': ';
    public static final String SEP_PIPE                 = ' | ';
    public static final String SEP_PIPE_BODY            = ' | body=';
    public static final String SEP_PIPE_RAWJSON         = ' | rawJson=';
    public static final String SEP_TOKEN_TAG            = ' (token) | ';
    public static final String SEP_DOUBLE_PIPE          = ' || ';
    public static final String SEP_DASH                 = ' - ';
    public static final String SEP_AMP                  = '&';
    public static final String SEP_EQUALS               = '=';
    public static final String SPACE                    = ' ';

    // ── Upsert error line building ────────────────────────────────────────────
    public static final String ERR_OFFERID_PREFIX = 'OfferId ';
    public static final String ERR_ARROW          = ' -> ';
    public static final String ERR_FIELDS_OPEN    = ' [fields: ';
    public static final String ERR_FIELDS_CLOSE   = ']';
    public static final String ERR_FIELDS_DELIM   = ',';

    // ── Misc value literals ───────────────────────────────────────────────────
    public static final String VAL_NULL_TEXT  = 'NULL';
    public static final String VAL_EMPTY      = '';

    // ── ELM token / config messages ───────────────────────────────────────────
    public static final String MSG_MISSING_WS_CONFIG    = 'Missing WebService configuration: ';
    public static final String MSG_ELM_CONN_FAILED      = 'ELM API Connection Failed: ';
    public static final String MSG_ERROR_PREFIX         = 'Error: ';
    public static final String MSG_IN_SUCCESS_FAILED    = ' in success/failed. Body: ';
    public static final String MSG_NO_RESPONSE_BODY     = 'No response body';

    // ── Debug fragment literals ───────────────────────────────────────────────
    public static final String DBG_OFFERS_CALLOUT_APPID = ' offers callout appId=';
    public static final String DBG_STATUS               = ' | status=';
    public static final String DBG_OFFERS_BODY_LEN      = ' offers body length=';
    public static final String DBG_UPSERT_START         = ' === upsert START | loanOpp=';
    public static final String DBG_CASEID               = ' | caseId=';
    public static final String DBG_CUSTOMERID           = ' | customerId=';
    public static final String DBG_RAWJSON_LEN          = ' rawJson length=';
    public static final String DBG_DATALIST_SIZE        = ' dataList size=';
    public static final String DBG_EXISTING_RECORDS     = ' existing records=';
    public static final String DBG_ALREADY_UPLOADED     = ' | alreadyUploaded=';
    public static final String DBG_SKIP_ALREADY_UP      = ' SKIP (already uploaded) offerId=';
    public static final String DBG_SKIP_BLANK_END       = ' SKIP (blank endDate) offerId=';
    public static final String DBG_SKIP_BAD_END_OPEN    = ' SKIP (bad endDate "';
    public static final String DBG_SKIP_BAD_END_CLOSE   = '") offerId=';
    public static final String DBG_SKIP_EXPIRED         = ' SKIP (expired ';
    public static final String DBG_SKIP_EXPIRED_CLOSE   = ') offerId=';
    public static final String DBG_TOUPSERT_SIZE        = ' toUpsert size=';
    public static final String DBG_UPSERT_OK            = ' UPSERT OK offerId=';
    public static final String DBG_RECID                = ' | recId=';
    public static final String DBG_UPSERT_FAIL          = ' UPSERT FAIL ';
    public static final String DBG_UPSERT_SUMMARY_OK    = ' UPSERT summary OK=';
    public static final String DBG_UPSERT_SUMMARY_FAIL  = ' FAIL=';
    public static final String DBG_UPSERT_DML_EX        = ' UPSERT DML EXCEPTION ';
    public static final String DBG_GET_EXISTING_RET     = ' getExistingOffers returned=';
    public static final String DBG_POST_JSON_BODY       = ' POST JSON Body: ';
    public static final String DBG_POST_RESP_STATUS     = ' POST Response Status Code: ';
    public static final String DBG_POST_RESP_BODY       = ' POST Response Body: ';
    public static final String DBG_ELM_TOKEN_REQ_BODY   = ' ELM token request body: ';
    public static final String DBG_ELM_TOKEN_RESP_CODE  = ' ELM token response code: ';
    public static final String DBG_ELM_TOKEN_RESP_BODY  = ' ELM token response body: ';
    public static final String DBG_LOG_INSERT_FAILED    = ' integration log insert failed: ';
    public static final String DBG_GET_CONTEXT          = ' getContext | recordId=';
    public static final String DBG_OBJECT_API_NAME      = ' | objectApiName=';
    public static final String DBG_OPPORTUNITYID        = ' opportunityId=';
    public static final String DBG_CASEID_SPACE         = ' caseId=';
}
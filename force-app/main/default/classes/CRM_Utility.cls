/*
Class Name    		:	CRM_Utility 
Created By    		:	Birlasoft
Creation date 		:	10/01/2023
Description   		: 	This class used in CRM_CalloutUtil
Change details		:  
*/
public without sharing class CRM_Utility {
    Public Final Static String CONSTANT = CRM_Constants.VAR_CONSTANT;
    Public Final Static String VARIABLE = CRM_Constants.VAR_VARIABLE;
    Public Final Static String CALCULATE = CRM_Constants.VAR_CALCULATE; 
    Public Final Static String BLANK = CRM_Constants.VAR_BLANK;
    
    public static String getExecutionTimeInfo(HttpResponse response) {
        String muleExecutionTime = response.getHeader(CRM_Constants.VAR_MULEEXECUTIONTIME);
        String totalExecutionTime = response.getHeader(CRM_Constants.VAR_TOTALEXECUTIONTIME);
        String finnoneExecutionTime = response.getHeader(CRM_Constants.VAR_FINNONEEXECUTIONTIME);
        String intenseTotalTime = response.getHeader(CRM_Constants.VAR_INTENSETOTALTIME);
        String executionTime = CRM_Constants.VAR_MULEEXECUTIONTIME+':' + muleExecutionTime + ', '+CRM_Constants.VAR_FINNONEEXECUTIONTIME+':' + finnoneExecutionTime + ', '+CRM_Constants.VAR_INTENSETOTALTIME+':' + intenseTotalTime + ', '+CRM_Constants.VAR_TOTALEXECUTIONTIME+':' + totalExecutionTime;
        return executionTime;
    }
    /*****************************************************
* Method Name: 	getWebServiceDetails
* Author     : 	Birlasoft
* Description: 	Get WebService__mdt due to long text area  and return  List<CRM_WebService__mdt>  
* Created Date: 10/01/2023
* Related Component : 
*****************************************************/
    public static CRM_WebService__mdt getWebServiceDetails(String serviceName) {
        List<CRM_WebService__mdt> serviceDetails = [SELECT Id, CRM_AuthorizationType__c, CRM_Call_Back_URL__c, CRM_ClientPassword__c,
                                                    CRM_ClientUsername__c, CRM_Client_Id__c, CRM_Client_Secret_Key__c, CRM_ContentType__c,
                                                    CRM_Field_Name__c, CRM_Header__c, CRM_JSONBody2__c, CRM_JSONBody__c, CRM_Login_Domain_URL__c, 
                                                    CRM_Mock_Response__c, CRM_RequestType__c, CRM_ServiceEndPoint__c, CRM_Service_URL__c, CRM_TimeOutPeriod__c, 
                                                    CRM_WebService_Grant_Type__c, CRM_DateFormat__c, CRM_isLogEnabled__c, CRM_isMock__c, CRM_isRequestId__c, MasterLabel, DeveloperName,Label,CRM_Use_JWT_c__c 
                                                    FROM CRM_WebService__mdt WHERE MasterLabel =:serviceName];
        
        if (serviceDetails.size() > 0) {
            return serviceDetails[0];
        }
        return null;
    }
    
    /*****************************************************
* Method Name: 	getWebServiceDetails
* Author     : 	Birlasoft
* Description: 	Get CRM_Integration_Mapping__mdt  and return  List < CRM_Integration_Mapping__mdt > 
* Created Date: 08/05/2023
* Related Component : 
*****************************************************/
    
    public static  List < CRM_Integration_Mapping__mdt >  getInteMappParmDetails(String serviceName) {
        List < CRM_Integration_Mapping__mdt > intMappList = [SELECT CRM_Mapping_Key__c, CRM_Mapping_Value__c, CRM_Type__c 
                                                             /*START LCPS-1100*/, CRM_Integration_Type__c/*END LCPS-1100*/
                                                             FROM CRM_Integration_Mapping__mdt
                                                             WHERE CRM_Integration_Type__c =: serviceName];
        return intMappList;
    }
    
    /* 
Author : Birlasoft(Manjeet Srivastwa)  
Created On : 20/03/2023
JIRA US : EC20-551
Purpose : To Get Start Of Business Working Date and Time
Dependent Test Class : CRM_CaseTrigger_Helper_Test   */      
    Public static Datetime getStartOfBusinessWorkingDatetime(BusinessHours bHours,Datetime d){
        Datetime prevDt = getPreviousWorkingDay(bHours, d);
        System.debug('DateTime in getStartOfBusinessWorkingDatetime call=====>'+prevDt);
        return dateTime.valueOf(prevDt.format('yyyy-MM-dd 00:00:00', bHours.TimeZoneSidKey));
    }
    
    /* 
Author : Birlasoft(Manjeet Srivastwa)  
Created On : 20/03/2023
JIRA US : EC20-551
Purpose : To Get Previous Working Date and Time
Dependent Test Class : CRM_CaseTrigger_Helper_Test
*/     
    public static Datetime getPreviousWorkingDay(BusinessHours bHours,Datetime d){
        
        //Check if new date is within working days
        if (!BusinessHours.isWithin(bHours.Id, d)){
            //New date is not within working days, recursively call same function to get previous date by subtracting 1 day
            d = d.addDays(1);
            System.debug('DateTime before call=====>'+d);
            return getPreviousWorkingDay(bHours, d);
            
        } else{
            System.debug('DateTime in else call=====>'+d);
            //New date is within working days, return this date
            return d;
        }
    }
    
    
    /*****************************************************
* Method Name: generateJSON
* Author     : 
* Description: This method is used to generate JSON
* Created Date: 8/05/2023
*****************************************************/
    public static Map<String,String> generateJSON(SObject Record, List < CRM_Integration_Mapping__mdt > fieldList, Map<String,String> jsonBodyMap) {
        
        System.debug('fieldList: '+ fieldList);
        System.debug('jsonBodyMap: '+ jsonBodyMap);
        System.debug('Record: '+ Record);
        
        //System.debug('Record: '+Record.get('CaseNumber'));)
        for (CRM_Integration_Mapping__mdt fieldName: fieldList) {
            if (fieldName.CRM_Type__c == VARIABLE) {
                Object value = getFieldValue(Record, fieldName.CRM_Mapping_Value__c);
                String fieldValue = String.valueOf(value != null ? value : '');
                jsonBodyMap.put(fieldName.CRM_Mapping_Key__c, fieldValue);
                System.debug('json map variable'+jsonBodyMap);
            }
            if (fieldName.CRM_Type__c == CONSTANT) {
                jsonBodyMap.put(fieldName.CRM_Mapping_Key__c, fieldName.CRM_Mapping_Value__c);
                System.debug('json map constant'+jsonBodyMap);
            }
            /* Commented by Jyothsna the code because teh closure letter is not getting creating
            if(record.getSObjectType() == Opportunity.SObjectType && record.get('CRM_Product__c') != CRM_Constants.VAR_TWL && fieldName.CRM_Type__c == VARIABLE && fieldName.CRM_Mapping_Key__c == CRM_Constants.VAR_PREF_LANGUAGE){
                //If Product is not TWL then Preferred Language will be 'EN'
                System.debug('Product is not TWL');
                jsonBodyMap.put(fieldName.CRM_Mapping_Key__c, CRM_Constants.VAR_ENG);
            }*/
            if (fieldName.CRM_Type__c == CALCULATE && fieldName.CRM_Mapping_Key__c == CRM_Constants.VAR_REQUESTID) {
                jsonBodyMap.put(fieldName.CRM_Mapping_Key__c, generateRequestId());
                System.debug('json map calculate requestid'+jsonBodyMap);
            }
            if (fieldName.CRM_Type__c == CALCULATE && fieldName.CRM_Mapping_Key__c == CRM_Constants.VAR_CLOSURE_DATE) {
                //LCPS 895 started by pavan
                Object FCvalue = getFieldValue(Record, fieldName.CRM_Mapping_Value__c);
                Date FCClosueValue;     
                System.debug('FCvalue===>'+FCvalue);
                if (FCvalue instanceof Date) {
                    FCClosueValue = (Date) FCvalue;
                    System.debug('FCClosueValue in if===>'+FCClosueValue);
                } else if (FCvalue != null) {
                    try {
                        FCClosueValue = Date.valueOf(String.valueOf(FCvalue));
                        System.debug('FCClosueValue in else if===>'+FCClosueValue);
                    } catch (Exception e) {
                        System.debug('Invalid date format in FCvalue: ' + FCvalue);
                        FCClosueValue = null;
                    }
                }
                
                Date calculatedDate;
                Date currentDate = Date.today();
                if (FCClosueValue != null) {
                    
                    Date tenDaysLater = currentDate.addDays(Integer.valueOf(Label.CRM_Add10Days));
                    if (tenDaysLater >= FCClosueValue) {
                        calculatedDate = FCClosueValue.addDays(Integer.valueOf(Label.CRM_Remove1Day));
                    } else {
                        calculatedDate=tenDaysLater;    
                    }
                }
                else{
                    calculatedDate = currentDate;
                }
                String formattedClosureDate = DateTime.newInstance(calculatedDate, Time.newInstance(0, 0, 0, 0)).format(CRM_Constants.VAR_DEFAULT_DATE_FORMAT).toUpperCase();  
                //LCPS 895 Ended by pavan
                jsonBodyMap.put(fieldName.CRM_Mapping_Key__c,formattedClosureDate);
                system.debug('FC jsonBodyMap+++>'+jsonBodyMap);
            }
            //Added By LCPS 279
           /* if (fieldName.CRM_Type__c == CALCULATE && (fieldName.CRM_Mapping_Key__c == CRM_Constants.VAR_CANCELLATION_DATE || fieldName.CRM_Mapping_Key__c == CRM_Constants.VAR_CANCELLATION_DATE_Corp || fieldName.CRM_Mapping_Key__c == CRM_Constants.VAR_Disbursal_Date_Corp)) {
                Object value = getFieldValue(Record, fieldName.CRM_Mapping_Value__c);
                system.debug('Value==>'+value);
                String fieldValue = ((DateTime)JSON.deserialize( JSON.serialize(value != null ? value : '') , DateTime.class)).format('dd-MM-yyyy');
                jsonBodyMap.put(fieldName.CRM_Mapping_Key__c, fieldValue);
               
            }*/
            
// Added By LCPS 279
// Changed for LCPS 1117
if (fieldName.CRM_Type__c == CALCULATE && (fieldName.CRM_Mapping_Key__c == CRM_Constants.VAR_CANCELLATION_DATE || fieldName.CRM_Mapping_Key__c == CRM_Constants.VAR_CANCELLATION_DATE_Corp ||
        fieldName.CRM_Mapping_Key__c == CRM_Constants.VAR_Disbursal_Date_Corp)) {
    Object value = getFieldValue(Record, fieldName.CRM_Mapping_Value__c);
    System.debug('LCPS-279 Date Value ==> ' + value);

    DateTime dateValue = null;
    String fieldValue = '';

    if (value != null && !String.isBlank(String.valueOf(value))) {

        if (value instanceof DateTime) {
            dateValue = (DateTime)value;
        }
        else if (value instanceof Date) {
            dateValue = DateTime.newInstance((Date)value, Time.newInstance(0, 0, 0, 0));
        }
        else {
            try {
                dateValue = (DateTime)JSON.deserialize(JSON.serialize(value), DateTime.class);
            }
            catch (Exception e) {
                System.debug(
                    'Unable to convert date value: ' + value +
                    '. Error: ' + e.getMessage()
                );
            }
        }
    }

    if (dateValue != null) {
        fieldValue = dateValue.format('dd-MM-yyyy');
    }

    jsonBodyMap.put(fieldName.CRM_Mapping_Key__c, fieldValue);

    System.debug(
        'LCPS-279 Final Date ==> ' +
        fieldName.CRM_Mapping_Key__c + ' : ' + fieldValue
    );
}
//LCPS1117
            if (fieldName.CRM_Type__c == BLANK) {
                jsonBodyMap.put(fieldName.CRM_Mapping_Key__c,'');
                System.debug('type is blank');
            }
        }
        /*START LCPS-1100*/
        String productCode = jsonBodyMap.get(CRM_Constants.VAR_PROD_FLG);
        String integrationType = fieldList[0].CRM_Integration_Type__c;
        if (productCode != null && productCode == CRM_Constants.VAR_TWL && integrationType != null && (integrationType == CRM_Constants.VAR_TEMPLATE_NAME_WELCOME_LETTER || integrationType == CRM_Constants.VAR_APIPAR_DOC_WELCOMELETTER)) {
            String preferredLanguageCode = jsonBodyMap.get(CRM_Constants.VAR_PREF_LANGUAGE);
            if(preferredLanguageCode == null) {
                preferredLanguageCode = CRM_Constants.VAR_PREF_LANG_CODE_ENG;
            }
            String fieldValue = preferredLanguageCode;
            if (fieldValue.equalsIgnoreCase(CRM_Constants.VAR_PREF_LANG_CODE_ASM)) {
                preferredLanguageCode = CRM_Constants.VAR_ASSAMESE;
            } else if (fieldValue.equalsIgnoreCase(CRM_Constants.VAR_PREF_LANG_CODE_ORI)) {
                preferredLanguageCode = CRM_Constants.VAR_ODIA;
            } else if (fieldValue.equalsIgnoreCase(CRM_Constants.VAR_PREF_LANG_CODE_PUN)) {
                preferredLanguageCode = CRM_Constants.VAR_PUNJABI;
            } else if (fieldValue.equalsIgnoreCase(CRM_Constants.VAR_PREF_LANG_CODE_BEN)) {
                preferredLanguageCode = CRM_Constants.VAR_BENGALI;
            } else if (fieldValue.equalsIgnoreCase(CRM_Constants.VAR_PREF_LANG_CODE_MAL)) {
                preferredLanguageCode = CRM_Constants.VAR_MALAYALAM;
            } else if (fieldValue.equalsIgnoreCase(CRM_Constants.VAR_PREF_LANG_CODE_KAN)) {
                preferredLanguageCode = CRM_Constants.VAR_KANNADA;
            } else if (fieldValue.equalsIgnoreCase(CRM_Constants.VAR_PREF_LANG_CODE_TEL)) {
                preferredLanguageCode = CRM_Constants.VAR_TELUGU;
            } else if (fieldValue.equalsIgnoreCase(CRM_Constants.VAR_PREF_LANG_CODE_TAM)) {
                preferredLanguageCode = CRM_Constants.VAR_TAMIL;
            } else if (fieldValue.equalsIgnoreCase(CRM_Constants.VAR_PREF_LANG_CODE_GUJ)) {
                preferredLanguageCode = CRM_Constants.VAR_GUJARATI;
            } else if (fieldValue.equalsIgnoreCase(CRM_Constants.VAR_PREF_LANG_CODE_MAR)) {
                preferredLanguageCode = CRM_Constants.VAR_MARATHI;
            } else if (fieldValue.equalsIgnoreCase(CRM_Constants.VAR_PREF_LANG_CODE_URD)) {
                preferredLanguageCode = CRM_Constants.VAR_URDU;
            } else if (fieldValue.equalsIgnoreCase(CRM_Constants.VAR_PREF_LANG_CODE_KON)) {
                preferredLanguageCode = CRM_Constants.VAR_KONKANI;
            } else if (fieldValue.equalsIgnoreCase(CRM_Constants.VAR_PREF_LANG_CODE_HIN)) {
                preferredLanguageCode = CRM_Constants.VAR_HINDI;
            } else if (fieldValue.equalsIgnoreCase(CRM_Constants.VAR_PREF_LANG_CODE_ENG)) {
                preferredLanguageCode = CRM_Constants.VAR_ENG;
            }
            jsonBodyMap.put(CRM_Constants.VAR_PREF_LANGUAGE, preferredLanguageCode);
        }
        /*END LCPS-1100*/
        System.debug('jsonBody at the end=='+jsonBodyMap);
        return jsonBodyMap;
    } 
    
    /*****************************************************
* Method Name: getFieldValue
* Author     : 
* Description: This method is used to get related Record details
* Created Date: 8/05/2023
*****************************************************/
    public static Object getFieldValue(SObject record, String field) {
        System.debug('Record: '+ record);
        System.debug('field value: '+ field);
        // System.debug('Record.getSObject: '+ record.getSObject(field.substringBefore('.')));
        // System.debug('field.substringAfter: '+ field.substringAfter('.'));
        if (record == null)
            return null;
        if (!field.contains('.'))
        {System.debug('field at 238==='+record.get(field));
            return record.get(field);}
        return getFieldValue(record.getSObject(field.substringBefore('.')), field.substringAfter('.'));
    }
    
    /*****************************************************
* Method Name: generateRequestId
* Author     : 
* Description: This method is used to generate RequestId
* Created Date: 8/05/2023
*****************************************************/
    public static String generateRequestId() {
        String requestId = '';
        try {
            String hashString = System.Label.CRM_Constant_1000 + String.valueOf(Datetime.now().formatGMT(System.Label.CRM_Constant_DateTime_Format));
            Blob hash = Crypto.generateDigest(System.Label.CRM_Constant_MD5, Blob.valueOf(hashString));
            String hexDigest = EncodingUtil.convertToHex(hash);
            hexDigest = hexDigest.substring(1, 19);
            requestId = hexDigest;
        } catch (Exception e) {
            requestId = CRM_Constants.VAR_DEFAULT_REQUEST_ID;
        }
        return requestId;
    }  
    /*
Method Name    		:	prepareAddressRequestMap
JIRA                :   LCPS 643
Description   		: 	This Method is used to generate dynamic request parameters for Customer Communication based on the Mailing flag
*/
    public static Map < String, String > prepareAddressRequestMap(Opportunity oppRecord){
        Map < String, String > apiParameters = new Map < String, String > ();
        Account accRecord = oppRecord.Account;
        
        if(accRecord.CRM_Is_Residential_Address_Mailing__c){
            apiParameters.put(Label.CRM_Address1, accRecord.CRM_Residential_Address_Line_1__c != null ? accRecord.CRM_Residential_Address_Line_1__c : '' );
            apiParameters.put(Label.CRM_Address2, accRecord.CRM_Residential_Address_Line_2__c != null ? accRecord.CRM_Residential_Address_Line_2__c : '' );
            apiParameters.put(Label.CRM_Address3, accRecord.CRM_Residential_Address_Line_3__c != null ? accRecord.CRM_Residential_Address_Line_3__c : '' );
            apiParameters.put(Label.CRM_Address4, accRecord.CRM_Residential_Address_Line_4__c != null ? accRecord.CRM_Residential_Address_Line_4__c : '' );
            apiParameters.put(Label.CRM_City, accRecord.ShippingCity != null ? accRecord.ShippingCity : '' );
            apiParameters.put(Label.CRM_State, accRecord.ShippingState != null ? accRecord.ShippingState : '' );
            apiParameters.put(Label.CRM_Pincode, accRecord.ShippingPostalCode != null ?  accRecord.ShippingPostalCode : '' );
        }
        else if(accRecord.CRM_Is_Office_Address_Mailing__c){
            apiParameters.put(Label.CRM_Address1, accRecord.CRM_Office_Address_Line_1__c != null ? accRecord.CRM_Office_Address_Line_1__c : '' );
            apiParameters.put(Label.CRM_Address2, accRecord.CRM_Office_Address_Line_2__c != null ? accRecord.CRM_Office_Address_Line_2__c : '' );
            apiParameters.put(Label.CRM_Address3, accRecord.CRM_Office_Address_Line_3__c != null ? accRecord.CRM_Office_Address_Line_3__c : '' );
            apiParameters.put(Label.CRM_Address4, accRecord.CRM_Office_Address_Line_4__c != null ? accRecord.CRM_Office_Address_Line_4__c : '' );
            apiParameters.put(Label.CRM_City, accRecord.PersonMailingCity != null ? accRecord.PersonMailingCity : '' );
            apiParameters.put(Label.CRM_State, accRecord.PersonMailingState != null ? accRecord.PersonMailingState : '' );
            apiParameters.put(Label.CRM_Pincode, accRecord.PersonMailingPostalCode != null ? accRecord.PersonMailingPostalCode : '' );
        }
        else if(accRecord.CRM_Is_Permanent_Address_Mailing__c){
            apiParameters.put(Label.CRM_Address1, accRecord.CRM_Permanent_Address_Line_1__c != null ? accRecord.CRM_Permanent_Address_Line_1__c : '' );
            apiParameters.put(Label.CRM_Address2, accRecord.CRM_Permanent_Address_Line_2__c != null ? accRecord.CRM_Permanent_Address_Line_2__c : '' );
            apiParameters.put(Label.CRM_Address3, accRecord.CRM_Permanent_Address_Line_3__c != null ? accRecord.CRM_Permanent_Address_Line_3__c : '' );
            apiParameters.put(Label.CRM_Address4, accRecord.CRM_Permanent_Address_Line_4__c != null ? accRecord.CRM_Permanent_Address_Line_4__c : '' );
            apiParameters.put(Label.CRM_City, accRecord.BillingCity != null ? accRecord.BillingCity : '' );
            apiParameters.put(Label.CRM_State, accRecord.BillingState != null ? accRecord.BillingState : '');
            apiParameters.put(Label.CRM_Pincode, accRecord.BillingPostalCode != null ? accRecord.BillingPostalCode : '');
        }
        return apiParameters;
        
    }  
    /*****************************************************
* Method Name: generateDocument
* Author     : 
* Description: This method is used to generate document using VF page
* Created Date: 15/July/2023
*****************************************************/
    public static Blob generateDocument(String documentName, String apiResponse, Date startDate, Date endDate, String customerName){
        Blob b;
        DateTime d = Date.Today() ;
        String dateStr =  d.format(CRM_Constants.VAR_DATE_FORMAT2);
        PageReference pdfgenerationRef ;
        if(String.isNotBlank(documentName) && documentName.equalsIgnoreCase(System.Label.CRM_GenerateProvisionalIntrestCertficate_Page)){
            pdfgenerationRef = Page.CRM_GenerateProvisionalIntrestCertficate; 
            pdfgenerationRef.getParameters().put(CRM_Constants.VAR_PROCESSRESPONSE, apiResponse);
        }
        if(String.isNotBlank(documentName) && documentName.equalsIgnoreCase(System.Label.CRM_GenerateFinalInterestCertificate_Page)){
            String[] responseParams = apiResponse.split(',');
            String apiResponse2 ;   
            for(String responseParam : responseParams){
                if(responseParam.contains(CRM_GenerateDoc_Constants.VAR_PAID_INTCOMP)){   
                    apiResponse2  = responseParam+ ','; 
                }
                if(responseParam.contains(CRM_GenerateDoc_Constants.VAR_PAID_PRE_EMI)){   
                    apiResponse2  = apiResponse2 + responseParam+ ','; 
                }
                if(responseParam.contains(CRM_GenerateDoc_Constants.VAR_AGREEMENTNO)){   
                    apiResponse2  = apiResponse2 + responseParam+ ','; 
                }                                
            }
            if(String.isNotBlank(apiResponse2))
                apiResponse2 = '{' + apiResponse2.removeEnd(',') + '}';
            
            pdfgenerationRef = Page.CRM_GenerateFinalInterestCertificate; 
            pdfgenerationRef.getParameters().put(CRM_Constants.VAR_PROCESSRESPONSE, apiResponse2);
            
        }
        pdfgenerationRef.getParameters().put(CRM_Constants.VAR_DATE_STR, dateStr);
        pdfgenerationRef.getParameters().put(CRM_Constants.VAR_STARTDATE, String.valueOf(startDate));
        pdfgenerationRef.getParameters().put(CRM_Constants.VAR_ENDDATE, String.valueOf(endDate));
        pdfgenerationRef.getParameters().put(CRM_Constants.VAR_NAME_OF_CONACT, customerName );
        if(Test.isRunningTest()) { 
            b = Blob.valueOf(CRM_Constants.VAR_BLOB_TESTING);
            return b;
        } else {
            b = pdfgenerationRef.getContentAsPDF();
            return b;
        }
    }
    
    // Generic utility method to remove archivedData from List
    public static List<Case> removeArchivedCases(List<Case> caseList) {
        for (Integer i = caseList.size() - 1; i >= 0; i--) {
            if (caseList[i].DataArchiva_Read_Only_Data__c != null && caseList[i].DataArchiva_Read_Only_Data__c != '') {
                caseList.remove(i);
            }
        }
        return caseList;
    }
    
    @AuraEnabled
    public static Blob generateBCLDocument(generateBCLDocumentWrapper wrapper){
        Blob b;
        DateTime d = Date.Today() ;
        String dateStr =  d.format(CRM_Constants.VAR_DATE_FORMAT2);
        PageReference pdfgenerationRef ;
        if(String.isNotBlank(wrapper.documentName) && wrapper.documentName.equalsIgnoreCase(System.Label.CRM_GenerateBalanceConfirmationLetter_Page)){
            pdfgenerationRef = Page.CRM_GenerateBalanceConfirmationLetter; 
            pdfgenerationRef.getParameters().put(CRM_Constants.VAR_PROCESSRESPONSE, wrapper.apiResponse);
        }
        pdfgenerationRef.getParameters().put(CRM_Constants.VAR_DATE_STR, dateStr);
        pdfgenerationRef.getParameters().put(CRM_Constants.VAR_LOANID, String.valueOf(wrapper.LoanId));
        pdfgenerationRef.getParameters().put(CRM_Constants.VAR_ENDDATE, String.valueOf(wrapper.endDate));
        pdfgenerationRef.getParameters().put(CRM_Constants.VAR_NAME_OF_CONACT, wrapper.customerName );
        if(Test.isRunningTest()) { 
            b = Blob.valueOf(CRM_Constants.VAR_BLOB_TESTING);
            return b;
        } else {
            b = pdfgenerationRef.getContentAsPDF();
            System.debug('b-----utility-->'+b);
            //blob ab = convertToPassword(b);
            //system.debug('ab---->'+ab);
            return b;
        }
    }
    
    /*public Static blob convertToPassword(blob b) { 
Blob blobPassword = Blob.valueOf('abcdefg');
Blob encryptedBlob = Crypto.encryptWithManagedIV('AES256', blobPassword, b);

String base64EncodedBlob = EncodingUtil.base64Encode(encryptedBlob).toString();
system.debug('base64EncodedBlob--->'+base64EncodedBlob);

// Step 1: Password and data
String password = 'your password here';
String plainText = string.valueOf(b);

// Step 2: Derive AES key from password using SHA-256
Blob passwordBlob = Blob.valueOf(password);
Blob key = Crypto.generateDigest('SHA-256', passwordBlob); // 256-bit key

// Step 3: Encrypt the data
Blob dataBlob = Blob.valueOf(plainText);
Blob encryptedData = Crypto.encryptWithManagedIV('AES256', key, dataBlob);

// Step 4: Encode result in Base64 for storage/transmission
String encryptedBase64 = EncodingUtil.base64Encode(encryptedData);

blob abc = blob.valueOf(encryptedBase64);
System.debug('Encrypted Base64:----->' + encryptedBase64);
return abc;

String secretMessage = string.valueOf(b);
Blob originalBlob = Blob.valueOf(secretMessage);

// Encrypt with password
String password = 'mySecurePassword123';
Blob encryptedBlob = BlobEncryptor.encryptBlobWithPassword(originalBlob, password);

// Decrypt with password
//Blob decryptedBlob = BlobEncryptor.decryptBlobWithPassword(encryptedBlob, password);

//System.debug('Decrypted: ' + decryptedBlob.toString());
return encryptedBlob;
}*/
    
     /*****************************************************
    * Method Name: populateFirstDataArchivaValue
    * Author     : Khuldeep
    * Description: Generic method for before insert - populates CRM_First_DataArchiva_Record_Value__c
    *              from DataArchiva_Read_Only_Data__c if it is not already set.
    *              Works for Case, EmailMessage, and Departmental_Task__c.
    * Created Date: 29/05/2026
    *****************************************************/
    public static void populateFirstDataArchivaValue(List<SObject> newRecords) {
        for (SObject record : newRecords) {
            String readOnlyData = (String) record.get('DataArchiva_Read_Only_Data__c');
            String firstValue = (String) record.get('CRM_First_DataArchiva_Record_Value__c');
            if (readOnlyData != null && firstValue == null) {
                record.put('CRM_First_DataArchiva_Record_Value__c', readOnlyData);
            }
        }
    }
    
    
    public class generateBCLDocumentWrapper {
        @AuraEnabled public String documentName{get;set;}
        @AuraEnabled public String apiResponse{get;set;}
        @AuraEnabled public Date endDate{get;set;}
        @AuraEnabled public String customerName{get;set;}
        @AuraEnabled public Id LoanId{get;set;}
    }
}
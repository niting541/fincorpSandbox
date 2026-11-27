@isTest
public class CRM_CaseDetailsTestMock implements HttpCalloutMock {
    protected Integer code;
    protected String status;
    protected String bodyAsString;
    protected Blob bodyAsBlob;
    protected Map<String, String> responseHeaders;
    
    
    public HTTPResponse respond(HTTPRequest req){
        HttpResponse resp = new HttpResponse();
        String reEndPoint = (req.getEndpoint());
        CRM_WebService__mdt crossSellTokenConfig = CRM_WebService__mdt.getInstance('CRM_Cross_Sell_LPL_Token_Config');
        CRM_WebService__mdt crossSellDataConfig = CRM_WebService__mdt.getInstance('CRM_Cross_Sell_LPL_Get_Data_Config');
        if(reEndPoint.equals('https://services-qa.herofincorp.com/api/async/soa/execute') || reEndPoint.equals('https://services.herofincorp.com/crm/webservices/api/lms/soa') ){
            resp.setHeader('Content-Type', 'Text/HTML');
            resp.setStatusCode(200);
            resp.setBody('{    "statementOfAccountDetailBean": [        {            "date": "03/02/2014",            "valueDate": "03/02/2014",            "particulars": "Due  For Instalment   8",            "increasedBy": "2203",            "decreasedBy": "0",            "odChargesDue": "0",            "odChargesPaid": "0",            "bounceChargesDue": "0",            "bounceChargesPaid": "0"        },        {            "date": "03/02/2014",            "valueDate": "03/02/2014",            "particulars": "Pmnt Rcvd Vide PDC No.:E1515/8-1  Receipt  No.----  (  N.A.)   *** Clear",            "increasedBy": "0",            "decreasedBy": "2203",            "odChargesDue": "0",            "odChargesPaid": "0",            "bounceChargesDue": "0",            "bounceChargesPaid": "0"        }    ],    "statementOfAccountHeaderBean": {        "customerName": "DHEERA SINGH",        "addressLine1": "C-I-49 BLOCK-C",        "addressLine2": "RAJU PARK KHANPUR",        "addressLine3": "",        "addressLine4": "",        "cityZipCode": "NEW DELHI - 110062 - Ph:9811997077",        "landmarkStateCountry": "SANIK FARM,NEW DELHI,DELHI,110062,INDIA",        "agreementNo": "DELTWL00100000000379",        "branch": "DELHI",        "amountFinanced": "35000",        "product": "TWO WHEELER LOAN",        "installmentOverdue": "0",        "currency": "INR",        "otherOverdue": "407.28",        "applicationNo": "1515",        "unadjustedAmt": "0",        "coApplicantName": null,        "netReceivable": "407.28",        "propertyAddress": "",        "futureInstallments": "0.00/0",        "futurePreEmi": "0",        "installmentPaid": "22030",        "plr": "",        "principalPaid": "22515",        "variance": "",        "interestPaid": "1711",        "roi": "8.85",        "preEmiPaid": "0",        "sanctionDate": "31/05/2013",        "status": "ACTIVE",        "interestRateType": "FLAT",        "linkedAgreementNo": "",        "tenure": "18",        "installmentPeriod": "03/07/2013 To03/12/2014",        "rest": "MONTHLY",        "frequency": "MONTHLYEMIs",        "registrationNumber": "DL3SCG6500",        "assetDescription": "PASSION PRO/DRUM SELF CAST",        "disbursalDate": "31/05/2013",        "city": "NEW DELHI",        "zipCode": "110062",        "state": "DELHI",        "landmark": "SANIK FARM",        "country": "INDIA",        "phone": "9811997077",        "phone2": "",        "mobile": "9811997077",        "email": "",        "stateHL": null,        "cityHL": null,        "pinCodeHL": null    },    "errorMsg": null}');
        }else if(reEndPoint.equals('https://services-qa.herofincorp.com/crm/webservices/api/lms/foreclosure') || reEndPoint.equals('https://services.herofincorp.com/crm/webservices/api/lms/foreclosure')){
            CRM_WebService__mdt apiDetails = CRM_Utility.getWebServiceDetails(CRM_Constants.VAR_FC);
            resp.setHeader('Content-Type', 'application/json');
            resp.setStatusCode(200);
            resp.setBody(apiDetails.CRM_Mock_Response__c);
        }else if(reEndPoint.equals('https://services-qa.herofincorp.com/crm/webservices/api/intense/nocClosure') || reEndPoint.equals('https://services.herofincorp.com/crm/webservices/api/intense/nocClosure')){
            CRM_WebService__mdt apiDetails = CRM_Utility.getWebServiceDetails(CRM_Constants.VAR_NOC);
            resp.setHeader('Content-Type', 'application/json');
            resp.setStatusCode(200);
            resp.setBody(apiDetails.CRM_Mock_Response__c);
        }else if(reEndPoint.equals('https://services-qa.herofincorp.com/crm/webservices/api/intense/welcomeletter') || reEndPoint.equals('https://services.herofincorp.com/crm/webservices/api/intense/welcomeletter')){
            CRM_WebService__mdt apiDetails = CRM_Utility.getWebServiceDetails('CRM_Welcome_Letter');
            resp.setHeader('Content-Type', 'application/json');
            resp.setStatusCode(200);
            resp.setBody(apiDetails.CRM_Mock_Response__c);
        }else if(reEndPoint.equals('https://services-qa.herofincorp.com/crm/webservices/api/lms/repaymentschedule') || reEndPoint.equals('https://services.herofincorp.com/crm/webservices/api/lms/repaymentschedule')){
            CRM_WebService__mdt apiDetails = CRM_Utility.getWebServiceDetails(CRM_Constants.VAR_RS);
            resp.setHeader('Content-Type', 'application/json');
            resp.setStatusCode(200);
            resp.setBody(apiDetails.CRM_Mock_Response__c);
        }else if(reEndPoint.contains('http://tinyurl.com/api-create.php?url=')){
            resp.setHeader('Content-Type', 'application/json');
            resp.setStatusCode(200);
            resp.setBody('test');
        }else if(reEndPoint.equals('https://services-qa.herofincorp.com/api/crm/v1/tax-invoice') || reEndPoint.equals('https://services.herofincorp.com/api/crm/v1/tax-invoice')){
            CRM_WebService__mdt apiDetails = CRM_Utility.getWebServiceDetails(CRM_Constants.VAR_APIPAR_DOC_TAXINVOICE);
            resp.setHeader('Content-Type', 'application/json');
            resp.setStatusCode(200);
            resp.setBody(apiDetails.CRM_Mock_Response__c);
        }else if(reEndPoint.equals('https://dashboard-india.litmusworld.com/rateus/api/feedbackrequests/by_shop_v2')){
            CRM_WebService__mdt apiDetails = CRM_Utility.getWebServiceDetails('Litmus');
            resp.setHeader('Content-Type', 'application/json');
            resp.setStatusCode(200);
            resp.setBody(apiDetails.CRM_Mock_Response__c);
        }else if(reEndPoint.equals('https://services-qa.herofincorp.com/crm/webservices/api/lms/updateaddress')){
            CRM_WebService__mdt apiDetails = CRM_Utility.getWebServiceDetails(System.Label.CRM_Address);
            resp.setHeader('Content-Type', 'application/json');
            resp.setStatusCode(200);
            resp.setBody(apiDetails.CRM_Mock_Response__c);
        }else if(reEndPoint.contains('https://media.smsgupshup.com/GatewayAPI/rest?')){
            CRM_WebService__mdt apiDetails = CRM_Utility.getWebServiceDetails(System.Label.CRM_SendWhatsAppSMS);
            resp.setHeader('Content-Type', 'application/json');
            resp.setStatusCode(200);
            resp.setBody('{"response":{"phone":"917675860471","details":"","id":"4962194011593281547-554928675282892948","status":"success"}}');
        }
		//LCPS 279

        else if(reEndPoint.equals('https://services-qa.herofincorp.com/crm/webservices/api/intense/cancellationletter') || reEndPoint.equals('https://services.herofincorp.com/crm/webservices/api/intense/cancellationletter')){
            CRM_WebService__mdt apiDetails = CRM_Utility.getWebServiceDetails('CRM_Cancellation_Letter');
            resp.setHeader('Content-Type', 'application/json');
            resp.setStatusCode(200);
            resp.setBody(apiDetails.CRM_Mock_Response__c);
		}	
        //LCPS 643 CRM_Provisional_Interest_Certificate 
        else if(reEndPoint.equals('https://services-qa.herofincorp.com/crm/webservices/api/lms/interest-certificate') || reEndPoint.equals('https://services.herofincorp.com/crm/webservices/api/lms/interest-certificate')){
            CRM_WebService__mdt apiDetails = CRM_Utility.getWebServiceDetails('CRM_Provisional_Interest_Certificate');
            resp.setHeader('Content-Type', 'application/json');
            resp.setStatusCode(200);
            resp.setBody(apiDetails.CRM_Mock_Response__c);
		}
        //LCPS 643 CRM_Final_Interest_Certificate 
        else if(reEndPoint.equals('https://services-qa.herofincorp.com/crm/webservices/api/lms/interest-certificate') || reEndPoint.equals('https://services.herofincorp.com/crm/webservices/api/lms/interest-certificate')){
            CRM_WebService__mdt apiDetails = CRM_Utility.getWebServiceDetails('CRM_Final_Interest_Certificate');
            resp.setHeader('Content-Type', 'application/json');
            resp.setStatusCode(200);
            resp.setBody(apiDetails.CRM_Mock_Response__c);
		}
		
         //Added by Akash for cross sell
         else if(reEndPoint.contains('/services/data/v57.0/query/?q=SELECT+Name,MobileAppPriority__c,LoanID__c')){
            resp.setHeader('Content-Type', 'application/json');
            resp.setStatusCode(204);
            resp.setBody('{"totalSize":2,"done":true,"records":[{"attributes":{"type":"CRM_Cross_Sell_Data__c","url":"/services/data/v57.0/sobjects/CRM_Cross_Sell_Data__c/a1MC40000007DRxMAM"},"Name":"CSD-3403325","MobileAppPriority__c":false,"LoanID__c":"006C4000005TwiVIAS","Id":"a1MC40000007DRxMAM","LoanID__r":{"attributes":{"type":"Opportunity","url":"/services/data/v57.0/sobjects/Opportunity/006C4000005TwiVIAS"},"LMSApplicationID__c":"2037135","LMSAppID__c":"25020661"},"Expiration_Date__c":"2024-03-31","CreatedDate":"2024-01-25T04:49:46.000+0000","App_ID__c":"21281727","Eligible_for_Cross_PL__c":"Eligible","Agency__c":"OFFSHOOT","Agreement_ID__c":"21281727","Assigned_back_to_caller__c":false,"Branch_Name__c":"PUNE","Calling_date__c":"2023-06-26","City_of_Purchase__c":null,"Contact__c":"003C4000007Rn8hIAC","Customer_Name__c":"RASHMI REKHA DAS","Dealer_Code__c":"A0211375","Dealer_Name__c":"SASHI AUTOMOBILES","Disbursal_Date__c":"2018-02-21","Disposition__c":"Interested","ExternalId__c":null,"Extraction_Date__c":"2019-12-02","Lead_Status__c":null,"Location__c":null,"New_Oppprtunity__c":"006C4000007zgCnIAI","LPL_LoanStatus__c":"Active","LPL_Stage__c":"Pending at Sales","LPL_MaturityDate__c":null,"Minimum_Loan_Amount__c":50000.0,"Tenure__c":30.0,"Tenure_12_Months__c":null,"Tenure_24_Months__c":200000.0,"Tenure_30_Months__c":null,"Tenure_36_Months__c":400000.0,"Tenure_48_Months__c":600000.0},{"attributes":{"type":"CRM_Cross_Sell_Data__c","url":"/services/data/v57.0/sobjects/CRM_Cross_Sell_Data__c/a1MC40000007DjiMAE"},"Name":"CSD-3403326","MobileAppPriority__c":true,"LoanID__c":null,"Id":"a1MC40000007DjiMAE","LoanID__r":null,"Expiration_Date__c":"2024-03-31","CreatedDate":"2024-01-25T05:56:45.000+0000","App_ID__c":"1041817","Eligible_for_Cross_PL__c":"Eligible","Agency__c":"OFFSHOOT","Agreement_ID__c":"1041817","Assigned_back_to_caller__c":false,"Branch_Name__c":"DIBRUGARH","Calling_date__c":"2024-01-25","City_of_Purchase__c":null,"Contact__c":"0036F000033rR0sQAE","Customer_Name__c":"PRAKASH SINGH JATAV","Dealer_Code__c":"10750","Dealer_Name__c":"TARAN ANGAD TRADERS (P) LTD","Disbursal_Date__c":"2016-05-09","Disposition__c":"Interested","ExternalId__c":"1041817","Extraction_Date__c":"2022-03-23","Lead_Status__c":"SE Assignment-Mobile App","Location__c":null,"New_Oppprtunity__c":"006C4000007zhVSIAY","LPL_LoanStatus__c":"Active","LPL_Stage__c":"Pending at Sales","LPL_MaturityDate__c":null,"Minimum_Loan_Amount__c":50000.0,"Tenure__c":18.0,"Tenure_12_Months__c":null,"Tenure_24_Months__c":76000.0,"Tenure_30_Months__c":null,"Tenure_36_Months__c":103000.0,"Tenure_48_Months__c":125000.0}]}');
         }
        //Added for LCPS-756
        else if(reEndPoint.contains('https://services-qa.herofincorp.com/api/internal/balance-confirmation?')){
            CRM_WebService__mdt apiDetails = CRM_Utility.getWebServiceDetails('CRM_Balance_Confirmation_Letter');
            resp.setHeader('Content-Type', 'application/json');
            resp.setStatusCode(200);
            resp.setBody(apiDetails.CRM_Mock_Response__c);
		}
        else if(reEndPoint.equals('https://auth.aclwhatsapp.com/realms/ipmessaging/protocol/openid-connect/token')){
            CRM_WebService__mdt apiDetails = CRM_Utility.getWebServiceDetails('CRM_Sinch_Api_Bearer_Token');
            resp.setHeader('Content-Type', 'application/x-www-form-urlencoded');
            resp.setStatusCode(200);
            resp.setBody(apiDetails.CRM_Mock_Response__c);
		}
        else if(reEndPoint.equals('https://api.aclwhatsapp.com/pull-platform-receiver/v2/wa/messages')){
            CRM_WebService__mdt apiDetails = CRM_Utility.getWebServiceDetails('CRM_Sinch_Api');
            resp.setHeader('Content-Type', 'application/json');
            resp.setStatusCode(200);
            resp.setBody(apiDetails.CRM_Mock_Response__c);
		}
        
        
        return resp;
        
    }
}
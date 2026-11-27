import { LightningElement, track, api, wire } from 'lwc';
import getFieldSet from '@salesforce/apex/CRM_FieldSetController.getForm';
import getFieldSetValue from '@salesforce/apex/CRM_FieldSetController.getFieldSetValue';
import duplicateCheck from '@salesforce/apex/CRM_FieldSetController.customDuplicateValidation';
import getLoanStatus from '@salesforce/apex/CRM_FieldSetController.getLoanStatus';
import getLoanFirstEMIDate from '@salesforce/apex/CRM_FieldSetController.getLoanFirstEMIDate';
import InstrumentDetailsCallout from "@salesforce/apex/CRM_InstrumentDetailsController.InstrumentDetailsCallout";
import { FlowAttributeChangeEvent, FlowNavigationNextEvent, FlowNavigationBackEvent } from 'lightning/flowSupport';
import handlePermissions from '@salesforce/apex/CRM_DocumentCtrl.isPreview';
//importing Custom Label


/*Added by Akash for LCPS-119,LCPS-120,LCPS-121 */
import getLoanData from '@salesforce/apex/CRM_FieldSetController.getLoanData';
import Value_Noc from '@salesforce/label/c.CRM_Value_Noc';
import Foreclosure_Of_Loan from '@salesforce/label/c.CRM_Foreclosure_Of_Loan';
import Foreclosure_Validation from '@salesforce/label/c.CRM_Foreclosure_Validation';
import CallBack_No from '@salesforce/label/c.CRM_Call_Back_No_c';//Added by Akash for LCPS - LCPS-789
import CallBack_No_Error from '@salesforce/label/c.CRM_Call_Back_No_Error';//Added by Akash for LCPS - LCPS-789
import Maturity_Closure from '@salesforce/label/c.CRM_Maturity_Closure';
import Maturity_Closure_Validation from '@salesforce/label/c.CRM_Maturity_Closure_Validation';
import NOC_Related from '@salesforce/label/c.CRM_NOC_Related';
import NOC_Related_Validation from '@salesforce/label/c.CRM_NOC_Related_Validation';
import Loan_Foreclosure from '@salesforce/label/c.CRM_Loan_Foreclosure';
import Query_Descriptions_Label from '@salesforce/label/c.CRM_Query_Descriptions_Label';
import Retail_RecType_Label from '@salesforce/label/c.CRM_Retail_NOC_RectypeName';
import  ClosedLoanValidation from '@salesforce/label/c.CRM_NOC_Closed_Loan_Validation';//Added by Akash for RecordType check
/*Ended by Akash for LCPS-119,LCPS-120,LCPS-121 */

/*Added by Sadanand for LCPS-127,LCPS-139,LCPS-225*/
import avoidDocGeneType from '@salesforce/label/c.CRM_AvoidDocGeneType';
import CRM_Pdd_Update from '@salesforce/label/c.CRM_Pdd_Update';
import CRM_PDD_Exist_Error_Msg from '@salesforce/label/c.CRM_PDD_Exist_Error_Msg';
import CRM_PDD_Wheeled_Error_Msg from '@salesforce/label/c.CRM_PDD_Wheeled_Error_Msg';
import CRM_Vehicle_Registration_No from '@salesforce/label/c.CRM_Vehicle_Registration_No';
import CRM_Chassis_No from '@salesforce/label/c.CRM_Chassis_No';
import CRM_Engine_No from '@salesforce/label/c.CRM_Engine_No';
import CRM_Retail_User_Type from '@salesforce/label/c.CRM_Retail_User_Type';
import CRM_Corporate_Source_Validation from '@salesforce/label/c.CRM_Corporate_Source_Validation';
import CRM_Corporate_Source_Validation_Error from '@salesforce/label/c.CRM_Corporate_Source_Validation_Error';
import CRM_Corporate_Query_Validation from '@salesforce/label/c.CRM_Corporate_Query_Validation';
import CRM_Record_Type_Id from '@salesforce/label/c.CRM_Record_Type_Id';
import CRM_Source_Label from '@salesforce/label/c.CRM_Source';
/*Ended by Sadanand for LCPS-127,LCPS-139,LCPS-225*/

import Submit from '@salesforce/label/c.CRM_Submit';
import Enquiry from '@salesforce/label/c.CRM_Enquiry';
import Case from '@salesforce/label/c.CRM_sObjectCase_Name';
import Solution_Details_Error from '@salesforce/label/c.CRM_Solution_Details_Error';
import Origin from '@salesforce/label/c.CRM_Origin';
import Email from '@salesforce/label/c.CRM_Email';
import MobileAPP from '@salesforce/label/c.CRM_Origin_Mobile_App';//LCPS-1002
import CRM_Origin_IVR from '@salesforce/label/c.CRM_Origin_IVR';//LCSP- 1056 added by pavan
import SuppliedEmail from '@salesforce/label/c.CRM_SuppliedEmail';
import Solution_Details from '@salesforce/label/c.CRM_Solution_Details';
import Customer_Dependency from '@salesforce/label/c.CRM_Customer_Dependency';
import Herofincorp_MailId_Error from '@salesforce/label/c.CRM_Herofincorp_MailId_Error';
import Multiple_Screen_Sub_Query from '@salesforce/label/c.CRM_Multiple_Screen_Sub_Query';
import Next from '@salesforce/label/c.CRM_Next';
import Rbi_Mail_Id from '@salesforce/label/c.CRM_Rbi_Mail_Id';
import RBI_Reference_Number from '@salesforce/label/c.CRM_RBI_Reference_Number';
import Add_Error_DuplicateFound from '@salesforce/label/c.CRM_Add_Error_DuplicateFound';
import Wrong_Hypothecation_Error from '@salesforce/label/c.CRM_Wrong_Hypothecation_Error';
import NOC_For_Wrong_Hypothecation from '@salesforce/label/c.CRM_NOC_For_Wrong_Hypothecation';
import NOC_For_Theft from '@salesforce/label/c.CRM_NOC_For_Theft';
import Loan_Closed_Error from '@salesforce/label/c.CRM_Loan_Closed_Error';
import NOC_Required from '@salesforce/label/c.CRM_NOC_Required';
import CRM_Document_Generation from '@salesforce/label/c.CRM_Document_Generation'; //LCPS:906
import Loan_Active_Noc_Required_Error from '@salesforce/label/c.CRM_Loan_Active_Noc_Required_Error';
import Loan_Cancellation_NonFTR_Error from '@salesforce/label/c.CRM_Loan_Cancellation_NonFTR_Error';
import Query_Descriptions from '@salesforce/label/c.CRM_Query_Descriptions';
import Sub_Query_Descriptions from '@salesforce/label/c.CRM_Sub_Query_Descriptions';
import Query_Type from '@salesforce/label/c.CRM_Query_Type';
import App_Id from '@salesforce/label/c.CRM_App_Id';
import AccountId from '@salesforce/label/c.CRM_AccountId';
import Loan_Cancellation from '@salesforce/label/c.CRM_Loan_Cancellation';
import getDisbursementDate from '@salesforce/apex/CRM_FieldSetController.getDisbursementDate';//LCPS-868
import Statement_of_Account from '@salesforce/label/c.CRM_Statement_of_Account';//LCPS-868
import CRM_StartDate_validation from '@salesforce/label/c.CRM_StartDate_validation';//LCPS-868
import CaseEnddateError from '@salesforce/label/c.CaseEnddateError';//LCPS-868
import CRM_Start_Date_c from '@salesforce/label/c.CRM_Start_Date_c';//LCPS-868
import CRM_End_Date_c from '@salesforce/label/c.CRM_End_Date_c';//LCPS-868
import Closed from '@salesforce/label/c.CRM_Case_Status';
import Active from '@salesforce/label/c.CRM_Status_Active';
import Processing_Of_Refund from '@salesforce/label/c.CRM_Processing_Of_Refund';
import CRM_SOA_Success_Response from '@salesforce/label/c.CRM_SOA_Success_Response';
import Bank_Account_Number from '@salesforce/label/c.CRM_Bank_Account_Number';
import IFSC_Code from '@salesforce/label/c.CRM_IFSC_Code';
import Account_Number_Matching from '@salesforce/label/c.CRM_Account_Number_Matching';
import Account_Number_Not_Matching from '@salesforce/label/c.CRM_Account_Number_Not_Matching';
import Problem_Description_Error from '@salesforce/label/c.CRM_Problem_Description_Error';
import Problem_Description from '@salesforce/label/c.CRM_Problem_Description';
import CaseNumber from '@salesforce/label/c.CRM_CaseNumber';
import QueryDescription from '@salesforce/label/c.CRM_QueryDescription';
import fetchDependentPicklistValues from '@salesforce/apex/CRM_SourceAndChannelPicklistCtrl.fetchDependentPicklistValues';
import LightningAlert from 'lightning/alert';
import CRM_Constant_Error from '@salesforce/label/c.CRM_Constant_Error';
import Closure_Letter from '@salesforce/label/c.CRM_Closure_Letter';
import Fore_Closure_Statement from '@salesforce/label/c.CRM_Fore_Closure';
import CRM_Fore_Closure_Statement_Error from '@salesforce/label/c.CRM_Fore_Closure_Statement_Error';
import CRM_Closure_Letter_Error from '@salesforce/label/c.CRM_Closure_Letter_Error';		
import RBI_Source_Value from '@salesforce/label/c.CRM_RBI_Value'; //Added by Akash for LCPS-278
import FRC_RBI_Source_Value from '@salesforce/label/c.CRM_Source_FRC_RBI'; //Added by Jypthsna LCPS-1067
//Added by Aman LCPS - 209
import CRM_RTO_Authentication from '@salesforce/label/c.CRM_RTO_Authentication';
import CRM_Problem_Description from '@salesforce/label/c.CRM_Problem_Description';
import CRM_RTO_Mail_ID_c from '@salesforce/label/c.CRM_RTO_Mail_ID_c';
import CRM_Call_Back_No_c from '@salesforce/label/c.CRM_Call_Back_No_c';
import RTO_Authentication_Mail_Request from '@salesforce/label/c.RTO_Authentication_Mail_Request';

//LCPS-885
import Corp_Document_Generation from '@salesforce/label/c.Corp_Document_Generation';
import Repayment_Schedule from '@salesforce/label/c.CRM_Repayment_Schedule';
import Final_Interest from '@salesforce/label/c.CRM_Final_Interest_Certificate';
import Provisional_Interest from '@salesforce/label/c.CRM_Provisional_Interest_Certificate';
import Balance_Confirmation from '@salesforce/label/c.CRM_Balance_Confirmation_Letter';
import Cancellation_Letter from '@salesforce/label/c.CRM_Cancellation_Letter';


//Ended by Aman 
import Issue_not_specified_only_email from '@salesforce/label/c.Issue_not_specified_only_email';//Added by Khuldeep for LCPS-222
import No_Information from '@salesforce/label/c.No_Information';//Added by Khuldeep for LCPS-222
import Query_Type_Enquiry from '@salesforce/label/c.Query_Type_Enquiry';//Added by Khuldeep for LCPS-222

//ADDED BY KHULDEEP LCPS:397
import Query_Type_Complaint from '@salesforce/label/c.Query_Type_Complaint';
import Query_Type_Request from '@salesforce/label/c.Query_Type_Request';
import Third_Party_Related from '@salesforce/label/c.Third_Party_Related';
import Miscellaneous from '@salesforce/label/c.Miscellaneous';
import Contact_details_updation from '@salesforce/label/c.Contact_details_updation';
//ADDED BY KHULDEEP LCPS:397
import Pre_disbursement_related from '@salesforce/label/c.Pre_disbursement_related';
import Processing_Of_refund from '@salesforce/label/c.CRM_Processing_Of_Refund'; 
import CRM_RTO_Reference_Number_Label from '@salesforce/label/c.CRM_RTO_Reference_Number_Label';  // Added by Sadanand LCPS-525
// added by khuldeep LCPS:726
import TDS_Refund_INF from '@salesforce/label/c.TDS_Refund_INF';//LCPS-859
import getNonServicableStatus from '@salesforce/apex/CRM_FieldSetController.getNonServicableStatus';
import ARC_Related from '@salesforce/label/c.ARC_Related';
import CRM_ARC_Related_Error_Message from '@salesforce/label/c.CRM_ARC_Related_Error_Message';
// Ended by khuldeep LCPS:726
import Source_Values_For_RBI_Field_Required from '@salesforce/label/c.Source_Values_For_RBI_Field_Required'; // Added by Sadanand LCPS-743

//Added by khuhldeep LCPS:757
import CRM_Email_Updation from '@salesforce/label/c.CRM_Email_Updation';

/*UC FC Change Added By Jilan*/
import CRM_ForeClosure_BusinessDate from '@salesforce/label/c.CRM_ForeClosure_BusinessDate';
import CRM_Origin_HO_WalkIn	 from '@salesforce/label/c.CRM_Origin_HO_WalkIn';//LCPS-844
import CRM_Source_Customer	 from '@salesforce/label/c.CRM_Source_Customer';//LCPS-844
import CRM_Origin_Inbound	 from '@salesforce/label/c.CRM_Origin_Inbound';
import getNotLoggedID from '@salesforce/apex/CRM_FieldSetController.getNotLoggedID';
import getAccountId from '@salesforce/apex/CRM_FieldSetController.getAccountId';
import CRM_Not_Logged from '@salesforce/label/c.CRM_Not_Logged';
import User_Verification from '@salesforce/label/c.User_Verification';
import CRM_GENAI_Working from '@salesforce/label/c.CRM_GENAI_Working';
import CRM_Corp_Not_Logged from '@salesforce/label/c.CRM_Corp_Not_Logged';//LCPS-873
import CRM_Corporate from '@salesforce/label/c.CRM_Corporate_RecType_Name';//LCPS-873
import getAccountEmailFromCase from '@salesforce/apex/CRM_FieldSetController.getAccountEmailFromCase';//LCPS-873
import CRM_Source_Daksh from '@salesforce/label/c.CRM_Source_Daksh';//LCPS-873
import getSoaResponse from '@salesforce/apex/CRM_SoaPreivewForLoanCtrl.generateSOAFromLoanId';
import getSoaStatuscode from '@salesforce/apex/CRM_SoaPreivewForLoanCtrl.getLastSoaApiStatusCode';
import CRM_Social_Media from '@salesforce/label/c.CRM_Social_Media';
import { ShowToastEvent } from 'lightning/platformShowToastEvent'; 
import { CloseActionScreenEvent } from 'lightning/actions';
import CRM_EMI_Hold_Request from '@salesforce/label/c.CRM_EMI_Hold_Request';//LCPS-987
import CRM_EMI_Hold_Request_Exclude_Products from '@salesforce/label/c.CRM_EMI_Hold_Request_Exclude_Products';//LCPS-987
import getProductName from '@salesforce/apex/CRM_FieldSetController.getLoanProduct';//LCPS-987
import CRM_Source_CIC from '@salesforce/label/c.CRM_Source_CIC';
import CRM_Origin_Portal from '@salesforce/label/c.CRM_Origin_Portal';
import CRM_CIBIL_Related from '@salesforce/label/c.CRM_CIBIL_Related';
import CRM_Insurance_RecordtypeLabel from '@salesforce/label/c.CRM_Insurance_RecordtypeId';
import CRM_Advisory_Issued from '@salesforce/label/c.CRM_Advisory_Issued';//LCPS-1063 added by pavan
//import evaluateCase from '@salesforce/apex/CRM_FieldSetController.evaluateCase'; //LCPS-1041

import {
    getObjectInfo, getPicklistValues
} from 'lightning/uiObjectInfoApi'; //Added by Akash for LCPS-121


export default class Crm_Case_Flow_Component extends LightningElement {
    @track typeDependentPicklistWrapperArray;
    @track sourceOptions = [];
    @track channelOptions = [];
    selectedSourceValue;
    selectedChannelValue;
    label = {
        Case
    };
    @track isValid = true;
    @track errorMessage;
    @track inputValue;
    @track fields;
    @api rec;
    @api oldRec;
    @api recToUpdate;
    @track eventValue;
    @api fieldSetName;
    @track submitLabel = Submit;
    @track accountIdGenAI;
    @track isLoading = false;
    @track query_SubQuery_Details = [{
        'APIName': Query_Descriptions,
        'Value': '',
        'Required': true
    }, {
        'APIName': Sub_Query_Descriptions,
        'Value': '',
        'Required': true
    }, {
        'APIName': Query_Type,
        'Value': '',
        'Required': true
    }];
    @track selectedOriginValue;
    @track caseSourceValue = true;
    phoneRegex = /^(\+91[\-\s]?)?[0]?(91)?[6789]\d{9}$/;//Added by Akash for LCPS-789
    panRegex = /^[A-Z]{5}[0-9]{4}[A-Z]{1}$/;
	@track sourceValIndexForRBI;//Added by Akash for RBI Field dynamic behaviour on UI based on Source as RBI: LCPS-278
    @track channelValIndex;
	@track sourceValue;//Added by Akash for RBI Field dynamic behaviour on UI based on Source as RBI:LCPS-278
    @track channelValueStore;
    @track oppId;//added by khuldeep to get the opportunity Id LCPS:726
    @track caseId;
    @track recordTypeName;
    @track corpRecordTypeName;
    @track accountId;//LCPS-873
    @track personEmail = '';//LCPS-873
    @track personEmailValue = true;//LCPS-873
   // @api IVRCallLog; //LCSP- 1056 added by pavan
    @track socialMediaInput = false;
    @track nonServicable = false; //added by Khuldeep to store the non servicable value when connected callback method is running LCPS:726
    @track isSourceRBI =false;//LCPS-1063 added by pavan
    @track showEscalationType = false;//LCPS-1103
    @track showAssignToHFCLDate = false;//LCPS-1103
    @track assignToHFCLDate = null;//LCPS-1103
    @track isEscalationTypeReadOnly = false;//LCPS-1103
    todayDate = this.getLocalTodayDate();//LCPS-1103

    //@track solutionDetailsdisable;
    //@track customerDependency;
    
    //Added by Akash for LCPS-121
    recordTypeMap;
    @wire(getObjectInfo, { objectApiName: 'Case'})
    Function({error,data}){
        if(data){
            this.recordTypeMap=data.recordTypeInfos;
            console.log('recordTypeMap is : '+this.recordTypeMap);
        }
     };
	 //Ended by Akash for LCPS-121

//LCPS-885 Added for CC email
@api CCEmailValue = false;
@api CCAddress =false;
@track showEmailCheckbox = false;
@api caseIdOutput; // Output to Flow: The ID of the upserted Case
@api statusOutput; // Output to Flow: 'Success' or 'Error'
@api errorMessageOutput; // Output to Flow: Error message if any
	
@api sendNetReceivablesToFlow; 
@api ifscCode;   
@api bankAccountNumber; 

    // UPDATED: Call Log Case Flow - Case Primary checkbox (saved on Case.CRM_Case_Primary__c)
    @api casePrimary = false;
    @api showCasePrimaryFlag = false;
    // UPDATED: Call Log Case Flow - Save / SaveNew from Case form buttons
    @api saveAction;

    connectedCallback() {
        this.rec = JSON.parse(JSON.stringify(this.rec));
        this.oldRec = JSON.parse(JSON.stringify(this.rec));
        this.oppId = this.rec?.CRM_App_Id__c != null ? this.rec.CRM_App_Id__c : '';
        this.caseId = this.rec.Id != null ? this.rec.Id : '';
        this.accountId = this.rec?.AccountId != null ? this.rec.AccountId : '';
        this.eventValue = this.rec.CRM_App_Id__c;
        // UPDATED: Call Log Case Flow - init Case Primary from Case record / Call Log context
        if (this.rec?.CRM_Case_Primary__c === true) {
            this.casePrimary = true;
        }
        if (this.rec?.CRM_IVR_Call_Log__c) {
            this.showCasePrimaryFlag = true;
        }
        let isValid = true;
        for (let i = 0; i < this.query_SubQuery_Details.length; i++) {
            if (this.rec[this.query_SubQuery_Details[i].APIName]) {
                this.query_SubQuery_Details[i].Value = this.rec[this.query_SubQuery_Details[i].APIName];
            }
            if (!this.query_SubQuery_Details[i].Value) {
                isValid = false;
                this.isLoading = true;
            }
        }
        if(this.caseId){
            this.checkRecordTypeId(this.caseId);
        }
        //LCPS-873
        if(this.accountId){
            this.getPersonEmail(this.accountId);
        }//LCPS-873
        if (isValid) {
            this.getFieldValue();
        }
        if (this.oppId) {
            this.checkNonServicableStatus(this.oppId);
        }
        // UPDATED: Call Log Case Flow - default Channel/Source and refresh dependent picklists (fixes Save+New)
        if (this.rec?.CRM_IVR_Call_Log__c) {
            this.selectedOriginValue = this.rec.Origin || CRM_Origin_Inbound;
            this.sourceValue = this.rec.CRM_Source__c || CRM_Source_Customer;
            this.rec.Origin = this.selectedOriginValue;
            this.rec.CRM_Source__c = this.sourceValue;
            this.channelValueStore = this.selectedOriginValue;
        }

        this.assignToHFCLDate = this.rec.CRM_Assign_to_HFCL_Date__c || null; //LCPS-1103

        this.handleSourceFieldVisibility(this.rec.CRM_Source__c || this.sourceValue);//LCPS-1103
        this.refreshDependentPicklists(); // UPDATED: Call Log Case Flow - ensure Source options load

        //this.isEscalationTypeReadOnly = Boolean(this.caseId) && !canEditEscalationType;
    }

    // UPDATED: Call Log Case Flow - Flow @api rec is a read-only proxy; clone before any field writes
    ensureMutableRec() {
        try {
            this.rec = this.rec ? JSON.parse(JSON.stringify(this.rec)) : {};
        } catch (e) {
            this.rec = Object.assign({}, this.rec || {});
        }
    }

    // UPDATED: Call Log Case Flow - resolve picklist value to an actual option (exact / case-insensitive)
    matchPicklistOption(rawValue, options) {
        if (!rawValue || !options?.length) {
            return rawValue || '';
        }
        const exact = options.find((o) => o.value === rawValue);
        if (exact) {
            return exact.value;
        }
        const lower = String(rawValue).toLowerCase();
        const loose = options.find((o) => String(o.value).toLowerCase() === lower);
        return loose ? loose.value : rawValue;
    }

    // UPDATED: Call Log Case Flow - rebuild Channel/Source picklist options + selected values (Save+New)
    refreshDependentPicklists() {
        if (!this.typeDependentPicklistWrapperArray) {
            return;
        }
        try {
            // Call Log Case Flow: keep IVR defaults whenever Call Log is present
            if (this.rec?.CRM_IVR_Call_Log__c) {
                if (!this.selectedOriginValue) {
                    this.selectedOriginValue = this.rec.Origin || CRM_Origin_Inbound;
                }
                if (!this.sourceValue) {
                    this.sourceValue = this.rec.CRM_Source__c || CRM_Source_Customer;
                }
            }

            const channelOpts = [];
            for (const key in this.typeDependentPicklistWrapperArray) {
                if (Object.prototype.hasOwnProperty.call(this.typeDependentPicklistWrapperArray, key)) {
                    channelOpts.push({ label: key, value: key });
                }
            }
            this.channelOptions = channelOpts;

            if (!this.selectedOriginValue && this.rec?.Origin) {
                this.selectedOriginValue = this.rec.Origin;
            }
            this.selectedOriginValue = this.matchPicklistOption(this.selectedOriginValue, channelOpts);

            if (!this.selectedOriginValue) {
                this.sourceOptions = [];
                return;
            }

            const sourceOpts = [];
            const sourceValueList = [];
            // Channel map may be List (array) or object; match key case-insensitively
            let channelMap = this.typeDependentPicklistWrapperArray[this.selectedOriginValue];
            if (!channelMap) {
                const originLower = String(this.selectedOriginValue).toLowerCase();
                for (const key in this.typeDependentPicklistWrapperArray) {
                    if (String(key).toLowerCase() === originLower) {
                        channelMap = this.typeDependentPicklistWrapperArray[key];
                        this.selectedOriginValue = key;
                        break;
                    }
                }
            }
            if (channelMap) {
                const sourceValues = Array.isArray(channelMap)
                    ? channelMap
                    : Object.keys(channelMap).map((k) => channelMap[k]);
                sourceValues.forEach((sourceVal) => {
                    if (sourceVal && !sourceValueList.includes(sourceVal)) {
                        sourceValueList.push(sourceVal);
                        sourceOpts.push({ label: sourceVal, value: sourceVal });
                    }
                });
            }
            // Set options first, then bind value to a real picklist entry
            this.sourceOptions = sourceOpts;
            this.selectedSourceValue = this.selectedOriginValue;
            this.channelValueStore = this.selectedOriginValue;

            if (!this.sourceValue && this.rec?.CRM_Source__c) {
                this.sourceValue = this.rec.CRM_Source__c;
            }
            this.sourceValue = this.matchPicklistOption(this.sourceValue, sourceOpts);
            this.ensureMutableRec();
            if (this.sourceValue) {
                this.rec.CRM_Source__c = this.sourceValue;
            }
            if (this.selectedOriginValue) {
                this.rec.Origin = this.selectedOriginValue;
            }
            this.handleChannelBasedFields(this.selectedOriginValue);
            this.handleSourceBasedFields(this.sourceValue);
            this.handleSourceFieldVisibility(this.sourceValue || this.rec.CRM_Source__c);
        } catch (error) {
            // keep form usable even if dependent picklist refresh fails
            console.error('refreshDependentPicklists', error);
        }
    }

    // UPDATED: Call Log Case Flow - Save button on Case form
    handleSaveClick() {
        this.saveAction = 'Save';
        this.dispatchEvent(new FlowAttributeChangeEvent('saveAction', 'Save'));
    }

    // UPDATED: Call Log Case Flow - Save + New button on Case form
    handleSaveNewClick() {
        this.saveAction = 'SaveNew';
        this.dispatchEvent(new FlowAttributeChangeEvent('saveAction', 'SaveNew'));
    }
    //LCPS-1103 Start
    getLocalTodayDate() {
        const today = new Date();
        const year = today.getFullYear();
        const month = String(today.getMonth() + 1).padStart(2, '0');
        const day = String(today.getDate()).padStart(2, '0');

        return `${year}-${month}-${day}`;
    }
    //LCPS-1103 End
    
    get disableSourceField() {//LCPS-1063 added by pavan
        return this.isFieldDisabled || this.isSourceRBI;
    }
    get IVRCallLog() {
        return this.rec?.CRM_IVR_Call_Log__c || '';
    }
    get isIVRCallLogDisabled() {
        return !!this.rec?.CRM_IVR_Call_Log__c;
    }
    // UPDATED: Call Log Case Flow - show Case Primary when Call Log is linked or flag set
    get showCasePrimary() {
        return this.showCasePrimaryFlag || !!this.rec?.CRM_IVR_Call_Log__c;
    }
    // UPDATED: Call Log Case Flow - Case Primary only with the rest of the Case fields (after Query/SubQuery)
    get showCasePrimaryField() {
        return this.showCasePrimary && Array.isArray(this.fields) && this.fields.length > 0;
    }
    // UPDATED: Call Log Case Flow - persist Case Primary on Case and notify Flow
    handleCasePrimaryChange(event) {
        this.casePrimary = event.target.checked === true;
        this.ensureMutableRec();
        this.rec.CRM_Case_Primary__c = this.casePrimary;
        this.dispatchEvent(new FlowAttributeChangeEvent('casePrimary', this.casePrimary));
        this.dispatchEvent(new FlowAttributeChangeEvent('rec', this.rec));
    }

    //LCPS-873
    getPersonEmail(acc){
    getAccountEmailFromCase({ accountId: acc })
    .then(result => {
        this.personEmail = result && result.PersonEmail ? result.PersonEmail : '';
        this.corpRecordTypeName = result.RecordType.Name;
    })
    .catch(error => {
        this.personEmail = 'No Email Found';
    });
}//LCPS-873
    checkRecordTypeId(id){
        getNotLoggedID({ caseId: id })
        .then(result => {
            this.recordTypeName = result;
        })
        .catch(error => {
            this.error = error;
            LightningAlert.open({
                message: this.error,
                theme: CRM_Constant_Error, // a red theme intended for error 
                label: CRM_Constant_Error, // this is the header text
            });
        });
        
}


    checkNonServicableStatus(opp) {
        getNonServicableStatus({ oppId: opp })
            .then(result => {
                this.nonServicable = result;
                console.log('Non-Servicable: ', this.nonServicable);
            })
            .catch(error => {
                this.error = error;
                LightningAlert.open({
                    message: this.error,
                    theme: CRM_Constant_Error, // a red theme intended for error 
                    label: CRM_Constant_Error, // this is the header text
                });
            });
    }

    getFieldSetList() {
        this.isLoading = false;
        getFieldSetValue({ query: this.rec.CRM_Query_Descriptions__c, subQuery: this.rec.CRM_Sub_Query_Descriptions__c })
            .then(result => {
                this.rec = JSON.parse(JSON.stringify(this.rec));
                if (result) {
                    this.handleFieldAssignment(result.Fields);
                }
            }).catch(error => {
                this.error = error;
                LightningAlert.open({
                    message: this.error,
                    theme: CRM_Constant_Error, // a red theme intended for error 
                    label: CRM_Constant_Error, // this is the header text
                });
            });
    }

    getFieldSet() {
        if (this.rec.CRM_Query_Descriptions__c && this.rec.CRM_Sub_Query_Descriptions__c) {
            this.isLoading = false;
            getFieldSet({ query: this.rec.CRM_Query_Descriptions__c, subQuery: this.rec.CRM_Sub_Query_Descriptions__c })
                .then(result => {
                    this.rec = JSON.parse(JSON.stringify(this.rec));
                    if (result) {
                        this.handleFieldAssignment(result.Fields);
                    }
                }).catch(error => {
                    this.error = error;
                    LightningAlert.open({
                        message: this.error,
                        theme: CRM_Constant_Error, // a red theme intended for error 
                        label: CRM_Constant_Error, // this is the header text
                    });
                });
        }
    }

    handleFieldAssignment(assignedValue) {
        this.fields = assignedValue;
        // reset email index for the new field list (stale index cleared Solution Details Required)
        const emailIdx = this.fields.findIndex(f => f.APIName === SuppliedEmail);
        this.channelValIndex = emailIdx >= 0 ? emailIdx : null;
        let keys = Object.keys(this.rec);
        for (let i = 0; i < this.fields.length; i++) {
            this.fields[i].Value = this.rec[this.fields[i].APIName];
            if (this.fields[i].APIName === AccountId) {
                this.fields[i].Disabled = true;
                if (this.rec.CRM_Query_Descriptions__c === 'Documentation Generation Insurance' && this.rec.CRM_Query_Type__c != Query_Type_Enquiry) {
                    this.fields[i].Required = false;
                }
				//Added by Khuldeep for LCPS : 222
                if(this.rec.CRM_Sub_Query_Descriptions__c != Issue_not_specified_only_email && this.rec.CRM_Query_Descriptions__c == No_Information && this.rec.CRM_Query_Type__c == Query_Type_Enquiry){
                    this.fields[i].Required = false;
                }
                // Ended By Khuldeep for LCPS : 222
				//Added by Khuldeep LCPS 397
                if(this.rec.CRM_Sub_Query_Descriptions__c == Third_Party_Related && this.rec.CRM_Query_Descriptions__c == Contact_details_updation && (this.rec.CRM_Query_Type__c == Query_Type_Complaint || this.rec.CRM_Query_Type__c == Query_Type_Enquiry || this.rec.CRM_Query_Type__c == Query_Type_Request))
                {
                    this.fields[i].Required = false;
                }
                //Ended by Khuldeep
				//Added by Khuldeep LCPS 424
                if(this.rec.CRM_Query_Descriptions__c == Pre_disbursement_related && (this.rec.CRM_Query_Type__c == Query_Type_Complaint || this.rec.CRM_Query_Type__c == Query_Type_Enquiry || this.rec.CRM_Query_Type__c == Query_Type_Request))
                {
                    this.fields[i].Required = false;
                }
                //Ended by Khuldeep
				// Added by Aman LCPS - 209
                if (this.rec.CRM_Sub_Query_Descriptions__c == CRM_RTO_Authentication) {
                    this.fields[i].Required = false;
                }
                // Ended By Aman LCPS
                // added by pavan LCPS-859 
                if (this.rec.CRM_Sub_Query_Descriptions__c == TDS_Refund_INF && this.rec.CRM_Query_Type__c === Enquiry) {
                        this.fields[i].Required = true;
                }
                 // ended by pavan LCPS-859 
				
            }
			
			if (this.fields[i].APIName === App_Id) {
                //added by pavan LCPS-846
                    if(this.recordTypeName != CRM_Not_Logged && this.rec.Status != User_Verification){
                this.fields[i].Disabled = true;
                    }
                //ended by pavan LCPS-846
                //Added By Khuldeep LCPS:397
                    if (this.rec.CRM_Sub_Query_Descriptions__c == Third_Party_Related ){
                        this.fields[i].Required = false;
                    }
                    //Added By Khuldeep LCPS:397
					//Added by Khuldeep LCPS 424
                    if (this.rec.CRM_Query_Descriptions__c == Pre_disbursement_related ){
                        this.fields[i].Required = false;
                    }
                    //Ended by Khuldeep LCPS 424
            }
			
            if(this.fields[i].APIName === Solution_Details || this.fields[i].APIName === Customer_Dependency){
                if(this.rec.CRM_Query_Descriptions__c == ARC_Related && this.rec.CRM_Query_Type__c == Query_Type_Complaint){
                    this.fields[i].Disabled = true;
                }
            }
            
            if (keys.includes(this.fields[i].APIName) && this.rec[this.fields[i].APIName]) {
                /*Commented for LCPS-196
                if (this.fields[i].APIName === SuppliedEmail) {
                    this.fields[i].ReadOnly = true;
                }*/
                if (this.fields[i].APIName === App_Id) {
                    if(this.recordTypeName != CRM_Not_Logged && this.rec.Status != User_Verification){
                    this.fields[i].Disabled = true;
                    }
					// Added by Aman LCPS-209
                     if (this.rec.CRM_Sub_Query_Descriptions__c == CRM_RTO_Authentication) {
                        this.fields[i].Required = false;
                    }
                    // added by pavan LCPS-859 
                    if (this.rec.CRM_Sub_Query_Descriptions__c == TDS_Refund_INF && this.rec.CRM_Query_Type__c === Enquiry) {
                        this.fields[i].Required = true;
                    }
                    // ended by pavan LCPS-859 
                }
                //  Added by Sadanand LCPS-525
                if (this.fields[i].APIName === CRM_RTO_Reference_Number_Label) {
                    this.fields[i].Disabled = true;
                }
                //  Added by Sadanand LCPS-525 till here
				 if (this.fields[i].APIName === CRM_Problem_Description) { 
                       if (this.rec.CRM_Sub_Query_Descriptions__c == RTO_Authentication_Mail_Request && this.rec.CRM_Action_Status__c=='Accept Case' && this.rec.CRM_RTO_Mail_ID__c != null ) {
                        this.fields[i].Disabled = true;
                        this.selectedOriginValue = 'Email'; 
                        this.isFieldDisabled = true; 
                       }
                   }
                   if (this.fields[i].APIName === CRM_RTO_Mail_ID_c) { 
                       if (this.rec.CRM_Sub_Query_Descriptions__c == RTO_Authentication_Mail_Request && this.rec.CRM_Action_Status__c=='Accept Case' && this.rec.CRM_RTO_Mail_ID__c != null) {
                           this.fields[i].Disabled = true;
                       }
                       
                    }
                    if (this.fields[i].APIName === CRM_Call_Back_No_c) {
                           if (this.rec.CRM_Sub_Query_Descriptions__c == RTO_Authentication_Mail_Request && this.rec.CRM_Action_Status__c=='Accept Case'&& this.rec.CRM_RTO_Mail_ID__c != null ) {
                               this.fields[i].Disabled = true;
                           }
			    if (this.rec.CRM_Sub_Query_Descriptions__c == CRM_Email_Updation) {
                            this.fields[i].Disabled = true;
                           }
                       }
                    //Ended by Aman
                if (this.fields[i].APIName === SuppliedEmail &&
                    this.rec[this.fields[i].APIName].toLowerCase().includes(Rbi_Mail_Id)) {
                    this.fields.push({
                        'APIName': RBI_Reference_Number,
                        'Required': true
                    });
                }
                if (this.fields[i].APIName === Origin && this.rec[this.fields[i].APIName] === Email) {
                    let index = this.fields.findIndex(element => element.APIName === SuppliedEmail);
                    if (index >= 0) {
                        this.fields[index].Required = true;
                    }
                }
				
				
            }
            //Lcps-844-Added for QR Code Web Form Cases
//if (this.rec.Origin == CRM_Origin_HO_WalkIn && this.rec.CRM_Source__c == CRM_Source_Customer) {
if ((this.rec.Origin == CRM_Origin_HO_WalkIn || this.rec.Origin == MobileAPP) && this.rec.CRM_Source__c == CRM_Source_Customer) {
    if (this.rec.CRM_Visitor_Name__c || (this.rec.Origin == MobileAPP && this.recordTypeName == CRM_Not_Logged)) {
                    this.selectedOriginValue = this.rec.Origin;
                    this.caseSourceValue = false;
                    this.isFieldDisabled = true;
                }
    else {
                    this.caseSourceValue = true;
                }
            }
            if(this.rec.CRM_Sub_Query_Descriptions__c == CRM_Advisory_Issued){//LCPS-1063 added by pavan
                this.rec.CRM_Source__c = RBI_Source_Value.toUpperCase(); 
                this.selectedOriginValue = RBI_Source_Value.toUpperCase(); 
                this.caseSourceValue = false;    
                this.isFieldDisabled = false; 
                 this.isSourceRBI = true;  
                
            }
            //LCPS-844-Ended for QR Code Web Form Cases
            //LCPS-883-Added for Person Email
            if(this.corpRecordTypeName == CRM_Corp_Not_Logged ||this.corpRecordTypeName == CRM_Corporate){
                this.personEmailValue = false;
            }
        //LCPS-885 Added for CC email
            const subQueryList = [
    Statement_of_Account,
    Repayment_Schedule,
    Provisional_Interest,
    Final_Interest,
    Balance_Confirmation,
    Cancellation_Letter
];
            if(this.recordTypeName == CRM_Corp_Not_Logged && this.rec.CRM_Query_Descriptions__c == Corp_Document_Generation && subQueryList.includes(this.rec.CRM_Sub_Query_Descriptions__c)){
            this.showEmailCheckbox = true;
            
           }

// GenAI 
if (this.rec.Origin == Email && this.rec.CRM_Source__c == CRM_Source_Customer && this.recordTypeName == CRM_Not_Logged && (this.rec.Status == User_Verification || this.rec.Status == CRM_GENAI_Working)) {
                
                this.selectedOriginValue = this.rec.Origin;
            const event = {
        detail: {
            value: this.selectedOriginValue  // Pass the selectedOriginValue
        }
    };
    this.handleChannelChange(event);
            //this.manualHandleChannelChange(this.selectedOriginValue);
            
            }
            //LCPS:906 Start
           
            if (this.fields[i].APIName === SuppliedEmail){
                this.channelValIndex = i;
                if(this.channelValueStore && this.rec.CRM_Query_Descriptions__c == CRM_Document_Generation && this.channelValueStore == Email){
                    this.fields[i].Required = true;
                }
                else if(this.rec.CRM_Query_Descriptions__c == CRM_Document_Generation && this.rec.Origin == Email){
                    this.fields[i].Required = true;
                }
               
            }
            //LCPS:906 END
			//Added by Akash for RBI Field dynamic behaviour on UI based on Source as RBI:LCPS-278.
			   if (this.fields[i].APIName === RBI_Reference_Number){
					this.sourceValIndexForRBI = i;
					if(this.sourceValue && (this.sourceValue.toLowerCase() == RBI_Source_Value || this.sourceValue == CRM_Source_Daksh || this.sourceValue == FRC_RBI_Source_Value)){
						this.fields[i].Disabled = false;
					}
					else{
						this.fields[i].Disabled = true;
					}
			   }
				//Ended by Akash for RBI Field dynamic behaviour on UI based on Source as RBI:LCPS-278.
        }
        this.isLoading = true;
        // UPDATED: Call Log Case Flow - Channel/Source comboboxes mount with fields; refresh picklist values then
        this.refreshDependentPicklists();
    }
//LCPS-885 Added for CC email
handleCCAddress(event) {
    console.log('handleCCAddress called before',this.CCAddress);
    this.CCAddress = event.target.checked;
    console.log('handleCCAddress called after',this.CCAddress);
    const attributeChangeEvent = new FlowAttributeChangeEvent('CCEmailValue', this.CCAddress);
    this.dispatchEvent(attributeChangeEvent);
}

    async validateFields(event) {
        event.preventDefault();
        const inputFields = event.detail.fields;
        let isChecked = [...this.template.querySelectorAll(".validate")].reduce((validSoFar, field) => {
            return (validSoFar && field.reportValidity());
        }, true);
        const dateInput = this.template.querySelector(
            'lightning-input[name="assignToHFCLDate"]'
        );

        if (this.showAssignToHFCLDate && dateInput) {
            if (
                this.assignToHFCLDate &&
                this.assignToHFCLDate > this.todayDate
            ) {
                dateInput.setCustomValidity(
                    'Assign to HFCL Date cannot be a future date.'
                );
                dateInput.reportValidity();
                return;
            }

            dateInput.setCustomValidity('');

            if (!dateInput.reportValidity()) {
                return;
            }
        }
        // UPDATED: Call Log Case Flow - clone before write (Flow may rebind read-only @api rec after Case Primary change)
        this.ensureMutableRec();
        this.rec.Origin = this.selectedOriginValue;
        //LCPS-1103
        this.rec.CRM_Assign_to_HFCL_Date__c = this.showAssignToHFCLDate ? (this.assignToHFCLDate || null) : null;

        let keys = Object.keys(this.rec);
        for (let i = 0; i < keys.length; i++) {
            if (!Object.keys(inputFields).includes(keys[i])) {
                inputFields[keys[i]] = this.rec[keys[i]];
            }
        }

        inputFields.CRM_Assign_to_HFCL_Date__c = this.rec.CRM_Assign_to_HFCL_Date__c;//LCPS-1103
        // UPDATED: Call Log Case Flow - ensure Case Primary is included on submit
        inputFields.CRM_Case_Primary__c = this.casePrimary === true;
        this.rec.CRM_Case_Primary__c = inputFields.CRM_Case_Primary__c;
        // UPDATED: Call Log Case Flow - default saveAction to Save when not set
        if (this.showCasePrimary && !this.saveAction) {
            this.saveAction = 'Save';
        }
        if (this.saveAction) {
            this.dispatchEvent(new FlowAttributeChangeEvent('saveAction', this.saveAction));
        }
        this.inputValue = inputFields;
            // Added by Sadanand for LCPS 139
            if (this.validateAlphaNumaric(this.inputValue)) {
                return;
            }
            // Ended by Sadanand for LCPS 139
        if (isChecked && await this.handleCustomValidation(this.inputValue)) {
            if (this.inputValue) {
                const attributeChangeEvent = new FlowAttributeChangeEvent('rec', this.inputValue);
                this.dispatchEvent(attributeChangeEvent);
                this.handleNext();
            }
        }
    }
        // Added by Sadanand for LCPS 139
    validateAlphaNumaric(inputFields) {
            var regex = /^[a-zA-Z0-9]+$/;
            for (const key in inputFields) {
                if (key && key == CRM_Vehicle_Registration_No || key == CRM_Chassis_No || key == CRM_Engine_No) {
                    let strRegex = new RegExp(/^[a-z0-9]+$/i);
                    let result = strRegex.test(inputFields[key]);
                    if (!result) {
                        let message = key;
                        message = message.replaceAll('__c', '');
                        message = message.replaceAll('CRM_', '');
                        message = message.replaceAll('_', ' ');
                        this.isValid = false;
                        this.errorMessage = message + ' formate should be in alpha numeric';
                        return true;
                    }
                }
            }
        }
        // Added by Sadanand for LCPS 139
    async handleCustomValidation(inputFields) {
        this.isLoading = false;
        let isValid = true;
        let errorMessage;
        let caseList = [];
        try {



            /* Added by Akash for LCPS-119,LCPS-120,LCPS-121,LCPS-225 */
            const loanDetails = await getLoanData({
				recordTypeId: inputFields[CRM_Record_Type_Id], // Added by Sadanand for LCPS-225
                loanId: inputFields[App_Id],
                EngineNo: inputFields[CRM_Engine_No], // Added by Sadanand for LCPS-139 
                ChasisNo: inputFields[CRM_Chassis_No], // Added by Sadanand for LCPS-139 
                VehicleRegistrationNo: inputFields[CRM_Vehicle_Registration_No] // Added by Sadanand for LCPS-139 
            });
            /* Ended by Akash for LCPS-119,LCPS-120,LCPS-121 */

            /* Added by Sadanand for  LCPS-127, LCPS-139 */
            if (Object.keys(inputFields).includes(Query_Descriptions) && Object.keys(inputFields).includes(Sub_Query_Descriptions) && loanDetails && isValid) {
                if (inputFields[Sub_Query_Descriptions] === CRM_Pdd_Update && loanDetails.isAllowPDD == false) {
                    isValid = false;
                    errorMessage = CRM_PDD_Wheeled_Error_Msg;
                }
            }
            if (Object.keys(inputFields).includes(Query_Descriptions) && Object.keys(inputFields).includes(Sub_Query_Descriptions) && loanDetails && isValid) {
                if (inputFields[Sub_Query_Descriptions] === CRM_Pdd_Update && loanDetails.isPDDExist == true) {
                    isValid = false;
                    errorMessage = CRM_PDD_Exist_Error_Msg;
                }
            }
            if (Object.keys(inputFields).includes(Query_Descriptions) && Object.keys(inputFields).includes(Sub_Query_Descriptions) && loanDetails && isValid) {
                if (inputFields[Sub_Query_Descriptions] === avoidDocGeneType && loanDetails.isAllowClosureLetter == false) {
                    isValid = false;
                    errorMessage = loanDetails.errorMessage;
                }
            }
            /* Ended by Sadanand for  LCPS-127, LCPS-139 */

            //Added by khuldeep LCPS:1011
            if (Object.keys(inputFields).includes(Origin) && Object.keys(inputFields).includes(CRM_Source_Label) && isValid) {
                if (inputFields[Sub_Query_Descriptions] != 'NI - CIBIL Related' && inputFields[Query_Descriptions] != CRM_CIBIL_Related && inputFields[CRM_Source_Label] == CRM_Source_CIC && inputFields[Origin] == CRM_Origin_Portal) {
                    isValid = false;
                    errorMessage = 'Cannot Create Case With Source As RBI And Origin As Portal';
                }
            }
            //ENDED by khuldeep LCPS:1011

            /* Added by Akash for LCPS-119,LCPS-120,LCPS-121 */
            if (Object.keys(inputFields).includes(Sub_Query_Descriptions) && loanDetails && isValid) {
                if (inputFields[Sub_Query_Descriptions]) {
                    if ((inputFields[Sub_Query_Descriptions] === Foreclosure_Of_Loan || inputFields[Sub_Query_Descriptions] === Loan_Foreclosure) && loanDetails.loanMatured && isValid) {
                        isValid = false;
                        errorMessage = Foreclosure_Validation;
                    } else if (inputFields[Sub_Query_Descriptions] == Maturity_Closure && !loanDetails.loanMatured && isValid) {
                        isValid = false;
                        errorMessage = Maturity_Closure_Validation;
                    }
                }
            }
            if (Object.keys(inputFields).includes(Query_Descriptions_Label) && loanDetails && isValid) {
                if (inputFields[Query_Descriptions_Label]){
                    if ((inputFields[Query_Descriptions_Label] === Value_Noc || inputFields[Query_Descriptions_Label] === NOC_Related) && isValid){
                        console.log(loanDetails.loanStatusClosed);
                        //Added by Sadanand for  LCPS-261 "&& inputFields[Sub_Query_Descriptions] != NOC_For_Theft && inputFields[Sub_Query_Descriptions] != NOC_For_Wrong_Hypothecation && inputFields[Sub_Query_Descriptions] != NOC_Required"
                        if (!loanDetails.loanStatusClosed && inputFields[Sub_Query_Descriptions] != NOC_For_Theft && inputFields[Sub_Query_Descriptions] != NOC_For_Wrong_Hypothecation && inputFields[Sub_Query_Descriptions] != NOC_Required) { //added by sadanandn
                            isValid = false;
                            errorMessage = ClosedLoanValidation;
                        }
                        else if(Object.keys(this.recordTypeMap).find(val => this.recordTypeMap[val].name==Retail_RecType_Label)==this.rec.RecordTypeId && !loanDetails.loanProduct){
                            isValid = false;
                            errorMessage = NOC_Related_Validation;
                        }
                    }
                }
            } 
            /* Ended by Akash for LCPS-119,LCPS-120,LCPS-121 */


            if (Object.keys(inputFields).includes(Solution_Details) && isValid) {
                if (inputFields[Solution_Details] && inputFields[Solution_Details].length < 20) {
                    isValid = false;
                    errorMessage = Solution_Details_Error;
                }
            }

            if (Object.keys(inputFields).includes(Problem_Description) && isValid) {
                if (inputFields[Problem_Description] && inputFields[Problem_Description].length < 20) {
                    isValid = false;
                    errorMessage = Problem_Description_Error;
                }
            }
			
            /* Added by Akash for LCPS-789*/
            if(Object.keys(inputFields).includes(CallBack_No) && isValid){
                console.log('call back  number',CallBack_No);
                console.log('isValid',isValid);
                console.log('phoneReg',inputFields[CallBack_No]);
               if(inputFields[CallBack_No] && !this.phoneRegex.test(inputFields[CallBack_No])){
                    isValid = false;
                    errorMessage = CallBack_No_Error;
                }
            }
            /*Ended by Akash for LCPS-789*/

            /* Added by Khuldeep for LCPS-996*/
            if(Object.keys(inputFields).includes('CRM_PAN_Number__c') && isValid){
               if(inputFields['CRM_PAN_Number__c'] && !this.panRegex.test(inputFields['CRM_PAN_Number__c'])){
                    isValid = false;
                    errorMessage = 'Invalid PAN format. Example: ABCDE1234F';
                }
            }
            /*Ended by Khuldeep for LCPS-996*/

			/* Updated by Sadanand for  LCPS-225 CRM_Retail_User_Type*/
            if (Object.keys(inputFields).includes(SuppliedEmail) && isValid) {
                if (inputFields[SuppliedEmail] && loanDetails.userType && (loanDetails.userType == CRM_Retail_User_Type || loanDetails.userType == CRM_Insurance_RecordtypeLabel) && inputFields[SuppliedEmail].toLowerCase().includes('@herofincorp')) {
                    isValid = false;
                    errorMessage = Herofincorp_MailId_Error;
                }
            }
			
			/* Added by Sadanand for  LCPS-225 & EDITED BY KHULDEEP LCPS:509 */
            let sourceList = CRM_Corporate_Source_Validation ? CRM_Corporate_Source_Validation.split(',') : [];
            if (inputFields[Query_Type] !== CRM_Corporate_Query_Validation && sourceList.includes(inputFields[CRM_Source_Label]) && isValid) {
                isValid = false;
                errorMessage = CRM_Corporate_Source_Validation_Error;
            }
            /* Ended by Sadanand for  LCPS-225 */

            if (Object.keys(inputFields).includes(Sub_Query_Descriptions) && isValid) {
                if (inputFields[Sub_Query_Descriptions] && inputFields[Sub_Query_Descriptions] === NOC_For_Wrong_Hypothecation &&
                    inputFields[AccountId] && inputFields[App_Id]) {
                 if (!loanDetails.loanStatusClosed) { //Added by Sadanand for  LCPS-261
                    isValid = false;
                    errorMessage = Wrong_Hypothecation_Error;
                } //Added by Sadanand for  LCPS-261
            }
            }


            if (Object.keys(inputFields).includes(Sub_Query_Descriptions) && isValid) {
                if (inputFields[Sub_Query_Descriptions] === NOC_For_Theft && inputFields[Query_Type] != Enquiry) {
                    const status = await getLoanStatus({ loanId: inputFields[App_Id] });
                    if (status === Closed) {
                        isValid = false;
                        errorMessage = Loan_Closed_Error;
                    }
                }
            }
            if (Object.keys(inputFields).includes(Sub_Query_Descriptions) && isValid) {
                if (inputFields[Sub_Query_Descriptions] === NOC_Required && inputFields[Query_Type] != Enquiry) {
                    const status = await getLoanStatus({ loanId: inputFields[App_Id] });
                    if (status === Active) {
                        isValid = false;
                        errorMessage = Loan_Active_Noc_Required_Error;
                    }
                }
            }
            if (Object.keys(inputFields).includes(Sub_Query_Descriptions) && isValid) {
                if (inputFields[Sub_Query_Descriptions] === Loan_Cancellation && inputFields[Query_Type] != Enquiry) {
                    const emiDate = await getLoanFirstEMIDate({ loanId: inputFields[App_Id] });
                    let currentDate = new Date(new Date().toJSON().slice(0, 10));
                    if (emiDate && emiDate <= currentDate) {
                        isValid = false;
                        errorMessage = Loan_Cancellation_NonFTR_Error;
                    }
                }
            }
            //added by pavan for LCPS-868
            if (Object.keys(inputFields).includes(Sub_Query_Descriptions) && isValid && inputFields[Sub_Query_Descriptions] === Statement_of_Account) {
                    const disbursementDate = await getDisbursementDate({ loanId: inputFields[App_Id] });
                    if (inputFields[CRM_Start_Date_c] && inputFields[CRM_Start_Date_c] < disbursementDate) {
                    isValid = false;
                    errorMessage = CRM_StartDate_validation;
                    }   
                    if (inputFields[CRM_End_Date_c] && inputFields[CRM_End_Date_c] < inputFields[CRM_Start_Date_c]) {
                    isValid = false;
                    errorMessage = CaseEnddateError;
                    }                  
            }
            if (Object.keys(inputFields).includes(Sub_Query_Descriptions) && isValid) {
                console.log('input', JSON.stringify(inputFields));
         const endDate = new Date().toISOString().split('T')[0];   
                    if (inputFields[Sub_Query_Descriptions] === Processing_Of_Refund && inputFields[Query_Type] != Enquiry) {
                       const disbursementDate = await getDisbursementDate({ loanId: inputFields[App_Id] }); 
          
                    const instrumentDetails = await InstrumentDetailsCallout({ loanId: inputFields[App_Id] });
                     this.ifscCode = instrumentDetails.CRM_Ifsc_Code__c;
            this.bankAccountNumber = instrumentDetails.CRM_CustomerAcNo__c;
        const attributeChangeEventIfsc = new FlowAttributeChangeEvent('ifscCode', this.ifscCode);
        const attributeChangeEventCustomerAcc = new FlowAttributeChangeEvent('bankAccountNumber', this.bankAccountNumber);
        this.dispatchEvent(attributeChangeEventIfsc);
        this.dispatchEvent(attributeChangeEventCustomerAcc);
    const soaRequest = {
    loanId: inputFields[App_Id],
    startDate: disbursementDate,
    endDate: endDate,
    subQuery: inputFields[Sub_Query_Descriptions]
};
const SoaResult = await getSoaResponse({ request: soaRequest });
       const soaReady = Number(await getSoaStatuscode({LoanId: inputFields[App_Id], subQuery: inputFields[Sub_Query_Descriptions]}));
             
if (soaReady !== Number(CRM_SOA_Success_Response)) {
    this.dispatchEvent(
        new ShowToastEvent({
            title: 'SOA API Failed',
            message: 'SOA API Failed. Please try after sometime.',
            variant: 'error'
        })
    );
    this.dispatchEvent(new CloseActionScreenEvent());

    
    setTimeout(() => {
        window.location.reload();
    }, 300);
    return;
}

            //ended LCPS-979
        if (instrumentDetails.CRM_CustomerAcNo__c && instrumentDetails.CRM_Ifsc_Code__c) {
        
            if (instrumentDetails.CRM_CustomerAcNo__c.toLowerCase() === inputFields[Bank_Account_Number].toLowerCase() && instrumentDetails.CRM_Ifsc_Code__c.toLowerCase() === inputFields[IFSC_Code].toLowerCase()) {
                this.inputValue.CRM_Account_Number_Matching_Not_Matching__c = Account_Number_Matching;
            } else {
                this.inputValue.CRM_Account_Number_Matching_Not_Matching__c = Account_Number_Not_Matching;
            }
            
        }
        
        
            
        
    }
    
}
//LCPS-987 added by pavan
    const endDate = new Date().toISOString().split('T')[0]; 
    const excludedProducts = CRM_EMI_Hold_Request_Exclude_Products
    .split(',')
    .map(p => p.trim());
    const productName = await getProductName({ loanId: inputFields[App_Id] });
    if (inputFields[Sub_Query_Descriptions] === CRM_EMI_Hold_Request && inputFields[Query_Type] == Query_Type_Request && !excludedProducts.includes(productName)) {
            const disbursementDate = await getDisbursementDate({ loanId: inputFields[App_Id] });
                   
           const soaRequest = {
                loanId: inputFields[App_Id],
                startDate: disbursementDate,
                endDate: endDate,
                subQuery: inputFields[Sub_Query_Descriptions]
            };
const SoaResult = await getSoaResponse({ request: soaRequest });
            const soaReady = Number(await getSoaStatuscode({LoanId: inputFields[App_Id], subQuery: inputFields[Sub_Query_Descriptions]}));
           
        if (soaReady !== Number(CRM_SOA_Success_Response)) {
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'SOA API Failed',
                    message: 'SOA API Failed. Please try after sometime.',
                    variant: 'error'
                })
            );
            this.dispatchEvent(new CloseActionScreenEvent());

        
            setTimeout(() => {
                window.location.reload();
            }, 300);
            return; 
        }  
        
}
//LCPS-987 ended by pavan
if (inputFields[Sub_Query_Descriptions] && (inputFields[Sub_Query_Descriptions] === Fore_Closure_Statement || inputFields[Sub_Query_Descriptions] === Closure_Letter) && isValid) {
    await handlePermissions({ loanId: inputFields[App_Id] })
        .then(result => {
            if (inputFields[Sub_Query_Descriptions] === Fore_Closure_Statement && result.CRM_PreviewForeClosure == true && result.CRM_DisableFC_ManualCaseCreation == true) {
                isValid = false;
                errorMessage = CRM_Fore_Closure_Statement_Error;
            } else if (inputFields[Sub_Query_Descriptions] === Closure_Letter && result.CRM_PreviewClosureLetter == true) {
                isValid = false;
                errorMessage = CRM_Closure_Letter_Error;
            }
        }).catch(e => errorMessage = e);
}

           /* if (isValid) {
                caseList.push(inputFields);
                let caseId = await duplicateCheck({ dupliCaseList: caseList });
                if (caseId) {
                    isValid = false;
                    errorMessage = Add_Error_DuplicateFound.replace(CaseNumber, caseId).replace(QueryDescription, this.rec.CRM_Query_Descriptions__c);
                }
            }*/
            // Repeat / Conversion Logic
            console.log('rec => ', JSON.stringify(this.rec));
            console.log('inputfields',JSON.stringify(inputFields));
            /*
if (isValid) {
    console.log('lanNumber==='+ inputFields[App_Id]);
    console.log('phoneNumber==='+ inputFields.CRM_Call_Back_No__c);
    console.log('emailId==='+ inputFields.SuppliedEmail);
   const request = {
    opportunityId: inputFields.CRM_App_Id__c,
    phoneNumber: inputFields.CRM_Call_Back_No__c,
    emailId: inputFields.SuppliedEmail,
    subQuery: inputFields.CRM_Sub_Query_Descriptions__c,
    queryType: inputFields.CRM_Query_Type__c,
    origin: inputFields.Origin
};

    const repeatResult = await evaluateCase({
    request: request
});
    console.log('repeatResult===='+ JSON.stringify(repeatResult));
    if (repeatResult) {

        inputFields.CRM_Is_Repeat__c = repeatResult.isRepeat || false;
        inputFields.CRM_Is_Conversion__c = repeatResult.isConversion || false;
        inputFields.CRM_Days_Gap__c = repeatResult.daysGap;
        inputFields.CRM_Previous_Case_Number__c = repeatResult.previousCaseNumber;
        inputFields.CRM_Repeat_Count__c = repeatResult.repeatCount;
        inputFields.CRM_Customer_Identifier__c = repeatResult.customerIdentifier;
        inputFields.CRM_Case_Origin_Type__c = repeatResult.caseOriginType;
        inputFields.CRM_Repeat_Flag_Date__c = repeatResult.repeatFlagDate;
    }
}*/

// Existing Duplicate Validation
if (isValid) {
    caseList.push(inputFields);

    let caseId = await duplicateCheck({
        dupliCaseList: caseList
    });

    if (caseId) {
        isValid = false;
        errorMessage = Add_Error_DuplicateFound
            .replace(CaseNumber, caseId)
            .replace(QueryDescription, this.rec.CRM_Query_Descriptions__c);
    }
}
        } catch (error) {
            isValid = true;
        }
        if (!isValid) {
            this.isValid = isValid;
            this.errorMessage = errorMessage;
            this.isLoading = true;
        }
        return isValid;
    }

    handleChange(event) {
        if (event.target.fieldName === Origin && event.detail.value === Email) {
            for (let i = 0; i < this.fields.length; i++) {
                if (this.fields[i].APIName === SuppliedEmail) {
                    this.fields[i].Required = true;
                }
            }
        } else if (event.target.fieldName === Origin && event.detail.value != Email) {
            for (let i = 0; i < this.fields.length; i++) {
                if (this.fields[i].APIName === SuppliedEmail) {
                    this.fields[i].Required = false;
                }
            }
        }else if(event.target.fieldName == App_Id){
                this.eventValue = event.target.value;
                this.isGenAIStatus();
                if(this.eventValue && this.recordTypeName == CRM_Not_Logged && (this.rec.Status == User_Verification || this.rec.Status == CRM_GENAI_Working)){
                    this.checkAccountId(this.eventValue);
                }
        }
    }

    checkAccountId(oppId){
        getAccountId({ oppId: oppId })
        .then(result => {
            this.accountIdGenAI = result;
            for (let i = 0; i < this.fields.length; i++) {
                if (this.fields[i].APIName === AccountId) {
                    this.fields[i].Value = this.accountIdGenAI;
                }
            }
        })
        .catch(error => {
            this.error = error;
            LightningAlert.open({
                message: this.error,
                theme: CRM_Constant_Error, // a red theme intended for error 
                label: CRM_Constant_Error, // this is the header text
            });
        });
    }

    handleCaseType(event) {
        let isValid = true;
    this.CCAddress = event.target.checked;
    
        for (let i = 0; i < this.query_SubQuery_Details.length; i++) {
            if (this.query_SubQuery_Details[i].APIName === event.target.fieldName) {
                this.query_SubQuery_Details[i].Value = event.detail.value;
                this.rec[event.target.fieldName] = event.detail.value;
             this.showEmailCheckbox = false;
            }
            //added by pavan for LCPS-868
            if (this.query_SubQuery_Details[i].APIName === Sub_Query_Descriptions && this.query_SubQuery_Details[i].Value === Statement_of_Account && !this.rec[CRM_End_Date_c]) {
                let today = new Date().toISOString().split('T')[0]; 
                this.rec[CRM_End_Date_c] = today;
             }
            if (!this.query_SubQuery_Details[i].Value || event.target.fieldName === this.query_SubQuery_Details[0].APIName) {
                isValid = false;
            }
        }
        if (isValid) {
            this.isValid = true;
            this.getFieldValue();
            this.isGenAIStatus();
        } else {
            this.fields = [];
            this.isValid = true;
        }
		
		//Added by Akash for RBI Related changes LCPS-278
		this.handleSourceBasedFields(this.sourceValue);
		//Ended by Akash for RBI Related changes LCPS-278
    }

    isGenAIStatus() {
            if(this.recordTypeName == CRM_Not_Logged && (this.rec.Status == User_Verification || this.rec.Status == CRM_GENAI_Working)){
                if(this.rec.CRM_Query_Descriptions__c == this.oldRec.CRM_Query_Descriptions__c && this.rec.CRM_Sub_Query_Descriptions__c == this.oldRec.CRM_Sub_Query_Descriptions__c && this.rec.CRM_Query_Type__c == this.oldRec.CRM_Query_Type__c && this.rec.CRM_App_Id__c == this.eventValue){
                    this.rec.CRM_Is_GenAI__c = true;
                }else{
                    this.rec.CRM_Is_GenAI__c = false;
                }
            }
    }

    getFieldValue() {

        if (this.rec) {
            this.fields = [];
            if (this.nonServicable == false || (this.nonServicable == true && this.rec.CRM_Query_Descriptions__c == ARC_Related)){
            if (this.rec.CRM_Query_Type__c === Enquiry) {
                this.getFieldSetList();
                this.submitLabel = Submit;
            } else {
                this.getFieldSet();
                if (Multiple_Screen_Sub_Query.includes(this.rec.CRM_Sub_Query_Descriptions__c)) {
                    this.submitLabel = Next;
                }
            }
        }   else{
            LightningAlert.open({
                message: CRM_ARC_Related_Error_Message,
                theme: CRM_Constant_Error, // a red theme intended for error 
                label: CRM_Constant_Error, // this is the header text
            });
            }

        }
    }

    handleError(e) {
        this.template.querySelector('[data-id="message"]').setError(e.detail.detail);
        e.preventDefault();
    }

    handleNext() {
        const nextNavigationEvent = new FlowNavigationNextEvent();
        this.dispatchEvent(nextNavigationEvent);
    }

    handleBack() {
        // this will handle back event from flows for retail and corporate case flows .
        const backEvent = new FlowNavigationBackEvent();
        this.dispatchEvent(backEvent);
    }

    handleClose() {
            this.isValid = true;
        }
        //Method to get all the values in string format from apex meth
    @wire(fetchDependentPicklistValues, {})
    wiredFetchDependentPicklistValues({ error, data }) {
        if (data) {
            try {
                this.typeDependentPicklistWrapperArray = JSON.parse(data);
                console.log('values from backend : ' + JSON.stringify(this.typeDependentPicklistWrapperArray));
                // UPDATED: Call Log Case Flow - shared refresh so Source options work on first load and Save+New
                this.refreshDependentPicklists();
            } catch (error) {
                LightningAlert.open({
                    message: error,
                    theme: CRM_Constant_Error, // a red theme intended for error 
                    label: CRM_Constant_Error, // this is the header text
                });
            }
        } else if (error) {
            LightningAlert.open({
                message: error,
                theme: CRM_Constant_Error, // a red theme intended for error 
                label: CRM_Constant_Error, // this is the header text
            });

        }
    }

    //Method to pick dependant values based on the first selected picklist
    handleChannelChange(event) {
            try {
                this.selectedChannelValue = [];
                this.sourceOptions = [];
                let options = [];
                this.channelValueStore = event.detail.value;
                this.selectedSourceValue = event.detail.value;
                this.handleChannelBasedFields(event.detail.value);
                console.log('this.selectedSourceValue', this.selectedSourceValue);
                if (this.typeDependentPicklistWrapperArray) {
                    for (var key in this.typeDependentPicklistWrapperArray) {
                        if (this.selectedSourceValue === key) {
                            console.log('this.typeDependent :', this.typeDependentPicklistWrapperArray[key]);
                            let sourceValue = [];
                            for (var subkey in this.typeDependentPicklistWrapperArray[key]) {
                                const channelValues = this.typeDependentPicklistWrapperArray[key][subkey]
                                console.log('channelValues :', channelValues);
                                if (!sourceValue.includes(channelValues)) {
                                    sourceValue.push(channelValues);
                                    options.push({ label: channelValues, value: channelValues });
                                }
                            }
                            break;
                        }
                    }
                    this.sourceOptions = options;
                    console.log('this.sourceOptions :', this.sourceOptions);
                    this.selectedOriginValue = this.selectedSourceValue;
                }
				
				//Added by Akash for RBI Related changes LCPS-278
				this.handleSourceBasedFields(this.sourceValue);
				//Ended by Akash for RBI Related changes LCPS-278
				
            } catch (error) {
                LightningAlert.open({
                    message: error,
                    theme: CRM_Constant_Error, // a red theme intended for error 
                    label: CRM_Constant_Error, // this is the header text
                });
            }
        }
        //Get Selected Channel here
        handleChannelBasedFields(channelValueStore){
		var sourceValueIndexFor = this.channelValIndex;
		if (channelValueStore && this.channelValIndex != null && (channelValueStore.toLowerCase() == Email || channelValueStore == Email) && this.fields?.length > 0 && this.fields[this.channelValIndex]?.APIName == SuppliedEmail) {
            this.fields[this.channelValIndex].Required = true;
            this.socialMediaInput = false; // Reset the other flag
            }
        else if (channelValueStore && (channelValueStore.toLowerCase() == CRM_Social_Media || channelValueStore == CRM_Social_Media) && this.caseId == '' && this.corpRecordTypeName == Retail_RecType_Label) {
            this.socialMediaInput = true;
            if (this.channelValIndex != null && this.fields[this.channelValIndex]) {
                this.fields[this.channelValIndex].Required = false; // Reset the other flag
            }
        }
        else {
            if (this.channelValIndex != null && this.fields?.[this.channelValIndex]) {
                this.fields[this.channelValIndex].Required = false;
            }
            this.socialMediaInput = false;
        }  
	}
    handleSourceChange(event) {
		//Added by Akash for RBI Field dynamic behaviour on UI based on Source as RBI LCSP-278.
		this.sourceValue = event.detail.value;
        const sourceValuesForValidation = Source_Values_For_RBI_Field_Required ? Source_Values_For_RBI_Field_Required.split(',') : [];  // Added by Sadanand LCPS-743
        this.selectedChannelValue = event.detail.value;
        this.handleSourceFieldVisibility(event.detail.value);//LCPS-1103
		this.handleSourceBasedFields(event.detail.value);
        if (sourceValuesForValidation && this.sourceValue && sourceValuesForValidation.includes(this.sourceValue)) { // Added by Sadanand LCPS-743
            this.makeRbirefrenceFieldRequired(); // Added by Sadanand LCPS-743
        }
        this.ensureMutableRec();
        this.rec.CRM_Source__c = this.selectedChannelValue;
    }
	
	//Added by Akash for RBI Field dynamic behaviour on UI based on Source as RBI.
	handleSourceBasedFields(sourceValue){
		var sourceValueIndexFor = this.sourceValIndexForRBI;
		
		if ((sourceValue && this.sourceValIndexForRBI != null && (sourceValue.toLowerCase() == RBI_Source_Value || sourceValue == CRM_Source_Daksh || sourceValue == FRC_RBI_Source_Value) && this.fields?.length > 0 && this.fields[this.sourceValIndexForRBI].APIName == RBI_Reference_Number) || this.rec.CRM_Sub_Query_Descriptions__c == CRM_Advisory_Issued) {//LCPS-1063 added by pavan
			this.fields[this.sourceValIndexForRBI].Disabled = false;
         }
		 else if(sourceValue && this.sourceValIndexForRBI != null && (sourceValue.toLowerCase() != RBI_Source_Value || sourceValue != CRM_Source_Daksh || sourceValue != FRC_RBI_Source_Value) && this.fields?.length > 0 && this.fields[this.sourceValIndexForRBI].APIName ==  RBI_Reference_Number){
			this.fields[this.sourceValIndexForRBI].Disabled = true;
		}  
	}
	//Ended by Akash for RBI Field dynamic behaviour on UI based on Source as RBI.
    // Added by Sadanand LCPS-743
    makeRbirefrenceFieldRequired() {
        const fieldIndex = this.fields.findIndex(field => field.APIName === RBI_Reference_Number);
        if (fieldIndex === -1) {
            this.fields.push({
                'APIName': RBI_Reference_Number,
                'Required': true,
                'Disabled': false
            });
        } else {
            this.fields[fieldIndex].Required = true;
            this.fields[fieldIndex].Disabled = false;
        }
	}
    // till here added by Sadanand LCPS-743
    //LCPS-1103 Start
    handleSourceFieldVisibility(sourceValue) {
        const source = (sourceValue || '').trim().toLowerCase();

        const escalationSources = [
            'rbi',
            'daksh',
            'nch',
            'cpgrams',
            'frc rbi',
            'ceo desk',
            'senior management'
        ];

        const hfclDateSources = [
            'rbi',
            'daksh',
            'nch',
            'cpgrams',
            'frc rbi'
        ];

        this.showEscalationType =
            escalationSources.includes(source);

        this.showAssignToHFCLDate =
            hfclDateSources.includes(source);

        // Clear the date when the selected source is not eligible.
        if (!this.showAssignToHFCLDate) {
            this.assignToHFCLDate = null;

            if (this.rec) {
                this.rec.CRM_Assign_to_HFCL_Date__c = null;
            }
        }
    }

    handleAssignToHFCLDateChange(event) {
    const selectedDate = event.target.value;

    if (selectedDate && selectedDate > this.todayDate) {
        event.target.setCustomValidity(
            'Assign to HFCL Date cannot be a future date.'
        );
        event.target.reportValidity();

        this.assignToHFCLDate = null;
        this.rec.CRM_Assign_to_HFCL_Date__c = null;
        return;
    }

    event.target.setCustomValidity('');
    event.target.reportValidity();

    this.assignToHFCLDate = selectedDate || null;
    this.rec.CRM_Assign_to_HFCL_Date__c =
        this.assignToHFCLDate;
}
//LCPS-1103 End
}
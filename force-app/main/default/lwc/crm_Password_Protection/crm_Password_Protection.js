import { LightningElement, track } from 'lwc';
import myImage from '@salesforce/resourceUrl/crm_password_protection_logo';
import getRecordType from '@salesforce/apex/CRM_PasswordProtection.getRecordType';
import getDownloadUrl from '@salesforce/apex/CRM_PasswordProtection.getDownloadUrl';
import LABEL_RETAIL from '@salesforce/label/c.CRM_Retail_Password_Note';
import LABEL_CORPORATE from '@salesforce/label/c.CRM_Corporate_Password_Note';
import LABEL_CORPORATE_REC from '@salesforce/label/c.CRM_Corporate_RecType_Name';
import LABEL_RETAIL_REC from '@salesforce/label/c.CRM_Retail_User_Type';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import LABEL_DOWNLOAD_SUCCESS from '@salesforce/label/c.CRM_Download_Success';
import LABEL_DOWNLOAD_FAILED from '@salesforce/label/c.CRM_Download_Failed';
import evaluateCaseAccess from '@salesforce/apex/CRM_PasswordProtection.evaluateCaseAccess';
import LABEL_CRM_Doc_Upload_Success from '@salesforce/label/c.CRM_Doc_Upload_Success';
import LABEL_CRM_Failed_Doc_Upload from '@salesforce/label/c.CRM_Failed_Doc_Upload';
import LABEL_CRM_Went_Wrong_Uploading from '@salesforce/label/c.CRM_Went_Wrong_Uploading';
import LABEL_CRM_Doc_Size_Exceed_Error from '@salesforce/label/c.CRM_Doc_Size_Exceed_Error';
import CRM_error_Label from '@salesforce/label/c.CRM_error_Label';
import CRM_success_Label from '@salesforce/label/c.CRM_success_Label';
import uploadFileChunk from '@salesforce/apex/CRM_PasswordProtection.uploadFileChunk';
import finalizeDocuments from '@salesforce/apex/CRM_PasswordProtection.finalizeDocuments';
import initiateCaseForCustomer from '@salesforce/apex/CRM_PasswordProtection.initiateCaseForCustomer';
import getLoanData from '@salesforce/apex/CRM_PasswordProtection.getLoanData';
import CRM_ADDRESS_PROOF_NOTE from '@salesforce/label/c.CRM_ADDRESS_PROOF_NOTE';
import CRM_SELF_DECLARATION_REKYC from '@salesforce/label/c.CRM_SELF_DECLARATION_REKYC';
import saveBankDetails from '@salesforce/apex/CRM_PasswordProtection.saveBankDetails';//added by pavan LCPS-979
import areBankDetailsSubmitted from '@salesforce/apex/CRM_PasswordProtection.isBankDetailsVerified'; //added by Keerthana LCPS-979
import CRM_Congratulations from '@salesforce/label/c.CRM_Congratulations'; //added by Keerthana LCPS-979
import CRM_DetailsAlreadySubmitted from '@salesforce/label/c.CRM_DetailsAlreadySubmitted'; //added by Keerthana LCPS-979
import CRM_Bank_Details_Submitted_Message from '@salesforce/label/c.CRM_Bank_Details_Submitted_Message'; //added by Keerthana LCPS-979
import CRM_Bank_Success_Message from '@salesforce/label/c.CRM_Bank_Success_Message'; //added by Keerthana LCPS-979
import CRM_bankAccountError from '@salesforce/label/c.CRM_bankAccountError'; //added by Keerthana LCPS-979
import CRM_BankIFSCError from '@salesforce/label/c.CRM_BankIFSCError'; //added by Keerthana LCPS-979
import Processing_Of_Refund from '@salesforce/label/c.CRM_Processing_Of_Refund'; //LCPS-979
import verifyOTP from '@salesforce/apex/CRM_Email_Verification.verifyOTP';//LCPS-997 OTP for Rekyc
import CRM_OTP_Sent_Message from '@salesforce/label/c.CRM_OTP_Sent_Message';//LCPS-997 OTP for Rekyc
import CRM_OTP_Success_Message from '@salesforce/label/c.CRM_OTP_Success_Message';//LCPS-997 OTP for Rekyc
import CRM_OTP_Failed_Message from '@salesforce/label/c.CRM_OTP_Failed_Message';//LCPS-997 OTP for Rekyc
import CRM_Otp_Is_Sent from '@salesforce/label/c.CRM_Otp_Is_Sent';//LCPS-997 OTP for Rekyc
import CRM_Otp_Is_NOT_Sent from '@salesforce/label/c.CRM_Otp_Is_NOT_Sent';//LCPS-997 OTP for Rekyc
import CRM_Match from '@salesforce/label/c.CRM_Match';//LCPS-997 OTP for Rekyc
import CRM_NotMatch from '@salesforce/label/c.CRM_NotMatch';//LCPS-997 OTP for Rekyc
import CRM_Enter_OTP_Header from '@salesforce/label/c.CRM_Enter_OTP_Header';//LCPS-997 OTP for Rekyc
import CRM_Please_Enter_Valid_OTP from '@salesforce/label/c.CRM_Please_Enter_Valid_OTP';//LCPS-997 OTP for Rekyc
import CRM_Verify_OTP_Button from '@salesforce/label/c.CRM_Verify_OTP_Button';//LCPS-997 OTP for Rekyc
import CRM_Regenerate_OTP from '@salesforce/label/c.CRM_Regenerate_OTP';//LCPS-997 OTP for Rekyc
import CRM_Enter_the_OTP from '@salesforce/label/c.CRM_Enter_the_OTP';//LCPS-997 OTP for Rekyc
import CRM_Try_again_in from '@salesforce/label/c.CRM_Try_again_in';//LCPS-997 OTP for Rekyc
import CRM_seconds_LWC_Label from '@salesforce/label/c.CRM_seconds_LWC_Label';//LCPS-997 OTP for Rekyc
import CRM_Re_KYC_OTP_Expired_Error from '@salesforce/label/c.CRM_Re_KYC_OTP_Expired_Error';//LCPS-997 OTP for Rekyc
import CRM_Re_Kyc_Regenerate_Attempts_Error from '@salesforce/label/c.CRM_Re_Kyc_Regenerate_Attempts_Error';//LCPS-997 OTP for Rekyc
import CRM_OTP_Limit_EXceeded_Error_Message from '@salesforce/label/c.CRM_OTP_Limit_EXceeded_Error_Message';//LCPS-997 OTP for Rekyc
import CRM_OTP_Exceeded_Error_Title from '@salesforce/label/c.CRM_OTP_Exceeded_Error_Title';//LCPS-997 OTP for Rekyc
import CRM_Vehicle_Number_Required from '@salesforce/label/c.CRM_Vehicle_Number_Required'; //LCPS- 1001 For NOC
import CRM_NO_Special_Character from '@salesforce/label/c.CRM_NO_Special_Character'; //LCPS- 1001 For NOC
import CRM_CHASSIS_REQUIRED from '@salesforce/label/c.CRM_CHASSIS_REQUIRED'; //LCPS- 1001 For NOC
import CRM_Chassis_Length_Error from '@salesforce/label/c.CRM_Chassis_Length_Error'; //LCPS- 1001 For NOC
import CRM_ENGINE_NUM_REQUIRED from '@salesforce/label/c.CRM_ENGINE_NUM_REQUIRED'; //LCPS- 1001 For NOC
import CRM_Engine_Length_Error from '@salesforce/label/c.CRM_Engine_Length_Error'; //LCPS- 1001 For NOC
import regenerateOTP from '@salesforce/apex/CRM_Email_Verification.regenerateOTP';//LCPS-997 OTP for Rekyc
import finalizeNocDocuments from '@salesforce/apex/CRM_PasswordProtection.finalizeNocDocuments';   // LCPS - 1001 Rohit
import CRM_NOC_Header from '@salesforce/label/c.CRM_NOC_Header';
import CRM_Uploading_Alt_Text from '@salesforce/label/c.CRM_Uploading_Alt_Text';
import CRM_Vehicle_Reg_Label from '@salesforce/label/c.CRM_Vehicle_Reg_Label';
import CRM_Vehicle_Reg_Placeholder from '@salesforce/label/c.CRM_Vehicle_Reg_Placeholder';
import CRM_Chassis_Label from '@salesforce/label/c.CRM_Chassis_Label';
import CRM_Chassis_Placeholder from '@salesforce/label/c.CRM_Chassis_Placeholder';
import CRM_Engine_Label from '@salesforce/label/c.CRM_Engine_Label';
import CRM_Engine_Placeholder from '@salesforce/label/c.CRM_Engine_Placeholder';
import CRM_RC_Copy_Label from '@salesforce/label/c.CRM_RC_Copy_Label';
import CRM_Submit_NOC_Button from '@salesforce/label/c.CRM_Submit_NOC_Button';
import CRM_Upload_Title from '@salesforce/label/c.CRM_Upload_Title';
import CRM_Success_Title from '@salesforce/label/c.CRM_Success_Title';
import CRM_Delete_Title from '@salesforce/label/c.CRM_Delete_Title';
import CRM_RC_Copy_Required_Error from '@salesforce/label/c.CRM_RC_Copy_Required_Error';
import CRM_NOC_All_Fields_Required_Error from '@salesforce/label/c.CRM_NOC_All_Fields_Required_Error';
import CRM_NOC_Submit_Success_Message from '@salesforce/label/c.CRM_NOC_Submit_Success_Message';
import delete_ContentNote from '@salesforce/apex/CRM_PasswordProtection.delete_ContentNote'; 





export default class Crm_Password_Protection extends LightningElement {
showPassword = false;//added by pavan LCPS-1022
showUnregister = false;//added by pavan LCPS-1022

@track imageUrl;
@track recordId;
HeroFinCorpImange1 = myImage;
isRetail = false;
isCorporate = false;
domLoad = false;
errorLabel = CRM_error_Label;
successLabel = CRM_success_Label;
filesMBerror = LABEL_CRM_Doc_Size_Exceed_Error;
isPassWordProtection = false;
@track showUploadSection = false;
@track isUploading = false;
//@track allUploaded = true;
@track showCongratulation = false;
@track IslinkExpired = false;
@track docAlreadySubmitted = false;

@track isUploadDocument = true; //CIC Document Success Icon
@track isFileUploadedSuccess = false; //CIC Document Success Icon
@track isFileUploadedDelete = false; //CIC Document Success Icon
@track isPlaceholder = true; //CIC Document Placeholder
@track isUploadLoading = false; //CIC Doc Uploading

@track progressMessage = '';
@track overallProgress = '';
@track progressValue = 0;
uploadedCvIds = [];
@track phoneNumber = '';
@track phoneError = '';
//Optional email captured alongside the phone number on the CIBIL upload form.
@track emailAddress = '';
@track emailError = '';
//Document types the agent requested, from evaluateCaseAccess. Empty means not specified.
@track requestedDocTypes = [];

//MAX_CHUNK_SIZE = 750 * 1024; // 750 KB


documentWrappers = {
    tuCir: { isUploaded: false, fileName: '', fileSizeError: '' },
    experionCir: { isUploaded: false, fileName: '', fileSizeError: '' },
    equifaxCir: { isUploaded: false, fileName: '', fileSizeError: '' },
    criffCir: { isUploaded: false, fileName: '', fileSizeError: '' },
    aadharFront: { isUploaded: false, fileName: '', fileSizeError: '' },
    aadharBack: { isUploaded: false, fileName: '', fileSizeError: '' },
    panCard: { isUploaded: false, fileName: '', fileSizeError: '' },
    bankStatement: { isUploaded: false, fileName: '', fileSizeError: '' },
    rcCopyFront: { isUploaded: false, fileName: '', fileSizeError: '', file: null },
    //rcCopyBack: { isUploaded: false, fileName: '', fileSizeError: '', file: null }  // LCPS - 1001 Rohit
    rcCopyFront: { isUploaded: false, fileName: '', fileSizeError: '', file: null },
    rcCopyBack: { isUploaded: false, fileName: '', fileSizeError: '', file: null }
};

maxFileSize = 4.1 * 1024 * 1024; // allow ~6 MB raw size

error;

isRekycChange = false;
isRekycNotChange = false;
accId;
changeType;
isSuccess = false;
uploadedFiles;
isPageLoading = true;
IsRekyclinkExpired = false;
@track loanId;
@track addressData;
@track isRekycType=false;
IsRekycCasePresent = false;
declarationChecked = false;
disableConfirm = true;
ADDRESS_PROOF_NOTE = CRM_ADDRESS_PROOF_NOTE;
SELF_DECLARTION_REKYC = CRM_SELF_DECLARATION_REKYC;
//Stared LCPS-979 By pavan
@track showBankSection = false;
@track bankSuccessMessage = '';
@track bankErrorMessage = '';
@track sendSuccess;
@track sendError;
@track detailsAlreadySubmitted = false;
@track bankAccountNumber = '';
@track bankAccountError = '';
@track ifscCode = '';
@track ifscError = '';
@track subQueryDesc;
isLoading = false;
//LCPS-997 OTP for Rekyc start
@track isReKycShowOtpSection = false;
@track isReKycOtpverified = false;
@track showReKycOtpLimitError = false;
@track showSpinner = false;
@track otpValue = ''; 
@track isRegenerateButtonDisabled = false; 
@track showTimer = false; 
@track timerValue = 30;
@track otpGeneratedTime = '';
@track otpAttemptCount = 0;
@track showNocSection = false;      // LCPS-1001 Rohit
@track vehicleRegNo = '';// LCPS-1001 Rohit
@track chassisNo = '';// LCPS-1001 Rohit
@track engineNo = '';// LCPS-1001 Rohit

@track vehicleRegError = '';
@track chassisError = '';
@track engineError = '';

otpVerifiedDuration = 300;
maximumregenerateOtpAttempts = 4;
label = {
        retailNote: LABEL_RETAIL,
        corporateNote: LABEL_CORPORATE,
        CRM_Enter_OTP_Header,
        CRM_Please_Enter_Valid_OTP,
        CRM_Verify_OTP_Button,
        CRM_Regenerate_OTP,
        CRM_Enter_the_OTP,
        CRM_Try_again_in,
        CRM_seconds_LWC_Label,
        CRM_Congratulations,
        CRM_DetailsAlreadySubmitted,
        CRM_BankIFSCError,
        CRM_bankAccountError,
        CRM_Bank_Success_Message,
        CRM_success_Label,
        CRM_OTP_Exceeded_Error_Title,
        CRM_OTP_Limit_EXceeded_Error_Message,
        CRM_Vehicle_Number_Required,
        CRM_NO_Special_Character,
        CRM_CHASSIS_REQUIRED,
        CRM_Chassis_Length_Error,
        CRM_ENGINE_NUM_REQUIRED,
        CRM_Engine_Length_Error,
        CRM_NOC_Header,
        CRM_Uploading_Alt_Text,
        CRM_Vehicle_Reg_Label,
        CRM_Vehicle_Reg_Placeholder,
        CRM_Chassis_Label,
        CRM_Chassis_Placeholder,
        CRM_Engine_Label,
        CRM_Engine_Placeholder,
        CRM_RC_Copy_Label,
        CRM_Submit_NOC_Button,
        CRM_Upload_Title,
        CRM_Success_Title,
        CRM_Delete_Title,
        CRM_RC_Copy_Required_Error,
        CRM_NOC_All_Fields_Required_Error,
        CRM_NOC_Submit_Success_Message,
    };
//LCPS-997 OTP for Rekyc END

    handleBankAccountChange(event) {
        let value = event.target.value.replace(/\D/g, ''); // only numbers
        this.bankAccountNumber = value;

        if (value.length < 6 || value.length > 20) {
            this.bankAccountError = this.label.CRM_bankAccountError;
        } else {
            this.bankAccountError = "";
        }
    }
    handleIfscChange(event) {
        let value = event.target.value.toUpperCase();
        this.ifscCode = value;

        const ifscPattern = /^[A-Z]{4}0[A-Z0-9]{6}$/;

        if (!ifscPattern.test(value)) {
            this.ifscError = this.label.CRM_BankIFSCError;
        } else {
            this.ifscError = "";
        }
    }
    get showBankDetails() {    
        // showBankSection comes from Apex evaluateCaseAccess. Only show bank UI when true,
        // and when subQueryDesc actually equals the expected label.
    return this.showBankSection === true && this.subQueryDesc === Processing_Of_Refund && !this.IslinkExpired && !this.docAlreadySubmitted;
    }
    //ended LCPS-979 By pavan

    // requestedDocTypes comes from Apex evaluateCaseAccess and holds only the document types the
    // agent asked for. When it is empty the request predates this feature, or came from another
    // journey, so every section is shown and required just as it was before.
    get hasDocTypeFilter() {
        return Array.isArray(this.requestedDocTypes) && this.requestedDocTypes.length > 0;
    }
    get showCirSection() {
        return !this.hasDocTypeFilter || this.requestedDocTypes.includes('bureauReport');
    }
    get showAadhaarSection() {
        return !this.hasDocTypeFilter || this.requestedDocTypes.includes('kycDocument');
    }
    get showPanSection() {
        return !this.hasDocTypeFilter || this.requestedDocTypes.includes('panCard');
    }
    get showBankStatementSection() {
        return !this.hasDocTypeFilter || this.requestedDocTypes.includes('bankStatement');
    }
    // Section A can now be hidden, so the accordion has to open on whichever section is first.
    get activeAccordionSection() {
        if (this.showCirSection) { return 'A'; }
        if (this.showAadhaarSection) { return 'B'; }
        if (this.showPanSection) { return 'C'; }
        return 'D';
    }

connectedCallback() {
    const urlParams = new URLSearchParams(window.location.search);
    this.recordId = urlParams.get('recordId');
    this.docAlreadySubmitted = urlParams.get('docSubmitted');
    console.log('docAlreadySubmitted 297: ' + this.docAlreadySubmitted);
    //added by pavan LCPs-1022
    if (urlParams.has('docSubmitted')) {
        const currentUrl = new URL(window.location.href);
        currentUrl.searchParams.delete('docSubmitted');
        window.history.replaceState(
            {},
            document.title,
            currentUrl.pathname + currentUrl.search
        );
    }

     let page = urlParams.get('page') || sessionStorage.getItem('myPageBackUp');
    
 
        if (page === 'unregister') {
            this.showUnregister = true;
            this.showPassword = false; 
            sessionStorage.setItem('myPageBackUp', 'unregister'); 
            const currentUrl = new URL(window.location.href);
            currentUrl.searchParams.delete('page');
            window.history.replaceState({}, document.title, currentUrl.pathname + currentUrl.search);
            
        } else {
            this.showPassword = true;
            this.showUnregister = false;
            sessionStorage.removeItem('myPageBackUp');
        }
         //ended by pavan LCPs-1022

    if (this.recordId) {
        sessionStorage.setItem('myValueBackUp', this.recordId);
    }
    else{
        this.recordId = sessionStorage.getItem('myValueBackUp');
    }


    if (this.recordId && this.recordId != null) {  
        console.log('Record Id in Password Protection 1: ' + this.recordId);
        this.checkQueryDescriptions(this.recordId);
        const currentUrl = new URL(window.location.href);
        currentUrl.searchParams.delete('recordId');
        window.history.replaceState({}, document.title, currentUrl.pathname + currentUrl.search);
    }


    if (this.recordId) {
        this.checkRecordTypeId(this.recordId);
        setTimeout(() => {
            this.domLoad = true;
        }, 1000)
    }

    //Added by Somprakash for initiating rekyc case for customer Start
    this.loanId = urlParams.get('loanId');
    if(this.loanId){
        sessionStorage.setItem('myLoanValueBackUp', this.loanId);
    }else{
        this.loanId = sessionStorage.getItem('myLoanValueBackUp');
    }

    if(this.loanId){
        this.fetchAddress(this.loanId);
        const currentUrl = new URL(window.location.href);
        currentUrl.searchParams.delete('loanId');
        window.history.replaceState({}, document.title, currentUrl.pathname + currentUrl.search);
    }

    this.isPageLoading = false;
    //this.checkBankDetailsStatus(); //LCPS-979 Added by Keerthana
    this.checkQueryDescriptions(this.recordId);
    //Added by Somprakash for initiating rekyc case for customer End

    }

handleCancel() {
 
  window.history.back();  // LCPS - 1001 Rohit
}

//LCPS-979 Added by Keerthana
async checkBankDetailsStatus() {
    if (this.IslinkExpired) {
        return;
    }
    try {
        const isSubmitted = await areBankDetailsSubmitted({
            recordId: this.recordId
        });

        if (isSubmitted) {
            this.detailsAlreadySubmitted = true;
            this.showBankSection = false; 
        }
    } catch (error) {
        console.error(error);
    }
}
//LCPS-979 Ended by Keerthana

renderedCallback() {
    if (this.isRetail && this.template.querySelector('.retail-note-container')) {
        this.template.querySelector('.retail-note-container').innerHTML = this.label.retailNote;
    }
    if (this.isCorporate && this.template.querySelector('.corporate-note-container')) {
        this.template.querySelector('.corporate-note-container').innerHTML = this.label.corporateNote;
    }

    const style = document.createElement('style');
    style.innerText = `
    .CICAccordion .slds-accordion__list-item {
        border-top:0;
        margin-bottom:5px;
    }
    .CICAccordion .slds-accordion__list-item .slds-accordion__section  {
        border: 1px solid #E3E5E9;
        border-radius: 8px;
    }
    .CICAccordion .slds-accordion__list-item .slds-accordion__section .slds-accordion__summary-heading .slds-accordion__summary-action .slds-icon-text-default {
        position: absolute;
        right: 2px;
        top: 14px;
    }
    .CICAccordion .slds-accordion__list-item .slds-accordion__section .slds-accordion__summary-heading .slds-accordion__summary-action .slds-accordion__summary-content {
        font-size: 14px;
    }
    .callToAction .slds-button[disabled] {
        background-color: #D1D9D7;
        color: #ffffff;
        cursor: pointer;
    }
    .loadingSpinner .slds-spinner:before, .loadingSpinner .slds-spinner:after, .loadingSpinner .slds-spinner__dot-a:before, .loadingSpinner .slds-spinner__dot-b:before, .loadingSpinner .slds-spinner__dot-a:after, .loadingSpinner .slds-spinner__dot-b:after {
        background: #174036;
    }
    .loadingSpinnerLong .slds-spinner:before, .loadingSpinnerLong .slds-spinner:after, .loadingSpinnerLong .slds-spinner__dot-a:before, .loadingSpinnerLong .slds-spinner__dot-b:before, .loadingSpinnerLong .slds-spinner__dot-a:after, .loadingSpinnerLong .slds-spinner__dot-b:after {
        background: #174036;
    }
    .formInput .slds-input {
        height: 45px;
        line-height: max(43px, calc(1.2em - 2px));
    }
    .callToAction .slds-button:disabled {
        background-color: #D1D9D7;
        color: #FFFFFF;
    }
    .callToAction.bankDetails .slds-button {
        width: 125px;
        text-align: center;
        display:block;
        height:45px;
    }
    .form_checkbox .slds-checkbox_faux,.form_checkbox .slds-checkbox_faux:focus {
        box-shadow: none;
    }
    .form_checkbox .slds-checkbox_faux::after {
        border-left: 2px solid #174036 !important;
        border-bottom: 2px solid #174036 !important;
    }
`;
    try {
        this.template.querySelector('.wrapper').appendChild(style);
    } catch (error) {
        console.log(error)
    }
}

checkQueryDescriptions(id) {
    evaluateCaseAccess({ recordId: id })
        .then(result => {
            console.log('result from evaluateCaseAccess:', result);
            this.domLoad = true;
            this.isPassWordProtection = result.isPassWordProtection;
            this.IslinkExpired = result.IslinkExpired;
            this.showUploadSection = result.showUploadSection;
            
            // console.log('docAlreadySubmitted 463: ' + this.docAlreadySubmitted);
            // if(this.docAlreadySubmitted){
            //     console.log('--Line 463--');
            //     this.isPassWordProtection = false;
            // }else{
            //     this.docAlreadySubmitted = result.docAlreadySubmitted;
            // }

            this.subQueryDesc = result.subQueryDesc || null;//LCPS-979 by pavan
            this.showBankSection = result.showBankSection === true || result.showBankSection === 'true'; // safe parse LCPS-979 by pavan
           this.showNocSection = result.showNocSection === true || result.showNocSection === 'true'; // LCPS - 1001 Rohit
           console.log('showNOCSection: '+this.showNocSection);
           if(!this.showNocSection && this.docAlreadySubmitted && !this.IslinkExpired){
                console.log('--Line 463--');
                this.isPassWordProtection = false;
            }else{
                this.docAlreadySubmitted = result.docAlreadySubmitted;
            }
            // Which document types the agent requested. Absent means not specified, in which case
            // every upload section is shown, exactly as before this was introduced.
            this.requestedDocTypes = result.requestedDocTypes || [];
            if (!this.IslinkExpired) {
                if (this.changeType === 'change') {
                    this.isRekycChange = true;
                    this.isRekycType = false;
                }
            }
            if (this.IslinkExpired) {
                this.detailsAlreadySubmitted = false;
                this.sendError = false;
                this.sendSuccess = false;
                return;
            }
            if(this.showBankSection){
            this.checkBankDetailsStatus();
            }
            
        })
        .catch(error => {
            console.error('Error evaluating access:', error);
            this.domLoad = true;
        });
}
    validateNoSpecialChars(inputEl, rawValue, regex, requiredMsg, invalidMsg) {
    const cleanedValue = (rawValue || '').trim().toUpperCase();

    if (!cleanedValue) {
        inputEl.setCustomValidity(requiredMsg);
    } else if (!regex.test(cleanedValue)) {
        inputEl.setCustomValidity(invalidMsg);
    } else {
        inputEl.setCustomValidity('');
    }

    inputEl.reportValidity();
    return cleanedValue; 
}

    handleVehicleRegChange(e) {
        const input = e.target;

        // Only A-Z and 0-9, max 12
        const regex = /^[A-Z0-9]{1,12}$/;

        this.vehicleRegNo = this.validateNoSpecialChars(
            input,
            input.value,
            regex,
            CRM_Vehicle_Number_Required,
            CRM_NO_Special_Character
        );
    }

    handleChassisNoChange(e) {
        const input = e.target;

        // Exactly 17, VIN-style (no I, O, Q)
        const regex = /^[A-HJ-NPR-Z0-9]{10,17}$/;

        this.chassisNo = this.validateNoSpecialChars(
            input,
            input.value,
            regex,
            CRM_CHASSIS_REQUIRED,
            CRM_Chassis_Length_Error
        );
    }

    handleEngineNoChange(e) {
        const input = e.target;

        // 5 to 20, A-Z + 0-9 only
        const regex = /^[A-Z0-9]{5,20}$/;

        this.engineNo = this.validateNoSpecialChars(
            input,
            input.value,
            regex,
            CRM_ENGINE_NUM_REQUIRED,
            CRM_Engine_Length_Error
        );
    }

// LCPS - 1001 Ends 

checkRecordTypeId(id) {
    getRecordType({ caseId: id })
        .then(recordType => {
            if (recordType === LABEL_RETAIL_REC) {
                this.isRetail = true;
            } else if (recordType === LABEL_CORPORATE_REC) {
                this.isCorporate = true;
            } else {
                this.error = 'Unsupported record type';
            }
        })
        .catch(error => {
            console.error(error);
            this.error = 'Error fetching record type';
        });
}
handleDownload() {
    getDownloadUrl({ caseId: this.recordId })
        .then(result => {
            this.imageUrl = result;
            if (this.imageUrl) {
                window.open(this.imageUrl, '_blank');
                this.showToast('', LABEL_DOWNLOAD_SUCCESS, 'success');
            } else {
                this.showToast('Error', LABEL_DOWNLOAD_FAILED, 'error');
            }
        })
        .catch(error => {
            console.error(error);
            this.error = 'Download failed';
        });
}
handleFileChange(event) {
    const docType = event.target.dataset.docType;
    const file = event.target.files[0];
    this.isPlaceholder = true;

    if (!file) return;

    const updatedDoc = { ...this.documentWrappers[docType] };
    // Reset error before checking
    updatedDoc.fileSizeError = '';

    if (file.size > this.maxFileSize) {
        updatedDoc.fileSizeError = this.filesMBerror;;
        updatedDoc.isUploaded = false;
        updatedDoc.fileName = ''; // clear file name
        updatedDoc.file = null; // clear file reference
        this.isPlaceholder = true;

        //reset the input so user can re-select
        const inputEl = this.template.querySelector(`input[data-doc-type="${docType}"]`);
        if (inputEl) inputEl.value = ''

    } else {
        updatedDoc.isUploaded = true;
        updatedDoc.fileName = file.name;
        updatedDoc.file = file; // store file for upload
        this.isPlaceholder = false;
    }

    this.documentWrappers = { ...this.documentWrappers,
        [docType]: updatedDoc
    };
}

handleFileDelete(event) {
    const docType = event.target.dataset.docType;
    this.documentWrappers = { ...this.documentWrappers,
        [docType]: { isUploaded: false, fileName: '', fileSizeError: '', file: null }
    };

    const inputEl = this.template.querySelector(`input[data-doc-type="${docType}"]`);
    if (inputEl) inputEl.value = '';
    this.isPlaceholder = true;
}

handlePhoneChange(event) {
    const value = event.target.value.replace(/\D/g, ''); // remove non-numeric
    this.phoneNumber = value;

    if (!/^[6-9]\d{9}$/.test(value)) {
        this.phoneError = 'Phone number must be 10 digits and start with 6, 7, 8, or 9';
    } else {
        this.phoneError = '';
    }
}

handleEmailChange(event) {
    const value = (event.target.value || '').trim();
    this.emailAddress = value;

    // Optional field: blank is valid. Only a filled-in value has to look like an email.
    if (value === '') {
        this.emailError = '';
    } else if (!/^[^\s@]+@[^\s@]+\.[^\s@]{2,}$/.test(value)) {
        this.emailError = 'Please enter a valid email address';
    } else {
        this.emailError = '';
    }
}

allowOnlyNumbers(event) {
    const charCode = event.which ? event.which : event.keyCode;
    if (charCode < 48 || charCode > 57) {
        event.preventDefault(); // block non-numeric keys
    }
}

get isSubmitDisabled() {
    // if (this.showNocSection) {
    //     // const rcValid =
    //     //     this.documentWrappers?.rcCopy?.isUploaded &&
    //     //     !this.documentWrappers?.rcCopy?.fileSizeError;
    //     const rcFrontValid =
    // this.documentWrappers?.rcCopyFront?.isUploaded &&
    // !this.documentWrappers?.rcCopyFront?.fileSizeError;

    // const rcBackValid =
    // this.documentWrappers?.rcCopyBack?.isUploaded &&
    // !this.documentWrappers?.rcCopyBack?.fileSizeError;

    //     const vehicleValid = /^[A-Z0-9]{1,12}$/.test((this.vehicleRegNo || '').trim().toUpperCase());
    //     const chassisValid = /^[A-HJ-NPR-Z0-9]{17}$/.test((this.chassisNo || '').trim().toUpperCase());
    //     const engineValid  = /^[A-Z0-9]{5,20}$/.test((this.engineNo || '').trim().toUpperCase());

    //    // return !(rcValid && vehicleValid && chassisValid && engineValid);
    //    return !(rcFrontValid && rcBackValid && vehicleValid && chassisValid && engineValid);
    // }
    if (this.showNocSection) {
        const rcFrontValid =
            this.documentWrappers?.rcCopyFront?.isUploaded &&
            !this.documentWrappers?.rcCopyFront?.fileSizeError;

        const rcBackValid =
            this.documentWrappers?.rcCopyBack?.isUploaded &&
            !this.documentWrappers?.rcCopyBack?.fileSizeError;

        const vehicleValid = /^[A-Z0-9]{1,12}$/.test((this.vehicleRegNo || '').trim().toUpperCase());
        const chassisValid = /^[A-HJ-NPR-Z0-9]{10,17}$/.test((this.chassisNo || '').trim().toUpperCase());
        const engineValid  = /^[A-Z0-9]{5,20}$/.test((this.engineNo || '').trim().toUpperCase());

        return !(rcFrontValid && rcBackValid && vehicleValid && chassisValid && engineValid);
    }
    // Started By pavan LCPS-979
    if (this.showBankDetails) {
        const bankValid =
            this.bankAccountNumber &&
            this.bankAccountNumber.length >= 6 &&
            this.bankAccountError === '';

        const ifscValid =
            this.ifscCode &&
            this.ifscCode.length === 11 &&
            this.ifscError === '';

        return !(bankValid && ifscValid);
    }
    // ended By pavan LCPS-979

    //Only require what is actually being shown, so a customer asked for one document is not
    //blocked by the four they were never asked for.
    const requiredDocs = [];
    if (this.showCirSection) { requiredDocs.push('tuCir'); }
    if (this.showAadhaarSection) { requiredDocs.push('aadharFront', 'aadharBack'); }
    if (this.showPanSection) { requiredDocs.push('panCard'); }
    if (this.showBankStatementSection) { requiredDocs.push('bankStatement'); }

        const docsValid = requiredDocs.every(docKey =>
        this.documentWrappers[docKey].isUploaded && !this.documentWrappers[docKey].fileSizeError
    );
    const phoneValid = /^[6-9]\d{9}$/.test(this.phoneNumber);
    //Email is optional, so it only blocks Submit when something was typed and it is not valid.
    const emailValid = this.emailAddress === '' || this.emailError === '';
    return !(docsValid && phoneValid && emailValid);
    // ended By pavan LCPS-979
}

async handleSubmitDocuments() {
    if (this.showNocSection) { // LCPS-1001 Rohit

//    if (!this.documentWrappers?.rcCopy?.isUploaded || !this.documentWrappers?.rcCopy?.file) {
//     this.showToast(this.errorLabel, this.label.CRM_RC_Copy_Required_Error, 'error');
//     return;
//     }
if (
    !this.documentWrappers?.rcCopyFront?.isUploaded ||
    !this.documentWrappers?.rcCopyFront?.file ||
    !this.documentWrappers?.rcCopyBack?.isUploaded ||
    !this.documentWrappers?.rcCopyBack?.file
) {
    this.showToast(this.errorLabel,this.label.CRM_RC_Copy_Required_Error,  'error');
    return;
}
    if (!this.vehicleRegNo || !this.chassisNo || !this.engineNo) {
    this.showToast(this.errorLabel, this.label.CRM_NOC_All_Fields_Required_Error, 'error');
    return;
    }

        const nocDetails = {
    vehicleRegNo: this.vehicleRegNo,
    chassisNo: this.chassisNo,
    engineNo: this.engineNo
    };


    this.isUploading = true;
    this.uploadedCvIds = [];

    try {
        // const rcFile = this.documentWrappers.rcCopy.file;

        // const cvId = await this.uploadFileInChunks(rcFile, this.recordId, 1, 1);
        // if (cvId) this.uploadedCvIds.push(cvId);


        const nocFiles = [
        this.documentWrappers.rcCopyFront.file,
        this.documentWrappers.rcCopyBack.file
        ];

        for (let i = 0; i < nocFiles.length; i++) {
            const file = nocFiles[i];

            const cvId = await this.uploadFileInChunks(
                file,
                this.recordId,
                i + 1,
                nocFiles.length
            );

            if (cvId) {
                this.uploadedCvIds.push(cvId);
            }
    }

        const result = await finalizeNocDocuments({
            recordId: this.recordId,
            cvIds: this.uploadedCvIds,
            nocDetails: nocDetails
        });

        if (String(result).toLowerCase() === this.successLabel) {
        this.showNocSection = false;
        this.showCongratulation = true;
        this.showToast(this.successLabel, this.label.CRM_NOC_Submit_Success_Message, 'success');
    } else {
        this.showToast(this.errorLabel, result, 'error');
    }
    } catch (e) {
        this.showToast('Error', e.body?.message || e.message, 'error');
    } finally {
        this.isUploading = false;
    }

    return;
}
    // Processing of Refund: ONLY save bank details started by pavan LCPS-979
    if (this.showBankDetails) {
       try{
        this.isLoading = true;
            const result = await saveBankDetails({
                recordId: this.recordId,
                bankAccNumber: this.bankAccountNumber,
                ifscCode: this.ifscCode
            });
                console.log('result from bank ===',result);
                this.sendSuccess = false;
                this.sendError = false;
                this.detailsAlreadySubmitted = false;

            if (result === CRM_success_Label) {
                console.log('inside if===');
               this.showBankSection  = false;
                 this.sendSuccess = true;
                this.bankSuccessMessage = CRM_Bank_Success_Message;
                  
                   console.log('inside if===', this.bankSuccessMessage);
                
              
            } 
            else if (result === CRM_DetailsAlreadySubmitted) {
                 console.log('inside else if===');
                this.detailsAlreadySubmitted = false;
                this.sendError =true;
                this.bankErrorMessage = CRM_Bank_Details_Submitted_Message;
                
            } 
            else {
                
                this.sendError = result;
                this.detailsAlreadySubmitted = true;
            
            }
       }
       
      catch (error) {
           // this.sendError = 'Unexpected error occurred.';
            this.showToast('Error in bank details', error.body?.message || error.message, 'error');
            return;
        }this.isLoading = false;
        return;
    }
     // ----------------------------------------------

    if(this.showUploadSection){
        this.isUploading = true;
        this.uploadedCvIds = [];

        // Collect only the files that user has uploaded
        const files = Object.values(this.documentWrappers)
            .filter(doc => doc.isUploaded && doc.file)
            .map(doc => doc.file);

        if (!files.length) {
            this.showToast('Error', 'Please upload at least one document.', 'error');
            this.isUploading = false;
            return;
        }

            for (let i = 0; i < files.length; i++) {
                const file = files[i];
                this.progressMessage = `Uploading file ${i + 1} of ${files.length}: ${file.name}`;
                try {
                    const cvId = await this.uploadFileInChunks(file, this.recordId, i + 1, files.length);
                    if (cvId) {
                        this.uploadedCvIds.push(cvId);
                    }
                } catch (error) {
                    this.showToast('Upload Failed', error.body?.message || error.message, 'error');
                    this.isUploading = false;
                    return;
                }
            }
    }
    
    // Finalize once all uploaded
    try {
    const result = await finalizeDocuments({ recordId: this.recordId, cvIds: this.uploadedCvIds,phoneNumber: this.phoneNumber, emailAddress: this.emailAddress});
        if (result === 'success') {
            this.showUploadSection = false;
            this.showCongratulation = true;
            this.showToast('Success', 'All files uploaded & finalized successfully', 'success');
        }
    }
    catch (error) {
        this.showToast('Error finalizing', error.body?.message || error.message, 'error');
    } finally {
        this.isUploading = false;
    }
}

async uploadFileInChunks(file, recordId, fileIndex, totalFiles) {
    const chunkSize = 750 * 1024; // 750KB — 768000 bytes, divisible by 3
    let offset = 0;
    let chunkIndex = 0;
    let contentNoteId = null;

    try {
        while (offset < file.size) {
            const slice = file.slice(offset, offset + chunkSize);

            // Read slice as base64
            const chunkBase64 = await new Promise((resolve, reject) => {
                const reader = new FileReader();
                reader.onload = () => {
                    let b64 = reader.result.split(',')[1];
                    // ✅ Strip padding before sending — Apex will re-add at end only
                    b64 = b64.replace(/=/g, '');
                    resolve(b64);
                };
                reader.onerror = (e) => reject(e);
                reader.readAsDataURL(slice);
            });

            const isLastChunk = (offset + chunkSize) >= file.size;
            const isFirstChunk = chunkIndex === 0;

            const percent = Math.min(99, Math.round((offset + chunkSize) / file.size * 100));
            this.progressMessage = `Uploading file ${fileIndex} of ${totalFiles}: ${file.name}`;
            this.overallProgress = `File ${fileIndex}/${totalFiles}: ${percent}% uploaded`;
            this.progressValue = percent;

            const result = await uploadFileChunk({
                params: {
                    recordId: recordId,
                    fileName: file.name,
                    base64Chunk: chunkBase64,     // padding-free base64
                    isLastChunk: isLastChunk,
                    isFirstChunk: isFirstChunk,
                    contentNoteId: contentNoteId  // null on first call
                }
            });

            if (isFirstChunk && !isLastChunk) {
                // First chunk returns ContentNote Id
                contentNoteId = result;
                console.log('ContentNote created: ' + contentNoteId);
            }

            if (isLastChunk && result) {
                this.progressValue = 100;
                return result; // final ContentVersion Id
            }

            offset += chunkSize;
            chunkIndex++;
        }

        return null;

    } catch (error) {
        // ADD CLEANUP HERE — if ContentNote was created and upload failed midway
        console.log('insde catch to delete');
        if (contentNoteId) {
            console.log('insde catch to delete',contentNoteId);
            try {
                await delete_ContentNote({ contentNoteId: contentNoteId });
                console.log('ContentNote cleaned up: ' + contentNoteId);
            } catch (cleanupErr) {
                console.error('Cleanup failed:', cleanupErr);
            }
        }
        console.error('Upload error for: ' + file.name, error);
        throw error;
    } finally {
        this.progressValue = 0;
    }
}



showToast(title, message, variant) {
    const event = new ShowToastEvent({
        title: title,
        message: message,
        variant: variant
    });
    this.dispatchEvent(event);
}

handleUploadDeclaration(event) {
    this.uploadedFiles = event.detail.files;
    if (this.uploadedFiles) {
        this.isSuccess = true;
    }
}


async initiateReKycCaseForCustomer(accId, changeType) {
    try {
        this.changeType = changeType;
        const result = await initiateCaseForCustomer({ accId: accId, changeType: changeType });
        console.log('Apex result:', result);
        if (result && result.isSuccess == true && result.caseId) {
            this.recordId = result.caseId;
            if (this.recordId && this.recordId != null) {  
                this.checkQueryDescriptions(this.recordId);
                this.checkRecordTypeId(this.recordId);
                setTimeout(() => {
                    this.domLoad = true;
                }, 1000)
            }
            // else if (this.changeType === 'nochange') {
                // this.isRekycNotChange = true;
                // this.isRekycType = false;
            // }
        } else {
            // this.recordId = undefined;
            if(result && result.errorMessage == 'Link is Expired. There is already an open case for RE-KYC.'){
                this.IsRekyclinkExpired = true;
                this.isRekycType = false;
                console.log('Link is Expired. There is already an open case for RE-KYC.');
            }/*else{
                this.showToast('Error', result && result.errorMessage ? result.errorMessage : 'Failed to initiate case', 'error');
            }*/
        }
        this.isPageLoading = false;
    } catch (error) {
        console.log('Error in initiateReKycCaseForCustomer: ' + JSON.stringify(error));
        this.error = error;
        this.showToast('Error', (error && error.body && error.body.message) ? error.body.message : 'Unknown error', 'error');
    }
}

async fetchAddress(loanId) {
try {
    const result = await getLoanData({ loanId });
    console.log('address Data: ', result);
    this.addressData = result;

    if (this.addressData.isLinkExpired === 'true') {
        this.IslinkExpired = true;
    } else {
        this.isRekycType = true;
    }

    this.domLoad = true;
    console.log('Address Data:', result);
} catch (error) {
    console.error('Error fetching address:', error);
}
}

handleChangeAddress(){
    this.isPageLoading = true;
    this.initiateReKycCaseForCustomer(this.addressData.accountId, 'change');
}

handleNoChangeAddress(){
    // this.initiateReKycCaseForCustomer(this.addressData.accountId, 'nochange');
    this.isRekycNotChange = true;
    this.isRekycType = false;
}

handleDeclarationChange(event) {
    this.declarationChecked = event.target.checked;
    this.disableConfirm = !this.declarationChecked;
}

async handleConfirmDeclaration() {
    this.isSuccess = true;
    //this.initiateReKycCaseForCustomer(this.addressData.accountId, 'nochange');
    this.regenerateOTPEvent();
    this.isReKycShowOtpSection = true;//LCPS-997 OTP for Rekyc
    this.otpGeneratedTime = new Date();//LCPS-997 OTP for Rekyc
    this.isRekycNotChange = false;
    // this.dispatchEvent(new CustomEvent('declarationconfirmed', {
    //     detail: { accountId: this.accId }
    // }));
}
//LCPS-997 OTP for Rekyc start
handleInputChange(event) {
    this.otpValue = event.target.value;

}
verifyOTPEvent() {
    console.log('AccountId==>', this.addressData.accountId);
    console.log('otpValue==>', this.otpValue);
    const now = new Date();
	const diffInSeconds = (now.getTime() - this.otpGeneratedTime.getTime()) / 1000;
    console.log('diffInSeconds==>', diffInSeconds);
	if (diffInSeconds > this.otpVerifiedDuration) {
        this.showToast('Error', CRM_Re_KYC_OTP_Expired_Error, 'error');
        this.otpValue = '';
        this.otpGeneratedTime = '';
        return;
    }
    else{
        verifyOTP({ recId: this.addressData.accountId, otpValue: this.otpValue })
        .then(result => {
            console.log('result==>', result);
            if (result != null) {
                if (result == CRM_Match) { 
                    this.SuccsessMessage= CRM_OTP_Success_Message;
                    this.showCongratulation = true;
                    this.showToast('Success',CRM_OTP_Success_Message, 'success');
                    this.isReKycOtpverified = true;
                    this.isReKycShowOtpSection = false;
                    this.initiateReKycCaseForCustomer(this.addressData.accountId, 'nochange');
                } else if (result == CRM_NotMatch) {
                    this.showToast('Error', CRM_OTP_Failed_Message, 'error');
                } else {
                    this.showToast('Error', result, 'error');
                }
            }
        })
        .catch(error => {
            console.error(error);
        })
    }
    clearInterval(this.otpTimer);
}

regenerateOTPEvent() { 
    if (this.otpAttemptCount >= this.maximumregenerateOtpAttempts) {
		this.isRegenerateButtonDisabled = true;
            this.showToast('Error', CRM_Re_Kyc_Regenerate_Attempts_Error, 'error');
            this.showReKycOtpLimitError = true;
            this.isReKycShowOtpSection = false;
            return;
        }        
		this.otpAttemptCount++;
        this.isRegenerateButtonDisabled = true;
        this.showTimer = true;
        this.otpGeneratedTime = '';
        this.startCountdown(); 
    regenerateOTP({ recId: this.addressData.accountId })
      .then(result => {
        console.log('result in regenerate==>', result);
        if(result != null){
          if (result == CRM_Otp_Is_Sent){
             this.showToast('Success',CRM_OTP_Sent_Message, 'success'); 
             this.otpGeneratedTime = new Date(); 
             console.log('otpGeneratedTime in regenerate==>', this.otpGeneratedTime);
          } else if (result == CRM_Otp_Is_NOT_Sent) {
                this.showToast('Error',CRM_OTP_Not_Sent_Message, 'error');
            }
        }
        })
        .catch(error => {
            console.error(error);
        })
}

startCountdown() {
        this.timerValue = 30;
        const intervalId = setInterval(() => {
            this.timerValue--;
            if (this.timerValue <= 0) {
                clearInterval(intervalId);
                this.isRegenerateButtonDisabled = false;
                this.showTimer = false;
            }
        }, 1000);
    }

showToast(title, message, variant) {
    const event = new ShowToastEvent({
        title: title,
        message: message,
        variant: variant
    });
    this.dispatchEvent(event);
}
//LCPS-997 OTP for Rekyc END

}
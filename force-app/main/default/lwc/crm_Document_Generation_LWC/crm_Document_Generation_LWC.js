import { LightningElement, api, track, wire } from 'lwc';
import getLoanDetail from '@salesforce/apex/CRM_DocumentCtrl.getLoanDetail';
import fetchEmailPhone from '@salesforce/apex/CRM_DocumentCtrl.fetchEmailPhone';
import fetchStartDate from '@salesforce/apex/CRM_DocumentCtrl.fetchStartDate';
import fetchEndDate from '@salesforce/apex/CRM_DocumentCtrl.fetchEndDate';
import handleProductPreviewPermissions from '@salesforce/apex/CRM_DocumentCtrl.isPreview';
import createDocumentCase from '@salesforce/apex/CRM_DocumentCtrl.CreateDocumentCase';
import handleProductSendPermissions from '@salesforce/apex/CRM_DocumentCtrl.isSend';
import { CloseActionScreenEvent } from 'lightning/actions';
import { NavigationMixin } from 'lightning/navigation';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import CRM_Generate from '@salesforce/label/c.CRM_Generate';
import CRM_Closure_Letter from '@salesforce/label/c.CRM_Closure_Letter';
import CRM_Cancellation_Letter from '@salesforce/label/c.CRM_Cancellation_Letter'; //CNL
import CRM_Date_must from '@salesforce/label/c.CRM_Date_Must';
import CRM_Welcome_Letter from '@salesforce/label/c.CRM_Welcome_Letter';
import CRM_Fore_closure_Statement from '@salesforce/label/c.CRM_Fore_closure_Statement';
import CRM_Repayment_Schedule from '@salesforce/label/c.CRM_Repayment_Schedule';
import CRM_Statement_of_Account from '@salesforce/label/c.CRM_Statement_of_Account';
import CRM_Generate_a_Document from '@salesforce/label/c.CRM_Generate_a_Document';
import CRM_Mode_Of_Delivery from '@salesforce/label/c.CRM_Mode_Of_Delivery';
import CRM_Preview from '@salesforce/label/c.CRM_Preview';
import CRM_Preview_internal from '@salesforce/label/c.CRM_Preview_internal';
import CRM_Send_to_Customer from '@salesforce/label/c.CRM_Send_to_Customer';
import CRM_sendToCustomer from '@salesforce/label/c.CRM_sendToCustomer';
import CRM_Generate_Doc_Not_Selected from '@salesforce/label/c.CRM_Generate_Doc_Not_Selected';
import CRM_Constant_Error from '@salesforce/label/c.CRM_Constant_Error';
import CRM_Statement_of_Account_Required from '@salesforce/label/c.CRM_Statement_of_Account_Required';
import CRM_Select_Start_Date_Error from '@salesforce/label/c.CRM_Select_Start_Date_Error';
import CRM_Select_End_Date_Error from '@salesforce/label/c.CRM_Select_End_Date_Error';
import CRM_Date_Error from '@salesforce/label/c.CRM_Date_Error';
import CRM_Foreclosure_Statement_Required from '@salesforce/label/c.CRM_Foreclosure_Statement_Required';
import CRM_Repayment_Schedule_Required from '@salesforce/label/c.CRM_Repayment_Schedule_Required';
import CRM_Welcome_letter_Required from '@salesforce/label/c.CRM_Welcome_letter_Required';
import CRM_Closure_letter_Required from '@salesforce/label/c.CRM_Closure_letter_Required';
import CRM_Cancellation_Letter_Required from '@salesforce/label/c.CRM_Cancellation_Letter_Required'; //CNL
import CRM_StatementofAccount from '@salesforce/label/c.CRM_StatementofAccount';
import CRM_Select_Mode_of_Delivery_Error from '@salesforce/label/c.CRM_Select_Mode_of_Delivery_Error';
import CRM_Select_Email_Address_Error from '@salesforce/label/c.CRM_Select_Email_Address_Error';
import CRM_Valid_Email from '@salesforce/label/c.CRM_Valid_Email';
import CRM_Select_Phone_number from '@salesforce/label/c.CRM_Select_Phone_number';
import CRM_CASEID from '@salesforce/label/c.CRM_CASEID';
import CRM_Document_Generation_Sucess from '@salesforce/label/c.CRM_Document_Generation_Sucess';
import CRM_Toast_Message_Duration from '@salesforce/label/c.CRM_Toast_Message_Duration';
import CRM_Info_Alt from '@salesforce/label/c.CRM_Info_Alt';
import CRM_Records_created_Success from '@salesforce/label/c.CRM_Records_created_Success';
import CRM_View from '@salesforce/label/c.CRM_View';
import CRM_Standard_RecordPage from '@salesforce/label/c.CRM_Standard_RecordPage';
import CRM_Info from '@salesforce/label/c.CRM_Info';
import CRM_StartDate from '@salesforce/label/c.CRM_StartDate';
import CRM_GenerateForeClosure_Page from '@salesforce/label/c.CRM_GenerateForeClosure_Page';
import CRM_GenerateRepaymentSchedule_Page from '@salesforce/label/c.CRM_GenerateRepaymentSchedule_Page';
import CRM_GenerateWelcomeLetter_Page from '@salesforce/label/c.CRM_GenerateWelcomeLetter_Page';
import CRM_GenerateClosureLetter_Page from '@salesforce/label/c.CRM_GenerateClosureLetter_Page';
import CRM_GenerateCancellationLetter_Page from '@salesforce/label/c.CRM_GenerateCancellationLetter_Page'; //CNL

import CRM_Provisional_Interest_Certificate from '@salesforce/label/c.CRM_Provisional_Interest_Certificate';  //LCPS 643
import CRM_Provisional_Interest_Certificate_Required from '@salesforce/label/c.CRM_Provisional_Interest_Certificate_Required'; //LCPS 643
import CRM_GenerateProvisionalIntrestCertficate_Page from '@salesforce/label/c.CRM_GenerateProvisionalIntrestCertficate_Page'; //LCPS 643
import CRM_ProvisionalInterestCertificate from '@salesforce/label/c.CRM_ProvisionalInterestCertificate';//LCPS 643

import CRM_Final_Interest_Certificate from '@salesforce/label/c.CRM_Final_Interest_Certificate';  //LCPS 643
import CRM_Final_Interest_Certificate_Required from '@salesforce/label/c.CRM_Final_Interest_Certificate_Required'; //LCPS 643
import CRM_FinalInterestCertificate from '@salesforce/label/c.CRM_FinalInterestCertificate';//LCPS 643
import CRM_GenerateFinalInterestCertificate_Page from '@salesforce/label/c.CRM_GenerateFinalInterestCertificate_Page'; //LCPS 643
import CRM_Balance_Confirmation_Letter from '@salesforce/label/c.CRM_Balance_Confirmation_Letter';//lcps-756
import CRM_Balance_Confirmation_Letter_Required from '@salesforce/label/c.CRM_Balance_Confirmation_Letter_Required';//lcps-756
import CRM_BalanceConfirmationLetter from '@salesforce/label/c.CRM_BalanceConfirmationLetter';//lcps-756
import CRM_GenerateBalanceConfirmationLetter_Page from '@salesforce/label/c.CRM_GenerateBalanceConfirmationLetter_Page';//lcps-756
import CRM_EndDate from '@salesforce/label/c.CRM_EndDate';



import CRM_LoanId from '@salesforce/label/c.CRM_LoanId';
import CRM_LoanRecordId from '@salesforce/label/c.CRM_LoanRecordId';//lcps-756
import CRM_BCLendDate from '@salesforce/label/c.CRM_BCL_EndDate';//lcps-756
//LCPS 625 Start
import CRM_Read_Only from '@salesforce/label/c.CRM_Read_Only';
import { getRecord } from 'lightning/uiRecordApi';
import userProfileName from '@salesforce/schema/User.Profile.Name';
import USER_ID from '@salesforce/user/Id';
import CRM_Select_Document_Generation from '@salesforce/label/c.CRM_Select_Document_Generation';
import CRM_Start_Date from '@salesforce/label/c.CRM_Start_Date';
import CRM_End_Date from '@salesforce/label/c.CRM_End_Date';
import CRM_Email from '@salesforce/label/c.CRM_Email';
import CRM_SMS from '@salesforce/label/c.CRM_SMS';
import CRM_Generate_Document from '@salesforce/label/c.CRM_Generate_Document';
import CRM_Preview_And_Download from '@salesforce/label/c.CRM_Preview_And_Download';
import CRM_Cancel from '@salesforce/label/c.CRM_Cancel';
import protectAndDownload from '@salesforce/apex/CRM_ProtectedDocController.protectAndDownload';
//LCPS 625 End
import fetchDependentPicklistValues from '@salesforce/apex/CRM_SourceAndChannelPicklistCtrl.fetchDependentPicklistValues';//lcps-756

export default class crm_Document_Generation_LWC extends NavigationMixin(LightningElement) {
    @api recordId;
    @track value = CRM_Preview;
    @track documentPreviewPermissions = {};
    @track documentSendPermissions = {};
    @track startDateField = true;
    @track endDateField = true;
    @track pickistenable = true;//lcps-756
    @track listofDoctype = [];
    @track listofModeofDel = [];
    @track isLoaded = true; //LCPS 625 Profile Change
    @track selectedDoc = '';
    @track options = [{ label: CRM_Preview_internal, value: CRM_Preview },
    { label: CRM_Send_to_Customer, value: CRM_sendToCustomer }];
    @track Generate = CRM_Generate;
    @track Date_must = CRM_Date_must;
    @track Closure_Letter = CRM_Closure_Letter;
    @track Cancellation_Letter = CRM_Cancellation_Letter; //CNL
    @track Welcome_Letter = CRM_Welcome_Letter;
    @track Repayment_Schedule = CRM_Repayment_Schedule;
    @track Fore_closure_Statement = CRM_Fore_closure_Statement;
    @track Statement_of_Account = CRM_Statement_of_Account;
    @track Generate_a_Document = CRM_Generate_a_Document;
    @track Mode_Of_Delivery = CRM_Mode_Of_Delivery;
    @track Provisional_Interest_Certificate = CRM_Provisional_Interest_Certificate; //LCPS 643
    @track Final_Interest_Certificate = CRM_Final_Interest_Certificate; //LCPS 643
    @track Balance_Confirmation_Letter = CRM_Balance_Confirmation_Letter;//lcps-756
    @track typeDependentPicklistWrapperArray;//lcps-756
    @track sourceOptions;//lcps-756
    @track channelOptions;//lcps-756
    selectedSourceValue;//lcps-756
    selectedChannelValue;//lcps-756
    @track showLoading = false; //LCPS-1009
    @track isProcessing = false; //LCPS-1009
    @track protectedUrl; //LCPS-1009
    isDownloading = false;//LCPS-1009
    downloadTriggered = false;//LCPS-1009
    messageHandler;//LCPS-1009

    
    url;
    loanDetail;
    contact;
    isSendToCustomer = false;
    isPreview = true;
    startDateDownload;
    endDateDownload;
    startDatePreview; 
    endDatePreview; 
    dateValidationErrorsStartDateDownload;
    dateValidationErrorEndDateDownload;
    dateValidationErrorEndDate;
    dateValidationErrorStartDate;
    caseId;
    previewModal = false;
    result;

    //LCPS 625 Start
    isPreviewAndSendToCustomerAllowed = false;
    userId = USER_ID;
    label = {
        CRM_Select_Document_Generation,
        CRM_Start_Date,
        CRM_End_Date,
        CRM_Email,
        CRM_SMS,
        CRM_Generate_Document,
        CRM_Preview_And_Download,
        CRM_Cancel,
        CRM_Provisional_Interest_Certificate_Required,
        CRM_Final_Interest_Certificate_Required,
        CRM_Balance_Confirmation_Letter_Required
    };
    @wire(getRecord, { recordId : "$userId", fields: [userProfileName]})
    wireuser({ error, data }) {
        if (data) {
            if(data.fields.Profile.value.fields.Name.value !== CRM_Read_Only){
                this.isPreviewAndSendToCustomerAllowed = true; 
            }
            this.isLoaded = false;
        } else if (error) {
            this.error = error ; 
        }
    }
    //LCPS 625 End

    @wire(fetchStartDate) startDate;
    @wire(fetchEndDate) endDate;
    @wire(getLoanDetail, { loanId: '$recordId' })
    loanDetails({ error, data }) {
        if (data) {
            this.loanDetail = data;
            this.error = undefined;
        } else if (error) {
            this.error = error;
            this.loanDetail = undefined;
        }
    };

    @wire(fetchEmailPhone, { LoanId: '$recordId' })
    contactRecord({ error, data }) {
        if (data) {
            this.contact = data;
            this.error = undefined;
        } else if (error) {
            this.error = error;
            this.contact = undefined;
        }
    };


    @wire(handleProductPreviewPermissions, { loanId: '$recordId' })
    previewPermissions({ error, data }) {
        if (data) {
            this.documentPreviewPermissions = data;
            this.error = undefined;
        } else if (error) {
            this.error = error;
            this.documentPreviewPermissions = undefined;
        }
    };

    @wire(handleProductSendPermissions, { loanId: '$recordId' })
    sendPermissions({ data, error }) {
        if (data) {
            this.documentSendPermissions = data;
            this.error = undefined;
        } else if (error) {
            this.error = error;
            this.documentSendPermissions = undefined;
        }
    }
    //lcps-756 start
    @wire(fetchDependentPicklistValues, {})
    wiredFetchDependentPicklistValues({ error, data }) {
        if (data) {
            try {
                this.typeDependentPicklistWrapperArray = JSON.parse(data);
                let options = [];
                for (var key in JSON.parse(data)) {
                    options.push({ label: key, value: key });
                }
                this.channelOptions = options;
                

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
    //lcps-756 end
    //started LCPS-1009
    connectedCallback() {
    this.messageHandler = this.handleMessage.bind(this);
    window.addEventListener('message', this.messageHandler);
    }
    disconnectedCallback() {
    if (this.messageHandler) {
        window.removeEventListener('message', this.messageHandler);
    }
    }
     //ended LCPS-1009

 
    closeModal() {
        this.dispatchEvent(new CloseActionScreenEvent);
    }
    //lcps-756 start
    handleChannelChange(event) {
        try {
            this.selectedChannelValue = [];
            this.sourceOptions = [];
            this.selectedSourceValue = event.detail.value;
        
            if (this.typeDependentPicklistWrapperArray) {
                let options = [];
                let sourceValueSet = new Set();
                Object.keys(this.typeDependentPicklistWrapperArray).map(key => {
                    if (key === this.selectedSourceValue) {
                        this.typeDependentPicklistWrapperArray[key].map(channelValues => {
                            if (!sourceValueSet.has(channelValues)) {
                                sourceValueSet.add(channelValues);  
                                options.push({ label: channelValues, value: channelValues });
                            }
                        });
                    }
                });
                this.sourceOptions = options;
                this.selectedOriginValue = this.selectedSourceValue;
            }
        }
            
            catch (error) {
            LightningAlert.open({
                message: error,
                theme: CRM_Constant_Error,  
                label: CRM_Constant_Error,
            });
        }
    }
        //Get Selected Channel here
    handleSourceChange(event) {
		this.sourceValue = event.detail.value;
        this.selectedChannelValue = event.detail.value;
    }
    //lcps-756 end
    handleDocumentSelection(event) {
        this.startDateDownload = this.startDate.data;
        this.endDateDownload = this.endDate.data;
        this.startDatePreview = this.startDate.data;
        this.endDatePreview = this.endDate.data;
        const selectedOption = event.detail.value;
        if (selectedOption === CRM_sendToCustomer) {
            this.startDateField = true;
            this.endDateField = true;
            this.isSendToCustomer = true;
            this.isPreview = false;
        } else if (selectedOption === CRM_Preview) {
            this.isSendToCustomer = false;
            this.isPreview = true;
        }
    }
    handleDocTypeSelection(event) {
        this.selectedDoc = event.target.value;
      if (this.selectedDoc == CRM_Provisional_Interest_Certificate_Required || this.selectedDoc == CRM_Final_Interest_Certificate_Required) {
            if (event.target.checked) {
                this.startDateField = false;
                this.endDateField = false;
                this.startDatePreview = this.startDate.data;
                this.endDatePreview = this.endDate.data;
            } else {
                this.startDateField = true;
                this.endDateField = true;
            }
        }
        
        //lcps-756 start
        if(this.selectedDoc == CRM_Balance_Confirmation_Letter_Required){
            if(event.target.checked){
                this.endDateField = false;
                this.pickistenable = true;
                this.endDatePreview = this.endDate.data;
            }else {
                this.endDateField = true;
                this.pickistenable = true;
            }
        }//lcps-756 end
    }

    preview() {
        let tempurl = '';
        let CheckDoc = true;
        if (this.selectedDoc == '') {
            this.erroToast(CRM_Generate_Doc_Not_Selected);
            CheckDoc = false;
        }
        if (CheckDoc) {
        
            if (this.selectedDoc == CRM_Statement_of_Account_Required || this.selectedDoc == CRM_Provisional_Interest_Certificate_Required || this.selectedDoc == CRM_Final_Interest_Certificate_Required ) {
                let startDatePreview = this.startDatePreview;
                let endDatePreview = this.endDatePreview;
                if (!startDatePreview) {
                    this.erroToast(CRM_Select_Start_Date_Error);
                    CheckDoc = false;
                }
                if (!endDatePreview) {
                    this.erroToast(CRM_Select_End_Date_Error);
                    CheckDoc = false;
                }
                if (startDatePreview && endDatePreview) {
                    if (startDatePreview > endDatePreview) {
                        this.erroToast(CRM_Date_Error);
                        CheckDoc = false;
                    }

                }
            }
            //lcps-756 start
            if(this.selectedDoc == CRM_Balance_Confirmation_Letter_Required){
                let endDatePreview = this.endDatePreview;
                if (!endDatePreview) {
                    this.erroToast(CRM_Select_End_Date_Error);
                    CheckDoc = false;
                }
            }//lcps-756 end
        }
        if (CheckDoc) {
            this.isLoaded = true;
            let loanRecordId = this.recordId;
            let selectedRadioOption = this.selectedDoc;
            if (selectedRadioOption === CRM_Foreclosure_Statement_Required) {
                tempurl = '/apex/' + CRM_GenerateForeClosure_Page + '?' + CRM_LoanId + '=' + loanRecordId;
                //tempurl = '/apex/CRM_GenericPdfPreview' + '?doc=FORECLOSURE' + '&' + CRM_LoanId + '=' + loanRecordId;
            } else if (selectedRadioOption === CRM_Repayment_Schedule_Required) {
                tempurl = '/apex/' + CRM_GenerateRepaymentSchedule_Page + '?' + CRM_LoanId + '=' + loanRecordId;
                //tempurl = '/apex/CRM_GenericPdfPreview' + '?doc=REPAYMENT' + '&' + CRM_LoanId + '=' + loanRecordId;
            } else if (selectedRadioOption === CRM_Welcome_letter_Required) {
                tempurl = '/apex/' + CRM_GenerateWelcomeLetter_Page + '?' + CRM_LoanId + '=' + loanRecordId;
                //tempurl = '/apex/CRM_GenericPdfPreview' + '?doc=WELCOME' + '&' + CRM_LoanId + '=' + loanRecordId;
            } else if (selectedRadioOption === CRM_Closure_letter_Required) {
                tempurl = '/apex/' + CRM_GenerateClosureLetter_Page + '?' + CRM_LoanId + '=' + loanRecordId;
                //tempurl = '/apex/CRM_GenericPdfPreview' + '?doc=CLOSURE' + '&' + CRM_LoanId + '=' + loanRecordId;
            } else if (selectedRadioOption === CRM_Cancellation_Letter_Required) {
               tempurl = '/apex/' + CRM_GenerateCancellationLetter_Page + '?' + CRM_LoanId + '=' + loanRecordId; //CNL
                //tempurl = '/apex/CRM_GenericPdfPreview' + '?doc=CANCELLATION' + '&' + CRM_LoanId + '=' + loanRecordId;
            }//LCPS 643
            else if (selectedRadioOption === CRM_Provisional_Interest_Certificate_Required ) {
                tempurl = '/apex/' + CRM_GenerateProvisionalIntrestCertficate_Page + '?' + CRM_LoanId + '=' + loanRecordId + '&' + CRM_StartDate + '=' + this.startDatePreview + '&' + CRM_EndDate + '=' + this.endDatePreview;
               //tempurl = '/apex/CRM_GenericPdfPreview' + '?doc=PROVISIONAL_IC' + '&' + CRM_LoanId + '=' + loanRecordId + '&' + CRM_StartDate + '=' + this.startDatePreview + '&' + CRM_EndDate + '=' + this.endDatePreview;
            }
            else if (selectedRadioOption === CRM_Final_Interest_Certificate_Required ) {
                tempurl = '/apex/' + CRM_GenerateFinalInterestCertificate_Page + '?' + CRM_LoanId + '=' + loanRecordId + '&' + CRM_StartDate + '=' + this.startDatePreview + '&' + CRM_EndDate + '=' + this.endDatePreview;
                //tempurl = '/apex/CRM_GenericPdfPreview' + '?doc=FINAL_IC' + '&' + CRM_LoanId + '=' + loanRecordId + '&' + CRM_StartDate + '=' + this.startDatePreview + '&' + CRM_EndDate + '=' + this.endDatePreview;
            }
            //lcps-756 start
            else if (selectedRadioOption === CRM_Balance_Confirmation_Letter_Required ) { 
                tempurl = CRM_GenerateBalanceConfirmationLetter_Page.replace(CRM_LoanRecordId,loanRecordId).replace(CRM_BCLendDate,this.endDatePreview);
                //tempurl ='/apex/CRM_GenericPdfPreview'+ '?doc=BALANCE_CONF' + '&' + CRM_LoanId + '=' + loanRecordId + '&' + CRM_EndDate + '=' + this.endDatePreview;
            }//lcps-756 end

            this.url = tempurl + '#toolbar=0&navpanes=0';
            this.previewModal = true;

        }
    }

   handleProtectedDownload() {
        console.log('clicked the button');
        if (this.isDownloading) {
        return;
        }
         console.log('here1 ');
    this.isDownloading = true;
     console.log('here2');
    this.downloadTriggered = false;
     console.log('here3');
    this.showLoading = true;
     console.log('here4');
    this.isProcessing = true;
     console.log('here5');
     console.log('here6');
    let currentUrl = this.url.split('#')[0];
     console.log('here7');
    let parts = currentUrl.split('?');
     console.log('here8');
    let pageName = parts[0].replace('/apex/', '');
     console.log('here9');
    let queryParams = parts[1];
     console.log('here10');
    // use Apex directly (no URL param, no VF page)
    console.log('11====>'+this.selectedDoc);
    if (this.selectedDoc === CRM_Cancellation_Letter_Required || 
        this.selectedDoc === CRM_Welcome_letter_Required ||
        this.selectedDoc === CRM_Closure_letter_Required) {
            console.log('here11');
            console.log('clicked the button2');
        const key = `document_${this.recordId}`;
        console.log('clicked the button3');
        const base64 = sessionStorage.getItem(key);
console.log('clicked the button4');
        if (!base64) {
            this.erroToast('Please preview the document first.');
            this.showLoading = false;
            this.isProcessing = false;
            this.isDownloading = false;
            return;
        }

        protectAndDownload({
                base64String: base64,
                loanId: this.recordId,
                docFileName: this.selectedDoc  
            })
            .then(protectedBase64 => {
                console.log('here1');
                if (protectedBase64) {

                    console.log('clicked the button6 insid protrctedbase64');
                    const now = new Date();
                    const timestamp = now.getFullYear() +
                        ('0' + (now.getMonth() + 1)).slice(-2) +
                        ('0' + now.getDate()).slice(-2) + '_' +
                        ('0' + now.getHours()).slice(-2) +
                        ('0' + now.getMinutes()).slice(-2) +
                        ('0' + now.getSeconds()).slice(-2);
                console.log('here2');
                    const cleanDocName = this.selectedDoc.replace(/[^a-zA-Z0-9]/g, '_');
                    console.log('here3');
                    // Trigger download directly
                    const link = document.createElement('a');

                    // LWS data: URL block karta hai, isliye Blob use karo
                    const byteChars = atob(protectedBase64);
                    const bytes = new Uint8Array(byteChars.length);
                    for (let i = 0; i < byteChars.length; i++) {
                        bytes[i] = byteChars.charCodeAt(i);
                    }
                    const blob = new Blob([bytes], { type: 'application/pdf' });
                    const blobUrl = URL.createObjectURL(blob);
                    link.href = blobUrl;
                    
                    link.download = cleanDocName + '_Protected_' + timestamp + '.pdf';
                    console.log('here6');
                    document.body.appendChild(link);
                    console.log('here7');
                    link.click();
                    console.log('here8');
                    document.body.removeChild(link);
                    console.log('here9');

                    // download shuru hone ke baad memory free karo
                    setTimeout(() => URL.revokeObjectURL(blobUrl), 1000);
                    console.log('clicked the button7 insid protrctedbase64');
                }
                this.showLoading = false;
                this.isProcessing = false;
                this.isDownloading = false;
            })
            .catch(error => {
                console.error('Protected download error: ', error);
                this.erroToast('Error downloading document.');
                this.showLoading = false;
                this.isProcessing = false;
                this.isDownloading = false;
            });

        return; // stop here 
    }
console.log('clicked the button5');
    // ALL OTHER DOCS: existing flow unchanged
    this.protectedUrl = `/apex/CRM_GenericProtectedPreview?targetPage=${pageName}&${queryParams}`;
}


    handleMessage(event) {
        const data = event.data;
         if (!data) {
            return;
        }

        // Cancellation/Closure: store base64 from VF preview
        if (data.type === 'BASE64_READY') {
            const key = `document_${this.recordId}`;
            sessionStorage.setItem(key, data.base64);
            return;
        }

        if (data.type === 'DOWNLOAD_READY') {
            if (this.downloadTriggered) {
                return;
            }
            this.downloadTriggered = true;
            const base64 = data.base64;
            const fileName = data.fileName;
            if (!base64) {
                this.showLoading = false;
                this.isProcessing = false;
                this.isDownloading = false;
                return;
            }

            try {
                // base64 -> Blob (LWS data: URL block karta hai)
                const byteChars = atob(base64);
                const bytes = new Uint8Array(byteChars.length);
                for (let i = 0; i < byteChars.length; i++) {
                    bytes[i] = byteChars.charCodeAt(i);
                }
                const blob = new Blob([bytes], { type: 'application/pdf' });
                const blobUrl = URL.createObjectURL(blob);

                // Trigger download
                const link = document.createElement('a');
                link.href = blobUrl;
                link.download = fileName;
                document.body.appendChild(link);
                link.click();
                document.body.removeChild(link);

                // download shuru hone ke baad memory free karo
                setTimeout(() => URL.revokeObjectURL(blobUrl), 1000);
            } catch (error) {
                console.error('Protected download error: ', error);
                this.erroToast('Error downloading document.');
            }

            // Reset loading spinner
            this.showLoading = false;
            this.isProcessing = false;
            this.isDownloading = false;
        }
}
     // ended LCPS-1009

    spinner() {
        this.isLoaded = false;
    }

    hidePreviewModal() {
        this.previewModal = false;
    }
    onClick(event) {
        let docName = event.target.name;
        if (docName == CRM_StatementofAccount || docName == CRM_ProvisionalInterestCertificate || docName == CRM_FinalInterestCertificate) {
            if (event.target.checked) {
                this.startDateField = false;
                this.endDateField = false;
            } else {
                this.startDateField = true;
                this.endDateField = true;
            }
        }
        //lcps-756 start
        if(docName == CRM_BalanceConfirmationLetter){
            if (event.target.checked) {
                this.endDateField = false;
                this.pickistenable = false;
            } else {
                this.endDateField = true;
                this.pickistenable = true;
            }
        }//lcps-756 end
    }

    createRecord() {

        try {
            let currentemail = this.template.querySelector(".emailBox");
            let phoneBoxcheck = this.template.querySelector(".phoneBox");
            let ClosureLetter = this.template.querySelector(".ClosureLetter");
            let foreClosureBox = this.template.querySelector(".foreclosurestatement");
            let stmtofAccount = this.template.querySelector(".stmtofAccount");
            let welcomeLetter = this.template.querySelector(".welcomeLetter");
            let cancellationLetter = this.template.querySelector(".CancellationLetter"); //CNL
            let RepaymentScheduleBox = this.template.querySelector(".RepaymentScheduleBox");
            let interestProvision = this.template.querySelector(".interestProvision");
            let interestFinal = this.template.querySelector(".interestFinal");
            let balanceConfirmationLetter = this.template.querySelector(".balanceConfirmationLetter");//lcps-756


            let inputEmail = this.template.querySelector('.email');
            let inputMobile = this.template.querySelector('.sms');
            let CheckDoc = true,
                checkmodeOfdelivery = true,
                checkEmail = true,
                checkPhone = true,
                checkstartDate = true,
                checkEndDate = true,
                checkStartandEndDate = true;
            if (!foreClosureBox.checked && !stmtofAccount.checked && !welcomeLetter.checked && !RepaymentScheduleBox.checked && !ClosureLetter.checked && !cancellationLetter.checked && !interestProvision.checked && !interestFinal.checked && !balanceConfirmationLetter) { //cNL
                this.erroToast(CRM_Generate_Doc_Not_Selected);
                CheckDoc = false;
            }
            if (!currentemail.checked && !phoneBoxcheck.checked) {
                this.erroToast(CRM_Select_Mode_of_Delivery_Error);
                checkmodeOfdelivery = false;
            } else {
                checkmodeOfdelivery = true;
            }
            if (currentemail.checked) {
                let contactRecordcheck = this.contact;
                let updatedEmail = this.contactRecord.Email;  //LCPS 196
                if (updatedEmail !=null && updatedEmail != undefined && updatedEmail !='' ) {
                    let regExpEmailformat = /^(([^<>()\[\]\\.,;:\s@"]+(\.[^<>()\[\]\\.,;:\s@"]+)*)|(".+"))@((\[[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}])|(([a-zA-Z\-0-9]+\.)+[a-zA-Z]{2,}))$/;
                    if (!updatedEmail.match(regExpEmailformat)) {
                        this.erroToast(CRM_Valid_Email);
                        checkEmail = false;
                    }
                } else {
                if (!contactRecordcheck.Email) {
                    this.erroToast(CRM_Select_Email_Address_Error);
                    checkEmail = false;
                } else {
                    let regExpEmailformat = /^(([^<>()\[\]\\.,;:\s@"]+(\.[^<>()\[\]\\.,;:\s@"]+)*)|(".+"))@((\[[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}])|(([a-zA-Z\-0-9]+\.)+[a-zA-Z]{2,}))$/;
                    if (!contactRecordcheck.Email.match(regExpEmailformat)) {
                        this.erroToast(CRM_Valid_Email);
                        checkEmail = false;
                    }
                }
                }

            }


            if (phoneBoxcheck.checked) {
                let contactRecordcheck = this.contact;

                if (!contactRecordcheck.Phone) {
                    this.erroToast(CRM_Select_Phone_number);
                    checkPhone = false;
                }
            }



            if (stmtofAccount.checked || interestProvision.checked || interestFinal.checked) {
                let startDate = this.startDateDownload;
                let endDate = this.endDateDownload;
                if (!startDate) {
                    this.erroToast(CRM_Select_Start_Date_Error);
                    //startDate.setCustomValidity(CRM_Select_Start_Date_Error);
                    checkstartDate = false;
                }
                if (!endDate) {
                    this.erroToast(CRM_Select_End_Date_Error);
                    //endDate.setCustomValidity(CRM_Select_End_Date_Error);
                    checkEndDate = false;
                }

                if (startDate && endDate) {
                    if (startDate > endDate) {
                        this.erroToast(CRM_Date_Error);
                        checkStartandEndDate = false;
                    }
                }
            }//lcps-756 start
            if(balanceConfirmationLetter.checked){
                let endDate = this.endDateDownload;
                if (!endDate) {
                    this.erroToast(CRM_Select_End_Date_Error);
                    checkEndDate = false;
                }
            }//lcps-756 end


            if (CheckDoc && checkmodeOfdelivery && checkEmail && checkPhone &&
                checkstartDate && checkEndDate && checkStartandEndDate) {
                this.isLoaded = true;
                if (stmtofAccount.checked)
                    this.listofDoctype.push(stmtofAccount.value);
                if (foreClosureBox.checked)
                    this.listofDoctype.push(foreClosureBox.value);
                if (RepaymentScheduleBox.checked)
                    this.listofDoctype.push(RepaymentScheduleBox.value);
                if (welcomeLetter.checked)
                    this.listofDoctype.push(welcomeLetter.value);
                if (ClosureLetter.checked)
                    this.listofDoctype.push(ClosureLetter.value);
                if(cancellationLetter.checked) 
                    this.listofDoctype.push(cancellationLetter.value); //CNL
                if(interestProvision.checked)
                    this.listofDoctype.push(interestProvision.value); 
                if(interestFinal.checked)
                    this.listofDoctype.push(interestFinal.value); //LCPS 643
                if(balanceConfirmationLetter.checked)
                    this.listofDoctype.push(balanceConfirmationLetter.value);//lcps-756

                let phoneBox = this.template.querySelector(".phoneBox");
                let EmailBox = this.template.querySelector(".emailBox");
                if (phoneBox.checked) {
                    this.listofModeofDel.push(phoneBox.value);
                }
                if (EmailBox.checked) {
                    this.listofModeofDel.push(EmailBox.value);
                }
                this.handleDocumentCreation();
            }
        } catch (e) {
            this.error = e;
        };
    }

    handleDocumentCreation() {
        //lcps-756 start
        var wrapperrequest = {
            LoanId: this.recordId,
            typeofDoc: this.listofDoctype,
            modeOfDelivery: this.listofModeofDel,
            contEmail: this.contactRecord.Email,
            contPhone: this.contactRecord.Phone,
            startDate: this.startDateDownload,
            endDate: this.endDateDownload,
            source : this.sourceValue,
            origin : this.selectedOriginValue
        };
        createDocumentCase({wrapper : wrapperrequest})//lcps-756 end
        .then(result => {
            let count = (result.match(/Successfully Created Case/g) || []).length;
            this.listofModeofDel = [];
            this.listofDoctype = [];
            if (count === 1) {
                let caseIdDetection = result.search(CRM_CASEID);
                let caseIdtoNavigate = result.substring(caseIdDetection + 6, caseIdDetection + 24);
                this.caseId = caseIdtoNavigate;
                this.navigateToCaseRecord();
            }
            let caseId;
            let caseIdDetection = result.search(CRM_CASEID);
            if (caseIdDetection !== -1) {
                caseId = result.substring(caseIdDetection, caseIdDetection + 24);
                result = result.replace(caseId, "");
            }
            caseIdDetection = result.search(CRM_CASEID);
            if (caseIdDetection !== -1) {
                caseId = result.substring(caseIdDetection, caseIdDetection + 24);
                result = result.replace(caseId, "");
            }
            caseIdDetection = result.search(CRM_CASEID);
            if (caseIdDetection !== -1) {
                caseId = result.substring(caseIdDetection, caseIdDetection + 24);
                result = result.replace(caseId, "");
            }
            caseIdDetection = result.search(CRM_CASEID);
            if (caseIdDetection !== -1) {
                caseId = result.substring(caseIdDetection, caseIdDetection + 24);
                result = result.replace(caseId, "");
            }
            caseIdDetection = result.search(CRM_CASEID);
            if (caseIdDetection !== -1) {
                caseId = result.substring(caseIdDetection, caseIdDetection + 24);
                result = result.replace(caseId, "");
            }
            this.showToast(result);

            this.dispatchEvent(new CloseActionScreenEvent);
        }).catch(e => this.error = e);

    }
    navigateToCaseRecord() {
        try {
            this[NavigationMixin.Navigate]({
                type: CRM_Standard_RecordPage,
                attributes: {
                    recordId: this.caseId,
                    actionName: CRM_View,
                },
            });
        } catch (e) {
            this.error = e;
        }
    }
    showToast(result) {
        try {
            const event = new ShowToastEvent({
                title: CRM_Document_Generation_Sucess,
                message: result,
                messageTemplate: CRM_Records_created_Success,
                duration: CRM_Toast_Message_Duration,
                key: CRM_Info_Alt,
                type: CRM_Info,
            });
            this.dispatchEvent(event);
        } catch (e) {
            this.error = e;
        }
    }

    dateUpdate(event) {
        let Str = event.target.name;
        if (Str == CRM_StartDate) {
            this.startDateDownload = event.target.value;
            this.startDatePreview = event.target.value;
        } else {
            this.endDateDownload = event.target.value;
            this.endDatePreview = event.target.value;
        }
        let today = new Date();
        let dd = today.getDate();
        let mm = today.getMonth() + 1;
        let yyyy = today.getFullYear();
        if (dd < 10) {
            dd = '0' + dd;
        }
        if (mm < 10) {
            mm = '0' + mm;
        }

        let todayFormattedDate = yyyy + '-' + mm + '-' + dd;
        if (!this.isSendToCustomer) {
            if (this.startDate.data != '' && this.startDate.data > todayFormattedDate) {
                this.dateValidationErrorsStartDateDownload = true;
            } else {
                this.dateValidationErrorsStartDateDownload = false;
            }

            if (this.endDate.data != '' && this.endDate.data > todayFormattedDate) {
                this.dateValidationErrorEndDateDownload = true;
            } else {
                this.dateValidationErrorEndDateDownload = false;
            }
        }
        if (this.isSendToCustomer) {
            if (this.endDateDownload != '' && this.endDateDownload > todayFormattedDate) {
                this.dateValidationErrorEndDate = true;
            } else {
                this.dateValidationErrorEndDate = false;
            }
            if (this.startDateDownload != '' && this.startDateDownload > todayFormattedDate) {
                this.dateValidationErrorsStartDate = true;
            } else {
                this.dateValidationErrorsStartDate = false;
            }
        }
    }
    erroToast(errorMessage) {
        this.dispatchEvent(
            new ShowToastEvent({
                title: CRM_Generate_a_Document,
                message: errorMessage,
                variant: CRM_Constant_Error,
            }),
        );
    }
     //LCPS 196
     handleEmailChange(event) {
        this.contactRecord.Email  = event.target.value;
    }
}
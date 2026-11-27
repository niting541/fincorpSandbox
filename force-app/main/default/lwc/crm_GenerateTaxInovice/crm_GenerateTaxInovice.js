import { LightningElement, track, wire, api } from 'lwc';
import fetchEmailPhone from '@salesforce/apex/CRM_DocumentCtrl.fetchEmailPhone';
import fetchStartDate from '@salesforce/apex/CRM_DocumentCtrl.fetchStartDate';
import fetchEndDate from '@salesforce/apex/CRM_DocumentCtrl.fetchEndDate';
import createDocumentCase from '@salesforce/apex/CRM_DocumentCtrl.CreateDocumentCase';
import { CloseActionScreenEvent } from 'lightning/actions';
import { NavigationMixin } from 'lightning/navigation';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import CRM_StartDate from '@salesforce/label/c.CRM_StartDate';
import CRM_Date_must from '@salesforce/label/c.CRM_Date_Must';
import CRM_Generate_a_Document from '@salesforce/label/c.CRM_Generate_a_Document';
import CRM_Generate_a_Document_Corporate from '@salesforce/label/c.CRM_Generate_a_Document_Corporate';
import CRM_Mode_Of_Delivery from '@salesforce/label/c.CRM_Mode_Of_Delivery';
import CRM_Please_Select_Date_Range from '@salesforce/label/c.CRM_Please_Select_Date_Range';
import CRM_CASEID from '@salesforce/label/c.CRM_CASEID';
import CRM_Select_Mode_of_Delivery_Error from '@salesforce/label/c.CRM_Select_Mode_of_Delivery_Error';
import CRM_Constant_Error from '@salesforce/label/c.CRM_Constant_Error';
import CRM_Document_Generation_Sucess from '@salesforce/label/c.CRM_Document_Generation_Sucess';
import CRM_Toast_Message_Duration from '@salesforce/label/c.CRM_Toast_Message_Duration';
import CRM_Info_Alt from '@salesforce/label/c.CRM_Info_Alt';
import CRM_Records_created_Success from '@salesforce/label/c.CRM_Records_created_Success';
import CRM_View from '@salesforce/label/c.CRM_View';
import CRM_Standard_RecordPage from '@salesforce/label/c.CRM_Standard_RecordPage';
import CRM_Info from '@salesforce/label/c.CRM_Info';
import CRM_Select_Email_Address_Error from '@salesforce/label/c.CRM_Select_Email_Address_Error';
import CRM_Valid_Email from '@salesforce/label/c.CRM_Valid_Email';
import CRM_Select_Phone_number from '@salesforce/label/c.CRM_Select_Phone_number';
import CRM_LoanId from '@salesforce/label/c.CRM_LoanId';
import CRM_Preview_internal from '@salesforce/label/c.CRM_Preview_internal';
import CRM_Send_to_Customer from '@salesforce/label/c.CRM_Send_to_Customer';
import CRM_sendToCustomer from '@salesforce/label/c.CRM_sendToCustomer';
import CRM_Preview from '@salesforce/label/c.CRM_Preview';
import CRM_GenerateTaxInvoice_Page from '@salesforce/label/c.CRM_GenerateTaxInvoice_Page';
import CRM_EndDate from '@salesforce/label/c.CRM_EndDate';
import CRM_Tax_Invoice from '@salesforce/label/c.CRM_Tax_Invoice';
import CRM_Select_Start_Date_Error from '@salesforce/label/c.CRM_Select_Start_Date_Error';
import CRM_Select_End_Date_Error from '@salesforce/label/c.CRM_Select_End_Date_Error';
export default class Crm_GenerateTaxInovice extends NavigationMixin(LightningElement) {
    @api recordId;
    @track options=[{label: CRM_Preview_internal,value: CRM_Preview},
                    {label: CRM_Send_to_Customer,value: CRM_sendToCustomer}];
    @track value = CRM_Preview;
    @track isSendToCustomer = false;
    @track isPreview = true;
    @track previewModal = false;
    @track Generate_a_Document = CRM_Generate_a_Document;
    @track Generate_a_Document_Corporate = CRM_Generate_a_Document_Corporate;
    @track Please_Select_Date_Range = CRM_Please_Select_Date_Range;
    @track error;
    @track showErrorStartDateDownload;
    @track showErrorEndDateDownload;
    @track dateValidationErrorsStartDateDownload = false;
    @track dateValidationErrorEndDateDownload = false;
    @track Date_must = CRM_Date_must;
    @track Mode_Of_Delivery = CRM_Mode_Of_Delivery;
    @track listofModeofDel = [];
    @track listofDoctype = [];
    @track caseId;
    @track isLoaded = true;
    @track buttonDisable = false;
    @track Email;
    @track Phone;
    url;
    @wire(fetchStartDate) startDate;
    @wire(fetchEndDate) endDate;
    @wire(fetchEmailPhone, { LoanId: '$recordId' })
    contactRecord({ error, data }) {
        if (data) {
            this.Email = data.Email;
            this.Phone = data.Phone;
            this.error = undefined;
            console.log(data);
        } else if (error) {
            this.error = error;
        }
    };


    connectedCallback() {
        this.isLoaded = false;
    }
    handleDocumentSelection(event) {
        const selectedOption = event.detail.value;
        if (selectedOption === CRM_sendToCustomer) {
            this.isSendToCustomer = true;
            this.isPreview = false;
        } else if (selectedOption === CRM_Preview) {
            this.isSendToCustomer = false;
            this.isPreview = true;
        }
    }
    preview() {
        this.isLoaded = true;
        let loanRecordId = this.recordId;
        let tempurl = '';
        tempurl = '/apex/' + CRM_GenerateTaxInvoice_Page + '?' + CRM_LoanId + '=' + loanRecordId + '&'+CRM_StartDate+'=' + this.startDate.data + '&'+CRM_EndDate+'=' + this.endDate.data;
        this.url = tempurl;
        this.previewModal = true;
    }
    hidePreviewModal() {
        this.previewModal = false;
    }
    handleDocumentCreation() {
        let checkmodeOfdelivery = true;
        let checkEmail = true;
        let checkPhone = true;
        let phoneBox = this.template.querySelector(".phoneBox");
        let EmailBox = this.template.querySelector(".emailBox");
        if (!EmailBox.checked && !phoneBox.checked) {
            this.erroToast(CRM_Select_Mode_of_Delivery_Error);
            checkmodeOfdelivery = false;
        }
        if (EmailBox.checked) {
            let contactRecordcheck = this.Email;
            if (!contactRecordcheck) {
                this.erroToast(CRM_Select_Email_Address_Error);
                checkEmail = false;
            } else {
                let regExpEmailformat = /^(([^<>()\[\]\\.,;:\s@"]+(\.[^<>()\[\]\\.,;:\s@"]+)*)|(".+"))@((\[[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}])|(([a-zA-Z\-0-9]+\.)+[a-zA-Z]{2,}))$/;
                if (!contactRecordcheck.match(regExpEmailformat)) {
                    this.erroToast(CRM_Valid_Email);
                    checkEmail = false;
                }
            }

        }


        if (phoneBox.checked) {
            let contactRecordcheck = this.Phone;
            if (!contactRecordcheck) {
                this.erroToast(CRM_Select_Phone_number);
                checkPhone = false;
            }
        }
        if (checkmodeOfdelivery && checkPhone && checkEmail) {
            this.isLoaded = true;
            if (phoneBox.checked) {
                this.listofModeofDel.push(phoneBox.value);
            }
            if (EmailBox.checked) {
                this.listofModeofDel.push(EmailBox.value);
            }
            this.listofDoctype.push(CRM_Tax_Invoice);
            createDocumentCase({
                LoanId: this.recordId,
                typeofDoc: this.listofDoctype,
                modeOfDelivery: this.listofModeofDel,
                contEmail: this.Email,
                contPhone: this.Phone,
                startDate: this.startDate.data,
                endDate: this.endDate.data
            }).then(result => {
                let count = (result.match(/Successfully Created Case/g) || []).length;
                this.listofModeofDel = [];
                this.isLoaded = false;
                if (count == 1) {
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
                this.showToast(result);
                this.dispatchEvent(new CloseActionScreenEvent);
            }).catch(e => this.error = e);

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
    navigateToCaseRecord() {
        try {
            console.log(this.caseId);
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
    closeModal() {
        this.dispatchEvent(new CloseActionScreenEvent);
    }

    dateUpdate(event) {
        let Str = event.target.name;
        let value = event.target.value;
        if (Str == CRM_StartDate) {
            if (value != null) {
                this.showErrorStartDateDownload = '';
                this.startDate.data = value;
            } else {
                this.startDate.data = '';
                this.showErrorStartDateDownload = CRM_Select_Start_Date_Error;
            }
        } else if (Str != CRM_StartDate) {
            if (value != null) {
                this.showErrorEndDateDownload = '';
                this.endDate.data = value;
            } else {
                this.endDate.data = '';
                this.showErrorEndDateDownload = CRM_Select_End_Date_Error;
            }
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
        if (this.startDate.data == '' || this.endDate.data == '' || this.dateValidationErrorsStartDateDownload || this.dateValidationErrorEndDateDownload) {
            this.buttonDisable = true;
        } else {
            this.buttonDisable = false;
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
    spinner() {
        this.isLoaded = false;
    }
}
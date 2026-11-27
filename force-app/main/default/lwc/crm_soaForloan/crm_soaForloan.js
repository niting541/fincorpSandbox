import { LightningElement, api, track, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getRelatedFilesByRecordId from '@salesforce/apex/CRM_SoaPreivewForLoanCtrl.getRelatedFilesByRecordId';
import soaPreivewForLoanCtrl from '@salesforce/apex/CRM_SoaPreivewForLoanCtrl.generateSOAFromLoanId';
import fetchStartDate from '@salesforce/apex/CRM_DocumentCtrl.fetchStartDate';
import fetchEndDate from '@salesforce/apex/CRM_DocumentCtrl.fetchEndDate';
import CRM_StartDate from '@salesforce/label/c.CRM_StartDate';
import CRM_Date_must from '@salesforce/label/c.CRM_Date_Must';
import CRM_Success from '@salesforce/label/c.CRM_Success_Message';
import CRM_Soa_Sucess_Message from '@salesforce/label/c.CRM_Soa_Sucess_Message';
import { NavigationMixin } from 'lightning/navigation';// LCPS-1009
import protectSOAAndDownload from '@salesforce/apex/CRM_ProtectedDocController.protectSOAAndDownload';
export default class Crm_soaForloan extends NavigationMixin(LightningElement) {
    @track isLoaded = true;
    @api recordId;
    @track fileID;
    @api loanId;//LCPS-1009
    @api targetPage = 'SOA';//LCPS-1009
    isDownloading = false;//LCPS-1009
    @track url;
    @track error;
    @track showErrorStartDateDownload;
    @track showErrorEndDateDownload;
    @track dateValidationErrorsStartDateDownload = false;
    @track dateValidationErrorEndDateDownload = false;
    @track Date_must = CRM_Date_must;
    @track buttonDisable = false;
    @track previewDisable = true;
    @wire(fetchStartDate) startDate;
    @wire(fetchEndDate) endDate;
    connectedCallback() {
        console.log('connectedCallback-->getPdf1-->');
        this.getPdf();
    }
    //ADDED by LCPS-1009
    get urlWithNoToolbar() {
        return this.url ? `${this.url}#toolbar=0` : '';
    }
    getPdf() {
        getRelatedFilesByRecordId({ recordId: this.recordId })
            .then(result => {
                console.log('result==>'+result);
                console.log('result==>'+JSON.stringify(result));
                this.pdfFiles = result;
                this.error = undefined;
                const fileIDs = Object.keys(result);
                this.fileID = fileIDs.length ? fileIDs[0] : undefined;
                this.url = '/sfc/servlet.shepherd/document/download/' + this.fileID;
                console.log('url==>'+this.url);
                console.log('fileID==>'+this.fileID);
                this.isLoaded = false;
               // this.previewDisable = true;
            }).catch(e =>
                this.error = e
            );
    }
     //ADDED by LCPS-1009
    downloadFile() {
        this.isDownloading = true;

        protectSOAAndDownload({ loanId: this.recordId })
            .then(protectedBase64 => {
                if (protectedBase64) {
                    const now = new Date();
                    const timestamp = now.getFullYear() +
                        ('0' + (now.getMonth() + 1)).slice(-2) +
                        ('0' + now.getDate()).slice(-2) + '_' +
                        ('0' + now.getHours()).slice(-2) +
                        ('0' + now.getMinutes()).slice(-2) +
                        ('0' + now.getSeconds()).slice(-2);

                    // base64 -> Blob (LWS data: URL block karta hai)
                    const byteChars = atob(protectedBase64);
                    const bytes = new Uint8Array(byteChars.length);
                    for (let i = 0; i < byteChars.length; i++) {
                        bytes[i] = byteChars.charCodeAt(i);
                    }
                    const blob = new Blob([bytes], { type: 'application/pdf' });
                    const blobUrl = URL.createObjectURL(blob);

                    const link = document.createElement('a');
                    link.href = blobUrl;
                    link.download = 'SOA_Preview_Protected_' + timestamp + '.pdf';
                    document.body.appendChild(link);
                    link.click();
                    document.body.removeChild(link);

                    // download shuru hone ke baad memory free karo
                    setTimeout(() => URL.revokeObjectURL(blobUrl), 1000);
                } else {
                    this.dispatchEvent(new ShowToastEvent({
                        title: 'Error',
                        message: 'Could not generate protected SOA.',
                        variant: 'error'
                    }));
                }
                this.isDownloading = false;
            })
            .catch(error => {
                console.error('SOA download error: ', error);
                this.dispatchEvent(new ShowToastEvent({
                    title: 'Error',
                    message: 'Download failed. Please try again.',
                    variant: 'error'
                }));
                this.isDownloading = false;
            });
    }
    handleClick() {
        this.buttonDisable = true;
        this.isLoaded = true;
        this.previewDisable = false;
 
       /* soaPreivewForLoanCtrl({
            LoanId: this.recordId,
            startDt: this.startDate.data, //Added By Jilan for Bug Fix Date-1
            endDt: this.endDate.data
        })*/
       // console.log('this.recordId===>' + recordId);

        const soaRequest = {
        loanId: this.recordId,
        startDate: this.startDate.data,
        endDate: this.endDate.data,
        subQuery: '' // or pass dynamic value if you have one
    };
        console.log('soaRequest===>' +JSON.stringify(soaRequest));
        soaPreivewForLoanCtrl({ request: soaRequest })
            .then(result => {
                console.log('result==>'+result);
                this.isLoaded = false;
                        this.dispatchEvent(
                new ShowToastEvent({
                    title: CRM_Success,
                    message: CRM_Soa_Sucess_Message,
                    variant: CRM_Success,
                }),
            );
            }).catch(ex =>
                this.error = ex
            );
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
                this.showErrorStartDateDownload = 'You did not Select Start Date';
            }
        } else if (Str != CRM_StartDate) {
            if (value != null) {
                this.showErrorEndDateDownload = '';
                this.endDate.data = value;
            } else {
                this.endDate.data = '';
                this.showErrorEndDateDownload = 'You did not Select End Date';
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
}
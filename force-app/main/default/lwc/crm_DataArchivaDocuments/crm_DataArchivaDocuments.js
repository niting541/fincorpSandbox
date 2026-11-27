import { LightningElement, wire, api, track } from 'lwc';
import getDocuments from '@salesforce/apex/CRM_DataArchivaDocumentController.getDocuments';
import getSignedURL from '@salesforce/apex/CRM_DataArchivaDocumentController.getSignedURL';

export default class Crm_DataArchivaDocuments extends LightningElement {
    @api recordId;
    @track checkResult = false;
    @track documents;
    @track error;
    @track isShowModal;
    @track imageUrl;
    @track isDocument = false;
    @track fullUrl;

    @wire(getDocuments, { recordId: '$recordId' })
    wiredDocs({ data, error }) {
        if (data) {
            if (data != undefined) {
                this.documents = data.docList;
                this.isDocument = true;
                this.checkResult = data.checkResult;
            }
            if (data == null || data == '') {
                this.isDocument = false;
            }
        } else if (error) {
            console.log(JSON.stringify('@@error', error));
        }
    }

    showpopup(event) {
        var key = event.target.label;
        getSignedURL({ fileKey: key, expires: 86400, method: 'GET', recordId: this.recordId, checkResult: this.checkResult })
            .then((result) => {
                this.imageUrl = result;
                window.open(this.imageUrl, '_blank');
                this.error = undefined;
            })
            .catch((error) => {
                console.log(JSON.stringify('@@error', error));
                this.imageUrl = undefined;
            });
    }

    hideModalBox() {
        this.isShowModal = false;
    }
}
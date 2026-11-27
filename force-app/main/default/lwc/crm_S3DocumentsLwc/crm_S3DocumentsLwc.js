import { LightningElement,wire,api,track } from 'lwc';
import getDocument from '@salesforce/apex/CRM_AWSS3ServiceController.getAwsIntegrate';
import getUrl from '@salesforce/apex/CRM_AWSS3ServiceController.getSignedURL';
import CRM_Document_Name from '@salesforce/label/c.CRM_Document_Name';
import CRM_No_Documents from '@salesforce/label/c.CRM_No_Documents';
import CRM_Documents from '@salesforce/label/c.CRM_Documents';
import CRM_Close from '@salesforce/label/c.CRM_Close';
export default class crm_S3DocumentsLwc extends LightningElement {
@api recordId;
@track documents;
@track error;
@track isShowModal;
@track imageUrl;
@track isDocument = false;
@track documentName = CRM_Document_Name;
@track noDocument = CRM_No_Documents;
@track documentLabel = CRM_Documents;
@track close = CRM_Close;  
@wire(getDocument, {recordId: '$recordId'})
    wiredDocs({data,error}) {
        if (data) {
            if (data != undefined) {
                this.documents = data;
                this.isDocument = true;
            }
            if(data == null || data == ''){
                 this.isDocument = false;
            }            
        } else if (error) {
            this.error = error;
        }
    }
    showpopup(event){
        var key = event.target.label;
        getUrl({fileKey:key,expires:500,method:'GET',recordId: this.recordId})
        .then((result) => {
            this.imageUrl = result;
            window.open(this.imageUrl,'_blank');
            this.error = undefined;
            this.isShowModal=true;
        })
        .catch((error) => {
            this.error = error;
            this.imageUrl = undefined;
        });    
    }  
    hideModalBox(){
        this.isShowModal=false;
    }
}
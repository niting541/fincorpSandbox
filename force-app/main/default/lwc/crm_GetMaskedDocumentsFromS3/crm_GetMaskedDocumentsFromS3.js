import { LightningElement,wire,api,track } from 'lwc';
import getDocument from '@salesforce/apex/CRM_GetMaskedDocumentController.getAwsIntegrate';
import getUrl from '@salesforce/apex/CRM_GetMaskedDocumentController.getSignedURL';
export default class S3DocumentsLwc extends LightningElement {
@api recordId;
@api objtype;
@track checkResult = false;
@track documents;
@track error;
@track isShowModal;
@track imageUrl;
@track isDocument=false;
@track fullUrl;
 
  @wire(getDocument, {recordId: '$recordId'})
    wiredDocs({data,error}) {
        if (data) {
            if (data != undefined) {
                this.documents = data.docList;
                this.isDocument = true;
                this.checkResult = data.checkResult;
            }
            if(data==null || data==''){
                 this.isDocument=false;
            }
            
        } else if (error) {
            console.log(JSON.stringify('@@error',error));
        }
    }
     
    showpopup(event){ 
        console.log('showpopup5', event.target.label);        
            var key = event.target.label;
            getUrl({fileKey:key,expires:500,method:'GET',recordId: this.recordId, checkResult: this.checkResult})
                .then((result) => {
                    this.imageUrl = result;
                    console.log(this.imageUrl);
                    window.open(this.imageUrl,'_blank');//Added by Akash for LCPS-296
                    this.error = undefined;
                })
                .catch((error) => {
                    console.log(JSON.stringify('@@error',error));
                    this.imageUrl = undefined;
                });
    
    }  
    
    hideModalBox(){
        this.isShowModal=false;
    }


}
import { LightningElement,wire,api,track } from 'lwc';
import getDocument from '@salesforce/apex/CRM_GetMaskedDocumentController.getAwsIntegrateEmailMsg';
import getUrl from '@salesforce/apex/CRM_GetMaskedDocumentController.getSignedURL';
export default class S3DocumentsLwc extends LightningElement {
@api recordId;
@api objtype;
@track documents;
@track error;
@track isShowModal;
@track imageUrl;
@track isDocument=false;
@track fullUrl;
  @wire(getDocument, {recordId: '$recordId'})
    wiredDocs({data,error}) {
        if(data){
            console.log(data);
            if (data != undefined) {
                this.documents = data;
                this.isDocument=true;
            }
            if(data==null || data==''){
                 this.isDocument=false;
            }
            console.log('this.isDocument'+this.isDocument);
            console.log('this.documents'+this.documents);
        }else if (error) {
            console.log(JSON.stringify('@@error',error));
        }
    }
      
    showpopup(event){ 
        var key = event.target.label;
        getUrl({fileKey:key,expires:86400,method:'GET',recordId: this.recordId, checkResult:true})
            .then((result) => {
                this.imageUrl = result;
                console.log('IMAGE URL============>'+this.imageUrl);
                window.open(this.imageUrl,'_blank');//Added by Akash for LCPS-296
                this.error = undefined;
            })
            .catch((error) => {
                this.imageUrl = undefined;
            });
    }  
    hideModalBox(){
        this.isShowModal=false;
    }
}
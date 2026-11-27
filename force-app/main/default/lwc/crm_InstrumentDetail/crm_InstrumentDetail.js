import { LightningElement, api } from 'lwc';
import InstrumentDetailsCallout from "@salesforce/apex/CRM_InstrumentDetailsController.InstrumentDetailsCallout";
import LightningAlert from 'lightning/alert';
import CRM_Constant_Error from '@salesforce/label/c.CRM_Constant_Error';
import CRM_Callout_Error from '@salesforce/label/c.CRM_Callout_Error';




export default class Crm_InstrumentDetail extends LightningElement {

    @api recordId;
    @api objectApiName;

    customObjectApiName = 'CRM_Instrument_Detail__c';
    customRecordId;
    isLoading = false;

    connectedCallback(){
        console.log('connected call back');

        this.isLoading = true;
        InstrumentDetailsCallout({loanId: this.recordId})
        .then((result) => {
            if(result)
            {
                this.customRecordId = result.Id;
            }
            this.isLoading = false;    
        })
        .catch((error) => {
            this.error = error.message;
            console.log(JSON.stringify(error));
             LightningAlert.open({
            message: CRM_Callout_Error,
            theme: CRM_Constant_Error, // a red theme intended for error 
            label: CRM_Constant_Error, // this is the header text
        });
            this.isLoading = false;
        });
     
   }     
 
}
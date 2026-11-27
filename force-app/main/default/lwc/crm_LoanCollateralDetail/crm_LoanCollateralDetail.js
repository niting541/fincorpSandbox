import { LightningElement, api } from 'lwc';
import CollateralDetailsCallout from "@salesforce/apex/CRM_CollateralDetailsController.CollateralDetailsCallout";
import LightningAlert from 'lightning/alert';
import CRM_Constant_Error from '@salesforce/label/c.CRM_Constant_Error';
import CRM_Callout_Error from '@salesforce/label/c.CRM_Callout_Error';

export default class Crm_LoanCollateralDetail extends LightningElement {

    @api recordId;
    @api objectApiName;

    customObjectApiName = 'CRM_Collateral_Detail__c';
    customRecordId;
    isLoading = false;

    connectedCallback(){
        this.isLoading = true;
        CollateralDetailsCallout({loanId: this.recordId})
        .then((result) => {
            if(result){
                this.customRecordId = result;
            }
            this.isLoading = false;

        })
        .catch((error) => {
            this.error = error;
              LightningAlert.open({
            message: CRM_Callout_Error,
            theme: CRM_Constant_Error, // a red theme intended for error 
            label: CRM_Constant_Error, // this is the header text
        });
            this.isLoading = false;
        });
   }    


}
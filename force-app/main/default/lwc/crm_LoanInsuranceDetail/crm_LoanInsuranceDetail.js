import { LightningElement,api} from 'lwc';
import InsuranceDetailsCallout from "@salesforce/apex/CRM_LoanInsuranceDetailController.InsuranceDetailsCallout";
import LightningAlert from 'lightning/alert';
import CRM_Constant_Error from '@salesforce/label/c.CRM_Constant_Error';
import CRM_Callout_Error from '@salesforce/label/c.CRM_Callout_Error';



export default class Crm_LoanInsuranceDetail extends LightningElement {

    @api recordId;
    @api objectApiName;

    customObjectApiName = 'CRM_Loan_Insurance_Details__c';
    customRecordId;

    connectedCallback(){
        InsuranceDetailsCallout({loanId: this.recordId})
        .then((result) => {
            this.customRecordId = result;
        })
        .catch((error) => {
            this.error = error;
             LightningAlert.open({
            message: CRM_Callout_Error,
            theme: CRM_Constant_Error, // a red theme intended for error 
            label: CRM_Constant_Error, // this is the header text
        });
        });
   }     

}
import { LightningElement, track, api, wire } from 'lwc';
import ChargeDetails from "@salesforce/apex/CRM_LoanDetailController.getChargeDetails";
import LightningAlert from 'lightning/alert';
import GetLastLoanData from "@salesforce/apex/CRM_LoanDetailController.getLastLoanData";
import CRM_Charge_Info from '@salesforce/label/c.CRM_Charge_Info';



export default class Crm_Charge_Info extends LightningElement {
    errormessage ;
    @track getLoanRelatedChargeDetails;
    @api recordId;
    apiResponse = '';

    connectedCallback(){
        ChargeDetails({ loanId: this.recordId, appId: '', apiType: CRM_Charge_Info})
        .then((data) => {
          if (data) {
            data.lstwrapper.forEach(function(element) {
             if (element.fldLabel == 'Dealer Name' && element.fldValue == '') {
               element.fldValue = 'NA';
              }
            });
            this.getLoanRelatedChargeDetails = data.lstwrapper;
        }
        else  {          
          GetLastLoanData({loanId: this.recordId})
        .then((data) => {
          if(data){
            this.getLoanRelatedChargeDetails = data.lstwrapper;
          }
        })
        .catch((error) => {
          console.log('Error==>'+error);
        });
        }
        })
        .catch((error) => {
          console.log('Error==>'+error);
        });
   }    

   
}
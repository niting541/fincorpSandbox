import { LightningElement, api, wire, track } from 'lwc';
import verifyOTP from '@salesforce/apex/CRM_Contact_Updation_OTP_Controller.verifyOTP';
import regenerateOTP from '@salesforce/apex/CRM_Contact_Updation_OTP_Controller.regenerateOTP';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import CRM_OTP_Success_Message from '@salesforce/label/c.CRM_OTP_Success_Message';
import CRM_OTP_Failed_Message from '@salesforce/label/c.CRM_OTP_Failed_Message';
import CRM_OTP_Sent_Message from '@salesforce/label/c.CRM_OTP_Sent_Message';
import CRM_OTP_Not_Sent_Message from '@salesforce/label/c.CRM_OTP_Not_Sent_Message';
//import { RefreshEvent } from 'lightning/refresh';
import { updateRecord } from 'lightning/uiRecordApi';

export default class Crm_OTPGen_Contact_Updation extends LightningElement {

@api recordId;
otpValue = '';
resultMessage = '';


handleInputChange(event) {
    this.otpValue = event.target.value;

}
verifyOTPEVENT() {
    verifyOTP({ recId: this.recordId, otpValue: this.otpValue })

    .then(result => {
            if (result == 'Match') {
                this.showToast('Success', CRM_OTP_Success_Message, 'success'); 
                //this.dispatchEvent(new RefreshEvent()); 
                 updateRecord({ fields: { Id: this.recordId } });
            } else if (result == 'NotMatch') {
                this.showToast('Error', CRM_OTP_Failed_Message, 'error');
            } else {
                this.showToast('Error', result, 'error');
            }
        })
        .catch(error => {
            console.error(error);
        })
}

regenerateOTPEVENT() {  
    regenerateOTP({ recId: this.recordId })
      .then(result => {
          if (result == 'Otp Is Sent'){
             this.showToast('Success',CRM_OTP_Sent_Message, 'success'); 
             updateRecord({ fields: { Id: this.recordId } });
          } else if (result == 'Otp Is Not Sent') {
                this.showToast('Error',CRM_OTP_Not_Sent_Message, 'error');
            }
            console.log('hi');
            console.log(result);
        })
        .catch(error => {
            console.log('hi');
            console.log(error);
        })
}
showToast(title, message, variant) {
    const event = new ShowToastEvent({
        title: title,
        message: message,
        variant: variant
    });
    this.dispatchEvent(event);
}
}
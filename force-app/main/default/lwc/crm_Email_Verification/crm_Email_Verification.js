import { LightningElement, track } from 'lwc';
import updateRecord from "@salesforce/apex/CRM_Email_Verification.updateRecord";
import verifyOTP from '@salesforce/apex/CRM_Email_Verification.verifyOTP';
import regenerateOTP from '@salesforce/apex/CRM_Email_Verification.regenerateOTP';
import myImage from '@salesforce/resourceUrl/CRM_HeroFinCorpLogoDocumentGen';
import greetingHeroFinCorp from '@salesforce/label/c.Greeting_From_HeroFinCorp';
import verifyText from '@salesforce/label/c.Verify_Email_Text';
import Congratulations from '@salesforce/label/c.CRM_Congratulations';
import Failed from '@salesforce/label/c.CRM_Failed';
import VerifyEmail from '@salesforce/label/c.CRM_Verify_Email';
import CRM_OTP_Sent_Message from '@salesforce/label/c.CRM_OTP_Sent_Message';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import CRM_OTP_Success_Message from '@salesforce/label/c.CRM_OTP_Success_Message';
import CRM_OTP_Failed_Message from '@salesforce/label/c.CRM_OTP_Failed_Message';
import CRM_Otp_Is_Sent from '@salesforce/label/c.CRM_Otp_Is_Sent';
import CRM_Otp_Is_NOT_Sent from '@salesforce/label/c.CRM_Otp_Is_NOT_Sent';
import CRM_Match from '@salesforce/label/c.CRM_Match';
import CRM_NotMatch from '@salesforce/label/c.CRM_NotMatch';
import CRM_Enter_OTP_Header from '@salesforce/label/c.CRM_Enter_OTP_Header';
import CRM_Please_Enter_Valid_OTP from '@salesforce/label/c.CRM_Please_Enter_Valid_OTP';
import CRM_Verify_OTP_Button from '@salesforce/label/c.CRM_Verify_OTP_Button';
import CRM_Regenerate_OTP from '@salesforce/label/c.CRM_Regenerate_OTP';
import CRM_Enter_the_OTP from '@salesforce/label/c.CRM_Enter_the_OTP';
import CRM_Try_again_in from '@salesforce/label/c.CRM_Try_again_in';
import CRM_seconds_LWC_Label from '@salesforce/label/c.CRM_seconds_LWC_Label';


export default class EmailVerification extends LightningElement {
    label = {
        greetingHeroFinCorp,
        verifyText,
        Congratulations,
        Failed,
        VerifyEmail,
        CRM_Enter_OTP_Header,
        CRM_Please_Enter_Valid_OTP,
        CRM_Verify_OTP_Button,
        CRM_Regenerate_OTP,
        CRM_Enter_the_OTP,
        CRM_Try_again_in,
        CRM_seconds_LWC_Label
    };


@track showVerification = true;
@track showCongratulation = false;
@track showSpinner = false;
@track showOtpSection = false; 
@track otpValue = ''; 
@track isRegenerateButtonDisabled = false; 
@track showTimer = false; 
@track timerValue = 60; 
recordId
HeroFinCorpImange= myImage;
    SuccsessMessage='';
    ErrorMessage='';
    handleVerifyClick() {
        this.showVerification = false;
        this.showSpinner = true;
        const url = new URL(window.location.href);
        const params = new URLSearchParams(url.search);
        this.recordId = params.get('recordId');
        //alert('record'+this.recordId);
        updateRecord({ recordId: this.recordId })
            .then(result => {
                if (result != null && result.isSuccess) {
                    this.showSpinner = false;
                    this.showOtpSection = true;
                    this.isRegenerateButtonDisabled = true;
                    this.showTimer = true;
                    this.startCountdown(); 
                    if (result.message == CRM_Otp_Is_Sent){
                        this.showToast('Success',CRM_OTP_Sent_Message, 'success'); 
                        updateRecord({ fields: { Id: this.recordId } });
                        }
                    } else {
                        this.ErrorMessage=result.message;
                        this.showSpinner = false;

                    this.showFaluire = true;
                    }
            })
            .catch(error => {
                console.error('Error updating record:', error);
                
            });
    }

    handleInputChange(event) {
    this.otpValue = event.target.value;

}
verifyOTPEvent() {
    verifyOTP({ recId: this.recordId, otpValue: this.otpValue })

    .then(result => {
        if (result != null) {
            if (result == CRM_Match) { 
                this.showOtpSection = false;
                this.SuccsessMessage= CRM_OTP_Success_Message;
                this.showCongratulation = true;
                updateRecord({ fields: { Id: this.recordId } });
            } else if (result == CRM_NotMatch) {
                this.showToast('Error', CRM_OTP_Failed_Message, 'error');
            } else {
                this.showToast('Error', result, 'error');
            }}
        })
        .catch(error => {
            console.error(error);
        })
}

regenerateOTPEvent() { 
        this.isRegenerateButtonDisabled = true;
        this.showTimer = true;
        this.startCountdown(); 
    regenerateOTP({ recId: this.recordId })
      .then(result => {
        if(result != null){
          if (result == CRM_Otp_Is_Sent){
             this.showToast('Success',CRM_OTP_Sent_Message, 'success'); 
             updateRecord({ fields: { Id: this.recordId } });
          } else if (result == CRM_Otp_Is_NOT_Sent) {
                this.showToast('Error',CRM_OTP_Not_Sent_Message, 'error');
            }
        }
        })
        .catch(error => {
            console.error(error);
        })
}

startCountdown() {
        this.timerValue = 60;
        const intervalId = setInterval(() => {
            this.timerValue--;
            if (this.timerValue <= 0) {
                clearInterval(intervalId);
                this.isRegenerateButtonDisabled = false;
                this.showTimer = false;
            }
        }, 1000);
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
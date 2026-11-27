import { LightningElement, track  } from 'lwc';
import myImage from '@salesforce/resourceUrl/crm_password_protection_logo';
import verifyOTP from '@salesforce/apex/CRM_Email_Verification.verifyOTP';
import regenerateOTP from '@salesforce/apex/CRM_Email_Verification.regenerateOTP';
import createEmailUpdateCase from '@salesforce/apex/CRM_FieldSetController.createUnregisteredEmailUpdateCase';
import fetchOpportunityByAppId from '@salesforce/apex/CRM_FieldSetController.fetchOpportunityByAppId';
import generateAndSendEmailOTP from '@salesforce/apex/CRM_Email_Verification.generateAndSendEmailOTP';
import apexverifyEmailOTP from '@salesforce/apex/CRM_Email_Verification.verifyEmailOTP';
import CRM_Otp_Is_Sent from '@salesforce/label/c.CRM_Otp_Is_Sent';
import CRM_Match from '@salesforce/label/c.CRM_Match';
import CRM_Verify_OTP_Button from '@salesforce/label/c.CRM_Verify_OTP_Button';
import CRM_Regenerate_OTP from '@salesforce/label/c.CRM_Regenerate_OTP';
import CRM_Try_again_in from '@salesforce/label/c.CRM_Try_again_in';
import CRM_seconds_LWC_Label from '@salesforce/label/c.CRM_seconds_LWC_Label';


export default class CRM_Retail_Unregistered_Email extends LightningElement {
     HeroFinCorpImange1= myImage;
     isChecked = false;
     showForm = true;
     showLoandetail = false;
     loanId = '';
     oppId ='';
     email = '';
     errorMessage = '';
     showConfirmation = false;
    existingEmail = '';
    showOtpScreen = false;
    smsOtp = '';
    emailOtp = '';
    @track showTimer = false; 
    @track showSpinner = false;
    @track otpValue = ''; 
    @track timerValue = 30;
    otpExpiryDuration = 120;//2 minutes
    smsOtpGeneratedTime = null;
    emailOtpGeneratedTime = null;
    smsVerified = false;
    emailVerified = false;
    smsSuccessMessage = '';
    emailSuccessMessage = '';
    smsTimer = 30;
    emailTimer = 30;
    showSmsTimer = false;
    showEmailTimer = false;
    isSmsRegenerateDisabled = true;
    isEmailRegenerateDisabled = true;
    accountId='';
    phone='';
    label = {
        CRM_Verify_OTP_Button,
        CRM_Regenerate_OTP,
        CRM_Try_again_in,
        CRM_seconds_LWC_Label,

    };

    get isDisabled() {
        return !this.isChecked;
    }

    handleCheckbox(event) {
        this.isChecked = event.target.checked;
    }

    handleProceed() {
        this.showLoandetail = true;
        this.showForm = false;
        this.showConfirmation = false;
        this.errorMessage = '';
    }
   handleLoanId(event) {
        let value = event.target.value.replace(/\D/g, '');

        this.loanId = value;
        event.target.value = value;

        const input = event.target;

        if (!value) {
            input.setCustomValidity('Loan ID is required');
        } else {
            input.setCustomValidity('');
        }

        input.reportValidity();
    }
    restrictToNumbers(event) {
        if (!/[0-9]/.test(event.key)) {
            event.preventDefault();
        }
    }
     handleEmail(event) {
        let value = (event.target.value || '').toLowerCase().trim();
        this.email = value;
        event.target.value = value;
        const input = event.target;
        const emailRegex = /^[a-z0-9._%+-]+@[a-z0-9-]+(\.[a-z0-9-]+)+$/;
        if (!value) {
            input.setCustomValidity('Email is required');
        } 
        else if (!emailRegex.test(value)) {
            input.setCustomValidity('Enter a valid email address');
        } 
        else if (value.includes('herofincorp')) {
            input.setCustomValidity('Hero FinCorp email addresses are not allowed');
        } 
        else {
            input.setCustomValidity('');
        }

        input.reportValidity();
    }
    get isFormInvalid() {
        const isLoanValid =
        this.loanId && /^\d+$/.test(this.loanId);

        const emailRegex = /^[a-z0-9._%+-]+@[a-z0-9-]+(\.[a-z0-9-]+)+$/;
        const isEmailValid =
            this.email &&
            emailRegex.test(this.email) &&
            !this.email.includes('herofincorp');

        return !(isLoanValid && isEmailValid);
    }
    showError(msg) {
    this.errorMessage = msg;
    }
     handleSubmit() {
        if (this.showSpinner) return;
        this.showSpinner = true;
        this.errorMessage = '';
        fetchOpportunityByAppId({ appId: this.loanId })
        .then(result => {
            console.log('Opportunity Found:', result);
            const opp = result.opportunity;
            this.accountId = opp.Account?.Id;
            this.phone = opp.Account?.Phone;
            this.oppId = opp.Id;
            const existingEmail = opp.Account?.PersonEmail;
            const enteredEmail = this.email?.toLowerCase()?.trim();
            const dbEmail = existingEmail?.toLowerCase()?.trim();
             if (dbEmail && enteredEmail === dbEmail) {
                this.showError('This email is already registered for your loan');
                this.showConfirmation = false;
                return;
            }
            this.existingEmail = existingEmail || 'No email available';
            this.showLoandetail = false;
            this.showForm = false;
            this.showConfirmation = true;
        console.log('Sending appId:', this.loanId, typeof this.loanId);
        })
        .catch(error => {
            const message = error.body?.message || 'Something went wrong';

            this.showError(message);
        })
        .finally(() => {
            this.showSpinner = false;
        });
    }
    handleYes() {
    this.showConfirmation = false;
    this.showLoandetail = false;
    this.showForm = false;
    this.showOtpScreen = true;
    regenerateOTP({ recId: this.accountId });
    generateAndSendEmailOTP({ accId: this.accountId, email: this.email });
    this.smsOtpGeneratedTime = new Date();
    this.emailOtpGeneratedTime = new Date();
    this.startSmsTimer();
    this.startEmailTimer();
    }
    handleNo() {
    this.showConfirmation = false;
    this.showLoandetail = false;
    this.showForm = false;
    this.showThankYou = true;
    }
   get isSmsVerifyDisabled() {
        return this.smsOtp.length !== 6 || this.smsVerified;
    }

    get isEmailVerifyDisabled() {
        return this.emailOtp.length !== 6 || this.emailVerified;
    }
    handleSmsOtp(event) {
        this.smsOtp = event.target.value.replace(/\D/g, '').slice(0, 6);
        event.target.value = this.smsOtp;
    }

    handleEmailOtp(event) {
        this.emailOtp = event.target.value.replace(/\D/g, '').slice(0, 6);
        event.target.value = this.emailOtp;
    }
   verifySmsOtp() {
       this.errorMessage = '';
       this.smsSuccessMessage = ''

        if (this.smsOtp.length !== 6) {
            this.showError('Enter valid SMS OTP');
            return;
        }
         if (this.isOtpExpired(this.smsOtpGeneratedTime)) {
            this.showError('SMS OTP expired. Please regenerate.');
            this.smsOtp = '';
            return;
        }

        verifyOTP({
            recId: this.accountId,
            otpValue: this.smsOtp
        })
        .then(result => {
            if (result === CRM_Match) {
                this.showSmsTimer = false;
                this.smsVerified = true;
                this.smsSuccessMessage = 'SMS OTP verified successfully';
                this.errorMessage = '';

            } else {
                this.showError('Invalid SMS OTP');
            }
        });
    }
    verifyEmailOtp() {
        this.errorMessage = '';
        this.emailSuccessMessage = '';

        if (this.emailOtp.length !== 6) {
            this.showError('Enter valid Email OTP');
            return;
        }
        if (this.isOtpExpired(this.emailOtpGeneratedTime)) {
            this.showError('Email OTP expired. Please regenerate.');
            this.emailOtp = '';
            return;
        }

        apexverifyEmailOTP({
            accId: this.accountId,
            otpValue: this.emailOtp
        })
        .then(result => {
            if (result === CRM_Match) {

                this.emailVerified = true;
                this.emailSuccessMessage = 'Email OTP verified successfully';
                this.errorMessage = '';
                this.showEmailTimer = false;

            } else {
                this.showError('Invalid Email OTP');
            }
        });
    }
    /*verifyOtpCommon() {

        const otpToVerify = this.smsOtp || this.emailOtp;

        if (!otpToVerify || otpToVerify.length !== 6) {
            this.showError('Enter valid OTP');
            return;
        }

        verifyOTP({
            recId: this.accountId,   // ✅ FIXED
            otpValue: otpToVerify
        })
        .then(result => {
            if (result === CRM_Match) {

                // mark BOTH as verified (since single OTP)
                this.smsVerified = true;
                this.emailVerified = true;

            } else {
                this.showError('Invalid OTP');
            }
        })
        .catch(() => {
            this.showError('Verification failed');
        });
    }*/
    regenerateSmsOtp() {
        this.isSmsRegenerateDisabled = true;
        this.startSmsTimer();
        this.errorMessage = '';
        this.smsSuccessMessage = '';

        regenerateOTP({ recId: this.accountId })
        .then(result => {
                if (result === CRM_Otp_Is_Sent) {
                    this.smsOtpGeneratedTime = new Date();
                    this.smsVerified = false;
                    this.smsOtp = '';
                    this.smsSuccessMessage = 'SMS OTP sent successfully';
                } else {
                    this.showError('Failed to send SMS OTP');
                }
            })
            .catch(error => {
                let message = error?.body?.message || 'Failed to send SMS OTP';
                this.showError(message);
            });
    }
    regenerateEmailOtp() {
        this.isEmailRegenerateDisabled = true;
        this.startEmailTimer();
        this.errorMessage = '';
        this.emailSuccessMessage = '';

        generateAndSendEmailOTP({ accId: this.accountId, email: this.email })
            .then(result => {
                if (result === CRM_Otp_Is_Sent) {
                     this.emailOtpGeneratedTime = new Date();
                    this.emailVerified = false;
                    this.emailOtp = '';
                    this.emailSuccessMessage = 'Email OTP sent successfully';
                } else {
                    this.showError('Failed to send Email OTP');
                }
            })
            .catch(error => {
                let message = error?.body?.message || 'Failed to send Email OTP';
                this.showError(message);
            });
    }
    get showSmsTimerText() {
        return this.showSmsTimer && !this.smsVerified;
    }
    get showEmailTimerText() {
        return this.showEmailTimer && !this.emailVerified;
    }
    startSmsTimer() {
        this.smsTimer = 30;
        this.showSmsTimer = true;
        this.isSmsRegenerateDisabled = true;

        const interval = setInterval(() => {
            this.smsTimer--;

            if (this.smsTimer <= 0) {
                clearInterval(interval);
                this.isSmsRegenerateDisabled = false;
                this.showSmsTimer = false;
            }
        }, 1000);
    }
    startEmailTimer() {
        this.emailTimer = 30;  
        this.showEmailTimer = true;
        this.isEmailRegenerateDisabled = true;

        const interval = setInterval(() => {
            this.emailTimer--;

            if (this.emailTimer <= 0) {
                clearInterval(interval);
                this.isEmailRegenerateDisabled = false;
                this.showEmailTimer = false;
            }
        }, 1000);
    }
   handleOtpSubmit() {
        console.log('SMS OTP:', this.smsOtp);
        console.log('Email OTP:', this.emailOtp);
        if (this.showSpinner) return;
        this.showSpinner = true;
        this.errorMessage = '';

        createEmailUpdateCase({
            accountId: this.accountId,
            loanId: this.oppId,
            newEmail: this.email,
            phone: this.phone
        })
        .then(caseId => {
            if (!caseId) {
                this.showError('Case was not created. Please try again.');
                return;
            }

            console.log('Case Created:', caseId);
            this.createdCaseId = caseId;
            this.showOtpScreen = false;
            this.showfinalThankYou = true; 

        })
        .catch(error => {

            console.error('ERROR:', JSON.stringify(error));

            let message = 'Failed Please try again.';

            if (error?.body?.message) {
                message = error.body.message;
            } else if (error?.message) {
                message = error.message;
            }

            this.showError(message);
        })
        .finally(() => {   
            this.showSpinner = false;
        });
    }
    isOtpExpired(generatedTime) {
        if (!generatedTime) return true;

        const now = new Date();
        const diffInSeconds = (now.getTime() - generatedTime.getTime()) / 1000;

        return diffInSeconds > this.otpExpiryDuration;
    }
    get smsStatusIcon() {
        return this.smsVerified ? '✅' : '❌';
    }

    get emailStatusIcon() {
        return this.emailVerified ? '✅' : '❌';
    }

    get smsStatusClass() {
        return this.smsVerified ? 'status success' : 'status error';
    }

    get emailStatusClass() {
        return this.emailVerified ? 'status success' : 'status error';
    }
    get isSubmitVisible() {
    return this.smsVerified && this.emailVerified && !this.showSpinner;
}
}
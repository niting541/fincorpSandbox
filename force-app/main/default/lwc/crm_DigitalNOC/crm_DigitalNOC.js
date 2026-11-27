import { LightningElement, wire } from 'lwc';
import { CurrentPageReference } from 'lightning/navigation';

import logo from '@salesforce/resourceUrl/crm_password_protection_logo';

import getPageState from '@salesforce/apex/CRM_DigitalNOC.getPageState';
import submitVehicleDetails from '@salesforce/apex/CRM_DigitalNOC.submitVehicleDetails';

export default class Crm_DigitalNOC extends LightningElement {

    logoUrl = logo;

    recordId;

    // Vehicle details
    vehicleRegistrationNo = '';
    chassisNo = '';
    engineNo = '';

    // File upload details
    frontUploaded = false;
    backUploaded = false;

    frontFileName = '';
    backFileName = '';

    acceptedFormats = ['.pdf', '.jpg', '.jpeg', '.png'];

    // Page states
    canSubmit = false;
    alreadySubmitted = false;
    expired = false;

    isLoading = true;
    isSubmitting = false;

    errorMessage = '';
    successMessage = '';

    // Upload tokens
    get frontUploadToken() {
        return this.recordId ? this.recordId + ':FRONT' : '';
    }

    get backUploadToken() {
        return this.recordId ? this.recordId + ':BACK' : '';
    }

    // Submit button validation
    get isSubmitDisabled() {
        return (
            !this.vehicleRegistrationNo ||
            !this.chassisNo ||
            !this.engineNo ||
            !this.frontUploaded ||
            !this.backUploaded ||
            this.isSubmitting
        );
    }

    // Get Case Id from URL
    @wire(CurrentPageReference)
    getPageReference(pageReference) {

        const id = pageReference?.state?.recordId;

        if (id && id !== this.recordId) {
            this.recordId = id;
            this.loadPageState();
        }
    }

    // Validate public link and Case
    async loadPageState() {

        this.isLoading = true;
        this.errorMessage = '';
        this.successMessage = '';

        try {

            const result = await getPageState({
                recordId: this.recordId
            });

            this.canSubmit = result.canSubmit;
            this.alreadySubmitted = result.alreadySubmitted;
            this.expired = result.expired;

            if (this.expired) {
                this.errorMessage = result.message;
            }

            if (
                !this.canSubmit &&
                !this.alreadySubmitted &&
                !this.expired
            ) {
                this.errorMessage = result.message;
            }

        } catch (error) {

            this.errorMessage =
                error?.body?.message ||
                'Unable to validate this link. Please contact Customer Care.';

        } finally {
            this.isLoading = false;
        }
    }

    // Vehicle Registration Number
    // Only A-Z and 0-9, maximum 12 characters
    handleVehicleRegChange(event) {

        const input = event.target;
        const value = input.value.toUpperCase();

        input.value = value;

        const regex = /^[A-Z0-9]{1,12}$/;

        if (!value) {
            input.setCustomValidity(
                'Vehicle Registration Number is required.'
            );
        } else if (!regex.test(value)) {
            input.setCustomValidity(
                'Only A-Z and 0-9 characters are allowed. Maximum 12 characters.'
            );
        } else {
            input.setCustomValidity('');
        }

        input.reportValidity();
        this.vehicleRegistrationNo = value;
    }

    // Chassis Number
    // 10 to 17 characters
    // I, O and Q are not allowed
    handleChassisNoChange(event) {

        const input = event.target;
        const value = input.value.toUpperCase();

        input.value = value;

        const regex = /^[A-HJ-NPR-Z0-9]{10,17}$/;

        if (!value) {
            input.setCustomValidity(
                'Chassis Number is required.'
            );
        } else if (!regex.test(value)) {
            input.setCustomValidity(
                'Chassis Number must contain 10 to 17 characters. I, O and Q are not allowed.'
            );
        } else {
            input.setCustomValidity('');
        }

        input.reportValidity();
        this.chassisNo = value;
    }

    // Engine Number
    // 5 to 20 characters
    // Only A-Z and 0-9
    handleEngineNoChange(event) {

        const input = event.target;
        const value = input.value.toUpperCase();

        input.value = value;

        const regex = /^[A-Z0-9]{5,20}$/;

        if (!value) {
            input.setCustomValidity(
                'Engine Number is required.'
            );
        } else if (!regex.test(value)) {
            input.setCustomValidity(
                'Engine Number must contain 5 to 20 characters. Only A-Z and 0-9 are allowed.'
            );
        } else {
            input.setCustomValidity('');
        }

        input.reportValidity();
        this.engineNo = value;
    }

    // RC Front Upload
    handleFrontUploadFinished(event) {

        const files = event.detail.files || [];

        if (files.length > 0) {
            this.frontUploaded = true;
            this.frontFileName = files[0].name;
        }
    }

    // RC Back Upload
    handleBackUploadFinished(event) {

        const files = event.detail.files || [];

        if (files.length > 0) {
            this.backUploaded = true;
            this.backFileName = files[0].name;
        }
    }

    // Submit vehicle details
    async handleSubmit() {

        const inputs = this.template.querySelectorAll(
            'lightning-input'
        );

        let isValid = true;

        inputs.forEach(input => {

            if (!input.reportValidity()) {
                isValid = false;
            }

        });

        if (!isValid || this.isSubmitDisabled) {
            return;
        }

        this.isSubmitting = true;
        this.errorMessage = '';
        this.successMessage = '';

        try {

            const result = await submitVehicleDetails({

                recordId: this.recordId,

                vehicleRegistrationNo:
                    this.vehicleRegistrationNo,

                chassisNo:
                    this.chassisNo,

                engineNo:
                    this.engineNo

            });

            if (result === 'ALREADY_SUBMITTED') {

                this.alreadySubmitted = true;
                this.canSubmit = false;

                return;
            }

            if (result === 'SUCCESS') {

                this.successMessage =
                    'Details submitted successfully.';

                this.canSubmit = false;
                this.alreadySubmitted = false;
            }

        } catch (error) {

            this.errorMessage =
                error?.body?.message ||
                'Unable to submit the details. Please try again.';

        } finally {

            this.isSubmitting = false;
        }
    }
}
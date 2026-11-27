import { LightningElement, api, track } from 'lwc';
import myImage from '@salesforce/resourceUrl/CRM_HeroFinCorpLogoDocumentGen';
import updateCase from '@salesforce/apex/CRM_Update_PDD_Details.updateCase';
import CRM_File_Upload_Size_Limit_Message_Label from '@salesforce/label/c.CRM_File_Upload_Size_Limit_Message_Label';
import CRM_Message_Error_Label from '@salesforce/label/c.CRM_Message_Error_Label';
import CRM_Engine_Number_Label from '@salesforce/label/c.CRM_Engine_Number_Label';
import CRM_Chassis_Number_Label from '@salesforce/label/c.CRM_Chassis_Number_Label';
import CRM_Vehicle_Registration_Number_Label from '@salesforce/label/c.CRM_Vehicle_Registration_Number_Label';
import CRM_Submit from '@salesforce/label/c.CRM_Submit';
import PDD_Update_Attachment_File_Label from '@salesforce/label/c.PDD_Update_Attachment_File_Label';
import PDD_File_Size_Limit from '@salesforce/label/c.PDD_File_Size_Limit';
import CRM_Success_Message from '@salesforce/label/c.CRM_Success_Message';
import CRM_Close from '@salesforce/label/c.CRM_Close';
import CRM_Required_field_Error_Message from '@salesforce/label/c.CRM_Required_field_Error_Message';
import CRM_Update_Pdd_Accepted_File_Type from '@salesforce/label/c.CRM_Update_Pdd_Accepted_File_Type';
import CRM_Constant_Error from '@salesforce/label/c.CRM_Constant_Error';
import CRM_error_Label from '@salesforce/label/c.CRM_error_Label';
import CRM_success_Label from '@salesforce/label/c.CRM_success_Label';

export default class CRM_Update_PDD_Details extends LightningElement {
    @api recordId;
    engineNumber = '';
    chassisNumber = '';
    vehicleRegistrationNumber = '';
    @track file = {};
    showSpinner = false;
    CRM_Engine_Number_Label = CRM_Engine_Number_Label;
    CRM_Vehicle_Registration_Number_Label = CRM_Vehicle_Registration_Number_Label;
    CRM_Chassis_Number_Label = CRM_Chassis_Number_Label;
    CRM_Submit = CRM_Submit;
    PDD_Update_Attachment_File_Label = PDD_Update_Attachment_File_Label;
    FILE_SIZE_LIMIT = PDD_File_Size_Limit;
    success = CRM_Success_Message;
    Close = CRM_Close;
    acceptedFileType = CRM_Update_Pdd_Accepted_File_Type;
    Error = CRM_Constant_Error;
    errorLabel = CRM_error_Label;
    successLabel = CRM_success_Label;
    HeroFinCorpImange = myImage;
    showToast = false;
    toastData = {
        "title" : '',
        "message" : '',
        "iconName" : '',
        "class" : ''
    }
    

    handleInputChange(event) {
        if (event.target.label == this.CRM_Engine_Number_Label) {
            this.engineNumber = event.target.value;
        } else if (event.target.label == this.CRM_Chassis_Number_Label) {
            this.chassisNumber = event.target.value;
        } else if (event.target.label == this.CRM_Vehicle_Registration_Number_Label) {
            this.vehicleRegistrationNumber = event.target.value;
        }
    }

    isInputValid() {
        let isValid = true;
        let inputFields = this.template.querySelectorAll('.validate');
        inputFields.forEach(inputField => {
            inputField.value = inputField.value.trim();
            if (!inputField.checkValidity()) {
                inputField.reportValidity();
                isValid = false;
            }
        });
        if (!this.file || this.file == {} || Object.keys(this.file).length == 0) {
            this.checkFileUploaderValidity();
            isValid = false;
        }
        return isValid;
    }

    handleSubmit(event) {
        let validCheck = this.isInputValid();
        if (!validCheck) {
            return;
        }
        this.showSpinner = true;
        let dataToPass = {};
        dataToPass = {
            'regNo': this.vehicleRegistrationNumber,
            'engNO': this.engineNumber,
            'chesNo': this.chassisNumber,
            'caseid': this.recordId,
            'fileName': this.file.name,
            'base64Data': this.file.base64Data
        };
        try {
            updateCase({
                    'jsonInputParms': JSON.stringify(dataToPass)
                })
                .then(result => {
                    if (result.isSuccess) {
                        this.showSpinner = false;
                        this.showToastEventMessage(this.success, result.message, this.successLabel);
                    } else {
                        this.showSpinner = false;
                        this.showToastEventMessage(this.Error, result.message, this.errorLabel);
                    }
                })
                .catch((error) => {
                    this.showSpinner = false;
                    console.log('error => ' + JSON.stringify(error));
                    this.showToastEventMessage(this.Error, CRM_Message_Error_Label, this.errorLabel);
                });
                this.resetValues();
        } catch (error) {
            console.log('error => ' + JSON.stringify(error));
        }
    }

    handleUploadFinished(event) {
        let fileobj = event.detail.files[0];
        if (fileobj && fileobj.size > this.FILE_SIZE_LIMIT) {
            this.showToastEventMessage(this.Error, CRM_File_Upload_Size_Limit_Message_Label, this.errorLabel);
        } else {
            const reader = new FileReader();
            reader.onloadend = () => {
                const base64Data = reader.result.split(',')[1]; // Extract Base64 data from result
                this.file.name = fileobj.name;
                this.file.base64Data = base64Data;
                this.checkFileUploaderValidity();
            };
            reader.readAsDataURL(fileobj);
        }
    }

    resetValues() {
        this.engineNumber = '';
        this.vehicleRegistrationNumber  = '';
        this.chassisNumber  = '';
        this.file = {};
    }

    handleRemovePill() {
        this.file = {};
    }
    
    checkFileUploaderValidity() {
        let inputFields = this.template.querySelector('lightning-input.validate.inputFile');
        if (!this.file || this.file == {} || Object.keys(this.file).length == 0) {
            let inputFields = this.template.querySelector('lightning-input.validate.inputFile');
            inputFields.setCustomValidity(CRM_Required_field_Error_Message);
            inputFields.reportValidity();
        } else {
            inputFields.setCustomValidity('');
            inputFields.reportValidity();
        }
        inputFields.reportValidity();
    }

    showToastEventMessage(title, message, variant) {
        const iconPrefix = 'utility:';
        const classPrefix = 'slds-notify slds-notify_toast slds-theme_';
        this.showToast = true;
        this.toastData.title = title;
        this.toastData.message = message;
        this.toastData.iconName = iconPrefix + variant;
        this.toastData.class = classPrefix + variant;

        // Automatically hide the toast after 3 seconds
        setTimeout(() => {
            this.showToast = false;
        }, 3000);
    }
}
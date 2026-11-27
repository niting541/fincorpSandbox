import { LightningElement, track } from 'lwc';
import createCase from '@salesforce/apex/CRM_DocumentCtrl.createCase';
import CRM_CASEID from '@salesforce/label/c.CRM_CASEID';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { NavigationMixin } from 'lightning/navigation';
import { CloseActionScreenEvent } from 'lightning/actions';
import CRM_Toast_Message_Duration from '@salesforce/label/c.CRM_Toast_Message_Duration';
import CRM_QR_Code_Web_Form_Success from '@salesforce/label/c.CRM_QR_Code_Web_Form_Success';
import CRM_Records_created_Success from '@salesforce/label/c.CRM_Records_created_Success';
import CRM_Origin_HO_WalkIn	 from '@salesforce/label/c.CRM_Origin_HO_WalkIn';
import CRM_Source_Customer	 from '@salesforce/label/c.CRM_Source_Customer';
import CRM_QR_Code_Web_Form_Error_Message from '@salesforce/label/c.CRM_QR_Code_Web_Form_Error_Message';
import CRM_error_Label from '@salesforce/label/c.CRM_error_Label';
import CRM_Error from '@salesforce/label/c.CRM_Error';
import CRM_Visitor_Name_Label from '@salesforce/label/c.CRM_Visitor_Name_Label';
import 	CRM_Email_Address_Label	from '@salesforce/label/c.CRM_Email_Address_Label';
import CRM_Mobile_Number_Label from '@salesforce/label/c.CRM_Mobile_Number_Label';
import CRM_Application_Id_Label	from '@salesforce/label/c.CRM_Application_Id_Label';
import CRM_Subject_Label from '@salesforce/label/c.CRM_Subject_Label';
import CRM_Describe_Concern_label from '@salesforce/label/c.CRM_Describe_Concern_label';
import hfclImage from '@salesforce/resourceUrl/CRM_HeroFinCorpLogoDocumentGen';

export default class Crm_QRCode_Web_Form extends NavigationMixin(LightningElement) {
    label = {
        CRM_Visitor_Name_Label,
        CRM_Email_Address_Label,
        CRM_Mobile_Number_Label,
        CRM_Application_Id_Label,
        CRM_Subject_Label,
        CRM_Describe_Concern_label
    };
    @track visitorName = '';
    @track emailAddress = '';
    @track mobileNumber = '';
    @track subject = '';
    @track describeConcern = '';
    @track applicationId = '';
    @track disableButton;
    @track size = 6;
    @track size12 = 12;
    HeroFinCorpImange= hfclImage;

    // Error messages
    @track errors = {
        visitorName: '',
        mobileNumber: '',
        subject: '',
        describeConcern: ''
    };

    handleInputChange(event) {
        const field = event.target.name;
        this[field] = event.target.value;
    }

    handleSubmit() {

        if (!this.visitorName || !this.mobileNumber || !this.subject || !this.describeConcern) {
            console.log('Error fill all the details');
            this.errorToast();

        }
        else{
            this.disableButton = true;
        }

        const caseData = {
            visitorName: this.visitorName,
            emailAddress: this.emailAddress,
            mobileNumber: this.mobileNumber,
            subject: this.subject,
            describeConcern: this.describeConcern,
            applicationId: this.applicationId,
            Origin: CRM_Origin_HO_WalkIn,
            source: CRM_Source_Customer
        };
        console.log('Successfully created Case');
        createCase({ caseDetails: caseData })
            .then(result => {
                console.log('Successfully created Case');
                this.dispatchEvent(new CloseActionScreenEvent);
                this.showToast(result);
                this.clearForm();
                
                
            }).catch(e => this.error = e);
            
    }


    showToast(result) {
        try {
            const event = new ShowToastEvent({
                title: CRM_QR_Code_Web_Form_Success,
                message: result,
                messageTemplate: CRM_Records_created_Success,
                duration: CRM_Toast_Message_Duration,
            });
            this.dispatchEvent(event);
        } catch (e) {
            this.error = e;
        }
    }
    errorToast() {
        const event = new ShowToastEvent({
            title: CRM_Error,
            message: CRM_QR_Code_Web_Form_Error_Message,
            variant: CRM_error_Label,
        });
        this.dispatchEvent(event);
    }

    clearForm() {
        this.visitorName = '';
        this.emailAddress = '';
        this.mobileNumber = '';
        this.subject = '';
        this.describeConcern = '';
        this.applicationId = '';
        this.errors = {
            visitorName: '',
            mobileNumber: '',
            subject: '',
            describeConcern: ''
        };
        this.disableButton = false;
    }

}
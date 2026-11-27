import { LightningElement, api } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { NavigationMixin } from 'lightning/navigation';
import uploadFiles from '@salesforce/apex/CRM_FileUploaderService.uploadFiles';
import getUploadedFiles from '@salesforce/apex/CRM_FileUploaderService.getUploadedFiles';
import CRM_Aadhar_Msg from '@salesforce/label/c.CRM_Aadhar_Msg';
import CRM_Uploader_Msg from '@salesforce/label/c.CRM_Uploader_Msg';
import CRM_Aadhar_Warning_Msg from '@salesforce/label/c.CRM_Aadhar_Warning_Msg';
import CRM_Uploaded_Linked_To_Case from '@salesforce/label/c.CRM_Uploaded_Linked_To_Case';
import CRM_Failed from '@salesforce/label/c.CRM_Failed';

const MAX_SIZE = 5 * 1024 * 1024; // 5MB

const ALLOWED_EXTENSIONS = ['pdf', 'jpg', 'jpeg', 'png', 'tiff', 'img'];

export default class FileUploadAadhaarControl extends NavigationMixin(LightningElement) {
    aadharMsg = CRM_Aadhar_Msg;
    uploaderMsg = CRM_Uploader_Msg;
    aadharWarningMsg = CRM_Aadhar_Warning_Msg;
    uploadedLinkToCase = CRM_Uploaded_Linked_To_Case;
    failure = CRM_Failed;

    @api recordId;
    doesNotHaveAadhaar = false;

    acceptedFormats = ALLOWED_EXTENSIONS.map(ext => '.' + ext);

    uploadedFiles = [];
    previewFiles = [];

    connectedCallback() {
        this.loadFiles();
    }

    handleAadhaarCheckbox(event) {
        this.doesNotHaveAadhaar = event.target.checked;
    }

    handleCustomFileChange(event) {
        const file = event.target.files[0];
        if (!file) return;

        const fileExt = file.name.split('.').pop().toLowerCase();

        if (!ALLOWED_EXTENSIONS.includes(fileExt)) {
            this.showError('Invalid File Type', `Files of type .${fileExt} are not allowed.`);
            return;
        }

        if (file.size > MAX_SIZE) {
            this.showError('Upload Blocked', this.aadharWarningMsg);
            return;
        }

        const reader = new FileReader();
        reader.onload = () => {
            const base64 = reader.result.split(',')[1];
            this.uploadFileToApex(file.name, base64, !this.doesNotHaveAadhaar);
        };
        reader.onerror = error => {
            this.showError('File Read Error', error.message);
        };
        reader.readAsDataURL(file);
    }

    uploadFileToApex(fileName, base64Data, hasAadhaar) {
        uploadFiles({
            fileList: [{ fileName, base64Data }],
            parentId: this.recordId,
            hasAadhaar
        })
        .then(() => {
            this.showSuccess(fileName);
            this.loadFiles();
        })
        .catch(error => {
            this.showError(this.failure, error?.body?.message || error.message);
        });
    }

    loadFiles() {
        getUploadedFiles({ parentId: this.recordId })
            .then(data => {
                const sorted = data
                    .map(file => ({
                        Id: file.Id,
                        Title: file.Title,
                        FileType: file.FileType || 'UNKNOWN',
                        sizeKb: (file.ContentSize / 1024).toFixed(0),
                        CreatedDate: file.CreatedDate,
                        fileUrl: `/sfc/servlet.shepherd/version/download/${file.Id}`
                    }))
                    .sort((a, b) => new Date(b.CreatedDate) - new Date(a.CreatedDate));

                this.uploadedFiles = sorted;
                this.previewFiles = sorted.slice(0, 5); // Latest 5
            })
            .catch(error => {
                console.error(this.failure, error);
            });
    }

    handleViewAll() {
        this[NavigationMixin.Navigate]({
            type: 'standard__recordRelationshipPage',
            attributes: {
                recordId: this.recordId,
                objectApiName: 'Case',
                relationshipApiName: 'AttachedContentDocuments',
                actionName: 'view'
            },
            state: {
                nooverride: '1'
            }
        });

        // Workaround: Hide "Add Files" button using injected style
        setTimeout(() => {
            const style = document.createElement('style');
            style.innerText = `
                a[title="Add Files"],
                div[title="Add Files"] {
                    display: none !important;
                }
            `;
            document.head.appendChild(style);
        }, 1500);
    }

    showSuccess(fileName) {
        this.dispatchEvent(new ShowToastEvent({
            title: 'Success',
            message: `${fileName} ${this.uploadedLinkToCase}`,
            variant: 'success'
        }));
    }

    showError(title, message) {
        this.dispatchEvent(new ShowToastEvent({
            title,
            message,
            variant: 'error'
        }));
    }
}
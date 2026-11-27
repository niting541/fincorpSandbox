import { LightningElement,track, api } from 'lwc';
import { FlowAttributeChangeEvent, FlowNavigationNextEvent, FlowNavigationBackEvent } from 'lightning/flowSupport';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { deleteRecord } from 'lightning/uiRecordApi';
import getFileSize from '@salesforce/apex/CRM_FileUploaderClass.getFileSize';
import CRM_MAX_FILE_SIZE_MB from '@salesforce/label/c.CRM_MAX_FILE_SIZE_MB';

export default class Crm_Custom_File_Upload extends LightningElement {
    @api fileUpload;
    @api fileUploadList;
    @api isSingleFile = false;
    @api isFileUploadOptional = false;
    @track fileData = '';
    @track fileDataList = [];
    @api userId;
    @api recordIds; 
    @track uploadedFiles = []; // Array of objects for the pill container UI
    documentIds = [];
    @track stagedFileName = '';
    @api stagedDocumentId = '';
    MAX_FILE_SIZE = parseFloat(CRM_MAX_FILE_SIZE_MB) * 1024 * 1024;
    get acceptedFormats() {
        return ['.xlsx', '.xls', '.csv', '.png', '.jpeg', '.jpg', '.doc', '.docx', '.pdf'];
    }

    openfileUpload(event) {
        if (event.target.files.length > 0) {
            for (let i = 0; i < event.target.files.length; i++) {
                const file = event.target.files[i];
                let reader = new FileReader();
                reader.onload = () => {
                    let base64 = reader.result.split(',')[1];
                    this.fileData = {
                        'Title': file.name,
                        'name': file.name,
                        'label': file.name,
                        'VersionData': base64,
                    }
                    this.fileDataList.push(this.fileData);
                }
                reader.readAsDataURL(file);
            }
        }
    }

    handleClick() {
           if(this.fileDataList.length > 0){
                const attributeChangeEvent = new FlowAttributeChangeEvent('fileUploadList', this.fileDataList);
                this.dispatchEvent(attributeChangeEvent);
                const nextNavigationEvent = new FlowNavigationNextEvent();
                this.dispatchEvent(nextNavigationEvent);
               } else {
                    const nextNavigationEvent = new FlowNavigationNextEvent();
                    this.dispatchEvent(nextNavigationEvent);
                   // this.template.querySelector('[data-id="message"]').setError('*Please Attach File');
            } 
    }

    handleItemRemove(event) {
        //const name = event.detail.item.name;
        const index = event.detail.index;
        this.fileDataList.splice(index, 1);
    }
    
    handleItemRemoveSingle(){
        deleteRecord(this.uploadedFiles[0].documentId);
        this.uploadedFiles = [];
        this.stagedDocumentId = '';
    }

    handleBack() {
        const backEvent = new FlowNavigationBackEvent();
        this.dispatchEvent(backEvent);
    }

    async handleUploadFinished(event) {
        const uploadedFile = event.detail.files[0];
        this.fileDataList.push(this.uploadedFile);
        const file = event.detail.files[0];
        const docId = file.documentId;
        console.log('stagedDocumentId: ', this.stagedDocumentId);
        console.log('this.MAX_FILE_SIZE: ', this.MAX_FILE_SIZE);


        const sizeInBytes = await getFileSize({ documentId: docId });
        console.log('uploadedFile.size: ', sizeInBytes);

        // 1. Check if the file exceeds 4MB
        if (sizeInBytes > this.MAX_FILE_SIZE) {
            
            this.dispatchEvent(new ShowToastEvent({
                title: 'Error',
                message: 'File is too large. Maximum size allowed is 4.5MB',
                variant: 'error'
            }));
            // Delete the file from Salesforce immediately
            deleteRecord(uploadedFile.documentId);
            return;
        }
            this.uploadedFiles = [];
            // Add to the UI pill container
            this.uploadedFiles.push({
                type: 'icon',
                iconName: 'doctype:attachment',
                name: uploadedFile.documentId, 
                label: uploadedFile.name,
                documentId: uploadedFile.documentId
            });

        this.stagedDocumentId = uploadedFile.documentId;
        this.stagedFileName = uploadedFile.name;

        this.dispatchEvent(new ShowToastEvent({
            title: 'File Staged',
            message: uploadedFile.name + ' is ready.',
            variant: 'success'
        }));
        
    }
}
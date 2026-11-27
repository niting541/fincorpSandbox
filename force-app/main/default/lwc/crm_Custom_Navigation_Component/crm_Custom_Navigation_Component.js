import { LightningElement, api, track } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import upsertCase from '@salesforce/apex/CRM_CaseTriggerExecution.upsertCase';
import { FlowAttributeChangeEvent, FlowNavigationNextEvent } from 'lightning/flowSupport';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

export default class Crm_Custom_Navigation_Component extends LightningElement {

    @api recordId;
    @api isDebugging;
    @track target = '_self';
    @api caseRecord;
    @api caseIdOutput;
    @api statusOutput;
    @api errorMessageOutput;
    @track caseRecordId;
    @track isLoading = true;

    connectedCallback() {
        if (!this.isDebugging) {
            const completeURL = `${window.location.origin}/${this.recordId}`;
            //window.open(completeURL, this.target);
            setTimeout(() => {
            window.open(completeURL, this.target);
            }, 2000);
        }
    }
}
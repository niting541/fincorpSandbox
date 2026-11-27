import { LightningElement, api } from 'lwc';
import getPendingWith from '@salesforce/apex/CRM_PendingWithController.getPendingWith';

export default class CrmPendingWith extends LightningElement {

    @api recordId;
    pendingWith;

    connectedCallback() {
        this.loadPendingWith();
    }

    async loadPendingWith() {
        try {
            const result = await getPendingWith({
                caseId: this.recordId
            });

            this.pendingWith = result;

        } catch (error) {
            console.error(
                'Error getting Pending With value',
                error
            );
        }
    }
}
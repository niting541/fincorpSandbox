import { LightningElement, api, track } from 'lwc';
import getWaiverDetails from '@salesforce/apex/CRM_LoanDetailController.getWaiverDetails';

export default class Crm_WaiverDetails extends LightningElement {
    @api recordId;
    @track waiverDetails;
    @track errorMessage;
    @track isLoading = false;

    connectedCallback() {
        this.loadWaiverDetails();
    }

    loadWaiverDetails() {
        this.isLoading = true;
        this.errorMessage = null;

        getWaiverDetails({ recordId: this.recordId })
            .then((data) => {
                this.isLoading = false;
                if (data && data.length > 0) {
                    this.waiverDetails = data;
                } else {
                    this.errorMessage = 'No waiver details found for this Opportunity.';
                }
            })
            .catch((error) => {
                this.isLoading = false;
                this.errorMessage = error && error.body && error.body.message
                    ? error.body.message
                    : 'An error occurred while fetching waiver details.';
                console.error('crm_WaiverDetails error:', JSON.stringify(error));
            });
    }
}
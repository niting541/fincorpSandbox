import { LightningElement, api, wire } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import getIndirectLoansOfCustomer from '@salesforce/apex/CRM_CustomerController.getIndirectLoansOfCustomer';


export default class CustomerOpportunityList extends NavigationMixin(LightningElement) {

    @api recordId;
    opportunities;
    totalCount = 0;

    @wire(getIndirectLoansOfCustomer, { customerId: '$recordId' })
    wiredOpportunities({ error, data }) {
        if (data) {
            this.opportunities = data;
            this.totalCount = data.length;
        } else if (error) {
            console.error('Error fetching opportunities:', error);
        }
    }

    get cardTitle() {
        return `Other Loan Opportunities (${this.totalCount})`;
    }
    navigateToOpportunity(event) {
        event.preventDefault();
        const oppId = event.currentTarget.dataset.recordId;
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId: oppId,
                actionName: 'view'
            }
        });
    }
}
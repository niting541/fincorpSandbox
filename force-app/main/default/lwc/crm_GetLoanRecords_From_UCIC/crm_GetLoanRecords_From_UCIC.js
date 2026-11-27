import { LightningElement, api, wire } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import getIndirectLoansOfCustomer from '@salesforce/apex/CRM_CustomerController.getIndirectLoansOfCustomer';
import loanAmount from '@salesforce/label/c.CRM_Loan_Amount_UCIC';
import loanDescription from '@salesforce/label/c.CRM_Loan_Description_UCIC';
import loanStatus from '@salesforce/label/c.CRM_Loan_Status_UCIC';
import loansNotFound from '@salesforce/label/c.CRM_No_Indirect_Loans_Found';
import otherLoanOpportunities from '@salesforce/label/c.CRM_Other_Loan_Opportunities';


export default class Crm_GetLoanRecords_From_UCIC extends NavigationMixin(LightningElement) {

    @api recordId;
    opportunities;
    totalCount = 0;
    label = {
        loanAmount,
        loanDescription,
        loanStatus,
        loansNotFound
    };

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
        return  otherLoanOpportunities+` (${this.totalCount})`;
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
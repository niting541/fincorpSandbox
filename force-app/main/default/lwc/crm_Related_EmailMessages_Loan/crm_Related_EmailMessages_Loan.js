import { LightningElement, api, wire } from 'lwc';
import getEmailsByOpportunity from '@salesforce/apex/CRM_RelatedEmailMessage.getEmailsByOpportunity';

export default class Crm_Related_EmailMessages_Loan extends LightningElement {
    @api recordId;
    emailMessages;
    error;

    columns = [
        { label: 'Status', fieldName: 'StatusLabel' },
        {
            label: 'Subject',
            fieldName: 'emailUrl',
            type: 'url',
            typeAttributes: {
                label: { fieldName: 'Subject' },
                target: '_blank'
            }
        },
        {
            label: 'Message Date & Time',
            fieldName: 'MessageDate',
            type: 'date',
            typeAttributes: {
                year: 'numeric',
                month: 'short',
                day: '2-digit',
                hour: '2-digit',
                minute: '2-digit',
                hour12: true
            }
        }
    ];

    @wire(getEmailsByOpportunity, { opportunityId: '$recordId' })
    wiredEmails({ data, error }) {
        if (data) {
            this.emailMessages = data.map(email => ({
                ...email,
                emailUrl: `/lightning/r/EmailMessage/${email.Id}/view`
            }));
            this.error = undefined;
        } else if (error) {
            this.error = error;
            this.emailMessages = undefined;
        }
    }
}
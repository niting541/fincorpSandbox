import { LightningElement, api, wire, track } from 'lwc';
import getEmailsForCase from '@salesforce/apex/CRM_EmailMessageController.getEmailsForCase';
import { NavigationMixin } from 'lightning/navigation';

export default class CrmEmailMessageRelatedList extends NavigationMixin(LightningElement) {
    @api recordId;
    @track emails = [];
    emailCount = 0;

    @wire(getEmailsForCase, { caseId: '$recordId' })
    wiredEmails({ error, data }) {
        if (data) {
            this.emails = data.map(em => {
                let formattedDate = '';

                if (em.MessageDate) {
                    const dt = new Date(em.MessageDate);
                    formattedDate = new Intl.DateTimeFormat('en-IN', {
                        day: '2-digit',
                        month: '2-digit',
                        year: 'numeric',
                        hour: '2-digit',
                        minute: '2-digit',
                        hour12: true
                    }).format(dt);
                }

                return {
                    ...em,
                    MessageDateFormatted: formattedDate
                };
            });

            this.emailCount = this.emails.length;
        } else {
            this.emails = [];
            this.emailCount = 0;
        }
    }

    openEmailRecord(event) {
        const emailId = event.currentTarget.dataset.id;

        this[NavigationMixin.Navigate]({
            type: "standard__recordPage",
            attributes: {
                recordId: emailId,
                actionName: "view"
            }
        });
    }

    openFullRelatedList() {
        const url = `/lightning/r/Case/${this.recordId}/related/EmailMessages/view`;
        
        this[NavigationMixin.Navigate]({
            type: "standard__webPage",
            attributes: {
                url: url
            }
        });
    }
}
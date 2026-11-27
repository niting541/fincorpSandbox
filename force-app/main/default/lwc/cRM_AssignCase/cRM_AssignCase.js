import { LightningElement, api, wire, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { CurrentPageReference } from 'lightning/navigation';
import { CloseActionScreenEvent } from 'lightning/actions';
import updateCaseOwner from '@salesforce/apex/CRM_CaseDetails.updateCaseOwner';
import { updateRecord } from 'lightning/uiRecordApi';

export default class cRM_AssignCase extends LightningElement {
    @api recordId;

    @wire(CurrentPageReference)
    getStateParameters(currentPageReference) {
        if (currentPageReference) {
            this.recordId = currentPageReference.state.recordId;

        }
    }
    connectedCallback() {
        if (this.recordId != undefined || this.record != null) {
            updateCaseOwner({ recordId: this.recordId }).then((result) => {
                if (result.success == true) {
                    this.dispatchEvent(
                        new ShowToastEvent({
                            title: 'Success',
                            message: result.message,
                            variant: 'success'
                        })
                    );
                    this.dispatchEvent(new CloseActionScreenEvent());
                    updateRecord({ fields: { Id: this.recordId } });
                }
                else {
                    this.dispatchEvent(
                        new ShowToastEvent({
                            title: 'Error',
                            message: result.message,
                            variant: 'Error'
                        })
                    );
                    this.dispatchEvent(new CloseActionScreenEvent());
                }


            }).catch(error => {
                this.dispatchEvent(
                    new ShowToastEvent({
                        title: 'Error',
                        message: error.message,
                        variant: 'Error'
                    })
                );
                this.dispatchEvent(new CloseActionScreenEvent());
            });

        }

    }
}
/**
 * UPDATED: Call Log Case Flow - Parent context screen LWC.
 * Call Log Name read-only; Account editable; Opportunity (LAN) lookup like Account,
 * filtered so Opportunity.AccountId = selected Customer. Changing Customer clears LAN.
 */
import { LightningElement, api, track } from 'lwc';
import { FlowAttributeChangeEvent, FlowNavigationNextEvent } from 'lightning/flowSupport';
import getCallLogContext from '@salesforce/apex/CRM_CallLogCaseFlowController.getCallLogContext';
import isOpportunityRelatedToAccount from '@salesforce/apex/CRM_CallLogCaseFlowController.isOpportunityRelatedToAccount';

export default class Crm_CallLogCaseContext extends LightningElement {
    @api callLogId;
    @api accountId;
    @api opportunityId;
    @api accountRecordTypeName;

    @track callLogName;
    @track isLoading = true;
    @track errorMessage;
    previousAccountId;

    // UPDATED: Call Log Case Flow - help record-picker search/display Name like standard lookup
    opportunityDisplayInfo = {
        primaryField: 'Name',
        additionalFields: ['Account.Name']
    };

    opportunityMatchingInfo = {
        primaryField: { fieldPath: 'Name' }
    };

    connectedCallback() {
        this.loadContext();
    }

    loadContext() {
        this.isLoading = true;
        this.errorMessage = undefined;
        getCallLogContext({ callLogId: this.callLogId })
            .then((ctx) => {
                this.callLogId = ctx.callLogId;
                this.callLogName = ctx.callLogName || ctx.callLogId;
                this.accountId = ctx.accountId || null;
                this.accountRecordTypeName = ctx.accountRecordTypeName;
                this.previousAccountId = this.accountId;
                this.opportunityId = ctx.opportunityId || null;

                if (this.accountId && this.opportunityId) {
                    return isOpportunityRelatedToAccount({
                        opportunityId: this.opportunityId,
                        accountId: this.accountId
                    }).then((related) => {
                        if (!related) {
                            this.opportunityId = null;
                        }
                        this.publishOutputs();
                    });
                }
                this.publishOutputs();
                return undefined;
            })
            .catch((e) => {
                this.errorMessage = e?.body?.message || e?.message || 'Unable to load Call Log context.';
            })
            .finally(() => {
                this.isLoading = false;
            });
    }

    /**
     * UPDATED: Call Log Case Flow - filter LAN suggestions to selected Customer only.
     * Keep shape minimal (no filterLogic) so record-picker search works like Account lookup.
     */
    get opportunityFilter() {
        if (!this.accountId) {
            return undefined;
        }
        return {
            criteria: [
                {
                    fieldPath: 'AccountId',
                    operator: 'eq',
                    value: this.accountId
                }
            ]
        };
    }

    get hasAccount() {
        return !!this.accountId;
    }

    get emptyLanMessage() {
        return 'Select a Customer / Account first';
    }

    handleAccountChange(event) {
        const newAccountId = event.detail.recordId || null;
        this.accountId = newAccountId;
        // Changing Customer always clears LAN; picker remounts via key={accountId}
        if (newAccountId !== this.previousAccountId) {
            this.opportunityId = null;
            this.previousAccountId = newAccountId;
        }
        this.errorMessage = undefined;
        this.publishOutputs();
    }

    handleOpportunityChange(event) {
        const selectedOppId = event.detail.recordId || null;
        this.errorMessage = undefined;
        if (!selectedOppId) {
            this.opportunityId = null;
            this.publishOutputs();
            return;
        }
        if (!this.accountId) {
            this.opportunityId = null;
            this.errorMessage = 'Select a Customer / Account before choosing LAN.';
            this.publishOutputs();
            return;
        }
        isOpportunityRelatedToAccount({
            opportunityId: selectedOppId,
            accountId: this.accountId
        })
            .then((related) => {
                if (related) {
                    this.opportunityId = selectedOppId;
                } else {
                    this.opportunityId = null;
                    this.errorMessage =
                        'Selected LAN must belong to the selected Customer / Account.';
                }
                this.publishOutputs();
            })
            .catch((e) => {
                this.opportunityId = null;
                this.errorMessage = e?.body?.message || e?.message || 'Unable to validate LAN.';
                this.publishOutputs();
            });
    }

    publishOutputs() {
        this.dispatchEvent(new FlowAttributeChangeEvent('accountId', this.accountId || null));
        this.dispatchEvent(new FlowAttributeChangeEvent('opportunityId', this.opportunityId || null));
        this.dispatchEvent(new FlowAttributeChangeEvent('callLogId', this.callLogId || null));
        this.dispatchEvent(
            new FlowAttributeChangeEvent('accountRecordTypeName', this.accountRecordTypeName || null)
        );
    }

    handleNext() {
        this.errorMessage = undefined;
        if (this.opportunityId && this.accountId) {
            isOpportunityRelatedToAccount({
                opportunityId: this.opportunityId,
                accountId: this.accountId
            })
                .then((related) => {
                    if (!related) {
                        this.opportunityId = null;
                        this.errorMessage =
                            'LAN must be related to the selected Customer / Account before continuing.';
                        this.publishOutputs();
                        return;
                    }
                    this.publishOutputs();
                    this.dispatchEvent(new FlowNavigationNextEvent());
                })
                .catch((e) => {
                    this.errorMessage = e?.body?.message || e?.message || 'Unable to validate LAN.';
                });
            return;
        }
        this.publishOutputs();
        this.dispatchEvent(new FlowNavigationNextEvent());
    }
}
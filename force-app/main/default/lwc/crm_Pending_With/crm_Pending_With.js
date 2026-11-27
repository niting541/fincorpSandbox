import { LightningElement, api } from 'lwc';

import refreshFromCase
    from '@salesforce/apex/CRM_PendingWithController.refreshFromCase';

import refreshFromTask
    from '@salesforce/apex/CRM_PendingWithController.refreshFromTask';

/*
 * AUTO REFRESH (added)
 */
import {
    registerRefreshHandler,
    unregisterRefreshHandler
} from 'lightning/refresh';


export default class Crm_Pending_With extends LightningElement {

    @api recordId;

    @api objectApiName;


    pendingWith = '';

    pendingAt = '';

    errorMessage = '';

    isLoading = true;

    hasLoaded = false;

    /*
     * AUTO REFRESH (added)
     */
    refreshHandlerID;


    /*
     * ============================================================
     * AUTO REFRESH ON RECORD EDIT / SAVE (added)
     * ============================================================
     */
    connectedCallback() {

        this.refreshHandlerID =
            registerRefreshHandler(this, this.refreshHandler);
    }


    disconnectedCallback() {

        unregisterRefreshHandler(this.refreshHandlerID);
    }


    refreshHandler() {

        if (!this.recordId || !this.objectApiName) {
            return Promise.resolve(true);
        }

        return this.loadPendingWith().then(() => true);
    }


    /*
     * ============================================================
     * RECORD PAGE INITIALIZATION
     * ============================================================
     *
     * Salesforce may provide recordId/objectApiName
     * after component initialization.
     *
     * Therefore renderedCallback is used.
     */
    renderedCallback() {

        if (this.hasLoaded) {
            return;
        }


        if (!this.recordId) {
            return;
        }


        if (!this.objectApiName) {
            return;
        }


        /*
         * Only set this AFTER recordId/objectApiName
         * are available.
         */
        this.hasLoaded = true;


        this.loadPendingWith();
    }


    /*
     * ============================================================
     * LOAD PENDING WITH
     * ============================================================
     */
    async loadPendingWith() {

        this.isLoading = true;

        this.errorMessage = '';


        try {

            let result;


            /*
             * ====================================================
             * CASE RECORD PAGE
             * ====================================================
             */
            if (
                this.objectApiName === 'Case'
            ) {

                result =
                    await refreshFromCase({
                        caseId: this.recordId
                    });
            }


            /*
             * ====================================================
             * DEPARTMENTAL TASK RECORD PAGE
             * ====================================================
             */
            else if (
                this.objectApiName ===
                'Departmental_Task__c'
            ) {

                result =
                    await refreshFromTask({
                        taskId: this.recordId
                    });
            }


            /*
             * ====================================================
             * UNSUPPORTED OBJECT
             * ====================================================
             */
            else {

                this.errorMessage =
                    'Unsupported record type.';

                return;
            }


            console.log(
                'CRM Pending With Response:',
                JSON.stringify(result)
            );


            /*
             * ====================================================
             * DISPLAY VALUE
             * ====================================================
             */
            this.pendingWith =
                result?.pendingWith || '';

            this.pendingAt =
                result?.pendingAt || '';


            /*
             * ====================================================
             * APEX UPDATE ERROR
             * ====================================================
             */
            if (result?.errorMessage) {

                this.errorMessage =
                    result.errorMessage;

                console.error(
                    'CRM_Pending_With__c update failed:',
                    result.errorMessage
                );
            }


        } catch (error) {

            console.error(
                'CRM Pending With Error:',
                error
            );


            this.errorMessage =
                this.getErrorMessage(error);


            this.pendingWith = '';

            this.pendingAt = '';

        } finally {

            this.isLoading = false;
        }
    }


    /*
     * ============================================================
     * ERROR MESSAGE HELPER
     * ============================================================
     */
    getErrorMessage(error) {

        if (!error) {
            return 'Unknown error occurred.';
        }


        if (
            error.body &&
            error.body.message
        ) {
            return error.body.message;
        }


        if (error.message) {
            return error.message;
        }


        return 'Unable to load Pending With.';
    }
}
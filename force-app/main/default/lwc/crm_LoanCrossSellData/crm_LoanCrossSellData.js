import { LightningElement, api } from 'lwc';
import getELMCrossSellData from '@salesforce/apex/CRM_ELMDataController.getELMCrossSellData';

export default class crm_LoanCrossSellData extends LightningElement {

    @api recordId;

    error;

    connectedCallback() {
        this.callELMCrossSellDataAPI();
    }

    callELMCrossSellDataAPI() {


        getELMCrossSellData({
            loanId: this.recordId
        })
        .then(result => {
            if (!result) {
                this.showErrorPopup(
                    'This loan does not have cross sell data.'
                );
                return;
            }

            let response;

            try {
                response =
                    typeof result === 'string'
                        ? JSON.parse(result)
                        : result;
            } catch (e) {

                console.error('JSON Parse Error', e);

                this.showErrorPopup(
                    'Unable to process response.'
                );
                return;
            }

            const apiFailed =
                !response ||
                response.statusCode !== 200;

            const noData =
                !response ||
                !response.data ||
                response.data.length === 0;

            if (apiFailed || noData) {

                this.showErrorPopup(
                    'This loan does not have cross sell data.'
                );
            }
        })
        .catch(error => {

            console.error(
                ' API Error',
                JSON.stringify(error)
            );

            this.showErrorPopup(
                'Unable to fetch cross sell data.'
            );
        });
    }

    showErrorPopup(message) {

        this.dispatchEvent(
            new ShowToastEvent({
                title: 'Cross Sell Data',
                message: message,
                variant: 'error',
                mode: 'sticky'
            })
        );
    }
}
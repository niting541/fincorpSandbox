import { LightningElement, api } from 'lwc';

export default class SmsReportIframe extends LightningElement {
    @api recordId;

    // Configurable from App Builder.
    @api reportId = '00OC4000002eTtNMAU';
    @api baseUrl = 'https://hfclent--uat.sandbox.lightning.force.com';

    // Which filter slot on the report holds Related Record Id.
    // First filter = fv0, second = fv1, etc.
    @api filterIndex = 0;

    get reportUrl() {
        if (!this.reportId || !this.recordId) {
            return '';
        }

        const origin = this.baseUrl
            ? this.baseUrl.replace(/\/+$/, '')
            : window.location.origin;

        // fv{n} injects the record Id into the report's nth filter.
        // isdtp=p1 strips the Salesforce header/sidebar so it embeds cleanly.
        const params = new URLSearchParams();
        params.set('fv' + this.filterIndex, this.recordId);
        params.set('isdtp', 'p1');

        return `${origin}/lightning/r/Report/${this.reportId}/view?${params.toString()}`;
    }

    get hasReport() {
        return this.reportUrl !== '';
    }
}
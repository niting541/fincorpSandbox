import { LightningElement, api } from 'lwc';
import { FlowAttributeChangeEvent } from 'lightning/flowSupport';

export default class Crm_RenderHtml extends LightningElement {

    @api htmlValue;      // Input from Flow
    @api updatedValue;   // Output back to Flow
    hasRendered = false;

    renderedCallback() {
        if (!this.hasRendered) {
            const div = this.template.querySelector('.editor-box');
            if (div && this.htmlValue) {
                div.innerHTML = this.htmlValue;  // Load HTML safely
            }
            this.hasRendered = true;
        }
    }

    handleInput(event) {
        // IMPORTANT: For contenteditable, use innerHTML (NOT value)
        this.updatedValue = event.target.innerHTML;

        // Notify Flow that updatedValue changed
        this.dispatchEvent(
            new FlowAttributeChangeEvent('updatedValue', this.updatedValue)
        );
    }

    @api
    validate() {
        return { isValid: true };
    }
}
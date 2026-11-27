/**
 * UPDATED: Call Log Case Flow - Save / Save + New actions after Case create.
 */
import { LightningElement, api } from 'lwc';
import { FlowAttributeChangeEvent, FlowNavigationNextEvent } from 'lightning/flowSupport';

export default class Crm_CallLogSaveActions extends LightningElement {
    @api selectedAction; // Save | SaveNew

    handleSave() {
        this.selectedAction = 'Save';
        this.dispatchEvent(new FlowAttributeChangeEvent('selectedAction', 'Save'));
        this.dispatchEvent(new FlowNavigationNextEvent());
    }

    handleSaveNew() {
        this.selectedAction = 'SaveNew';
        this.dispatchEvent(new FlowAttributeChangeEvent('selectedAction', 'SaveNew'));
        this.dispatchEvent(new FlowNavigationNextEvent());
    }
}
import { LightningElement, track, api, wire } from 'lwc';
import { getObjectInfo } from 'lightning/uiObjectInfoApi';
import { getPicklistValues } from 'lightning/uiObjectInfoApi';
import { getRecord } from 'lightning/uiRecordApi';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { CloseActionScreenEvent } from 'lightning/actions';
import { CurrentPageReference } from 'lightning/navigation'; 
import { NavigationMixin } from 'lightning/navigation';
import CRM_Cross_Sell__c from '@salesforce/schema/CRM_Cross_Sell__c';
import crossSellStatus from '@salesforce/schema/CRM_Cross_Sell__c.CRM_Cross_Sell_Status__c';
import checkIfCrossSellAvailable from'@salesforce/apex/CRM_CrossSellHandler.checkIfCrossSellAvailable';
import invokeCrossSellSubmit from'@salesforce/apex/CRM_CrossSellHandler.submitCrossSellStatus';
 
export default class GetPicklistValuesOfField extends NavigationMixin(LightningElement){
    crossSellMetadataMap;
	@track disableBtn = false;//Added by Akash for LCPS-642
    @track dataObject = {};
    @api recordId;
	@track showUI = false;
    @track crossSellStatusvalue = '';
    @track remarkInput = '';
    @track remarkBoolean = false;
    @track initLoadTemp = false;
    @track crossSellData = false;
    @track isCustomerContacted = false;
    @track minLoanAmount;
    @track eligibleAmount;
    @track disbursalDate;
    @track tenure;
    @track lplCrossSellStatus;
    @track lplContactedCustomer;
    @track status;
    @track remarks;

    @wire(getObjectInfo, { objectApiName : CRM_Cross_Sell__c }) crossSellMetadata;
    @wire(getPicklistValues,{recordTypeId : '$crossSellMetadata.data.defaultRecordTypeId', fieldApiName: crossSellStatus}) crossSellStatusPicklist;
    @wire(CurrentPageReference)
    getStateParameters(currentPageReference) {
        if (currentPageReference) {
            this.recordId = currentPageReference.state.recordId;
        }
    }
    @wire(CurrentPageReference) navigationComp;
    connectedCallback(){
        if(this.recordId != undefined){
            checkIfCrossSellAvailable({recId : this.recordId})
            .then(result => {
                if(result != null){
                    this.crossSellMetadataMap = result.crossSellMetadataMap;//Set custom metadata val
                    if(result.status == 'failure'){
						this.showUI = false;
                        this.isCustomerContacted = false;
                        const event = new ShowToastEvent({
                            title: "Failed!",
                            message: this.crossSellMetadataMap['ActiveCrossSellValidation'].Value__c,
                            variant: "error",
                            mode: "dismissable",
                            });
                        this.dispatchEvent(event);
                        this.dispatchEvent(new CloseActionScreenEvent());
                    }else if(result.status == 'success'){
                        this.dataObject = result.crossSellRec;
                        this.minLoanAmount = this.crossSellMetadataMap['MinimumLoanAmount'].Value__c;
                        this.eligibleAmount = this.crossSellMetadataMap['EligibleAmount'].Value__c;
                        this.disbursalDate = this.crossSellMetadataMap['DisbursalDate'].Value__c;
                        this.tenure = this.crossSellMetadataMap['Tenure'].Value__c;
                        this.lplCrossSellStatus = this.crossSellMetadataMap['LPLCrossSellStatus'].Value__c;
                        this.lplContactedCustomer = this.crossSellMetadataMap['LPLContactedCustomer'].Value__c;
                        this.remarks = this.crossSellMetadataMap['Remarks'].Value__c;
                        this.status = this.crossSellMetadataMap['Status'].Value__c;
                        this.crossSellStatusvalue = result.crossSellRec.CRM_Cross_Sell_Status__c;
						this.showUI = true;
                        this.remarkBoolean = true;
                        this.remarkInput = result.crossSellRec.CRM_Remarks__c;
                        this.isCustomerContacted = result.crossSellRec.CRM_Is_Customer_Contacted__c != null &&  result.crossSellRec.CRM_Is_Customer_Contacted__c.toLowerCase() == 'yes' ? false : true;
                    }  
                }
            })
            .catch(error => { 
            })
        }
    }
    handleChange(event){
        this.crossSellStatusvalue = event.detail.value;
        if(this.crossSellStatusvalue != '' && this.crossSellMetadataMap['RemarkSectionRendering'].Value__c.split(',').some(x => x.toLowerCase() == this.crossSellStatusvalue.toLowerCase())){
            this.remarkBoolean = true;
        }
        else{
            this.remarkBoolean=false;
        }
     }
     isInputValid() {
        let isValid = true;
		if(this.isCustomerContacted == false){
			isValid = this.isRemarkValid();
		}else{
			let statusCmp = this.template.querySelector(".status");
			let statusValue = statusCmp.value;
			if (!statusValue) {
				statusCmp.setCustomValidity("Status is required");
				isValid = false;
                		statusCmp.reportValidity();
			} else if(statusValue == this.crossSellMetadataMap['PitchedNotInterested'].Value__c || statusValue == this.crossSellMetadataMap['NotPitched'].Value__c){
				statusCmp.setCustomValidity(""); // clear previous value
				let remarksCmp = this.template.querySelector(".remarks");
				isValid = this.isRemarkValid();
			} else{
				isValid = true;
				statusCmp.setCustomValidity(""); // clear previous value
				this.remarkInput = '';
			}
		}        
        return isValid;
    }
	
	isRemarkValid(){
		let isValid = true;
		let remarksCmp = this.template.querySelector(".remarks");
		let remarksValue = remarksCmp.value;
		if(!remarksValue || remarksValue.trim().length == 0){
			remarksCmp.setCustomValidity(this.crossSellMetadataMap['RemarksRequiredValidation'].Value__c);
			isValid = false;
			remarksCmp.reportValidity();
		}else{
			this.remarkInput = remarksValue;
			remarksCmp.setCustomValidity("");
		}
		return isValid;
	}
	
    handleSave(event){
		this.disableBtn = true;//Added by Akash for LCPS-642
		let validSave = this.isInputValid();
        if(validSave == true){
            invokeCrossSellSubmit({recId : this.recordId, status : this.crossSellStatusvalue, remarkInput : this.remarkInput})
            .then(result => {
                const event = new ShowToastEvent({
                    title : "Success!",
                    message : this.crossSellMetadataMap['SuccessUpdateMessage'].Value__c,
                    variant : "success",
                    mode : "dismissable",
                    });
                this.dispatchEvent(event);
                this.dispatchEvent(new CloseActionScreenEvent());
                if(result.caseRecId != null){
                    this[NavigationMixin.Navigate]({
                        type : 'standard__recordPage',
                        attributes: {
                            recordId : result.caseRecId,
                            actionName : 'view'
                        }
                    });
                }
                else if(result.crossSellRecId != null){
                    this[NavigationMixin.Navigate]({
                        type : 'standard__recordPage',
                        attributes : {
                            recordId : result.crossSellRecId,
                            actionName : 'view'
                        }
                    });
                }

            })
            .catch(error => {
                const event = new ShowToastEvent({
                    title : "Failed!",
                    message : "Failed",
                    variant : "error",
                    mode : "dismissable",
                    });
                this.dispatchEvent(event);
                this.dispatchEvent(new CloseActionScreenEvent());
            })   
        }
        else{
            this.disableBtn = false;//Added by Akash for LCPS-642
        }
    }

    handleCancel(event){
        this.dispatchEvent(new CloseActionScreenEvent());
    }
}
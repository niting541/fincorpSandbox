import { LightningElement, api, wire} from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getSMSHistory from '@salesforce/apex/CRM_CTI_CallLogNotificationHandler.getSMSHistory';

const COLUMNS = [

{
    label: 'SMS Type',
    fieldName: 'recordUrl',
    type: 'url',
    sortable: true,
    typeAttributes: {
        label: { fieldName: 'Name' }
    }
},

{
    label: 'Created Date',
    fieldName: 'CreatedDate',
    type: 'date',
    sortable: true,
    typeAttributes: {
        year: 'numeric',
        month: '2-digit',
        day: '2-digit',
        hour: '2-digit',
        minute: '2-digit'
    }
},

{
    label: 'To Number',
    fieldName: 'tdc_tsw__ToNumber__c',
    type: 'text',
    sortable: true
},

{
    label: 'Message',
    fieldName: 'tdc_tsw__Message_Text_New__c',
    type: 'text',
    wrapText: true,
    initialWidth: 450
    
},

{
    label: 'Delivered',
    fieldName: 'tdc_tsw__Delivery_Status__c',
    type: 'text'
},

{
    label: 'Read',
    fieldName: 'tdc_tsw__Read_Status__c',
    type: 'text'
}

];

export default class Crm_CallLog_SMS_History_Related extends LightningElement {
    @api recordId;

messages = [];

columns = COLUMNS;

sortedBy = 'CreatedDate';

sortDirection = 'desc';

@wire(getSMSHistory, { callLogId: '$recordId' })
wiredMessages(result){


    if(result.data){

        this.messages = result.data.map(row =>{

            return {

                ...row,

                recordUrl:'/' + row.Id

            };

        });

    }

    else if(result.error){

        console.error(result.error);
        let message ='Unknown error';
        if(result.error.body && result.error.body.message){
            message = result.error.body.message;

        }
        this.dispatchEvent(
            new ShowToastEvent({
                title: 'Error Loading SMS History',
                message: message,
                variant:'Error',
                mode:'sticky'

            })
        );


    }

}

handleSort(event){

    this.sortedBy = event.detail.fieldName;

    this.sortDirection = event.detail.sortDirection;

    let cloneData = [...this.messages];

    cloneData.sort((a,b)=>{
        let field = this.sortedBy === 'recordUrl' ? 'Name' : this.sortedBy;

        let val1 = a[field] || '';
        let val2 = b[field] || '';

        return this.sortDirection === 'asc'
            ? (val1 > val2 ? 1 : -1)
            : (val1 < val2 ? 1 : -1);

    });

    this.messages = cloneData;

}

}
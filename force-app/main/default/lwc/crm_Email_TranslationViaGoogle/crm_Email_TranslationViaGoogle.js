/* 
Author : Shubham Puri 
Created On : 13/01/2023
JIRA US :  EC20-163
Purpose : To show the text translated from email body. 
Dependent Test Class : N/A
*/
import {
    LightningElement,
    track,
    api
} from "lwc";
/*import {
    ShowToastEvent
} from "lightning/platformShowToastEvent";*/
import getTranslatedText from "@salesforce/apex/CRM_GoogleTranslateController.getTranslatedText";
import getEmail from "@salesforce/apex/CRM_EmailDataController.getEmail";
import CRM_Translate_Error from '@salesforce/label/c.CRM_Translate_Error';
import CRM_Constant_Error from '@salesforce/label/c.CRM_Constant_Error';
import CRM_Translated_Text from '@salesforce/label/c.CRM_Translated_Text';
import LightningAlert from 'lightning/alert';

export default class Crm_Email_TranslationViaGoogle extends LightningElement {
    text = "";
    case;
    emailMessage;
    @track translatedText = "";
    title = CRM_Translated_Text;
    populateText(event) {
        this.text = event.detail.value;
    }

    @api translate(recordId) {
        {
            getEmail({
                    emailId: recordId
                })
                .then(result => {
                    this.emailMessage = result;
                    getTranslatedText({
                            texts: this.emailMessage.TextBody
                        })
                        .then(result => {
                            if (result.length !== 0) {
                                let dataReceived = JSON.parse(JSON.stringify(result));
                                let replacedstring = dataReceived.replace('//', '/');
                                this.translatedText = replacedstring;
                            }
                        })
                        .catch(error => {
                            LightningAlert.open({
                                message: CRM_Translate_Error,
                                theme: CRM_Constant_Error, // a red theme intended for error 
                                label: CRM_Constant_Error, // this is the header text
                            });

                        });
               })
                .catch(error => {
                    this.error = error;
                    LightningAlert.open({
                        message: this.error,
                        theme: CRM_Constant_Error, // a red theme intended for error 
                        label: CRM_Constant_Error, // this is the header text
                    });
                });
        }
    }
}
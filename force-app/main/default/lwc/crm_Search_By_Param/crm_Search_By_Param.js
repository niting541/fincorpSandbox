import { LightningElement, wire, track,api } from "lwc";
import { CurrentPageReference } from "lightning/navigation";
import reflectValue from "@salesforce/apex/CRM_SearchCustomerController.SearchCustomerByPhone";
//https://hfclent--dev1.sandbox.lightning.force.com/lightning/r/Case/500C40000049lgZIAQ/view?c__phoneNumber=Hello
export default class Crm_Search_By_Param extends LightningElement {
  @track displayValue;
  @api records;
  @wire(CurrentPageReference)
  getStateParameters(currentPageReference) {
    if (currentPageReference) {
      const urlValue = currentPageReference.state.c__phoneNumber;
      alert(urlValue);
      if (urlValue) {
        reflectValue({ TelephoneNumber: urlValue })
          .then((result) => {
            this.records = result;
            this.displayValue = `Customer Value is: ${result}`;
            console.log(JSON.stringify(records));
           })
          .catch((error) => {
            this.displayValue = `Error during processing: ${error}`;
          });
      } else {
        this.displayValue = `URL Value was not set`;
      }
    }
  }
}
import {
   LightningElement,
   track,
   wire
} from 'lwc';
import CreateWebCase from "@salesforce/apex/CRM_CaseCreationFromWebsite.CreateWebCase";
import GetOppurtunityData from "@salesforce/apex/CRM_CaseCreationFromWebsite.GetOppurtunityData";
import {
   getPicklistValuesByRecordType,
   getObjectInfo
} from 'lightning/uiObjectInfoApi';
import CASE_OBJECT from '@salesforce/schema/Case';
import LightningAlert from 'lightning/alert';
import CRM_Query_Description from '@salesforce/label/c.CRM_Query_Description';
import CRM_Sub_Query_Description from '@salesforce/label/c.CRM_Sub_Query_Description';
import CRM_None from '@salesforce/label/c.CRM_None';
import CRM_Charge_Related_Information from '@salesforce/label/c.CRM_Charge_Related_Information';
import CRM_Loan_Closure from '@salesforce/label/c.CRM_Loan_Closure';
import CRM_Loan_Details from '@salesforce/label/c.CRM_Loan_Details';
import CRM_CIBIL_Related from '@salesforce/label/c.CRM_CIBIL_Related';
import CRM_NOC_Required from '@salesforce/label/c.CRM_NOC_Required';
import CRM_Foreclosure_Of_Loan from '@salesforce/label/c.CRM_Foreclosure_Of_Loan';
import CRM_Maturity_Closure from '@salesforce/label/c.CRM_Maturity_Closure';
import CRM_Loan_Detail_Clarification from '@salesforce/label/c.CRM_Loan_Detail_Clarification';
import CRM_Bank_Charges from '@salesforce/label/c.CRM_Bank_Charges';
import CRM_Processing_Of_Refund from '@salesforce/label/c.CRM_Processing_Of_Refund';
import CRM_EMI_Not_Getting_Presented_Deducted from '@salesforce/label/c.CRM_EMI_Not_Getting_Presented_Deducted';
import CRM_Life_Insurance_Claim_Settlement from '@salesforce/label/c.CRM_Life_Insurance_Claim_Settlement';
import CRM_Life_Insurance_Policy_Documents from '@salesforce/label/c.CRM_Life_Insurance_Policy_Documents';
import CRM_Please_Fill_All_Required_Field from '@salesforce/label/c.CRM_Please_Fill_All_Required_Field';
import CRM_Enter_Valid_Email_Address from '@salesforce/label/c.CRM_Enter_Valid_Email_Address';
import CRM_Case_Saved_Successfully from '@salesforce/label/c.CRM_Case_Saved_Successfully';
import CRM_Constant_Error from '@salesforce/label/c.CRM_Constant_Error';
import CRM_Record_Id from '@salesforce/label/c.CRM_Record_Id';
import CRM_Create_Case from '@salesforce/label/c.CRM_Create_Case';
import CRM_Saved from '@salesforce/label/c.CRM_Saved';
import CRM_Success_Message from '@salesforce/label/c.CRM_Success_Message';
import CRM_Value_Noc from '@salesforce/label/c.CRM_Value_Noc';
import CRM_EMI_Related from '@salesforce/label/c.CRM_EMI_Related';
import CRM_Insurance_Related from '@salesforce/label/c.CRM_Insurance_Related';



export default class Crm_SiteCaseViaQRCode extends LightningElement {

   @track appId;
   @track product;
   @track customerName;
   @track mobileNumber;
   @track emailId;
   @track queryDescription;
   @track querySubDescription;
   @track problemDescription;
   @track error;
   @track isLoading = false;

   @track objectApiName = 'Case';
   @track objectRecordTypeId;

   @track controllerFieldLabel = CRM_Query_Description;
   @track dependentFieldLabel = CRM_Sub_Query_Description;

   @track controllerValue;
   @track dependentValue;

   createCase = CRM_Create_Case;


   @track controllingPicklist = [];
   @track dependentPicklist = [];
   @track finalDependentVal = [];
   @track selectedControlling = CRM_None;
   @track selectedDependent = CRM_None;


   dependentDisabled = true;
   showdependent = false;
   showpicklist = false;
   fileData;
   recordTypeId;


   @wire(getObjectInfo, {
      objectApiName: CASE_OBJECT
   })
   handleResult({
      error,
      data
   }) {
      if (data) {
         this.recordTypeId = data.defaultRecordTypeId;
      }
      else  {
         console.log(error);
      }
   }


   @wire(getPicklistValuesByRecordType, {
      objectApiName: CASE_OBJECT,
      recordTypeId: CRM_Record_Id
   })
   fetchPicklist({
      error,
      data
   }) {
      if (data && data.picklistFieldValues) {
         let picklistoption = [];
         data.picklistFieldValues['CRM_Query_Descriptions__c'].values.forEach(optionData => {
            if (optionData.label == CRM_Charge_Related_Information|| optionData.label == CRM_Loan_Closure || optionData.label == CRM_Loan_Details ||
             optionData.label == CRM_CIBIL_Related ||
               optionData.label == CRM_Value_Noc || optionData.label == CRM_EMI_Related 
               || optionData.label == CRM_Insurance_Related) {
               let obj = {};
               obj.label = optionData.label;
               obj.value = optionData.value;
               picklistoption.push(obj);
            }
         });
         this.controllingPicklist = picklistoption;

         let dependentpicklistoption = [];
         data.picklistFieldValues['CRM_Sub_Query_Descriptions__c'].values.forEach(a => {
            if (a.label == CRM_NOC_Required || a.label == CRM_Foreclosure_Of_Loan || a.label == CRM_Maturity_Closure ||
               a.label == CRM_Loan_Detail_Clarification || a.label == CRM_CIBIL_Related || a.label == CRM_Bank_Charges ||
               a.label == CRM_Processing_Of_Refund|| a.label == CRM_EMI_Not_Getting_Presented_Deducted ||
               a.label == CRM_Life_Insurance_Claim_Settlement || a.label == CRM_Life_Insurance_Policy_Documents) {
               let obj1 = {};
               obj1.label = a.label;
               obj1.value = a.value;
               dependentpicklistoption.push(obj1);
            }
         });
         this.dependentPicklist = dependentpicklistoption;
         this.showpicklist = true;
      } else if (error) {
         console.log(error);
      }
   }

   fetchDependentValue(event) {
      this.dependentDisabled = true;
      this.finalDependentVal = [];
      this.showdependent = false;
      const selectedVal = event.target.value;
      this.queryDescription = selectedVal;
      this.controllerValue = selectedVal;
      this.finalDependentVal.push({
         label: "--None--",
         value: ""
      });

      if (selectedVal == CRM_Value_Noc) {
         this.finalDependentVal.push({
            label: CRM_NOC_Required,
            value: CRM_NOC_Required
         });

         this.dependentDisabled = false;
         this.showdependent = true;
      } else if (selectedVal == CRM_Loan_Closure) {
         this.finalDependentVal.push({
            label: CRM_Foreclosure_Of_Loan,
            value: CRM_Foreclosure_Of_Loan
         });
         this.finalDependentVal.push({
            label:CRM_Maturity_Closure,
            value: CRM_Maturity_Closure
         });
         this.dependentDisabled = false;
         this.showdependent = true;

      } else if (selectedVal == CRM_Loan_Details) {
         this.finalDependentVal.push({
            label: CRM_Loan_Detail_Clarification,
            value: CRM_Loan_Detail_Clarification
         });
         this.dependentDisabled = false;
         this.showdependent = true;
      } else if (selectedVal == CRM_CIBIL_Related) {
         this.finalDependentVal.push({
            label: CRM_CIBIL_Related,
            value: CRM_CIBIL_Related
         });
         this.dependentDisabled = false;
         this.showdependent = true;
      } else if (selectedVal == CRM_Charge_Related_Information) {
         this.finalDependentVal.push({
            label: CRM_Bank_Charges,
            value: CRM_Bank_Charges
         });
         this.finalDependentVal.push({
            label: CRM_Processing_Of_Refund,
            value: CRM_Processing_Of_Refund
         });
         this.dependentDisabled = false;
         this.showdependent = true;
      } else if (selectedVal == CRM_Insurance_Related) {
         this.finalDependentVal.push({
            label: CRM_Life_Insurance_Claim_Settlement,
            value: CRM_Life_Insurance_Claim_Settlement
         });
         this.finalDependentVal.push({
            label: CRM_Life_Insurance_Policy_Documents,
            value: CRM_Life_Insurance_Policy_Documents
         });
         this.dependentDisabled = false;
         this.showdependent = true;
      } else if (selectedVal == CRM_EMI_Related) {
         this.finalDependentVal.push({
            label: CRM_EMI_Not_Getting_Presented_Deducted,
            value: CRM_EMI_Not_Getting_Presented_Deducted
         });
         this.dependentDisabled = false;
         this.showdependent = true;
      }
   }

   handleDependentPicklist(event) {
      this.dependentValue = event.target.value;
      this.querySubDescription = this.dependentValue;
   }


   openfileUpload(event) {
      const file = event.target.files[0]
      var reader = new FileReader()
      reader.onload = () => {
         var base64 = reader.result.split(',')[1]
         this.fileData = {
            'filename': file.name,
            'base64': base64
         }
         console.log(this.fileData)
      }
      reader.readAsDataURL(file)
   }


   handleSave() {

      // validate 
      if (this.appId == null || this.appId == '' || this.mobileNumber == null || this.mobileNumber == '' || this.problemDescription == null || this.problemDescription == '') {
         LightningAlert.open({
            message: CRM_Please_Fill_All_Required_Field,
            theme: CRM_Constant_Error, // a red theme intended for error 
            label: CRM_Constant_Error, // this is the header text
         });
         return;
      }
      if (this.error != null && this.error.length > 0) {
         LightningAlert.open({
            message: this.error,
            theme: CRM_Constant_Error, // a red theme intended for error 
            label: CRM_Constant_Error, // this is the header text
         });
         return;
      }
      if (this.emailId != null && this.emailId != '') {
         let regex = new RegExp('[a-z0-9]+@[a-z]+\.[a-z]{2,3}');
         var validate = regex.test(this.emailId);
         if (!validate) {
            LightningAlert.open({
               message: CRM_Enter_Valid_Email_Address,
               theme: CRM_Constant_Error, // a red theme intended for error 
               label: CRM_Constant_Error, // this is the header text
            });
            return;
         }
      }

      var requestObject = {
         appId: this.appId,
         product: this.product,
         customerName: this.customerName,
         mobileNumber: this.mobileNumber,
         emailId: this.emailId,
         queryDescription: this.queryDescription,
         querySubDescription: this.querySubDescription,
         problemDescription: this.problemDescription,
         base64:this.fileData.base64,
         fileName:this.fileData.filename
      };

     console.log('****request',requestObject);

      this.isLoading = true;
      CreateWebCase({
            request: JSON.stringify(requestObject)
         })
         .then(result => {
            if (result.length !== 0) {
               this.isLoading = false;
               LightningAlert.open({
                  message: result,
                  theme: CRM_Constant_Error, // a red theme intended for error 
                  label: CRM_Constant_Error, // this is the header text
               });

            } else {
             console.log();
               this.isLoading = false;
               LightningAlert.open({
                  message: CRM_Case_Saved_Successfully,
                  theme: CRM_Success_Message, // a red theme intended for error 
                  label: CRM_Saved, // this is the header text
               });
               this.clearForm();

            }
         })
         .catch(error => {
            console.log('error***',JSON.stringify(error));
            LightningAlert.open({
               message: error,
               theme: CRM_Constant_Error, // a red theme intended for error 
               label: CRM_Constant_Error, // this is the header text
            });
            this.isLoading = false;
         });

   }


   autoPopulate(event) {
      this.appId = event.target.value;
      this.customerName = '';
      this.product = '';
      if (this.appId != '') {
         GetOppurtunityData({
               appId: this.appId
            })
            .then(result => {
               if (result.length !== 0) {
                  let dataReceived = JSON.parse(result);
                  this.product = dataReceived.product;
                  this.customerName = dataReceived.customerName;
                  this.error = dataReceived.error;

               }

            })
            .catch(error => {
               LightningAlert.open({
                  message: error,
                  theme: CRM_Constant_Error, // a red theme intended for error 
                  label: CRM_Constant_Error, // this is the header text
               });

            });

      }

   }

   changeHandler(event) {
      this[event.target.name] = event.target.value;
   }

   validateForm() {
      if (this.appId == '' || this.mobileNumber == '') {
         LightningAlert.open({
            message: CRM_Please_Fill_All_Required_Field,
            theme: CRM_Constant_Error, // a red theme intended for error 
            label: CRM_Constant_Error, // this is the header text
         });
         return true;
      }
      return false;
   }

   clearForm() {
      this.appId = '';
      this.product = '';
      this.customerName = '';
      this.mobileNumber = '';
      this.emailId = '';
      this.queryDescription = '';
      this.querySubDescription = '';
      this.problemDescription = '';
      this.selectedControlling = CRM_None;
      this.selectedDependent = CRM_None;
   }

}
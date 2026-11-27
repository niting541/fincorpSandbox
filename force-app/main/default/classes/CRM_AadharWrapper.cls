/*****************************************************
* Class Name :
* Author     : 
* Description:Sending User SMS and WhatsApp
* Created Date: 23/03/2023
* Related Component : 
*****************************************************/
public class CRM_AadharWrapper {
    public class CRM_Result {
        public String docType;      //response for uploaded file if it is a valid aadhar
        public String inputFile;    //Stamped Adhar.jpg
        public String maskedFile;   //Stamped Adhar_masked.jpg
        public CRM_MaskedOccurences maskedOccurences;
        public String maskedFileUrl;    //https://kyc-hyperverge-co.s3.ap-south-1.amazonaws.com/ckyc/b2e704/2022-06-06/Stamped%20Adhar_masked.jpg?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Credential=AKIAXB3KY4F5IZNXWSU5%2F20220606%2Fap-south-1%2Fs3%2Faws4_request&X-Amz-Date=20220606T121126Z&X-Amz-Expires=900&X-Amz-Signature=a7ae573dac2fffd8842fd718df5ab70d33700b35ae9d37d30e51f81af4338946&X-Amz-SignedHeaders=host
        public Integer totalPages;  //1
        public CRM_PageDetails[] pageDetails;
    }
    public class CRM_MaskedOccurences {
        public Integer standardAadhaar; //2
        public Integer nonStandardAadhaar;  //0
    }
    public class CRM_PageDetails {
        public Integer page;    //1
        public CRM_MaskedOccurences maskedOccurences;
    }
    
    public String status;   //success
    public String statusCode;   //200
    public CRM_Result result;
    
    public CRM_AadharWrapper() {
        status = 'success';
        statusCode = '200';
        result = new CRM_Result();
        
    }
}
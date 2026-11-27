@isTest
public class CRM_RePaymentScheduleModel_Test {
    
     static  testmethod void modelTest()
    {
        CRM_RePaymentScheduleModel.AddressBean addressObj = new  CRM_RePaymentScheduleModel.AddressBean();
        addressObj.customerName = 'Ram';
        addressObj.address1 = 'test';
        addressObj.address2 = 'test';
        addressObj.address3 = 'test';
        addressObj.country = 'India';
        addressObj.state = 'Delhi';
        addressObj.city = 'Delhi';
        addressObj.zipCode = '110023';
        addressObj.pinCode = '112233';
        addressObj.mobileNumber = '98112233';
        
        CRM_RePaymentScheduleModel.CRM_ReportParameterDetailBean ob = new CRM_RePaymentScheduleModel.CRM_ReportParameterDetailBean();        
        ob.agreementId = '1234';
        ob.agreementNo = '4321';
        ob.installments = '1122';
        ob.dueDate = '02/01/2023';
        ob.openingPrincipal = 'India';
        ob.installmentAmount = 1;
        ob.principal = 1;
        ob.roi = 1;
        ob.interest = 1;
        ob.closingPrincipal = '98112233';
        List<CRM_RePaymentScheduleModel.CRM_ReportParameterDetailBean> lst = new List<CRM_RePaymentScheduleModel.CRM_ReportParameterDetailBean>();
        lst.add(ob);
        
        CRM_RePaymentScheduleModel obj = new CRM_RePaymentScheduleModel();
        obj.addressBean = addressObj;
        obj.reportParameterDetailBean = lst;
        String jsonString = System.JSON.serialize(obj);
        CRM_RePaymentScheduleModel.parse(jsonString);  
        
        CRM_RePaymentScheduleModel.CRM_RpsODRecord rpsODRecord = new  CRM_RePaymentScheduleModel.CRM_RpsODRecord();
        rpsODRecord.installmenT_NO = 1;
        rpsODRecord.duE_DATE = '27/07/2025';
        rpsODRecord.drawinG_POWER = 'test';
        rpsODRecord.droP_AMOUNT = '96362';
        rpsODRecord.ouT_STANDING_PRINCIPAL = '72527';
        rpsODRecord.interesT_AMOUNT = '5678';
        rpsODRecord.principaL_RECOVERED = '8756';
        rpsODRecord.emI_AMOUNT = '110023';
        rpsODRecord.availablE_AMOUNT = '112233';
        
        String result = rpsODRecord.openingPrincipalCalc;

    } 
}
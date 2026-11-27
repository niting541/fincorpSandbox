@isTest
public class CRM_GoogleTranslateController_Test {
    
    static  testmethod void googleAPICallout(){
        String testData = 'This is the text to be translated';
        CRM_GoogleTranslateController.getTranslatedText(testData);        
    }
}
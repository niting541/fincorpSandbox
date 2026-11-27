@isTest
public class CRM_CallLogNotificationHandlerTest {

    private static tdc_360CTI__Call_Log__c createLog(
        String callTag,
        String callFrom,
        String keyPressed
    ) {
        tdc_360CTI__Call_Log__c log =
            new tdc_360CTI__Call_Log__c();

        log.tdc_360CTI__Call_Tag__c = callTag;
        log.tdc_360CTI__Call_From__c = callFrom;
        log.tdc_360CTI__Key_Pressed__c = keyPressed;

        return log;
    }


    @IsTest
    static void testEnglishAllTags() {

        List<tdc_360CTI__Call_Log__c> logs =
            new List<tdc_360CTI__Call_Log__c>();

        String eng =
            CRM_GenerateDoc_Constants.LANG_ENG;

        logs.add(createLog(
            CRM_GenerateDoc_Constants.TAG_UBL,
            '9876543210',
            '1,' + eng
        ));
        logs.add(createLog(
            CRM_GenerateDoc_Constants.TAG_NCL,
            '9876543210',
            '1,' + eng
        ));

        logs.add(createLog(
            CRM_GenerateDoc_Constants.TAG_LAP,
            '9876543210',
            '1,' + eng
        ));

        logs.add(createLog(
            CRM_GenerateDoc_Constants.TAG_TWL,
            '9876543210',
            '1,' + eng
        ));

        logs.add(createLog(
            CRM_GenerateDoc_Constants.TAG_UCL,
            '9876543210',
            '1,' + eng
        ));

        logs.add(createLog(
            CRM_GenerateDoc_Constants.TAG_PL,
            '9876543210',
            '1,' + eng
        ));

        Test.startTest();

        CRM_CTI_CallLogNotificationHandler.processCallLogs(logs);

        Test.stopTest();

        System.assertEquals(6, logs.size());
    }


    @IsTest
    static void testHindiAllTags() {

        List<tdc_360CTI__Call_Log__c> logs =
            new List<tdc_360CTI__Call_Log__c>();

        String hnd =
            CRM_GenerateDoc_Constants.LANG_HND;

        logs.add(createLog(
            CRM_GenerateDoc_Constants.TAG_UBL,
            '9876543210',
            '2,' + hnd
        ));
        logs.add(createLog(
            CRM_GenerateDoc_Constants.TAG_NCL,
            '9876543210',
            '2,' + hnd
        ));

        logs.add(createLog(
            CRM_GenerateDoc_Constants.TAG_LAP,
            '9876543210',
            '2,' + hnd
        ));

        logs.add(createLog(
            CRM_GenerateDoc_Constants.TAG_TWL,
            '9876543210',
            '2,' + hnd
        ));

        logs.add(createLog(
            CRM_GenerateDoc_Constants.TAG_UCL,
            '9876543210',
            '2,' + hnd
        ));

        logs.add(createLog(
            CRM_GenerateDoc_Constants.TAG_PL,
            '9876543210',
            '2,' + hnd
        ));

        Test.startTest();

        CRM_CTI_CallLogNotificationHandler.processCallLogs(logs);

        Test.stopTest();

        System.assertEquals(6, logs.size());
    }


    @IsTest
    static void testMultipleCallTags() {

        List<tdc_360CTI__Call_Log__c> logs =
            new List<tdc_360CTI__Call_Log__c>();

        /*
         * getLastCallTag() should return LAP.
         * Therefore the LAP branch is executed.
         */
        String callTags =
            CRM_GenerateDoc_Constants.TAG_UBL +
            ',' +
            CRM_GenerateDoc_Constants.TAG_LAP;

        logs.add(createLog(
            callTags,
            '9876543210',
            '1,' + CRM_GenerateDoc_Constants.LANG_ENG
        ));

        Test.startTest();

        CRM_CTI_CallLogNotificationHandler.processCallLogs(logs);

        Test.stopTest();

        System.assertEquals(1, logs.size());
    }


    @IsTest
    static void testHindiWithSpaces() {

        List<tdc_360CTI__Call_Log__c> logs =
            new List<tdc_360CTI__Call_Log__c>();

        /*
         * Tests trim() inside getFirstKeyPressedValue()
         */
        logs.add(createLog(
            CRM_GenerateDoc_Constants.TAG_UBL,
            '9876543210',
            '  123  ,  ' +
            CRM_GenerateDoc_Constants.LANG_HND +
            '  '
        ));

        Test.startTest();

        CRM_CTI_CallLogNotificationHandler.processCallLogs(logs);

        Test.stopTest();

        System.assertEquals(1, logs.size());
    }


    @IsTest
    static void testInvalidLanguage() {

        List<tdc_360CTI__Call_Log__c> logs =
            new List<tdc_360CTI__Call_Log__c>();

        logs.add(createLog(
            CRM_GenerateDoc_Constants.TAG_UBL,
            '9876543210',
            '1,INVALID_LANGUAGE'
        ));

        Test.startTest();

        CRM_CTI_CallLogNotificationHandler.processCallLogs(logs);

        Test.stopTest();

        System.assertEquals(1, logs.size());
    }


    @IsTest
    static void testOnlyOneKeyPressedValue() {

        List<tdc_360CTI__Call_Log__c> logs =
            new List<tdc_360CTI__Call_Log__c>();

        /*
         * split() gives only one value.
         * getFirstKeyPressedValue() returns null.
         */
        logs.add(createLog(
            CRM_GenerateDoc_Constants.TAG_UBL,
            '9876543210',
            '1'
        ));

        Test.startTest();

        CRM_CTI_CallLogNotificationHandler.processCallLogs(logs);

        Test.stopTest();

        System.assertEquals(1, logs.size());
    }


    @IsTest
    static void testBlankKeyPressed() {

        List<tdc_360CTI__Call_Log__c> logs =
            new List<tdc_360CTI__Call_Log__c>();

        logs.add(createLog(
            CRM_GenerateDoc_Constants.TAG_UBL,
            '9876543210',
            ''
        ));

        Test.startTest();

        CRM_CTI_CallLogNotificationHandler.processCallLogs(logs);

        Test.stopTest();

        System.assertEquals(1, logs.size());
    }


    @IsTest
    static void testNullFields() {

        List<tdc_360CTI__Call_Log__c> logs =
            new List<tdc_360CTI__Call_Log__c>();

        // Null Call Tag
        logs.add(createLog(
            null,
            '9876543210',
            '1,' + CRM_GenerateDoc_Constants.LANG_ENG
        ));

        // Null Call From
        logs.add(createLog(
            CRM_GenerateDoc_Constants.TAG_UBL,
            null,
            '1,' + CRM_GenerateDoc_Constants.LANG_ENG
        ));

        // Null Key Pressed
        logs.add(createLog(
            CRM_GenerateDoc_Constants.TAG_UBL,
            '9876543210',
            null
        ));

        Test.startTest();

        CRM_CTI_CallLogNotificationHandler.processCallLogs(logs);

        Test.stopTest();

        System.assertEquals(3, logs.size());
    }


    @IsTest
    static void testUnknownCallTag() {

        List<tdc_360CTI__Call_Log__c> logs =
            new List<tdc_360CTI__Call_Log__c>();

        logs.add(createLog(
            'UNKNOWN_TAG',
            '9876543210',
            '1,' + CRM_GenerateDoc_Constants.LANG_ENG
        ));

        logs.add(createLog(
            'UNKNOWN_TAG',
            '9876543210',
            '1,' + CRM_GenerateDoc_Constants.LANG_HND
        ));

        Test.startTest();

        CRM_CTI_CallLogNotificationHandler.processCallLogs(logs);

        Test.stopTest();

        System.assertEquals(2, logs.size());
    }


    @IsTest
    static void testBlankCallTag() {

        List<tdc_360CTI__Call_Log__c> logs =
            new List<tdc_360CTI__Call_Log__c>();

        logs.add(createLog(
            '',
            '9876543210',
            '1,' + CRM_GenerateDoc_Constants.LANG_ENG
        ));

        Test.startTest();

        CRM_CTI_CallLogNotificationHandler.processCallLogs(logs);

        Test.stopTest();

        System.assertEquals(1, logs.size());
    }


    @IsTest
    static void testAllBranchesInSingleTransaction() {

        List<tdc_360CTI__Call_Log__c> logs =
            new List<tdc_360CTI__Call_Log__c>();

        String eng =
            CRM_GenerateDoc_Constants.LANG_ENG;

        String hnd =
            CRM_GenerateDoc_Constants.LANG_HND;

        // English
        logs.add(createLog(
            CRM_GenerateDoc_Constants.TAG_UBL,
            '9000000001',
            '1,' + eng
        ));

        logs.add(createLog(
            CRM_GenerateDoc_Constants.TAG_LAP,
            '9000000002',
            '1,' + eng
        ));

        logs.add(createLog(
            CRM_GenerateDoc_Constants.TAG_TWL,
            '9000000003',
            '1,' + eng
        ));

        logs.add(createLog(
            CRM_GenerateDoc_Constants.TAG_UCL,
            '9000000004',
            '1,' + eng
        ));

        logs.add(createLog(
            CRM_GenerateDoc_Constants.TAG_PL,
            '9000000005',
            '1,' + eng
        ));

        // Hindi
        logs.add(createLog(
            CRM_GenerateDoc_Constants.TAG_UBL,
            '9000000006',
            '1,' + hnd
        ));

        logs.add(createLog(
            CRM_GenerateDoc_Constants.TAG_LAP,
            '9000000007',
            '1,' + hnd
        ));

        logs.add(createLog(
            CRM_GenerateDoc_Constants.TAG_TWL,
            '9000000008',
            '1,' + hnd
        ));

        logs.add(createLog(
            CRM_GenerateDoc_Constants.TAG_UCL,
            '9000000009',
            '1,' + hnd
        ));

        logs.add(createLog(
            CRM_GenerateDoc_Constants.TAG_PL,
            '9000000010',
            '1,' + hnd
        ));

        // Unknown language
        logs.add(createLog(
            CRM_GenerateDoc_Constants.TAG_UBL,
            '9000000011',
            '1,UNKNOWN'
        ));

        // Unknown tag
        logs.add(createLog(
            'UNKNOWN',
            '9000000012',
            '1,' + eng
        ));

        Test.startTest();

        CRM_CTI_CallLogNotificationHandler.processCallLogs(logs);

        Test.stopTest();

        System.assertEquals(12, logs.size());
    }
}
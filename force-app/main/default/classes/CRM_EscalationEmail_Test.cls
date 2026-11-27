@IsTest
public class CRM_EscalationEmail_Test {

    @testSetup
    static void setupData() {


        /* ------------------------------
         * 2. Create Case
         * ------------------------------ */
        Case c = new Case(
            Status = 'New',
            Origin = 'Phone',
            Subject = 'Escalation Case',
            CRM_Is_Escalation_Raised__c = true,
            CRM_Is_Escalation_Completed__c = false,
            CRM_Escalation_TAT_Start_Date__c = Date.today()-1,
            CRM_Problem_Description__c = 'Test description Test description Test description '
        );

        insert c;

        /* ------------------------------
         * 3. Create Open Escalation Task
         * ------------------------------ */
        Departmental_Task__c task = new Departmental_Task__c(
            Name = 'Escalation task - Level 1',
            CRM_CaseId__c = c.Id,
            CRM_Status__c = 'Open'
        );

        insert task;
    }

    /* ----------------------------------------
     * Test Helper Directly
     * ---------------------------------------- */
    @IsTest
    static void testProcessEscalationEmails() {

        User u = [Select Id from User where profile.name = 'System Administrator' and isactive = true limit 1];
        Test.startTest();
        System.runAs(u){
        	CRM_EscalationEmailHelper.processEscalationEmails();
        }
        Test.stopTest();
    }

    /* ----------------------------------------
     * Test Scheduler Execution
     * ---------------------------------------- */
    @IsTest
    static void testSchedulerExecution() {

        User u = [Select Id from User where profile.name = 'System Administrator' and isactive = true limit 1];
        String cronExp = '0 0 12 * * ?';
    
        Test.startTest();
        system.runAs(u){
            System.schedule(
                'Escalation Email Job',
                cronExp,
                new CRM_EscalationEmailScheduler()
            );
        }
        Test.stopTest();
    }
}
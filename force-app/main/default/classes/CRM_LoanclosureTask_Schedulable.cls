/*
Class Name    		:	CRM_LoanclosureTask_Schedulable
Created By    		:	Birlasoft
Creation date 		:	6/12/2023
Description   		: 	This Class is used to schedulable the batch job
*/

global class CRM_LoanclosureTask_Schedulable  implements schedulable{
        global void execute(SchedulableContext ctx) 
        {
        CRM_LoanClosureHttpBatchApex BatchObj=new CRM_LoanClosureHttpBatchApex(true);
        database.executebatch(BatchObj,50);
    }
}
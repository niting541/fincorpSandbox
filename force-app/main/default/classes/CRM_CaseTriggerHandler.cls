/*
Author : Hritik Bhardwaj /Ritesh Jaiswal    
Created On :25/01/2023
JIRA US : EC20-174 & EC20-149
* @description  Example trigger handler for the Case object.
*/
public class CRM_CaseTriggerHandler implements ITriggerHandler {
    
    public static Boolean TriggerDisabled = false;
    /*****************************************************
* Method Name: IsDisabled
* Author     : 
* Description: This method is used to disable trigger as per custom setting
* Created Date: 19/04/2023
* Related Component : 
*****************************************************/
    public Boolean IsDisabled() {
       String profileId = userinfo.getProfileId();
       CRM_Trigger_Execution_Handler__c isDisabled = CRM_Trigger_Execution_Handler__c.getInstance(profileId);
       return isDisabled.Value__c;
    }
    
    /*****************************************************
* Method Name: BeforeInsert
* Author     : 
* Description: This method is used to run on before insert trigger context
* Created Date: 19/04/2023
* Related Component : 
*****************************************************/
    public void BeforeInsert(List < SObject > newItems) {
        system.debug('*****Case Trigger Fired*****');
        
        /*System.debug('*****Case Trigger Fired*****');

    CRM_Utility.populateFirstDataArchivaValue(newItems);
    CRM_CaseTriggerExecution.E2CUpdateWrongAccAssign((Case[]) newItems);
    CRM_CaseTriggerExecution.DuplicateValidation((Case[]) newItems,null);
    CRM_CaseTriggerExecution.popDateTimeOnQuerySubQueryUpdate((Case[]) newItems, null);
    CRM_CaseTriggerExecution.checkFromEmaile2c((Case[]) newItems);
    CRM_CaseTriggerExecution.Validate_PDD_details_for_RTO();
    CRM_CaseTriggerExecution.updateCaseClosedByUser((Case[]) newItems, null);
    CRM_CaseTriggerExecution.checkCibilKeyword(trigger.new);
    CRM_CaseTriggerExecution.sendSurvey(trigger.new, null);
}*/
        
        List<SObject> allowedCases = new List<SObject>();

            for (Case c : (List<Case>) newItems) {
                if (c.DataArchiva_Read_Only_Data__c == null) {
                    allowedCases.add(c);
                }
            }

    		newItems = allowedCases;
        if (!newItems.isEmpty()) {
              CRM_CaseTriggerExecution.casependingbeforeinsert((Case[]) newItems);// added by pavan 
              CRM_CaseTriggerExecution.E2CUpdateWrongAccAssign((Case[]) newItems); //LCPS-293
              CRM_CaseTriggerExecution.DuplicateValidation((Case[]) newItems,null);
              CRM_CaseTriggerExecution.popDateTimeOnQuerySubQueryUpdate((Case[]) newItems, null);
              CRM_CaseTriggerExecution.checkFromEmaile2c((Case[]) newItems);
              CRM_CaseTriggerExecution.Validate_PDD_details_for_RTO((Case[]) newItems);// LCPS 209 Aman //added method parameter and in exe class too              
            CRM_CaseTriggerExecution.updateCaseClosedByUser((Case[]) newItems, null);
              CRM_CaseTriggerExecution.checkCibilKeyword((List<Case>) newItems);  // added method parameter in this class and exe class too
              CRM_CaseTriggerExecution.sendSurvey((List<Case>) newItems, null);
            CRM_CaseTriggerExecution.handleRepeatCases((List<Case>) newItems, null); //LCPS-1041
              //CRM_CaseTriggerExecution.updateNocModeOfDelivery((List<Case>) newItems, null);
      		  //CRM_CaseTriggerExecution.populatevaluetootp();
          }
    }
    
    /*****************************************************
* Method Name: BeforeUpdate
* Author     : 
* Description: This method is used to run on before update trigger context
* Created Date: 19/04/2023
* Related Component : 
*****************************************************/
    public void BeforeUpdate(Map < Id, SObject > newItems, Map < Id, SObject > oldItems) {
        CRM_CaseTriggerExecution.casependingbeforeupdate((List<Case>) newItems.values(),(Map<Id, Case>) oldItems);// added by pavan
        CRM_CaseTriggerExecution.DuplicateValidation((Case[]) newItems.values(),oldItems);
        CRM_CaseTriggerExecution.popDateTimeOnQuerySubQueryUpdate((Case[]) newItems.values(), (Map < Id, Case > ) oldItems);
        CRM_CaseTriggerExecution.Validate_PDD_details_for_RTO((Case[]) newItems.values());// LCPS 209 Aman added method parameter
        // CRM_CaseTriggerExecution.validationOnEditCrossGroupCases(newItems, oldItems.values());   //  Added By Sadanand LCPS-473
        CRM_CaseTriggerExecution.updateCaseClosedByUser((Case[]) newItems.values(), (Map < Id, Case > ) oldItems);
        system.debug('enterr4-->');
        CRM_CaseTriggerExecution.checkCibilKeyword(trigger.new);
        CRM_CaseTriggerExecution.sendSurvey(trigger.new, (Map < Id, Case > ) oldItems);
        CRM_CaseTriggerExecution.generatePresignedUrl(Trigger.new);//Added by Akash for LCPS-943 converting s3 generic URLs
        System.debug('in before update==');
         CRM_CaseTriggerExecution.handleRepeatCases(Trigger.new, (Map < Id, Case > ) oldItems); //LCPS-1041
       // CRM_CaseTriggerExecution.updateNocModeOfDelivery((List<Case>) newItems.values(),(Map<Id, Case>) oldItems);
    }
    /*****************************************************
* Method Name: BeforeDelete
* Author     : 
* Description: This method is used to run on before delete trigger context
* Created Date: 19/04/2023
* Related Component : 
*****************************************************/
    public void BeforeDelete(Map < Id, SObject > oldItems) {
        
    }
    /*****************************************************
* Method Name: AfterInsert
* Author     : 
* Description: This method is used to run on after insert trigger context
* Created Date: 19/04/2023
* Related Component : 
*****************************************************/
    public void AfterInsert(Map < Id, SObject > newItems) {
        
        /*CRM_CaseTriggerExecution.setCustomerFlag((Map<Id, Case>) newItems);
		CRM_CaseTriggerExecution.send_Email_Verification(trigger.new);
		if (!System.isBatch()) {
		CRM_CaseTriggerExecution.triggerSOAForAPICases(newItems.keySet());
		CRM_CaseTriggerExecution.triggerSOAForProcessingOfRefundCases(
            newItems.keySet()
        );
    }
}*/
        
        Map<Id, Case> allowedCases = new Map<Id, Case>();
			for (Case c : (List<Case>) newItems.values()) {
        		if (c.DataArchiva_Read_Only_Data__c == null) {
            		allowedCases.put( c.Id,c);
                }
            }

    	newItems = allowedCases;
        
        if (!newItems.isEmpty()) {
       // CRM_CaseTriggerExecution.casependingafterinsert((List<Case>) newItems.values());//added by pavan LCPS-1113
        CRM_CaseTriggerExecution.setCustomerFlag((Map < Id, Case > ) newItems);
         CRM_CaseTriggerExecution.send_Email_Verification((List<Case>) newItems.values()); // added method parameter and change in method too
         CRM_CaseTriggerExecution.applyCasePrimaryToCallLog((List<Case>) newItems.values(), null);
         /* Added by Akash for S3 File retrieve story*/
          //CRM_CaseTriggerExecution.triggerFCAPIForTaskCreation(newItems.keySet());
         if (!System.isBatch()) {
            CRM_CaseTriggerExecution.triggerSOAForAPICases(newItems.keySet());
            CRM_CaseTriggerExecution.triggerSOAForProcessingOfRefundCases(newItems.keySet());
             //CRM_CaseTriggerExecution.triggerFCAPIForTaskCreation(newItems.keySet());
             //CRM_CaseTriggerExecution.shareCasesWithIOUsers(Trigger.new);
         }
        }
        
        
        /*for (Case c : (List<Case>) newItems.values()) {

        if (
            c.CRM_App_Id__r.CRM_APR__c == null &&
            c.CRM_Sub_Query_Descriptions__c == 'Statement of Account' &&
            (c.RecordType.Name == 'Retail' || c.RecordType.Name == 'Document Generation') &&
            c.Origin != null &&
            c.Origin.contains(Label.CRM_Digital_Channels)
        ) {
            CRM_LoanDetailController.processLoanAPR(c.Id);
        }
    }
===============================
        List<Case> caseList = (List<Case>) newItems.values();

    if (!caseList.isEmpty()) {
    
        Case c = caseList[0];
        List<String> specificOrigin = String.isNotBlank(Label.CRM_Digital_Channels) ? Label.CRM_Digital_Channels.split(',') : null;
    
        Case cas = [
            SELECT Id, CRM_App_Id__c, CRM_Sub_Query_Descriptions__c,
                   Origin, RecordType.Name
            FROM Case
            WHERE Id = :c.Id AND Origin IN:specificOrigin AND CRM_Sub_Query_Descriptions__c = 'Statement of Account'
            LIMIT 1
        ];
    
        Opportunity loan = null;
        if (cas != null && cas.CRM_App_Id__c != null) {
            loan = [
                SELECT Id, CRM_APR__c
                FROM Opportunity
                WHERE Id = :cas.CRM_App_Id__c
                LIMIT 1
            ];
        }
    
        if (cas != null &&
            loan != null &&
            loan.CRM_APR__c == null &&
            cas.CRM_Sub_Query_Descriptions__c == 'Statement of Account' &&
            (cas.RecordType.Name == 'Retail' || cas.RecordType.Name == 'Document Generation') &&
            cas.Origin != null
        ) {
            System.debug('APR Condition Passed for Case: ' + cas.Id);
    
            CRM_LoanDetailController.processLoanAPR(cas.Id);
        }
        
    }*/
    }
    /*****************************************************
* Method Name: AfterUpdate
* Author     : 
* Description: This method is used to run on after update trigger context
* Created Date: 19/04/2023
* Related Component : 
*****************************************************/
    public void AfterUpdate(Map < Id, SObject > newItems, Map < Id, SObject > oldItems) { 
        //CRM_CaseTriggerExecution.casependingafterupdate((List<Case>) newItems.values());//added by pavan LCPS-1113
        CRM_CaseTriggerExecution.setCustomerFlag((Map < Id, Case > ) newItems);
        //CRM_CaseTriggerExecution.sendSurvey((Map < Id, Case > ) newItems);
         CRM_CaseTriggerExecution.send_Email_Verification(trigger.new);
         CRM_CaseTriggerExecution.syncChildFileToParent(Trigger.new,  (Map<Id, Case>) oldItems);//Added by Akash for LCPS-941
         CRM_CaseTriggerExecution.applyCasePrimaryToCallLog(
             (List<Case>) newItems.values(),
             (Map<Id, Case>) oldItems
         );
        if (!System.isBatch() && !System.isFuture()) { 
            CRM_CaseTriggerExecution.triggerSOAForAPICases(newItems.keySet());
        }
         // CROSS SELL EMAIL
           Set<Id> caseIdsToProcess = new Set<Id>();
        
        
            for (Id caseId : newItems.keySet()) {

                Case newCase = (Case) newItems.get(caseId);
                Case oldCase = (Case) oldItems.get(caseId);
            
                if (
                    oldCase != null &&
                    oldCase.Status != CRM_Constants.VAR_CLOSED &&
                    newCase.Status == CRM_Constants.VAR_CLOSED &&
                    newCase.CRM_Cross_Sell_Email_Sent__c != true
                ) {
            
                    caseIdsToProcess.add(caseId);
                }
            }
        //CRM_CaseTriggerExecution.shareCasesWithIOUsers(Trigger.new);
        	/*===========*/
        
        /*List<Case> changedCases = new List<Case>();

    for (SObject record : Trigger.new) {

        Case newCase = (Case) record;
        Case oldCase = (Case) Trigger.oldMap.get(newCase.Id);

        if (newCase.OwnerId != oldCase.OwnerId) {
            changedCases.add(newCase);
        }
    }
        
        if (!changedCases.isEmpty()) {
            CRM_CaseTriggerExecution.shareCasesWithIOUsers(
                changedCases
            );
        }*/
        
            /*
             * ============================================================
             * ENQUEUE CROSS SELL EMAIL
             * ============================================================
             */
        
            /*if (
                !caseIdsToProcess.isEmpty() &&
                !System.isBatch() &&
                !System.isFuture() &&
                !System.isQueueable()
            ) {
        
                System.enqueueJob(
                    new CRM_CrossSellEmailQueueable(
                        caseIdsToProcess
                    )
                );
            }*/
        //CRM_CaseTriggerExecution.checkGenAIFeedBack((Case[]) newItems.values(), (Map < Id, Case > ) oldItems);
        //CRM_CaseTriggerExecution.updateMilestone(Trigger.new);
        
        /*
        List<Case> caseList = (List<Case>) newItems.values();

            if (!caseList.isEmpty()) {
        
                Case c = caseList[0];
                Case oldRec = (Case) oldItems.get(c.Id);
        
                if (oldRec != null && oldRec.Status != c.Status) {
                    
                  List<String> specificOrigin = String.isNotBlank(Label.CRM_Digital_Channels)
                    ? Label.CRM_Digital_Channels.split(',')
                    : null;
        
                Case cas = [
                    SELECT Id, CRM_App_Id__c, CRM_Sub_Query_Descriptions__c,
                           Origin, RecordType.Name
                    FROM Case
                    WHERE Id = :c.Id
                    AND Origin IN :specificOrigin
                    AND CRM_Sub_Query_Descriptions__c = 'Statement of Account'
                    LIMIT 1
                ];
        
                Opportunity loan = null;
                if (cas != null && cas.CRM_App_Id__c != null) {
                    loan = [
                        SELECT Id, CRM_APR__c
                        FROM Opportunity
                        WHERE Id = :cas.CRM_App_Id__c
                        LIMIT 1
                    ];
                }
        
                if (
                    cas != null &&
                    loan != null &&
                    loan.CRM_APR__c == null &&
                    (cas.RecordType.Name == 'Retail' || cas.RecordType.Name == 'Document Generation') &&
                    cas.Origin != null
                ) {
                    System.debug('APR Condition Passed (Update) for Case: ' + cas.Id);
        
                    CRM_LoanDetailController.processLoanAPR(cas.Id);
                }
                
            }
                
            }*/

    }
    /*****************************************************
* Method Name: AfterDelete
* Author     : 
* Description: This method is used to run on after delete trigger context
* Created Date: 19/04/2023
* Related Component : 
*****************************************************/   
    public void AfterDelete(Map < Id, SObject > oldItems) {
        
    }
    /*****************************************************
* Method Name: AfterUndelete
* Author     : 
* Description: This method is used to run on after undelete trigger context
* Created Date: 19/04/2023
* Related Component : 
*****************************************************/ 
    public void AfterUndelete(Map < Id, SObject > oldItems) {
        
    }  
}
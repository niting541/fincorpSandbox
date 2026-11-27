/**
 * UPDATED: Call Log Case Flow - Apex support for parent Screen Flow CRM_CallLog_Case_Flow.
 * Loads Call Log context (Account / Opportunity) and optionally sets Call Log Case__c when Case Primary is true.
 * Does not update Call Log Account or Opportunity.
 */
public with sharing class CRM_CallLogCaseFlowController {
    public class CallLogContext {
        @AuraEnabled public Id callLogId;
        @AuraEnabled public String callLogName; // UPDATED: Call Log Case Flow - show Name on context screen
        @AuraEnabled public Id accountId;
        @AuraEnabled public String accountName;
        @AuraEnabled public Id opportunityId;
        @AuraEnabled public String opportunityName;
        @AuraEnabled public String accountRecordTypeName;
        @AuraEnabled public String accountRecordTypeDeveloperName;
        @AuraEnabled public Boolean isCorporate;
        @AuraEnabled public Boolean isInsurance;
    }

    /**
     * UPDATED: Call Log Case Flow - fetch Account/Opp from Call Log for parent context screen.
     */
    @AuraEnabled(cacheable=false)
    public static CallLogContext getCallLogContext(Id callLogId) {
        if (callLogId == null) {
            throw new AuraHandledException('Call Log Id is required.');
        }

        List<tdc_360CTI__Call_Log__c> logs = [
            SELECT Id,
                   Name,
                   tdc_360CTI__Account__c,
                   tdc_360CTI__Account__r.Name,
                   tdc_360CTI__Account__r.RecordType.Name,
                   tdc_360CTI__Account__r.RecordType.DeveloperName,
                   tdc_360CTI__Opportunity__c,
                   tdc_360CTI__Opportunity__r.Name,
                   tdc_360CTI__Opportunity__r.AccountId
            FROM tdc_360CTI__Call_Log__c
            WHERE Id = :callLogId
            LIMIT 1
        ];
        if (logs.isEmpty()) {
            throw new AuraHandledException('Call Log not found.');
        }

        tdc_360CTI__Call_Log__c logRow = logs[0];
        CallLogContext ctx = new CallLogContext();
        ctx.callLogId = logRow.Id;
        ctx.callLogName = logRow.Name; // UPDATED: Call Log Case Flow - Name for UI
        ctx.accountId = logRow.tdc_360CTI__Account__c;
        ctx.accountName = logRow.tdc_360CTI__Account__r != null ? logRow.tdc_360CTI__Account__r.Name : null;
        ctx.opportunityId = logRow.tdc_360CTI__Opportunity__c;
        ctx.opportunityName = logRow.tdc_360CTI__Opportunity__r != null ? logRow.tdc_360CTI__Opportunity__r.Name : null;

        // If Opp exists but Account blank on Call Log, derive Account from Opp (Case only; Call Log not updated).
        if (ctx.accountId == null && logRow.tdc_360CTI__Opportunity__r != null) {
            ctx.accountId = logRow.tdc_360CTI__Opportunity__r.AccountId;
        }

        if (ctx.accountId != null) {
            if (logRow.tdc_360CTI__Account__r != null && logRow.tdc_360CTI__Account__r.RecordType != null) {
                ctx.accountRecordTypeName = logRow.tdc_360CTI__Account__r.RecordType.Name;
                ctx.accountRecordTypeDeveloperName = logRow.tdc_360CTI__Account__r.RecordType.DeveloperName;
            } else {
                Account acc = [
                    SELECT Name, RecordType.Name, RecordType.DeveloperName
                    FROM Account
                    WHERE Id = :ctx.accountId
                    LIMIT 1
                ];
                ctx.accountName = acc.Name;
                ctx.accountRecordTypeName = acc.RecordType != null ? acc.RecordType.Name : null;
                ctx.accountRecordTypeDeveloperName = acc.RecordType != null ? acc.RecordType.DeveloperName : null;
            }
        }

        String rtName = ctx.accountRecordTypeName != null ? ctx.accountRecordTypeName.toLowerCase() : '';
        String rtDev = ctx.accountRecordTypeDeveloperName != null ? ctx.accountRecordTypeDeveloperName.toLowerCase() : '';
        ctx.isCorporate = rtName.contains('corporate') || rtDev.contains('corporate');
        ctx.isInsurance = rtName.contains('insurance') || rtDev.contains('insurance');
        return ctx;
    }

    /**
     * UPDATED: Call Log Case Flow - when Case Primary is true, set Call Log.Case__c (overwrite allowed).
     * When false, leaves Call Log.Case__c untouched. Never updates Account/Opportunity on Call Log.
     */
    @AuraEnabled
    public static void applyCasePrimaryToCallLog(Id callLogId, Id caseId, Boolean casePrimary) {
        if (callLogId == null || caseId == null || casePrimary != true) {
            return;
        }
        update new tdc_360CTI__Call_Log__c(
            Id = callLogId,
            Case__c = caseId
        );
    }

    /**
     * UPDATED: Call Log Case Flow - Account-scoped Opportunity options for parent context.
     */
    @AuraEnabled(cacheable=false)
    public static List<Opportunity> getOpportunitiesForAccount(Id accountId) {
        if (accountId == null) {
            return new List<Opportunity>();
        }
        return [
            SELECT Id, Name, AccountId
            FROM Opportunity
            WHERE AccountId = :accountId
            ORDER BY CreatedDate DESC
            LIMIT 200
        ];
    }

    /**
     * UPDATED: Call Log Case Flow - true when Opportunity.AccountId = selected Customer/Account.
     */
    @AuraEnabled(cacheable=false)
    public static Boolean isOpportunityRelatedToAccount(Id opportunityId, Id accountId) {
        if (opportunityId == null || accountId == null) {
            return false;
        }
        List<Opportunity> rows = [
            SELECT Id
            FROM Opportunity
            WHERE Id = :opportunityId
              AND AccountId = :accountId
            LIMIT 1
        ];
        return !rows.isEmpty();
    }
}
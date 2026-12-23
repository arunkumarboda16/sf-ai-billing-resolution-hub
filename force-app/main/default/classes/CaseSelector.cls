/**
 * @description Centralized Selector for Case billing dispute queries.
 *              Enforces sharing rules and CRUD/FLS via WITH USER_MODE.
 */
public with sharing class CaseSelector {
    /**
     * @description Fetches Cases by Salesforce Id.
     * @param caseIds Set of Case Ids to query.
     * @return Map of Case Id to Case record.
     */
    public static Map<Id, Case> selectByIds(Set<Id> caseIds) {
        if (caseIds == null || caseIds.isEmpty()) {
            return new Map<Id, Case>();
        }

        return new Map<Id, Case>([
            SELECT
                Id,
                CaseNumber,
                Subject,
                Status,
                IsClosed,
                IsStopped,
                OwnerId,
                AccountId,
                Invoice__c,
                Dispute_Amount__c,
                Dispute_Reason__c,
                AI_Summary__c,
                Sync_Status__c,
                Correlation_ID__c,
                External_Transaction_ID__c,
                Last_Sync_Timestamp__c
            FROM Case
            WHERE Id IN :caseIds
            WITH USER_MODE
        ]);
    }

    /**
     * @description Fetches open (non-closed) dispute Cases linked to the given Invoices,
     *              optionally excluding specific Case Ids (used during updates to avoid self-matching).
     * @param invoiceIds Set of Invoice__c Ids to check for active disputes.
     * @param excludeCaseIds Optional set of Case Ids to exclude from results.
     * @return List of open dispute Cases on those Invoices.
     */
    public static List<Case> selectOpenDisputesByInvoiceIds(
        Set<Id> invoiceIds,
        Set<Id> excludeCaseIds
    ) {
        if (invoiceIds == null || invoiceIds.isEmpty()) {
            return new List<Case>();
        }

        Set<Id> idsToExclude = excludeCaseIds == null ? new Set<Id>() : excludeCaseIds;

        return [
            SELECT
                Id,
                CaseNumber,
                Status,
                Invoice__c,
                Dispute_Amount__c,
                Sync_Status__c
            FROM Case
            WHERE Invoice__c IN :invoiceIds
                AND IsClosed = false
                AND Id NOT IN :idsToExclude
            WITH USER_MODE
        ];
    }

    /**
     * @description Fetches Cases by indexed Unique External ID Correlation_ID__c.
     * @param correlationIds Set of Correlation_ID__c values.
     * @return Map of Correlation_ID__c to Case record.
     */
    public static Map<String, Case> selectByCorrelationIds(Set<String> correlationIds) {
        Map<String, Case> casesByCorrelationId = new Map<String, Case>();
        if (correlationIds == null || correlationIds.isEmpty()) {
            return casesByCorrelationId;
        }

        for (Case c : [
            SELECT
                Id,
                CaseNumber,
                Status,
                AccountId,
                Invoice__c,
                Dispute_Amount__c,
                Sync_Status__c,
                Correlation_ID__c,
                External_Transaction_ID__c,
                Last_Sync_Timestamp__c
            FROM Case
            WHERE Correlation_ID__c IN :correlationIds
            WITH USER_MODE
        ]) {
            casesByCorrelationId.put(c.Correlation_ID__c, c);
        }

        return casesByCorrelationId;
    }
}

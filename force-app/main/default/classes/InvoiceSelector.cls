/**
 * @description Centralized Selector for Invoice__c queries.
 *              Enforces sharing rules and CRUD/FLS via WITH USER_MODE.
 */
public with sharing class InvoiceSelector {
    /**
     * @description Fetches Billing Invoices by Salesforce Id, including parent Account billing fields.
     * @param invoiceIds Set of Invoice__c Ids to query.
     * @return Map of Invoice__c Id to Invoice__c record.
     */
    public static Map<Id, Invoice__c> selectByIds(Set<Id> invoiceIds) {
        if (invoiceIds == null || invoiceIds.isEmpty()) {
            return new Map<Id, Invoice__c>();
        }

        return new Map<Id, Invoice__c>([
            SELECT
                Id,
                Name,
                Account__c,
                Account__r.External_Billing_ID__c,
                Account__r.Billing_Tier__c,
                Invoice_Number__c,
                Amount__c,
                Balance_Due__c,
                Due_Date__c,
                Status__c,
                Last_Sync_Timestamp__c
            FROM Invoice__c
            WHERE Id IN :invoiceIds
            WITH USER_MODE
        ]);
    }

    /**
     * @description Fetches Billing Invoices by indexed External ID Invoice_Number__c.
     * @param invoiceNumbers Set of external invoice numbers.
     * @return Map of Invoice_Number__c to Invoice__c record.
     */
    public static Map<String, Invoice__c> selectByInvoiceNumbers(Set<String> invoiceNumbers) {
        Map<String, Invoice__c> invoicesByNumber = new Map<String, Invoice__c>();
        if (invoiceNumbers == null || invoiceNumbers.isEmpty()) {
            return invoicesByNumber;
        }

        for (Invoice__c inv : [
            SELECT
                Id,
                Name,
                Account__c,
                Invoice_Number__c,
                Amount__c,
                Balance_Due__c,
                Due_Date__c,
                Status__c,
                Last_Sync_Timestamp__c
            FROM Invoice__c
            WHERE Invoice_Number__c IN :invoiceNumbers
            WITH USER_MODE
        ]) {
            invoicesByNumber.put(inv.Invoice_Number__c, inv);
        }

        return invoicesByNumber;
    }

    /**
     * @description Fetches all Billing Invoices for a set of Accounts, newest due date first.
     * @param accountIds Set of parent Account Ids.
     * @return List of Invoice__c records.
     */
    public static List<Invoice__c> selectByAccountIds(Set<Id> accountIds) {
        if (accountIds == null || accountIds.isEmpty()) {
            return new List<Invoice__c>();
        }

        return [
            SELECT
                Id,
                Name,
                Account__c,
                Invoice_Number__c,
                Amount__c,
                Balance_Due__c,
                Due_Date__c,
                Status__c,
                Last_Sync_Timestamp__c
            FROM Invoice__c
            WHERE Account__c IN :accountIds
            WITH USER_MODE
            ORDER BY Due_Date__c DESC
        ];
    }
}

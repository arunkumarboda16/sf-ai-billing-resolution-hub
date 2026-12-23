/**
 * @description Centralized Selector for Account queries.
 *              Enforces sharing rules and CRUD/FLS via WITH USER_MODE.
 */
public with sharing class AccountSelector {
    /**
     * @description Fetches Accounts by Salesforce Id.
     * @param accountIds Set of Account Ids to query.
     * @return Map of Account Id to Account record.
     */
    public static Map<Id, Account> selectByIds(Set<Id> accountIds) {
        if (accountIds == null || accountIds.isEmpty()) {
            return new Map<Id, Account>();
        }

        return new Map<Id, Account>([
            SELECT Id, Name, External_Billing_ID__c, Billing_Tier__c
            FROM Account
            WHERE Id IN :accountIds
            WITH USER_MODE
        ]);
    }

    /**
     * @description Fetches Accounts by indexed External_Billing_ID__c.
     * @param externalBillingIds Set of external AWS billing IDs.
     * @return Map of External_Billing_ID__c to Account record.
     */
    public static Map<String, Account> selectByExternalBillingIds(Set<String> externalBillingIds) {
        Map<String, Account> accountsByExtId = new Map<String, Account>();
        if (externalBillingIds == null || externalBillingIds.isEmpty()) {
            return accountsByExtId;
        }

        for (Account acct : [
            SELECT Id, Name, External_Billing_ID__c, Billing_Tier__c
            FROM Account
            WHERE External_Billing_ID__c IN :externalBillingIds
            WITH USER_MODE
        ]) {
            accountsByExtId.put(acct.External_Billing_ID__c, acct);
        }

        return accountsByExtId;
    }
}

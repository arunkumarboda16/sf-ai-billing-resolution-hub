@IsTest
private class SelectorTest {
    @TestSetup
    static void setupTestData() {
        Account acct = new Account(
            Name = 'Selector Test Corp',
            External_Billing_ID__c = 'EXT-SEL-001',
            Billing_Tier__c = 'Enterprise'
        );
        insert acct;

        Invoice__c inv1 = new Invoice__c(
            Account__c = acct.Id,
            Invoice_Number__c = 'INV-SEL-001',
            Amount__c = 1000.00,
            Balance_Due__c = 1000.00,
            Due_Date__c = Date.today().addDays(15),
            Status__c = 'Open'
        );
        Invoice__c inv2 = new Invoice__c(
            Account__c = acct.Id,
            Invoice_Number__c = 'INV-SEL-002',
            Amount__c = 250.00,
            Balance_Due__c = 250.00,
            Due_Date__c = Date.today().addDays(30),
            Status__c = 'Open'
        );
        insert new List<Invoice__c>{ inv1, inv2 };

        Case openDispute = new Case(
            Subject = 'Open Billing Dispute',
            AccountId = acct.Id,
            Invoice__c = inv1.Id,
            Dispute_Amount__c = 150.00,
            Status = 'New',
            Correlation_ID__c = 'CORR-SEL-001'
        );
        Case closedDispute = new Case(
            Subject = 'Closed Billing Dispute',
            AccountId = acct.Id,
            Invoice__c = inv1.Id,
            Dispute_Amount__c = 50.00,
            Status = 'Closed',
            Correlation_ID__c = 'CORR-SEL-002'
        );
        insert new List<Case>{ openDispute, closedDispute };
    }

    @IsTest
    static void testAccountSelectorQueriesAndEmptyGuards() {
        Account seeded = [SELECT Id, External_Billing_ID__c FROM Account LIMIT 1];

        Map<Id, Account> byId = AccountSelector.selectByIds(new Set<Id>{ seeded.Id });
        Assert.areEqual(1, byId.size(), 'Should return 1 Account by Id.');
        Assert.areEqual('Enterprise', byId.get(seeded.Id).Billing_Tier__c, 'Billing Tier should match.');

        Map<String, Account> byExtId = AccountSelector.selectByExternalBillingIds(
            new Set<String>{ 'EXT-SEL-001' }
        );
        Assert.areEqual(1, byExtId.size(), 'Should return 1 Account by External Billing ID.');
        Assert.areEqual(seeded.Id, byExtId.get('EXT-SEL-001').Id, 'Account Id should match.');

        // Empty/null guard clauses should return empty maps without spending SOQL
        Integer queriesBefore = Limits.getQueries();
        Assert.isTrue(AccountSelector.selectByIds(new Set<Id>()).isEmpty(), 'Empty Id set should return empty map.');
        Assert.isTrue(AccountSelector.selectByExternalBillingIds(null).isEmpty(), 'Null set should return empty map.');
        Assert.areEqual(queriesBefore, Limits.getQueries(), 'Guard clauses must consume 0 SOQL queries.');
    }

    @IsTest
    static void testInvoiceSelectorQueriesAndEmptyGuards() {
        Account seededAcct = [SELECT Id FROM Account LIMIT 1];
        Invoice__c seededInv = [SELECT Id FROM Invoice__c WHERE Invoice_Number__c = 'INV-SEL-001' LIMIT 1];

        Map<Id, Invoice__c> byId = InvoiceSelector.selectByIds(new Set<Id>{ seededInv.Id });
        Assert.areEqual(1, byId.size(), 'Should return 1 Invoice by Id.');
        Assert.areEqual('EXT-SEL-001', byId.get(seededInv.Id).Account__r.External_Billing_ID__c, 'Parent External Billing ID should be queried.');

        Map<String, Invoice__c> byNum = InvoiceSelector.selectByInvoiceNumbers(
            new Set<String>{ 'INV-SEL-001', 'INV-SEL-002' }
        );
        Assert.areEqual(2, byNum.size(), 'Should return 2 Invoices by Invoice Number.');

        List<Invoice__c> byAcct = InvoiceSelector.selectByAccountIds(new Set<Id>{ seededAcct.Id });
        Assert.areEqual(2, byAcct.size(), 'Should return 2 Invoices for the Account.');
        Assert.areEqual('INV-SEL-002', byAcct[0].Invoice_Number__c, 'Invoices should be ordered by Due_Date__c DESC.');

        Integer queriesBefore = Limits.getQueries();
        Assert.isTrue(InvoiceSelector.selectByIds(null).isEmpty(), 'Null set should return empty map.');
        Assert.isTrue(InvoiceSelector.selectByInvoiceNumbers(new Set<String>()).isEmpty(), 'Empty set should return empty map.');
        Assert.isTrue(InvoiceSelector.selectByAccountIds(null).isEmpty(), 'Null Account set should return empty list.');
        Assert.areEqual(queriesBefore, Limits.getQueries(), 'Guard clauses must consume 0 SOQL queries.');
    }

    @IsTest
    static void testCaseSelectorQueriesAndEmptyGuards() {
        Invoice__c inv1 = [SELECT Id FROM Invoice__c WHERE Invoice_Number__c = 'INV-SEL-001' LIMIT 1];
        Case openCase = [SELECT Id FROM Case WHERE Correlation_ID__c = 'CORR-SEL-001' LIMIT 1];

        Map<Id, Case> byId = CaseSelector.selectByIds(new Set<Id>{ openCase.Id });
        Assert.areEqual(1, byId.size(), 'Should return 1 Case by Id.');
        Assert.areEqual(150.00, byId.get(openCase.Id).Dispute_Amount__c, 'Dispute amount should match.');

        List<Case> openDisputes = CaseSelector.selectOpenDisputesByInvoiceIds(
            new Set<Id>{ inv1.Id },
            null
        );
        Assert.areEqual(1, openDisputes.size(), 'Should return only the 1 open dispute Case (excluding Closed).');
        Assert.areEqual(openCase.Id, openDisputes[0].Id, 'Returned Case should be the open dispute.');

        List<Case> excludedDisputes = CaseSelector.selectOpenDisputesByInvoiceIds(
            new Set<Id>{ inv1.Id },
            new Set<Id>{ openCase.Id }
        );
        Assert.areEqual(0, excludedDisputes.size(), 'Excluding the open Case Id should return 0 results.');

        Map<String, Case> byCorr = CaseSelector.selectByCorrelationIds(new Set<String>{ 'CORR-SEL-001' });
        Assert.areEqual(1, byCorr.size(), 'Should return 1 Case by Correlation ID.');
        Assert.areEqual(openCase.Id, byCorr.get('CORR-SEL-001').Id, 'Case Id should match.');

        Integer queriesBefore = Limits.getQueries();
        Assert.isTrue(CaseSelector.selectByIds(null).isEmpty(), 'Null Id set should return empty map.');
        Assert.isTrue(CaseSelector.selectOpenDisputesByInvoiceIds(new Set<Id>(), null).isEmpty(), 'Empty Invoice set should return empty list.');
        Assert.isTrue(CaseSelector.selectByCorrelationIds(null).isEmpty(), 'Null Correlation set should return empty map.');
        Assert.areEqual(queriesBefore, Limits.getQueries(), 'Guard clauses must consume 0 SOQL queries.');
    }
}

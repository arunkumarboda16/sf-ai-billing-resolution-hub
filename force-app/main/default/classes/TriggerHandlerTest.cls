@IsTest
private class TriggerHandlerTest {
    private class MockTriggerHandler extends TriggerHandler {
        public List<String> executedEvents = new List<String>();

        /**
         * Creates a mock trigger handler for the specified object.
         * @param objectApiName The API name of the object to handle triggers for.
         */
        public MockTriggerHandler(String objectApiName) {
            super(objectApiName);
        }

        protected override void beforeInsert() {
            executedEvents.add('BEFORE_INSERT');
        }
        protected override void beforeUpdate() {
            executedEvents.add('BEFORE_UPDATE');
        }
        protected override void beforeDelete() {
            executedEvents.add('BEFORE_DELETE');
        }
        protected override void afterInsert() {
            executedEvents.add('AFTER_INSERT');
        }
        protected override void afterUpdate() {
            executedEvents.add('AFTER_UPDATE');
        }
        protected override void afterDelete() {
            executedEvents.add('AFTER_DELETE');
        }
        protected override void afterUndelete() {
            executedEvents.add('AFTER_UNDELETE');
        }
    }

    @IsTest
    static void testAllTriggerContextsDispatch() {
        TriggerHandler.clearAllBypasses();
        TriggerHandler.clearAllLoopCounts();

        MockTriggerHandler handler = new MockTriggerHandler('Case');
        List<TriggerOperation> operations = new List<TriggerOperation>{
            TriggerOperation.BEFORE_INSERT,
            TriggerOperation.BEFORE_UPDATE,
            TriggerOperation.BEFORE_DELETE,
            TriggerOperation.AFTER_INSERT,
            TriggerOperation.AFTER_UPDATE,
            TriggerOperation.AFTER_DELETE,
            TriggerOperation.AFTER_UNDELETE
        };

        for (TriggerOperation op : operations) {
            handler.testContext = op;
            handler.run();
        }

        Assert.areEqual(7, handler.executedEvents.size(), 'All 7 trigger contexts should dispatch.');
        Assert.areEqual('BEFORE_INSERT', handler.executedEvents[0], 'First context should be BEFORE_INSERT.');
        Assert.areEqual('AFTER_UNDELETE', handler.executedEvents[6], 'Last context should be AFTER_UNDELETE.');
    }

    @IsTest
    static void testProgrammaticBypassPreventsExecution() {
        TriggerHandler.clearAllBypasses();
        TriggerHandler.bypass('Case');

        MockTriggerHandler handler = new MockTriggerHandler('Case');
        handler.testContext = TriggerOperation.BEFORE_INSERT;
        handler.run();

        Assert.isTrue(TriggerHandler.isBypassed('Case'), 'Case trigger should be bypassed.');
        Assert.areEqual(0, handler.executedEvents.size(), 'Bypassed handler should not execute.');

        TriggerHandler.clearBypass('Case');
        Assert.isFalse(TriggerHandler.isBypassed('Case'), 'Bypass should be cleared.');

        handler.run();
        Assert.areEqual(1, handler.executedEvents.size(), 'Handler should run after clearing bypass.');
    }

    @IsTest
    static void testMaxLoopCountStopsRecursion() {
        TriggerHandler.clearAllBypasses();
        TriggerHandler.clearAllLoopCounts();

        MockTriggerHandler handler = new MockTriggerHandler('Invoice__c');
        handler.setMaxLoopCount(2);
        handler.testContext = TriggerOperation.AFTER_UPDATE;

        handler.run();
        handler.run();
        handler.run(); // 3rd call should be blocked by recursion guard

        Assert.areEqual(2, handler.executedEvents.size(), 'Max loop count of 2 should block the 3rd run.');

        TriggerHandler.clearLoopCount('Invoice__c');
        handler.run();
        Assert.areEqual(3, handler.executedEvents.size(), 'Clearing loop count should allow execution again.');
    }

    @IsTest
    static void testCaseAndInvoiceTriggersFireCleanly() {
        Account acct = new Account(
            Name = 'Trigger Framework Test Co',
            External_Billing_ID__c = 'EXT-TRIG-001',
            Billing_Tier__c = 'Enterprise'
        );
        insert acct;

        Invoice__c inv = new Invoice__c(
            Account__c = acct.Id,
            Invoice_Number__c = 'INV-TRIG-001',
            Amount__c = 500.00,
            Balance_Due__c = 500.00,
            Due_Date__c = Date.today().addDays(30),
            Status__c = 'Open'
        );
         insert inv;
        inv.Balance_Due__c = 450.00;

        Case c = new Case(
            Subject = 'Trigger Smoke Test',
            AccountId = acct.Id,
            Invoice__c = inv.Id,
            Status = 'New'
        );
        insert c;
        c.Status = 'Working';
        update c;

        Case updatedCase = [SELECT Status FROM Case WHERE Id = :c.Id];
        Assert.areEqual('Working', updatedCase.Status, 'Case trigger should allow insert and update cleanly.');
    }
}

/**
 * @description Reusable enterprise Trigger Handler base class supporting:
 *              1. Single-trigger-per-object context dispatch
 *              2. Declarative kill-switch via Trigger_Bypass__mdt (0 SOQL via getAll())
 *              3. Programmatic bypass for tests & bulk operations
 *              4. Static loop-count recursion guards
 */
public virtual with sharing class TriggerHandler {
    private static Set<String> bypassedObjects = new Set<String>();
    private static Map<String, Integer> loopCounts = new Map<String, Integer>();
    private static Map<String, Integer> maxLoopCounts = new Map<String, Integer>();

    @TestVisible
    private TriggerOperation testContext;

    private String objectApiName;

    /**
     * @description Initializes the trigger handler for the specified SObject.
     * @param objectApiName The API name of the SObject handled by this trigger.
     */
    public TriggerHandler(String objectApiName) {
        this.objectApiName = objectApiName;
    }

    /**
     * @description Main entry point invoked from every SObject trigger.
     */
    public void run() {
        if (!validateRun()) {
            return;
        }

        TriggerOperation operation = getOperation();
        if (operation == null) {
            return;
        }

        incrementLoopCount();

        switch on operation {
            when BEFORE_INSERT {
                beforeInsert();
            }
            when BEFORE_UPDATE {
                beforeUpdate();
            }
            when BEFORE_DELETE {
                beforeDelete();
            }
            when AFTER_INSERT {
                afterInsert();
            }
            when AFTER_UPDATE {
                afterUpdate();
            }
            when AFTER_DELETE {
                afterDelete();
            }
            when AFTER_UNDELETE {
                afterUndelete();
            }
        }
    }

    // -------------------------------------------------------------------------
    // Bypass & Recursion Controls
    // -------------------------------------------------------------------------

    /**
     * @description Adds an object to the programmatic trigger bypass set.
     * @param objectApiName The API name of the SObject to bypass.
     */
    public static void bypass(String objectApiName) {
        bypassedObjects.add(objectApiName);
    }

    /**
     * @description Removes an object from the programmatic trigger bypass set.
     * @param objectApiName The API name of the SObject to remove from the bypass set.
     */
    public static void clearBypass(String objectApiName) {
        bypassedObjects.remove(objectApiName);
    }

    /**
     * @description Clears all objects from the programmatic trigger bypass set.
     */
    public static void clearAllBypasses() {
        bypassedObjects.clear();
    }

    /**
     * @description Checks whether an object is bypassed programmatically or by metadata configuration.
     * @param objectApiName The API name of the SObject to check.
     * @return True when the object bypass is active; otherwise, false.
     */
    public static Boolean isBypassed(String objectApiName) {
        if (bypassedObjects.contains(objectApiName)) {
            return true;
        }
        return isMetadataBypassActive(objectApiName);
    }

    /**
     * @description Sets the maximum number of times this object handler may execute.
     * @param maxCount The maximum allowed loop count for the object.
     */
    public void setMaxLoopCount(Integer maxCount) {
        maxLoopCounts.put(this.objectApiName, maxCount);
    }

    /**
     * @description Clears the loop count for the specified object.
     * @param objectApiName The API name of the SObject whose loop count will be cleared.
     */
    public static void clearLoopCount(String objectApiName) {
        loopCounts.remove(objectApiName);
    }

    /**
     * @description Clears all object loop counts and maximum loop-count settings.
     */
    public static void clearAllLoopCounts() {
        loopCounts.clear();
        maxLoopCounts.clear();
    }

    // -------------------------------------------------------------------------
    // Internal Validation Helpers
    // -------------------------------------------------------------------------

    private Boolean validateRun() {
        if (!Trigger.isExecuting && this.testContext == null) {
            return false;
        }
        if (isBypassed(this.objectApiName)) {
            return false;
        }
        if (isMaxLoopExceeded()) {
            return false;
        }
        return true;
    }

    private TriggerOperation getOperation() {
        return this.testContext != null ? this.testContext : Trigger.operationType;
    }

    private Boolean isMaxLoopExceeded() {
        if (!maxLoopCounts.containsKey(this.objectApiName)) {
            return false;
        }
        Integer currentCount = loopCounts.containsKey(this.objectApiName)
            ? loopCounts.get(this.objectApiName)
            : 0;
        return currentCount >= maxLoopCounts.get(this.objectApiName);
    }

    private void incrementLoopCount() {
        Integer currentCount = loopCounts.containsKey(this.objectApiName)
            ? loopCounts.get(this.objectApiName)
            : 0;
        loopCounts.put(this.objectApiName, currentCount + 1);
    }

    private static Boolean isMetadataBypassActive(String objectApiName) {
        for (Trigger_Bypass__mdt config : Trigger_Bypass__mdt.getAll().values()) {
            if (config.Object_API_Name__c == objectApiName && config.Bypass_Active__c == true) {
                return true;
            }
        }
        return false;
    }

    // -------------------------------------------------------------------------
    // Virtual Context Hooks (Overridden by SObject Handler Subclasses)
    // -------------------------------------------------------------------------

    protected virtual void beforeInsert() {
        return;
    }
    protected virtual void beforeUpdate() {
        return;
    }
    protected virtual void beforeDelete() {
        return;
    }
    protected virtual void afterInsert() {
        return;
    }
    protected virtual void afterUpdate() {
        return;
    }
    protected virtual void afterDelete() {
        return;
    }
    protected virtual void afterUndelete() {
        return;
    }
}

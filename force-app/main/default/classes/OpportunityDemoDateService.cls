public with sharing class OpportunityDemoDateService {

    public class DemoDateException extends Exception {}

    /**
     * Returns a single Opportunity with its demoDate__c value.
     * Throws DemoDateException when the record does not exist or is inaccessible.
     */
    @AuraEnabled(cacheable=true)
    public static Opportunity getDemoDate(Id opportunityId) {
        if (opportunityId == null) {
            throw new DemoDateException('opportunityId is required');
        }
        List<Opportunity> results = [
            SELECT Id, Name, demoDate__c
            FROM   Opportunity
            WHERE  Id = :opportunityId
            WITH   USER_MODE
        ];
        if (results.isEmpty()) {
            throw new DemoDateException('Opportunity not found: ' + opportunityId);
        }
        return results[0];
    }

    /**
     * Persists a new demoDate__c value on the given Opportunity.
     * Runs with USER_MODE so FLS and sharing rules are enforced.
     */
    @AuraEnabled
    public static void saveDemoDate(Id opportunityId, Date demoDate) {
        if (opportunityId == null) {
            throw new DemoDateException('opportunityId is required');
        }
        List<Opportunity> opps = [
            SELECT Id
            FROM   Opportunity
            WHERE  Id = :opportunityId
            WITH   USER_MODE
        ];
        if (opps.isEmpty()) {
            throw new DemoDateException('Opportunity not found or inaccessible: ' + opportunityId);
        }
        opps[0].demoDate__c = demoDate;
        Database.update(opps, AccessLevel.USER_MODE);
    }

    /**
     * Returns Opportunities whose Demo Date falls within the next daysAhead days
     * (inclusive of today). Ordered by Demo Date ascending.
     */
    @AuraEnabled(cacheable=true)
    public static List<Opportunity> getUpcomingDemos(Integer daysAhead) {
        if (daysAhead == null || daysAhead < 0) {
            throw new DemoDateException('daysAhead must be a non-negative integer');
        }
        Date today  = Date.today();
        Date cutoff = today.addDays(daysAhead);
        return [
            SELECT Id, Name, demoDate__c, StageName, Amount, Owner.Name
            FROM   Opportunity
            WHERE  demoDate__c >= :today
              AND  demoDate__c <= :cutoff
            WITH   USER_MODE
            ORDER BY demoDate__c ASC
            LIMIT  200
        ];
    }

    /**
     * Clears the demoDate__c field on all provided Opportunity IDs in one DML.
     * Intended for bulk resets (e.g. stage-based automation).
     */
    public static void clearDemoDates(List<Id> opportunityIds) {
        if (opportunityIds == null || opportunityIds.isEmpty()) {
            return;
        }
        List<Opportunity> toUpdate = new List<Opportunity>();
        for (Id oppId : opportunityIds) {
            toUpdate.add(new Opportunity(Id = oppId, demoDate__c = null));
        }
        Database.update(toUpdate, AccessLevel.USER_MODE);
    }
}

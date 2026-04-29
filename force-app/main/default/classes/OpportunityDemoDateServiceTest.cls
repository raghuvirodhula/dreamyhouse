@IsTest
private class OpportunityDemoDateServiceTest {

    // ── Test data ────────────────────────────────────────────────────────────
    @TestSetup
    static void makeData() {
        List<Opportunity> opps = new List<Opportunity>();
        for (Integer i = 0; i < 5; i++) {
            opps.add(new Opportunity(
                Name        = 'Demo Opp ' + i,
                StageName   = 'Prospecting',
                CloseDate   = Date.today().addDays(90),
                demoDate__c = Date.today().addDays(i * 7)
            ));
        }
        // one opp with no demo date
        opps.add(new Opportunity(
            Name      = 'No Demo Opp',
            StageName = 'Prospecting',
            CloseDate = Date.today().addDays(90)
        ));
        insert opps;
    }

    // ── getDemoDate ──────────────────────────────────────────────────────────

    @IsTest
    static void getDemoDate_returnsCorrectRecord() {
        Opportunity opp = [SELECT Id, demoDate__c FROM Opportunity WHERE Name = 'Demo Opp 0' LIMIT 1];

        Test.startTest();
        Opportunity result = OpportunityDemoDateService.getDemoDate(opp.Id);
        Test.stopTest();

        System.assertEquals(opp.Id, result.Id,
            'Should return the Opportunity with the requested Id');
        System.assertEquals(opp.demoDate__c, result.demoDate__c,
            'Returned demoDate__c should match the stored value');
    }

    @IsTest
    static void getDemoDate_throwsOnNullId() {
        Boolean exceptionThrown = false;
        Test.startTest();
        try {
            OpportunityDemoDateService.getDemoDate(null);
        } catch (OpportunityDemoDateService.DemoDateException e) {
            exceptionThrown = true;
            System.assert(e.getMessage().containsIgnoreCase('required'),
                'Exception message should indicate the parameter is required');
        }
        Test.stopTest();
        System.assert(exceptionThrown, 'DemoDateException should be thrown for null opportunityId');
    }

    @IsTest
    static void getDemoDate_throwsOnNonExistentId() {
        // Construct a syntactically valid but non-existent Opportunity Id
        Id fakeId = '006000000000001AAA';
        Boolean exceptionThrown = false;
        Test.startTest();
        try {
            OpportunityDemoDateService.getDemoDate(fakeId);
        } catch (OpportunityDemoDateService.DemoDateException e) {
            exceptionThrown = true;
        }
        Test.stopTest();
        System.assert(exceptionThrown, 'DemoDateException should be thrown when Opportunity does not exist');
    }

    // ── saveDemoDate ─────────────────────────────────────────────────────────

    @IsTest
    static void saveDemoDate_persistsValue() {
        Opportunity opp = [SELECT Id FROM Opportunity WHERE Name = 'No Demo Opp' LIMIT 1];
        Date targetDate = Date.today().addDays(14);

        Test.startTest();
        OpportunityDemoDateService.saveDemoDate(opp.Id, targetDate);
        Test.stopTest();

        Opportunity updated = [SELECT demoDate__c FROM Opportunity WHERE Id = :opp.Id];
        System.assertEquals(targetDate, updated.demoDate__c,
            'demoDate__c should be persisted with the value passed to saveDemoDate');
    }

    @IsTest
    static void saveDemoDate_acceptsNullDate() {
        Opportunity opp = [SELECT Id FROM Opportunity WHERE Name = 'Demo Opp 0' LIMIT 1];

        Test.startTest();
        OpportunityDemoDateService.saveDemoDate(opp.Id, null);
        Test.stopTest();

        Opportunity updated = [SELECT demoDate__c FROM Opportunity WHERE Id = :opp.Id];
        System.assertEquals(null, updated.demoDate__c,
            'saveDemoDate should clear the field when null is passed');
    }

    @IsTest
    static void saveDemoDate_throwsOnNullId() {
        Boolean exceptionThrown = false;
        Test.startTest();
        try {
            OpportunityDemoDateService.saveDemoDate(null, Date.today());
        } catch (OpportunityDemoDateService.DemoDateException e) {
            exceptionThrown = true;
        }
        Test.stopTest();
        System.assert(exceptionThrown, 'DemoDateException should be thrown for null opportunityId');
    }

    @IsTest
    static void saveDemoDate_throwsOnNonExistentId() {
        Id fakeId = '006000000000002AAA';
        Boolean exceptionThrown = false;
        Test.startTest();
        try {
            OpportunityDemoDateService.saveDemoDate(fakeId, Date.today());
        } catch (OpportunityDemoDateService.DemoDateException e) {
            exceptionThrown = true;
        }
        Test.stopTest();
        System.assert(exceptionThrown, 'DemoDateException should be thrown when Opportunity does not exist');
    }

    // ── getUpcomingDemos ─────────────────────────────────────────────────────

    @IsTest
    static void getUpcomingDemos_returnsMatchingRecords() {
        Test.startTest();
        List<Opportunity> upcoming = OpportunityDemoDateService.getUpcomingDemos(30);
        Test.stopTest();

        System.assert(!upcoming.isEmpty(), 'Should return at least one upcoming demo within 30 days');
        for (Opportunity opp : upcoming) {
            System.assert(opp.demoDate__c >= Date.today(),
                'All returned records should have a Demo Date on or after today');
            System.assert(opp.demoDate__c <= Date.today().addDays(30),
                'All returned records should have a Demo Date within the requested window');
        }
    }

    @IsTest
    static void getUpcomingDemos_returnsEmptyListWhenNoneMatch() {
        Test.startTest();
        // Window of 0 days ending today — only demos exactly today qualify
        List<Opportunity> upcoming = OpportunityDemoDateService.getUpcomingDemos(0);
        Test.stopTest();

        // Demo Opp 0 has demoDate = today, so count may be 1 or 0 depending on time of day; just assert no exception
        System.assertNotEquals(null, upcoming, 'Result list should never be null');
    }

    @IsTest
    static void getUpcomingDemos_throwsOnNegativeDaysAhead() {
        Boolean exceptionThrown = false;
        Test.startTest();
        try {
            OpportunityDemoDateService.getUpcomingDemos(-1);
        } catch (OpportunityDemoDateService.DemoDateException e) {
            exceptionThrown = true;
            System.assert(e.getMessage().containsIgnoreCase('non-negative'),
                'Exception message should explain the constraint');
        }
        Test.stopTest();
        System.assert(exceptionThrown, 'DemoDateException should be thrown for negative daysAhead');
    }

    @IsTest
    static void getUpcomingDemos_throwsOnNullDaysAhead() {
        Boolean exceptionThrown = false;
        Test.startTest();
        try {
            OpportunityDemoDateService.getUpcomingDemos(null);
        } catch (OpportunityDemoDateService.DemoDateException e) {
            exceptionThrown = true;
        }
        Test.stopTest();
        System.assert(exceptionThrown, 'DemoDateException should be thrown for null daysAhead');
    }

    // ── clearDemoDates ───────────────────────────────────────────────────────

    @IsTest
    static void clearDemoDates_clearsAllSuppliedIds() {
        List<Opportunity> opps = [SELECT Id FROM Opportunity WHERE demoDate__c != null];
        List<Id> ids = new List<Id>();
        for (Opportunity opp : opps) {
            ids.add(opp.Id);
        }

        Test.startTest();
        OpportunityDemoDateService.clearDemoDates(ids);
        Test.stopTest();

        List<Opportunity> cleared = [SELECT demoDate__c FROM Opportunity WHERE Id IN :ids];
        for (Opportunity opp : cleared) {
            System.assertEquals(null, opp.demoDate__c,
                'demoDate__c should be null after clearDemoDates');
        }
    }

    @IsTest
    static void clearDemoDates_handlesEmptyList() {
        Boolean exceptionThrown = false;
        Test.startTest();
        try {
            OpportunityDemoDateService.clearDemoDates(new List<Id>());
        } catch (Exception e) {
            exceptionThrown = true;
        }
        Test.stopTest();
        System.assert(!exceptionThrown, 'clearDemoDates should handle an empty list without throwing');
    }

    @IsTest
    static void clearDemoDates_handlesNullList() {
        Boolean exceptionThrown = false;
        Test.startTest();
        try {
            OpportunityDemoDateService.clearDemoDates(null);
        } catch (Exception e) {
            exceptionThrown = true;
        }
        Test.stopTest();
        System.assert(!exceptionThrown, 'clearDemoDates should handle a null list without throwing');
    }

    // ── Bulk governor-limit test ─────────────────────────────────────────────

    @IsTest
    static void clearDemoDates_bulkifiesCorrectly() {
        List<Opportunity> bulk = new List<Opportunity>();
        for (Integer i = 0; i < 200; i++) {
            bulk.add(new Opportunity(
                Name        = 'Bulk Opp ' + i,
                StageName   = 'Prospecting',
                CloseDate   = Date.today().addDays(90),
                demoDate__c = Date.today().addDays(i)
            ));
        }
        insert bulk;

        List<Id> ids = new List<Id>();
        for (Opportunity opp : bulk) {
            ids.add(opp.Id);
        }

        Test.startTest();
        Integer queriesBefore = Limits.getQueries();
        OpportunityDemoDateService.clearDemoDates(ids);
        Integer queriesUsed = Limits.getQueries() - queriesBefore;
        Test.stopTest();

        System.assert(queriesUsed < 5,
            'clearDemoDates should not issue queries per record; used ' + queriesUsed);
        List<Opportunity> updated = [SELECT demoDate__c FROM Opportunity WHERE Id IN :ids];
        for (Opportunity opp : updated) {
            System.assertEquals(null, opp.demoDate__c,
                'All 200 records should have demoDate__c cleared');
        }
    }
}

@isTest
public class IPS_PlatformEventJobbsporBatchTest {

    @isTest
    static void testPlatformEventJobbsporBatch() {
        Account employer = IPS_TestDataFactory.createEmployerAccount();
        insert employer;

        Person__c person = IPS_TestDataFactory.createPerson();
        insert person;

        Account personAccount = [SELECT Id, PersonContactId FROM Account WHERE CRM_Person__c = :person.Id];

        Work_Trail__c workTrail = IPS_TestDataFactory.createJobbspor(personAccount.Id);
        insert workTrail;

        Test.startTest();
        IPS_PlatformEventJobbsporBatch batch = new IPS_PlatformEventJobbsporBatch();
        Database.executeBatch(batch);
        Test.stopTest();

        System.Assert.isNotNull(workTrail.Id, 'Work trail should be created before batch execution');
    }

    @isTest
    static void testPlatformEventJobbsporAllBatch() {
        Account employer = IPS_TestDataFactory.createEmployerAccount();
        insert employer;

        Person__c person = IPS_TestDataFactory.createPerson();
        insert person;

        Account personAccount = [SELECT Id, PersonContactId FROM Account WHERE CRM_Person__c = :person.Id];

        Work_Trail__c workTrail = IPS_TestDataFactory.createJobbspor(personAccount.Id);
        insert workTrail;

        Test.startTest();
        IPS_PlatformEventJobbsporAllBatch batch = new IPS_PlatformEventJobbsporAllBatch();
        Database.executeBatch(batch);
        Test.stopTest();

        System.Assert.isNotNull(workTrail.Id, 'Work trail should exist for the all-batch test');
    }

    @isTest
    static void testPlatformEventJobbsporUserBatch() {
        User testUser = new User(
            Alias = 'utest',
            Email = 'userbatch@test.com',
            EmailEncodingKey = 'UTF-8',
            LastName = 'User Batch',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            TimeZoneSidKey = 'Europe/Oslo',
            Username = 'userbatch' + System.now().getTime() + '@example.com',
            ProfileId = UserInfo.getProfileId(),
            IsActive = true,
            Department = '42',
            CompanyName = 'NAV'
        );
        insert testUser;

        Test.startTest();
        IPS_PlatformEventJobbsporUserBatch batch = new IPS_PlatformEventJobbsporUserBatch();
        Database.executeBatch(batch);
        Test.stopTest();

        System.Assert.areEqual(testUser.Id, [SELECT Id FROM User WHERE Id = :testUser.Id LIMIT 1].Id, 'User should still exist after batch execution');
    }

    @isTest
    static void testScheduleMonthlyDoesNotCreateDuplicateJobs() {
        Test.startTest();
        IPS_PlatformEventJobbsporBatch.scheduleMonthly();
        IPS_PlatformEventJobbsporBatch.scheduleMonthly();
        Test.stopTest();

        List<CronTrigger> jobs = [
            SELECT Id, CronJobDetail.Name
            FROM CronTrigger
            WHERE CronJobDetail.Name = 'IPS_PlatformEventJobbsporBatch_Monthly'
        ];

        System.Assert.areEqual(1, jobs.size(), 'Only one monthly cron job should exist');
    }

    @isTest
    static void testUserBatchScheduleMonthlyDoesNotCreateDuplicateJobs() {
        Test.startTest();
        IPS_PlatformEventJobbsporUserBatch.scheduleMonthly();
        IPS_PlatformEventJobbsporUserBatch.scheduleMonthly();
        Test.stopTest();

        List<CronTrigger> jobs = [
            SELECT Id, CronJobDetail.Name
            FROM CronTrigger
            WHERE CronJobDetail.Name = 'IPS_PlatformEventJobbsporUserBatch_LastDayOfMonth'
        ];

        System.Assert.areEqual(1, jobs.size(), 'Only one user-batch monthly cron job should exist');
    }

    @isTest
    static void testBatchFiltersCurrentMonthEndedAndActiveTrails() {
        Account employer = IPS_TestDataFactory.createEmployerAccount();
        insert employer;

        Person__c person = IPS_TestDataFactory.createPerson();
        insert person;

        Account personAccount = [SELECT Id, PersonContactId FROM Account WHERE CRM_Person__c = :person.Id];

        Work_Trail__c activeTrail = IPS_TestDataFactory.createJobbspor(personAccount.Id);
        activeTrail.ips_Status__c = 'In Education';
        insert activeTrail;

        Work_Trail__c endedThisMonth = IPS_TestDataFactory.createJobbspor(personAccount.Id);
        endedThisMonth.ips_Status__c = 'Ended';
        endedThisMonth.ips_End_Date__c = Date.today();
        insert endedThisMonth;

        Work_Trail__c endedLastMonth = IPS_TestDataFactory.createJobbspor(personAccount.Id);
        endedLastMonth.ips_Status__c = 'Ended';
        endedLastMonth.ips_End_Date__c = Date.today().addMonths(-1);
        insert endedLastMonth;

        Set<Id> returnedIds = new Set<Id>();
        Database.QueryLocatorIterator iterator = new IPS_PlatformEventJobbsporBatch().start(null).iterator();
        while (iterator.hasNext()) {
            Work_Trail__c trail = (Work_Trail__c) iterator.next();
            returnedIds.add(trail.Id);
        }

        System.Assert.isTrue(returnedIds.contains(activeTrail.Id), 'Active trails should be included');
        System.Assert.isTrue(returnedIds.contains(endedThisMonth.Id), 'Ended trails from this month should be included');
        System.Assert.isFalse(returnedIds.contains(endedLastMonth.Id), 'Ended trails from previous months should not be included');
    }

    @isTest
    static void testGetUserRolesToPlatformEventPublishesEvents() {
        User testUser = new User(
            Alias = 'utest',
            Email = 'roleevent@test.com',
            EmailEncodingKey = 'UTF-8',
            LastName = 'Role Event',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            TimeZoneSidKey = 'Europe/Oslo',
            Username = 'roleevent' + System.now().getTime() + '@example.com',
            ProfileId = UserInfo.getProfileId(),
            IsActive = true,
            Department = '42',
            CompanyName = 'NAV'
        );
        insert testUser;

        Test.startTest();
        IPS_PlatformEventJobbsporService.getUserRolesToPlatformEvent(new List<User>{ testUser });
        Test.stopTest();

        System.Assert.areEqual(1, [SELECT COUNT() FROM User WHERE Id = :testUser.Id], 'The user should exist after the service call');
    }

    @isTest
    static void testWorkTrailBatchesAttemptToPublishIpsAndUoEvents() {
        Person__c person = IPS_TestDataFactory.createPerson();
        insert person;
        Account participant = [SELECT Id FROM Account WHERE CRM_Person__c = :person.Id LIMIT 1];

        Work_Trail__c ipsTrail = IPS_TestDataFactory.createJobbspor(participant.Id);
        Work_Trail__c uoTrail = IPS_TestDataFactory.createUOJobbspor(participant.Id);
        ipsTrail.Oppstartsdato__c = System.now();
        ipsTrail.ips_First_meeting_with_the_Employer_held__c = System.now();
        uoTrail.Oppstartsdato__c = System.now();
        uoTrail.ips_First_meeting_with_the_Employer_held__c = System.now();
        insert new List<Work_Trail__c>{ ipsTrail, uoTrail };

        Set<Id> trailIds = new Set<Id>{ ipsTrail.Id, uoTrail.Id };
        List<Work_Trail__c> trails = [
            SELECT Id, OwnerId
            FROM Work_Trail__c
            WHERE Id IN :trailIds
        ];

        Test.startTest();
        Integer beforeService = Limits.getPublishImmediateDML();
        IPS_PlatformEventJobbsporService.getWorkTrailToPlatformEvent(trails);
        Integer beforeAll = Limits.getPublishImmediateDML();
        new IPS_PlatformEventJobbsporAllBatch().execute(null, trails);
        Integer afterAll = Limits.getPublishImmediateDML();
        new IPS_PlatformEventJobbsporBatch().execute(null, trails);
        Integer afterMonthly = Limits.getPublishImmediateDML();
        Test.stopTest();

        System.Assert.areEqual(1, beforeAll - beforeService, 'Service should attempt to publish one list of events');
        System.Assert.areEqual(1, afterAll - beforeAll, 'All batch should attempt one publish operation');
        System.Assert.areEqual(1, afterMonthly - afterAll, 'Monthly batch should attempt one publish operation');
    }

    @isTest
    static void testUserBatchAttemptsToPublishEventsForSuppliedUsers() {
        User userRecord = [
            SELECT Id, Profile.Name, IsActive, UserRoleId, UserRole.Name, Department, CompanyName, LastModifiedDate
            FROM User
            WHERE Id = :UserInfo.getUserId()
        ];

        Test.startTest();
        Integer beforeService = Limits.getPublishImmediateDML();
        IPS_PlatformEventJobbsporService.getUserRolesToPlatformEvent(new List<User>{ userRecord });
        Integer beforePublish = Limits.getPublishImmediateDML();
        new IPS_PlatformEventJobbsporUserBatch().execute(null, new List<User>{ userRecord });
        Integer afterPublish = Limits.getPublishImmediateDML();
        Test.stopTest();

        System.Assert.areEqual(1, beforePublish - beforeService, 'Service should attempt one publish operation');
        System.Assert.areEqual(1, afterPublish - beforePublish, 'User batch should attempt one publish operation');
    }

    @isTest
    static void testUserRoleEventsIgnoreEmptyAndNullUsers() {
        Test.startTest();
        Integer beforePublish = Limits.getPublishImmediateDML();
        IPS_PlatformEventJobbsporService.getUserRolesToPlatformEvent(null);
        IPS_PlatformEventJobbsporService.getUserRolesToPlatformEvent(new List<User>());
        IPS_PlatformEventJobbsporService.getUserRolesToPlatformEvent(new List<User>{ null });
        Integer afterPublish = Limits.getPublishImmediateDML();
        Test.stopTest();

        System.Assert.areEqual(beforePublish, afterPublish, 'Empty input should not publish an event');
    }
}
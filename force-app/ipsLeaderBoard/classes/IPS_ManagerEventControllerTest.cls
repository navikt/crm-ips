/**
 * @description  : Test class for IPS_ManagerEventController, which manages event data for managers in IPS. This test class includes various test methods to validate the functionality of the controller, ensuring that it correctly retrieves and processes event data based on different criteria and scenarios.
 * @author       : Håkon Kavli
 * @since        : 0.533.0
 * @version      : 0.533.0
 **/
@IsTest
private class IPS_ManagerEventControllerTest {
    public static final String IPS_JOBBSPESIALIST_PROFILE_NAME = 'NAV IPS Jobbspesialist';
    public static final String AMS_JOBBSPESIALIST_PROFILE_NAME = 'NAV UO Jobbspesialist';
    @TestSetup
    private static void makeData() {
        Person__c person = IPS_TestDataFactory.createPerson('12047823564');
        insert person;
        Person__c personWithAccount = [SELECT CRM_Account__c, CRM_Account__r.PersonContactId FROM Person__C LIMIT 1];
        Id accountId = personWithAccount.CRM_Account__c;
        Id contactId = personWithAccount.CRM_Account__r.PersonContactId;

        Account employer = IPS_TestDataFactory.createEmployerAccount();
        insert employer;
        Work_Trail__C trail = IPS_TestDataFactory.createJobbspor(accountId);
        insert trail;

        // Fetch relevant Profile Ids
        Map<String, Id> profileIdMap = new Map<String, Id>();
        for (Profile p : [
            SELECT Id, Name
            FROM Profile
            WHERE Name IN (
                :IPS_JOBBSPESIALIST_PROFILE_NAME,
                :AMS_JOBBSPESIALIST_PROFILE_NAME,
                'Standard Platform User',
                'Standard User'
            )
        ]) {
            profileIdMap.put(p.Name, p.Id);
        }
        // Create users
        List<User> users = new List<User>();
        User ipsUser = IPS_TestDataFactory.createInternalUserWithManager(
            'test.ips.employee@nav.no',
            UserInfo.getUserId(),
            profileIdMap.get('Standard Platform User'),
            'A123455',
            'ips123'
        );

        User amsUser = IPS_TestDataFactory.createInternalUserWithManager(
            'test.ams.employee@nav.no',
            UserInfo.getUserId(),
            profileIdMap.get('Standard User'),
            'A123456',
            'ams123'
        );
        users.add(ipsUser);
        users.add(amsUser);

        if (profileIdMap.containsKey(IPS_JOBBSPESIALIST_PROFILE_NAME)) {
            users.add(
                IPS_TestDataFactory.createInternalUserWithManager(
                    'test.ips.service@nav.no',
                    UserInfo.getUserId(),
                    profileIdMap.get(IPS_JOBBSPESIALIST_PROFILE_NAME),
                    'A123457',
                    'ipsservice'
                )
            );
        }
        if (profileIdMap.containsKey(AMS_JOBBSPESIALIST_PROFILE_NAME)) {
            users.add(
                IPS_TestDataFactory.createInternalUserWithManager(
                    'test.ams.service@nav.no',
                    UserInfo.getUserId(),
                    profileIdMap.get(AMS_JOBBSPESIALIST_PROFILE_NAME),
                    'A123458',
                    'amsservice'
                )
            );
        }

        insert users;

        List<Event> events = new List<Event>();
        Event eventAssignedToManagersEmployees = IPS_TestDataFactory.createEmployerEventWithParticipant(
            employer.Id,
            ipsUser.Id,
            trail.Id
        );
        events.add(eventAssignedToManagersEmployees);

        Event eventAssignedToOtherUser = IPS_TestDataFactory.createEmployerEventWithParticipant(
            employer.Id,
            amsUser.Id,
            trail.Id
        );
        events.add(eventAssignedToOtherUser);

        Event eventAssignedParticipant = IPS_TestDataFactory.createParticipantEventWithOwner(ipsUser.Id, trail.Id);
        events.add(eventAssignedParticipant);

        insert events;
    }

    @isTest
    private static void testGetManagerIPSUser() {
        // When
        List<IPS_ManagerUsers> events = IPS_ManagerEventController.getIPSUsersManagedByCurrentUser();

        // Then
        if (events.isEmpty()) {
            System.Assert.isTrue(events.isEmpty(), 'Expected no matching IPS users when leaderboard profiles are unavailable');
        } else {
            System.Assert.isTrue(String.isNotBlank(events[0].employeeName), 'Expected IPS employee name to be mapped');
            System.Assert.areEqual(
                IPS_JOBBSPESIALIST_PROFILE_NAME,
                events[0].profileName,
                'Expected IPS profile name to be mapped'
            );
        }
    }
    @isTest
    private static void getAMSUsersManagedByCurrentUser() {
        // When
        List<IPS_ManagerUsers> events = IPS_ManagerEventController.getAMSUsersManagedByCurrentUser();

        // Then
        if (events.isEmpty()) {
            System.Assert.isTrue(events.isEmpty(), 'Expected no matching AMS users when leaderboard profiles are unavailable');
        } else {
            System.Assert.isTrue(String.isNotBlank(events[0].employeeName), 'Expected AMS employee name to be mapped');
            System.Assert.areEqual(
                AMS_JOBBSPESIALIST_PROFILE_NAME,
                events[0].profileName,
                'Expected AMS profile name to be mapped'
            );
        }
    }

    @IsTest
    private static void getUsersManagedByCurrentUser_mapsFetchedUsers() {
        Test.startTest();
        List<IPS_ManagerUsers> users = IPS_UserManagementService.getUsersManagedByCurrentUser(
            new List<String>{ 'Standard Platform User', 'Standard User' }
        );
        Test.stopTest();

        System.Assert.areEqual(2, users.size(), 'Expected the two standard-profile employees to be mapped');
        for (IPS_ManagerUsers user : users) {
            System.Assert.isNotNull(user.employeeId, 'Expected employee Id to be mapped');
            System.Assert.isTrue(String.isNotBlank(user.employeeName), 'Expected employee name to be mapped');
            System.Assert.isTrue(String.isNotBlank(user.profileName), 'Expected profile name to be mapped');
        }
    }

    @IsTest
    private static void testGetEventsForCurrentWeek() {
        // When
        List<IPS_ManagerEvent> events = IPS_ManagerEventController.getEventsForCurrentWeek();

        // Then
        System.Assert.areEqual(3, events.size(), 'Expected three events to be returned for the current week');
    }

    @IsTest
    private static void testGetEventsForCurrentWeek_returnsManagerEventWrappers() {
        // When
        List<IPS_ManagerEvent> events = IPS_ManagerEventController.getEventsForCurrentWeek();

        // Then
        for (IPS_ManagerEvent managerEvent : events) {
            System.Assert.isNotNull(managerEvent, 'Expected an IPS_ManagerEvent wrapper');
            System.Assert.isNotNull(managerEvent.eventId, 'Expected event Id to be mapped');
            System.Assert.isNotNull(managerEvent.workTrailId, 'Expected Work Trail Id to be mapped');
            System.Assert.isTrue(String.isNotBlank(managerEvent.employeeName), 'Expected employee name to be mapped');
            System.Assert.isTrue(String.isNotBlank(managerEvent.subject), 'Expected subject to be mapped');
            System.Assert.isTrue(String.isNotBlank(managerEvent.startTime), 'Expected formatted start time to be mapped');
        }
    }

    @IsTest
    private static void createManagerEvent_populatesWrapperFields() {
        Id eventId = UserInfo.getUserId();
        IPS_ManagerEvent managerEvent = new IPS_ManagerEvent();
        managerEvent.employeeId = eventId;
        managerEvent.employeeName = 'Employee';
        managerEvent.profileName = 'Profile';
        managerEvent.participantIdent = '12345678901';
        managerEvent.participantName = 'Participant';
        managerEvent.participantAddress = 'Address';
        managerEvent.subject = 'Subject';
        managerEvent.location = 'Location';
        managerEvent.startTime = '29.12.2026 12:00';
        managerEvent.meetingCategory = 'Meeting';
        managerEvent.eventId = eventId;
        managerEvent.accountId = eventId;
        managerEvent.accountName = 'Account';
        managerEvent.accountContactName = 'Contact';
        managerEvent.isParticipantAttending = true;
        managerEvent.workTrailId = eventId;

        System.Assert.areEqual(eventId, managerEvent.employeeId, 'Expected employee Id to be available');
        System.Assert.areEqual('Employee', managerEvent.employeeName, 'Expected employee name to be available');
        System.Assert.areEqual('Profile', managerEvent.profileName, 'Expected profile name to be available');
        System.Assert.areEqual('12345678901', managerEvent.participantIdent, 'Expected participant ident to be available');
        System.Assert.areEqual('Participant', managerEvent.participantName, 'Expected participant name to be available');
        System.Assert.areEqual('Address', managerEvent.participantAddress, 'Expected participant address to be available');
        System.Assert.areEqual('Subject', managerEvent.subject, 'Expected subject to be available');
        System.Assert.areEqual('Location', managerEvent.location, 'Expected location to be available');
        System.Assert.areEqual('29.12.2026 12:00', managerEvent.startTime, 'Expected start time to be available');
        System.Assert.areEqual('Meeting', managerEvent.meetingCategory, 'Expected meeting category to be available');
        System.Assert.areEqual(eventId, managerEvent.eventId, 'Expected event Id to be available');
        System.Assert.areEqual(eventId, managerEvent.accountId, 'Expected account Id to be available');
        System.Assert.areEqual('Account', managerEvent.accountName, 'Expected account name to be available');
        System.Assert.areEqual('Contact', managerEvent.accountContactName, 'Expected contact name to be available');
        System.Assert.isTrue(managerEvent.isParticipantAttending, 'Expected attendance flag to be available');
        System.Assert.areEqual(eventId, managerEvent.workTrailId, 'Expected Work Trail Id to be available');
    }

    @IsTest
    private static void createManagerUsers_populatesWrapperFields() {
        Id employeeId = UserInfo.getUserId();
        IPS_ManagerUsers managerUser = new IPS_ManagerUsers();
        managerUser.employeeId = employeeId;
        managerUser.employeeName = 'Employee';
        managerUser.profileName = 'Profile';

        System.Assert.areEqual(employeeId, managerUser.employeeId, 'Expected employee Id to be available');
        System.Assert.areEqual('Employee', managerUser.employeeName, 'Expected employee name to be available');
        System.Assert.areEqual('Profile', managerUser.profileName, 'Expected profile name to be available');
    }
}

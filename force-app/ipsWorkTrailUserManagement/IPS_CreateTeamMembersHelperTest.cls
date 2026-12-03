@isTest
private class IPS_CreateTeamMembersHelperTest {
    private static final String TEAM_NAME = 'IPS Helper Test Team';
    private static final String SECOND_TEAM_NAME = 'AMS Helper Test Team';

    @testSetup
    static void setup() {
        insert new List<ips_Team__c>{
            new ips_Team__c(Name = TEAM_NAME, ips_Methodology__c = 'IPS', ips_Region__c = 'Oslo'),
            new ips_Team__c(Name = SECOND_TEAM_NAME, ips_Methodology__c = 'IPS', ips_Region__c = 'Oslo')
        };
    }

    @isTest
    static void test_createTeamMembers_usesFlowUniqueKeyFormat() {
        ips_Team__c team = [SELECT Id, Name FROM ips_Team__c WHERE Name = :TEAM_NAME LIMIT 1];
        User user = makeUser('TEST001', team.Name, 'NAV IPS Jobbspesialist');

        Test.startTest();
        List<ips_Team_Member__c> firstResult = IPS_CreateTeamMembersHelper.createTeamMembers(new List<User>{ user });
        List<ips_Team_Member__c> repeatedResult = IPS_CreateTeamMembersHelper.createTeamMembers(new List<User>{ user });
        Test.stopTest();

        String expectedKey = 'TEST001_' + team.Name;
        Assert.areEqual(1, firstResult.size(), 'One team member should be built.');
        Assert.areEqual(
            expectedKey,
            firstResult[0].ips_Unique_User_Key__c,
            'The key should match the active Flow format.'
        );
        Assert.areEqual(
            expectedKey,
            repeatedResult[0].ips_Unique_User_Key__c,
            'Repeated processing should produce the same key used by the Flow.'
        );
    }

    @isTest
    static void test_createTeamMembers_skipsMissingRoleAndTeamAndKeepsValidUser() {
        ips_Team__c team = [SELECT Id, Name FROM ips_Team__c WHERE Name = :TEAM_NAME LIMIT 1];
        List<User> users = new List<User>{
            makeUser('TEST_NO_ROLE', null, 'NAV IPS Jobbspesialist'),
            makeUser('TEST_NO_TEAM', 'Unknown Team Jobbspesialist', 'NAV IPS Jobbspesialist'),
            makeUser('TEST_NO_FAG_TEAM', 'Fagansvarlig Test', 'NAV IPS Jobbspesialist'),
            makeUser('TEST_VALID', team.Name, 'NAV IPS Jobbspesialist')
        };

        Test.startTest();
        List<ips_Team_Member__c> result = IPS_CreateTeamMembersHelper.createTeamMembers(users);
        Test.stopTest();

        Assert.areEqual(1, result.size(), 'Only the user with a resolved team should be returned.');
        Assert.areEqual('TEST_VALID', result[0].ips_NAV_Ident__c, 'The valid user should be retained.');
    }

    @isTest
    static void test_createTeamMembers_keepsResultsIndependentAcrossCalls() {
        ips_Team__c team = [SELECT Id, Name FROM ips_Team__c WHERE Name = :TEAM_NAME LIMIT 1];
        Test.startTest();
        List<ips_Team_Member__c> firstResult = IPS_CreateTeamMembersHelper.createTeamMembers(
            new List<User>{ makeUser('TEST_FIRST', team.Name, 'NAV IPS Jobbspesialist') }
        );
        List<ips_Team_Member__c> secondResult = IPS_CreateTeamMembersHelper.createTeamMembers(
            new List<User>{ makeUser('TEST_SECOND', team.Name, 'NAV IPS Jobbspesialist') }
        );
        Test.stopTest();

        Assert.areEqual('TEST_FIRST', firstResult[0].ips_NAV_Ident__c, 'The first result should remain unchanged.');
        Assert.areEqual('TEST_SECOND', secondResult[0].ips_NAV_Ident__c, 'The second call should return its own list.');
    }

    @isTest
    static void test_createTeamMembers_processes200UsersWithoutQueries() {
        ips_Team__c team = [SELECT Id, Name FROM ips_Team__c WHERE Name = :TEAM_NAME LIMIT 1];
        IPS_CreateTeamMembersHelper.getTeamIdByName();
        List<User> users = new List<User>();
        for (Integer i = 0; i < 200; i++) {
            users.add(makeUser('TEST' + i, team.Name, 'NAV IPS Jobbspesialist'));
        }

        Test.startTest();
        Integer queriesBeforeProcessing = Limits.getQueries();
        List<ips_Team_Member__c> result = IPS_CreateTeamMembersHelper.createTeamMembers(users);
        Integer queriesDuringProcessing = Limits.getQueries() - queriesBeforeProcessing;
        Test.stopTest();

        Assert.areEqual(200, result.size(), 'All valid users should produce team members.');
        Assert.areEqual(0, queriesDuringProcessing, 'Processing in memory should not issue SOQL queries.');
        for (Integer i = 0; i < users.size(); i++) {
            assertTeamMember(result[i], users[i], team, 'Jobbspesialist', false);
        }
    }

    @isTest
    static void test_getTeamIdByName_mapsTeamsByName() {
        List<ips_Team__c> teams = [SELECT Id, Name FROM ips_Team__c];

        Test.startTest();
        Map<String, Id> result = IPS_CreateTeamMembersHelper.getTeamIdByName();
        Test.stopTest();

        Assert.areEqual(2, result.size(), 'Both test teams should be indexed.');
        for (ips_Team__c team : teams) {
            Assert.areEqual(team.Id, result.get(team.Name), 'Each name should resolve to its own team Id.');
        }
    }

    @isTest
    static void test_getTeamIdByName_emptyTeams_returnsEmptyMap() {
        IPS_CreateTeamMembersHelper.teams = new List<ips_Team__c>();

        Test.startTest();
        Map<String, Id> result = IPS_CreateTeamMembersHelper.getTeamIdByName();
        Test.stopTest();

        Assert.isTrue(result.isEmpty(), 'No teams should produce an empty index.');
    }

    @isTest
    static void test_getTeamMembersToCreate_buildsExpectedMember() {
        ips_Team__c team = [SELECT Id, Name FROM ips_Team__c WHERE Name = :TEAM_NAME];
        User user = makeUser('TEST001', team.Name + ' Jobbspesialist', 'NAV IPS Jobbspesialist');

        Test.startTest();
        List<ips_Team_Member__c> result = IPS_CreateTeamMembersHelper.getTeamMembersToCreate(new List<User>{ user });
        Test.stopTest();

        Assert.areEqual(1, result.size(), 'The public entry point should return one team member.');
        assertTeamMember(result[0], user, team, 'Jobbspesialist', false);
    }

    @isTest
    static void test_createTeamMembers_emptyUsers_returnsEmptyList() {
        Test.startTest();
        List<ips_Team_Member__c> result = IPS_CreateTeamMembersHelper.createTeamMembers(new List<User>());
        Test.stopTest();

        Assert.isTrue(result.isEmpty(), 'An empty user list should not create team members.');
    }

    @isTest
    static void test_createTeamMembers_profilesAndExternalRoles_mapsFields() {
        ips_Team__c team = [SELECT Id, Name FROM ips_Team__c WHERE Name = :TEAM_NAME];
        List<User> users = new List<User>{
            makeUser('TEST001', team.Name + ' Jobbspesialist', 'NAV IPS Jobbspesialist'),
            makeUser('TEST002', team.Name + ' Metodeveileder', 'NAV IPS Metodeveileder'),
            makeUser('TEST003', team.Name + ' Jobbspesialist Ekstern', 'NAV UO Jobbspesialist'),
            makeUser('TEST004', team.Name + ' Metodeveileder', 'NAV UO Metodeveileder')
        };

        Test.startTest();
        List<ips_Team_Member__c> result = IPS_CreateTeamMembersHelper.createTeamMembers(users);
        Test.stopTest();

        Assert.areEqual(4, result.size(), 'All four supported profiles should produce a team member.');
        assertTeamMember(result[0], users[0], team, 'Jobbspesialist', false);
        assertTeamMember(result[1], users[1], team, 'Metodeveileder', false);
        assertTeamMember(result[2], users[2], team, 'Jobbspesialist', true);
        assertTeamMember(result[3], users[3], team, 'Metodeveileder', false);
    }

    @isTest
    static void test_isExternal_checksOnlyTrailingMarker() {
        Test.startTest();
        Boolean externalRole = IPS_CreateTeamMembersHelper.isExternal('IPS Test Jobbspesialist Ekstern');
        Boolean internalRole = IPS_CreateTeamMembersHelper.isExternal('IPS Test Jobbspesialist');
        Boolean embeddedMarker = IPS_CreateTeamMembersHelper.isExternal('IPS Ekstern Jobbspesialist');
        Boolean emptyRole = IPS_CreateTeamMembersHelper.isExternal('');
        Boolean missingRole = IPS_CreateTeamMembersHelper.isExternal(null);
        Test.stopTest();

        Assert.isTrue(externalRole, 'Roles ending in Ekstern should be external.');
        Assert.isFalse(internalRole, 'Internal roles should not be external.');
        Assert.isFalse(embeddedMarker, 'Ekstern inside the name should not mark the role as external.');
        Assert.isFalse(emptyRole, 'An empty role should not be external.');
        Assert.isFalse(missingRole, 'A missing role should not be external.');
    }

    @isTest
    static void test_resolveTeamId_knownSuffixes_resolvesTeam() {
        ips_Team__c team = [SELECT Id, Name FROM ips_Team__c WHERE Name = :TEAM_NAME];
        Map<String, Id> teamIds = new Map<String, Id>{ team.Name => team.Id };
        List<Id> results = new List<Id>();

        Test.startTest();
        for (String suffix : IPS_CreateTeamMembersHelper.ROLE_NAME_SUFFIXES) {
            results.add(
                IPS_CreateTeamMembersHelper.resolveTeamId(
                    team.Name + suffix,
                    teamIds,
                    IPS_CreateTeamMembersHelper.ROLE_NAME_SUFFIXES
                )
            );
        }
        Test.stopTest();

        for (Id result : results) {
            Assert.areEqual(team.Id, result, 'Every supported role suffix should resolve to the base team.');
        }
    }

    @isTest
    static void test_resolveTeamId_exactMatch_precedesSuffixMatch() {
        List<ips_Team__c> teams = [SELECT Id, Name FROM ips_Team__c ORDER BY Name];
        String roleName = teams[0].Name + ' Jobbspesialist';
        Map<String, Id> teamIds = new Map<String, Id>{ teams[0].Name => teams[0].Id, roleName => teams[1].Id };

        Test.startTest();
        Id result = IPS_CreateTeamMembersHelper.resolveTeamId(
            roleName,
            teamIds,
            IPS_CreateTeamMembersHelper.ROLE_NAME_SUFFIXES
        );
        Test.stopTest();

        Assert.areEqual(teams[1].Id, result, 'An exact team name should take precedence over stripping a suffix.');
    }

    @isTest
    static void test_resolveTeamId_unmatchedRoles_returnsNull() {
        ips_Team__c team = [SELECT Id, Name FROM ips_Team__c WHERE Name = :TEAM_NAME];
        Map<String, Id> teamIds = new Map<String, Id>{ team.Name => team.Id };

        Test.startTest();
        Id unknownTeam = IPS_CreateTeamMembersHelper.resolveTeamId(
            'Unknown Team Jobbspesialist',
            teamIds,
            IPS_CreateTeamMembersHelper.ROLE_NAME_SUFFIXES
        );
        Id unsupportedSuffix = IPS_CreateTeamMembersHelper.resolveTeamId(
            team.Name + ' Other',
            teamIds,
            IPS_CreateTeamMembersHelper.ROLE_NAME_SUFFIXES
        );
        Id emptyName = IPS_CreateTeamMembersHelper.resolveTeamId(
            '',
            teamIds,
            IPS_CreateTeamMembersHelper.ROLE_NAME_SUFFIXES
        );
        Test.stopTest();

        Assert.isNull(unknownTeam, 'A known suffix should not resolve an unknown team.');
        Assert.isNull(unsupportedSuffix, 'An unsupported suffix should not resolve a team.');
        Assert.isNull(emptyName, 'An empty name should not resolve a team.');
    }

    @isTest
    static void test_buildTeamMember_populatesFieldsWithoutDml() {
        ips_Team__c team = [SELECT Id, Name FROM ips_Team__c WHERE Name = :SECOND_TEAM_NAME];
        User user = makeUser('TEST001', team.Name, 'NAV UO Jobbspesialist');
        IPS_CreateTeamMembersHelper.getTeamIdByName();

        Test.startTest();
        Integer dmlBefore = Limits.getDmlStatements();
        ips_Team_Member__c result = IPS_CreateTeamMembersHelper.buildTeamMember(user, team.Id, 'Jobbspesialist', true);
        Integer dmlUsed = Limits.getDmlStatements() - dmlBefore;
        Test.stopTest();

        assertTeamMember(result, user, team, 'Jobbspesialist', true);
        Assert.areEqual(0, dmlUsed, 'Building a team member should not persist it.');
    }

    @isTest
    static void test_buildTeamMember_unknownTeam_throwsException() {
        User user = makeUser('TEST001', TEAM_NAME, 'NAV IPS Jobbspesialist');
        Id unknownTeamId = mockId(ips_Team__c.SObjectType, 999);

        Test.startTest();
        try {
            IPS_CreateTeamMembersHelper.buildTeamMember(user, unknownTeamId, 'Jobbspesialist', false);
            Assert.fail('An unknown team should throw UnknownTeamException.');
        } catch (IPS_CreateTeamMembersHelper.UnknownTeamException exceptionThrown) {
            Assert.areEqual(
                'No team was found for the supplied team Id.',
                exceptionThrown.getMessage(),
                'The exception should explain that the team is unknown.'
            );
        }
        Test.stopTest();
    }

    @isTest
    static void test_createTeamMembers_fagansvarlig_traversesHierarchyOncePerTeam() {
        Map<String, Id> teamIds = IPS_CreateTeamMembersHelper.getTeamIdByName();
        UserRole parent = makeRole(1, 'Fagansvarlig Test');
        UserRole branch = makeRole(2, 'Intermediate Role');
        UserRole specialist = makeRole(3, TEAM_NAME + ' Jobbspesialist Ekstern');
        UserRole supervisor = makeRole(4, TEAM_NAME + ' Metodeveileder');
        UserRole secondTeamRole = makeRole(5, SECOND_TEAM_NAME + ' Jobbspesialist');
        Id missingRoleId = mockId(UserRole.SObjectType, 6);
        UserRole unrelatedRole = makeRole(7, 'Unknown Team Jobbspesialist');
        IPS_CreateTeamMembersHelper.salesforceRolesById = new Map<Id, UserRole>{
            branch.Id => branch,
            specialist.Id => specialist,
            supervisor.Id => supervisor,
            secondTeamRole.Id => secondTeamRole,
            unrelatedRole.Id => unrelatedRole
        };
        IPS_CreateTeamMembersHelper.childRoleIdsByParentId = new Map<Id, List<Id>>{
            parent.Id => new List<Id>{ branch.Id, missingRoleId, unrelatedRole.Id },
            branch.Id => new List<Id>{ specialist.Id, supervisor.Id },
            specialist.Id => new List<Id>{ secondTeamRole.Id },
            secondTeamRole.Id => new List<Id>{ branch.Id }
        };
        User user = makeUser('TEST001', parent.Name, 'NAV IPS Jobbspesialist');
        user.UserRoleId = parent.Id;

        Test.startTest();
        List<ips_Team_Member__c> directResult = IPS_CreateTeamMembersHelper.addFagansvarligTeamMembers(
            user,
            teamIds,
            IPS_CreateTeamMembersHelper.childRoleIdsByParentId,
            IPS_CreateTeamMembersHelper.salesforceRolesById,
            IPS_CreateTeamMembersHelper.ROLE_NAME_SUFFIXES
        );
        List<ips_Team_Member__c> result = IPS_CreateTeamMembersHelper.createTeamMembers(new List<User>{ user });
        Test.stopTest();

        Assert.areEqual(
            2,
            directResult.size(),
            'Traversal should deduplicate teams and tolerate cycles and missing roles.'
        );
        Assert.areEqual(2, result.size(), 'Fagansvarlig users should be assigned to both descendant teams.');
        Map<Id, ips_Team__c> teamsById = new Map<Id, ips_Team__c>([SELECT Id, Name FROM ips_Team__c]);
        Set<Id> actualTeamIds = new Set<Id>();
        for (ips_Team_Member__c member : directResult) {
            assertTeamMember(member, user, teamsById.get(member.ips_Team__c), 'Fagansvarlig', false);
        }
        for (ips_Team_Member__c member : result) {
            actualTeamIds.add(member.ips_Team__c);
            assertTeamMember(member, user, teamsById.get(member.ips_Team__c), 'Fagansvarlig', false);
        }
        Assert.areEqual(
            teamsById.keySet(),
            actualTeamIds,
            'Only the two matching descendant teams should be returned.'
        );
    }

    @isTest
    static void test_addFagansvarligTeamMembers_noChildren_returnsEmptyList() {
        User user = makeUser('TEST001', 'Fagansvarlig Test', 'NAV IPS Jobbspesialist');
        user.UserRoleId = mockId(UserRole.SObjectType, 1);

        Test.startTest();
        List<ips_Team_Member__c> result = IPS_CreateTeamMembersHelper.addFagansvarligTeamMembers(
            user,
            new Map<String, Id>(),
            new Map<Id, List<Id>>(),
            new Map<Id, UserRole>(),
            IPS_CreateTeamMembersHelper.ROLE_NAME_SUFFIXES
        );
        Test.stopTest();

        Assert.isTrue(result.isEmpty(), 'A role with no descendants should not produce team members.');
    }

    private static void assertTeamMember(
        ips_Team_Member__c member,
        User user,
        ips_Team__c team,
        String expectedRole,
        Boolean expectedExternal
    ) {
        Assert.isNull(member.Id, 'The returned team member should not have been inserted.');
        Assert.areEqual(user.Id, member.ips_User__c, 'The member should reference the supplied user.');
        Assert.areEqual(user.CRM_NAV_Ident__c, member.ips_NAV_Ident__c, 'The synthetic identifier should be copied.');
        Assert.areEqual(team.Id, member.ips_Team__c, 'The member should reference the resolved team.');
        Assert.areEqual(expectedRole, member.ips_Role__c, 'The member should have the expected team role.');
        Assert.areEqual(expectedExternal, member.ips_Is_External__c, 'The external flag should match the role.');
        Assert.areEqual(
            Date.newInstance(2020, 1, 1),
            member.ips_Start_Date__c,
            'The start date should use user creation.'
        );
        Assert.areEqual(
            user.CRM_NAV_Ident__c + '_' + team.Name,
            member.ips_Unique_User_Key__c,
            'The unique key should combine the synthetic identifier and team name.'
        );
    }

    private static UserRole makeRole(Integer sequence, String name) {
        return new UserRole(Id = mockId(UserRole.SObjectType, sequence), Name = name);
    }

    private static Id mockId(Schema.SObjectType objectType, Integer sequence) {
        return Id.valueOf(objectType.getDescribe().getKeyPrefix() + String.valueOf(sequence).leftPad(12, '0'));
    }

    private static User makeUser(String navIdent, String roleName, String profileName) {
        Map<String, Object> userData = new Map<String, Object>{
            'Id' => UserInfo.getUserId(),
            'CreatedDate' => Datetime.newInstance(2020, 1, 1, 0, 0, 0),
            'CRM_NAV_Ident__c' => navIdent,
            'Profile' => new Map<String, Object>{ 'Name' => profileName }
        };
        if (roleName != null) {
            userData.put('UserRole', new Map<String, Object>{ 'Name' => roleName });
        }
        return (User) JSON.deserialize(JSON.serialize(userData), User.class);
    }
}

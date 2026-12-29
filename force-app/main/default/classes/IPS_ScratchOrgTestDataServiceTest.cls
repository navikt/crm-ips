@isTest
private class IPS_ScratchOrgTestDataServiceTest {
    @isTest
    static void test_createTestData_withoutPersonAccounts_throwsException() {
        Test.startTest();
        try {
            IPS_ScratchOrgTestDataService.createTestData();
            Assert.fail('Tjenesten skal kreve minst én personkonto');
        } catch (DmlException err) {
            Assert.isTrue(
                err.getMessage().contains('Ingen personaccounts funnet'),
                'Feilmeldingen skal forklare at personkontoer mangler'
            );
        }
        Test.stopTest();
    }

    @isTest
    static void test_createTestData_withPersonAccount_createsWorkTrail() {
        insert IPS_TestDataFactory.createPerson('12069755555');

        Id participantAccountId = [
            SELECT CRM_Account__c
            FROM Person__c
            WHERE Name = '12069755555'
            WITH USER_MODE
            LIMIT 1
        ].CRM_Account__c;

        Test.startTest();
        IPS_ScratchOrgTestDataService.createTestData();
        Test.stopTest();

        List<Work_Trail__c> workTrails = [
            SELECT Id, ips_Participant__c, RecordType.DeveloperName
            FROM Work_Trail__c
            WHERE ips_Participant__c = :participantAccountId
            WITH USER_MODE
        ];

        Assert.areEqual(1, workTrails.size(), 'Det skal opprettes ett jobbspor for personkontoen');
        Assert.areEqual(
            'CE_Customized_Employment',
            workTrails[0].RecordType.DeveloperName,
            'Den første personkontoen skal få CE-jobbspor'
        );
    }

    @isTest
    static void test_createTestData_existingWorkTrail_doesNotCreateDuplicate() {
        insert IPS_TestDataFactory.createPerson('12069755556');

        Id participantAccountId = [
            SELECT CRM_Account__c
            FROM Person__c
            WHERE Name = '12069755556'
            WITH USER_MODE
            LIMIT 1
        ].CRM_Account__c;

        Id ceRecordTypeId = SObjectType.Work_Trail__c
            .getRecordTypeInfosByDeveloperName()
            .get('CE_Customized_Employment')
            .getRecordTypeId();
        insert new Work_Trail__c(
            Name = 'Eksisterende jobbspor',
            ips_Participant__c = participantAccountId,
            RecordTypeId = ceRecordTypeId
        );

        Test.startTest();
        IPS_ScratchOrgTestDataService.createTestData();
        Test.stopTest();

        Integer workTrailCount = [
            SELECT COUNT()
            FROM Work_Trail__c
            WHERE ips_Participant__c = :participantAccountId
            WITH USER_MODE
        ];

        Assert.areEqual(1, workTrailCount, 'Eksisterende jobbspor skal ikke opprettes på nytt');
    }
}
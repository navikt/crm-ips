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
    static void test_createTestData_createsAndReusesTestData() {
        createPersonsAndEmployer();

        Test.startTest();
        IPS_ScratchOrgTestDataService.createTestData();
        Integer workTrailCountAfterFirstRun = [SELECT COUNT() FROM Work_Trail__c];

        IPS_ScratchOrgTestDataService.createTestData();
        Test.stopTest();

        Assert.areEqual(5, workTrailCountAfterFirstRun, 'Tjenesten skal opprette ett jobbspor per personkonto');
        Assert.areEqual(5, [SELECT COUNT() FROM Work_Trail__c], 'Gjenkjøring skal ikke opprette duplikate jobbspor');
        Assert.areEqual(1, [SELECT COUNT() FROM ips_Education__c], 'IPS-utdanning skal opprettes én gang');
        Assert.areEqual(1, [SELECT COUNT() FROM AMS_Vocational_education_and_training__c], 'AMS-fagopplæring skal opprettes én gang');
        Assert.areEqual(4, [SELECT COUNT() FROM ips_Job__c], 'IPS og AMS skal få pågående og planlagte jobber');
        Assert.isTrue([SELECT COUNT() FROM Event] >= 20, 'Tjenesten skal opprette deltaker- og arbeidsgivermøter');
        Assert.isTrue([SELECT COUNT() FROM Task] >= 25, 'Tjenesten skal opprette oppgaver og kontaktlogger');
        Assert.areEqual(10, [SELECT COUNT() FROM Collaborator__c], 'Hvert CE-jobbspor skal få samarbeidspartnere');
        Assert.isTrue([SELECT COUNT() FROM CE_Work_Theme__c] >= 10, 'Hvert CE-jobbspor skal få yrkestemaer');
        Assert.isTrue([SELECT COUNT() FROM CE_Discovery_Opportunity__c] >= 20, 'Hvert CE-tema skal få utforskningsmuligheter');
    }

    private static void createPersonsAndEmployer() {
        List<Person__c> persons = new List<Person__c>{
            IPS_TestDataFactory.createPerson('01019000001'),
            IPS_TestDataFactory.createPerson('02019000002'),
            IPS_TestDataFactory.createPerson('03019000003'),
            IPS_TestDataFactory.createPerson('04019000004'),
            IPS_TestDataFactory.createPerson('05019000005')
        };
        insert persons;

        Account employer = IPS_TestDataFactory.createEmployerAccount();
        employer.INT_OrganizationNumber__c = '999999999';
        insert employer;
    }
}
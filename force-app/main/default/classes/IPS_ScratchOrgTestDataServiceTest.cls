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

}
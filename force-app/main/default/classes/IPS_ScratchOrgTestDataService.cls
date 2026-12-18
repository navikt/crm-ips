public with sharing class IPS_ScratchOrgTestDataService {
    private static final String CE_TRAIL_RECORD_TYPE = 'CE_Customized_Employment';
    private static final String JOB_TRAIL_RECORD_TYPE = 'IPS';
    private static final String SUPPORTED_EMPLOYMENT_RECORD_TYPE = 'ips_Supported_Employment';
    private static final String PARTICIPANT_MEETING_RECORD_TYPE = 'Ips_uo_Deltakermote';
    private static final String CE_PARTICIPANT_MEETING_RECORD_TYPE = 'CE_Participant_event';
    private static final String EMPLOYER_MEETING_RECORD_TYPE_IPS = 'IPS_Event';
    private static final String EMPLOYER_MEETING_RECORD_TYPE_UO = 'ips_UO_m_ter';
    private static final String EMPLOYER_MEETING_RECORD_TYPE_CE = 'CE_Employer_event';
    private static final String TASK_RECORD_TYPE = 'IPS_Task';
    private static final String CONTACT_LOG_RECORD_TYPE = 'IPS_UO_contactlog';

    public static void createTestData() {
        List<Account> personAccounts = getPersonAccounts();
        if (personAccounts.isEmpty()) {
            throw new DmlException('Ingen personaccounts funnet. Kjør dummy-data-planen først.');
        }

        List<Work_Trail__c> workTrails = createWorkTrails(personAccounts);

        createParticipantMeetings(workTrails, personAccounts);
        createEmployerMeetings(workTrails);
        createTasks(workTrails);
        createEducation(workTrails);
        createVocationalEducation(workTrails);
        createJobs(workTrails);
        createContactLogs(workTrails);
        createCollaborators(workTrails);
        createWorkThemes(workTrails);
        createDiscoveryOpportunities(workTrails);
    }

    private static List<Account> getPersonAccounts() {
        Set<Id> personIds = new Set<Id>();
        for (Person__c person : [
            SELECT CRM_Account__c
            FROM Person__c
            WHERE CRM_Account__c != null
            WITH USER_MODE
        ]) {
            personIds.add(person.CRM_Account__c);
        }

        if (personIds.isEmpty()) {
            return new List<Account>();
        }

        return [
            SELECT Id, Name, PersonContactId,
                CRM_Person__r.Name,
                CRM_Person__r.INT_DateOfBirth__c,
                CRM_Person__r.INT_ResidentialAddress__c,
                CRM_Person__r.INT_ResidentialZipCode__c
            FROM Account
            WHERE Id IN :personIds
                AND IsPersonAccount = true
            WITH USER_MODE
            ORDER BY CRM_Person__r.Name ASC
        ];
    }

    private static List<Work_Trail__c> createWorkTrails(List<Account> personAccounts) {
        Set<Id> accountIds = new Set<Id>();
        for (Account personAccount : personAccounts) {
            accountIds.add(personAccount.Id);
        }

        Map<Id, Work_Trail__c> workTrailByParticipantId = new Map<Id, Work_Trail__c>();
        for (Work_Trail__c workTrail : [
            SELECT Id, ips_Participant__c, RecordType.DeveloperName
            FROM Work_Trail__c
            WHERE ips_Participant__c IN :accountIds
            WITH USER_MODE
        ]) {
            workTrailByParticipantId.put(workTrail.ips_Participant__c, workTrail);
        }

        Map<String, Id> workTrailRecordTypeIds = new Map<String, Id>{
            CE_TRAIL_RECORD_TYPE => getRecordTypeId(
                Work_Trail__c.SObjectType,
                CE_TRAIL_RECORD_TYPE
            ),
            JOB_TRAIL_RECORD_TYPE => getRecordTypeId(
                Work_Trail__c.SObjectType,
                JOB_TRAIL_RECORD_TYPE
            ),
            SUPPORTED_EMPLOYMENT_RECORD_TYPE => getRecordTypeId(
                Work_Trail__c.SObjectType,
                SUPPORTED_EMPLOYMENT_RECORD_TYPE
            )
        };

        List<Work_Trail__c> workTrailsToInsert = new List<Work_Trail__c>();
        for (Integer personIndex = 0; personIndex < personAccounts.size(); personIndex++) {
            Account personAccount = personAccounts[personIndex];
            if (workTrailByParticipantId.containsKey(personAccount.Id)) {
                continue;
            }

            String recordTypeDeveloperName;
            String status;
            String uoService;

            if (personIndex < 2) {
                recordTypeDeveloperName = CE_TRAIL_RECORD_TYPE;
                status = 'Referred';
            } else if (personIndex < 4) {
                recordTypeDeveloperName = JOB_TRAIL_RECORD_TYPE;
                status = 'In Education';
            } else {
                recordTypeDeveloperName = SUPPORTED_EMPLOYMENT_RECORD_TYPE;
                status = 'Initial contact';
                uoService = 'AMS';
            }

            Work_Trail__c workTrail = new Work_Trail__c(
                Name = 'Jobbsporet - ' + personAccount.Name,
                ips_Participant__c = personAccount.Id,
                RecordTypeId = workTrailRecordTypeIds.get(recordTypeDeveloperName),
                ips_Status__c = status,
                ips_UO_Service__c = uoService,
                ips_Referred_date__c = Date.today().addMonths(-1),
                IPS_DOB__c = calculateBirthDateFromPersonNumber(
                    personAccount.CRM_Person__r.Name
                ),
                IPS_Participants_home_address__c = getParticipantAddress(personAccount),
                IPS_Partticipant_phone_number__c = '98765431'
            );

            if (recordTypeDeveloperName == CE_TRAIL_RECORD_TYPE) {
                workTrail.CE_Main_Goal__c = 'Finne en meningsfull arbeidsplass der jobbsøker kan bidra og bruke egne styrker.';
                workTrail.Information_to_share__c = 'Relevant kompetanse, arbeidsønsker, praktiske styrker og nødvendig tilrettelegging.';
                workTrail.Information_not_to_share__c = 'Diagnose, helseopplysninger og andre private forhold deles ikke uten samtykke.';
                workTrail.CE_Surroundings__c = 'Rolig arbeidsmiljø med forutsigbar struktur, tydelige oppgaver og mulighet for kort avklaring.';
                workTrail.CE_People_and_social_contact__c = 'Foretrekker et arbeidsmiljø med få-fler kolleger og direkte, tydelig kommunikasjon.';
                workTrail.CE_Activities__c = 'Foretrekker praktiske oppgaver, tydelige arbeidsprosesser og mulighet til å arbeide selvstendig.';
                workTrail.CE_Skills__c = 'Lærer oppgaver grundig, viser ansvar, følger rutiner og holder oversikt over arbeidets fremdrift.';
                workTrail.CE_Learning_style__c = 'Lærer best gjennom praktisk prøving, visuelle eksempler og tydelige trinnvise instruksjoner.';
                workTrail.CE_Future_hopes_and_dreams__c = 'Ønsker å være nyttig i arbeid, bidra i et arbeidsfellesskap og utvikle egne ferdigheter.';
            } else if (recordTypeDeveloperName == JOB_TRAIL_RECORD_TYPE) {
                workTrail.ips_Main_goal__c = 'Få og beholde arbeid innen en praktisk yrkesretning som gir mestring og forutsigbarhet.';
                workTrail.ips_Main_Goal_list__c ='Work';
                workTrail.ips_Interests_Hobbies__c = 'Liker praktiske oppgaver, organisering og aktiviteter som gir tydelige resultater.';
                workTrail.Personal_Qualities__c = 'Pålitelig, ansvarlig, nysgjerrig og flink til å følge arbeidsrutiner og avtaler.';
                workTrail.ips_Cultural_background__c = 'Oppvekst og verdier har vært preget av samarbeid, stabilitet og en praksisnær arbeidsform.';
                workTrail.ips_Environmental_conditions__c = 'Foretrekker arbeidsplasser med god transportmulighet, stabil arbeidsplass og tydelige rammer.';
                workTrail.ips_Economy__c = 'Økonomiske forhold vurderes før overgangen til arbeid, særlig endringer i arbeidstid og inntekt.';
                workTrail.ips_Health__c = 'Behov for planlagt arbeidstid, kortere innføringsperiode og tydelige pauser ved behov.';
                workTrail.ips_Education__c = 'Har tidligere skole- og kursopplevelser som gir grunnlag for videre læring og praktisk opplæring.';
                workTrail.ips_Work_experience__c = 'Har erfaring fra praktiske oppgaver, samarbeid med kolleger og oppfølging av faste arbeidsrutiner.';
                workTrail.ips_Conversation_with_previous_employers__c = 'Tidligere arbeidsgivere kan bekrefte pålitelighet, arbeidsmoral og evne til å lære nye oppgaver.';
                workTrail.ips_Priority_career_wishes__c = 'Prioriterer gode arbeidsoppgaver, trygt arbeidsmiljø og en arbeidstid som kan kombineres med oppfølging.';
                workTrail.ips_Framework_for_job_development_search__c = 'Søkes etter heltids- eller deltidstilbud innen en reiseavstand på opptil 30 minutter.';
                workTrail.ips_Preferred_working_hours__c = 'Ønsker dagarbeid, vanligvis fra 08:00 til 16:00 med mulighet for fleksible løsninger ved behov.';
                workTrail.ips_Network__c = 'Har støtte fra familie og bekjente i jobbsøking, uten at personlig informasjon om tredjepart registreres.';
                workTrail.ips_Geography__c = 'Kan reise med bil eller kollektivtransport innen en rimelig avstand fra bosted.';
                workTrail.ips_Strategy_before_and_after_work__c = 'Legger inn god tid til forberedelse før arbeid og rolig nedtrapping etter arbeidsdagen.';
                workTrail.ips_Facilitation_needs__c = 'Kan ha behov for tydelig instruks, repetisjon, jevn oppfølging og justert start av arbeidstiden.';
                workTrail.ips_Early_signs_increased_symptompressur__c = 'Tidlige tegn kan være søvnproblem, redusert konsentrasjon, irritasjon eller økt behov for pauser.';
                workTrail.ips_What_coping_strategies_are_there__c = 'Bruker planlegging, pauser, god søvn og tidlig dialog med jobbspesialist eller arbeidsgiver ved utfordringer.';
                workTrail.ips_job_edu_support_network__c = 'Har en støttende person i nærområdet som kan bidra med praktisk oppmuntring og oppfølging.';
                workTrail.ips_What_can_be_shared_with_the_employer__c = 'Kan dele behov for tilrettelegging, oppfølgingsavtaler og anbefalt arbeidsmiljø.';
                workTrail.What_cannot_be_shared_with_the_employer__c = 'Diagnose og andre personopplysninger skal ikke deles uten uttrykkelig samtykke.';
                workTrail.ips_Behandlingsteam__c = 'IPS-testbehandlingsteam';
                workTrail.ips_NAV_supervisor__c = 'Testveileder, NAV-kontor';
            } else {
                workTrail.ips_Main_goal__c = 'Finne og gjennomføre praktisk opplæring eller tilrettelagt arbeid som gir varig jobbkompetanse.';
                workTrail.ips_UO_Service__c = 'AMS';
                workTrail.ips_Applying_Department__c = 'Utvidet oppfølging, Testkontor';
                workTrail.ips_NAV_supervisor__c = 'Testveileder, NAV-kontor';
                workTrail.ips_Desired_profession_industry_career__c = 'Ønsker å jobbe innen praktiske yrker med tydelige oppgaver og mulig videre kompetanseutvikling.';
                workTrail.ips_Desired_working_environment__c = 'Foretrekker en litt rolig arbeidsplass med tydelig leder, gode kollegaer og forutsigbar struktur.';
                workTrail.ips_Desired_work_tasks__c = 'Er interessert i praktiske oppgaver, fysisk aktivitet, faste rutiner og mulighet til å se synlige resultater.';
                workTrail.Personal_Qualities__c = 'Er omtenksom, pliktoppfyllende og villig til å lære nye arbeidsoppgaver.';
                workTrail.ips_Mobility__c = 'Kan bruke kollektivtransport eller bil og ønsker reisetid på maksimalt 30 minutter.';
                workTrail.ips_Economic_conditions__c = 'Har behov for økonomisk veiledning ved endring i arbeidskapasitet eller overgang til inntekt.';
                workTrail.ips_Health__c = 'Jobb og opplæring bør tilpasses tempo, pauser og mulighet for jevn oppfølging.';
                workTrail.ips_Social_conditions__c = 'Har støtte i familien eller nære relasjoner som kan bidra til forutsigbarhet i hverdagen.';
                workTrail.ips_Interests_Hobbies__c = 'Interesserer seg for praktisk arbeid, service og aktiviteter som gir opplevelse av mestring.';
                workTrail.ips_Other__c = 'Ønsker tydelig informasjon om arbeidsoppgaver, forventninger og oppfølging før oppstart.';
                workTrail.ips_Education__c = 'Har grunnskole- og kurskompetanse, med interesse for videre faglig opplæring i arbeid.';
                workTrail.ips_Work_experience__c = 'Har erfaring fra kortere ansettelser eller praksisoppdrag med praktiske arbeidsoppgaver.';
                workTrail.ips_What_can_be_shared_with_the_employer__c = 'Kan dele behov for tilrettelegging, oppfølging og en tydelig introduksjonsperiode.';
                workTrail.What_cannot_be_shared_with_the_employer__c = 'Diagnose og privat helseinformasjon skal ikke deles med arbeidsgiver.';
            }

            workTrailsToInsert.add(workTrail);
        }

        insertRecords(workTrailsToInsert, 'jobbspor');

        for (Work_Trail__c workTrail : workTrailsToInsert) {
            workTrailByParticipantId.put(workTrail.ips_Participant__c, workTrail);
        }

        List<Work_Trail__c> workTrails = new List<Work_Trail__c>();
        for (Work_Trail__c workTrail : [
            SELECT Id, OwnerId, ips_Participant__c, RecordType.DeveloperName
            FROM Work_Trail__c
            WHERE ips_Participant__c IN :accountIds
            WITH USER_MODE
        ]) {
            workTrails.add(workTrail);
        }
        return workTrails;
    }

    private static void createParticipantMeetings(
        List<Work_Trail__c> workTrails,
        List<Account> personAccounts
    ) {
        Set<Id> workTrailIds = new Set<Id>();
        for (Work_Trail__c workTrail : workTrails) {
            if (workTrail != null) {
                workTrailIds.add(workTrail.Id);
            }
        }

        Set<String> participantMeetingRecordTypes = new Set<String>{
            PARTICIPANT_MEETING_RECORD_TYPE,
            CE_PARTICIPANT_MEETING_RECORD_TYPE
        };

        Map<Id, Boolean> hasStartupMeetingByWorkTrailId = new Map<Id, Boolean>();
        Map<Id, Integer> participantMeetingCountByWorkTrailId = new Map<Id, Integer>();
        for (Event meeting : [
            SELECT WhatId, IPS_Type__c
            FROM Event
            WHERE WhatId IN :workTrailIds
                AND RecordType.DeveloperName IN :participantMeetingRecordTypes
            WITH USER_MODE
        ]) {
            if (meeting.IPS_Type__c == 'Start up meeting') {
                hasStartupMeetingByWorkTrailId.put(meeting.WhatId, true);
            } else if (meeting.IPS_Type__c == 'Meeting with Participant') {
                Integer meetingCount = participantMeetingCountByWorkTrailId.containsKey(meeting.WhatId)
                    ? participantMeetingCountByWorkTrailId.get(meeting.WhatId)
                    : 0;
                participantMeetingCountByWorkTrailId.put(meeting.WhatId, meetingCount + 1);
            }
        }

        Id ipsMeetingRecordTypeId = getRecordTypeId(
            Event.SObjectType,
            PARTICIPANT_MEETING_RECORD_TYPE
        );
        Id ceMeetingRecordTypeId = getRecordTypeId(
            Event.SObjectType,
            CE_PARTICIPANT_MEETING_RECORD_TYPE
        );

        Map<Id, Id> contactIdByAccountId = new Map<Id, Id>();
        for (Account personAccount : personAccounts) {
            contactIdByAccountId.put(personAccount.Id, personAccount.PersonContactId);
        }

        List<Event> meetingsToInsert = new List<Event>();
        for (Work_Trail__c workTrail : workTrails) {
            if (workTrail == null) {
                continue;
            }

            Id participantContactId = contactIdByAccountId.get(workTrail.ips_Participant__c);

            if (!hasStartupMeetingByWorkTrailId.containsKey(workTrail.Id)) {
                Datetime startupStart = Datetime.newInstance(
                    Date.today().addYears(-1),
                    Time.newInstance(10, 0, 0, 0)
                );

                Boolean isCeWorkTrail = workTrail.RecordType.DeveloperName == CE_TRAIL_RECORD_TYPE;
                Boolean isIpsOrAmsWorkTrail = workTrail.RecordType.DeveloperName == JOB_TRAIL_RECORD_TYPE
                    || workTrail.RecordType.DeveloperName == SUPPORTED_EMPLOYMENT_RECORD_TYPE;

                if (isCeWorkTrail || isIpsOrAmsWorkTrail) {
                    Id meetingRecordTypeId = isCeWorkTrail
                        ? ceMeetingRecordTypeId
                        : ipsMeetingRecordTypeId;

                    meetingsToInsert.add(new Event(
                        ips_Travel_time__c = 15,
                        IPS_participant_related_to_meeting__c = true,
                        WhatId = workTrail.Id,
                        WhoId = participantContactId,
                        RecordTypeId = meetingRecordTypeId,
                        StartDateTime = startupStart,
                        EndDateTime = startupStart.addHours(1),
                        IPS_travelTimeFrom__c = 20,
                        Subject = 'Start up meeting',
                        IPS_isFromTimeline__c = true,
                        Description = 'Testoppstartsmøte opprettet automatisk',
                        IPS_Type__c = 'Start up meeting',
                        IPS_Status1__c = 'Completed',
                        ips_uo_Kanal__c = 'Fysisk',
                        ips_Out_in_the_field__c = true,
                        Location = 'Kontoret'
                    ));
                }
            }

            if (workTrail.RecordType.DeveloperName != JOB_TRAIL_RECORD_TYPE
                && workTrail.RecordType.DeveloperName != SUPPORTED_EMPLOYMENT_RECORD_TYPE
                && workTrail.RecordType.DeveloperName != CE_TRAIL_RECORD_TYPE) {
                continue;
            }

            Integer existingParticipantMeetingCount = participantMeetingCountByWorkTrailId.containsKey(workTrail.Id)
                ? participantMeetingCountByWorkTrailId.get(workTrail.Id)
                : 0;

            Id participantMeetingRecordTypeId = workTrail.RecordType.DeveloperName == CE_TRAIL_RECORD_TYPE
                ? ceMeetingRecordTypeId
                : ipsMeetingRecordTypeId;

            for (Integer meetingIndex = existingParticipantMeetingCount;
                meetingIndex < 5;
                meetingIndex++) {
                Datetime meetingStart;
                String meetingStatus;

                if (meetingIndex < 4) {
                    Date meetingDate = Date.today().addYears(-1)
                        .addDays((meetingIndex + 1) * 45
                        + Integer.valueOf(Math.random() * 16));
                    meetingStart = Datetime.newInstance(
                        meetingDate,
                        Time.newInstance(10, 0, 0, 0)
                    );
                    meetingStatus = 'Completed';
                } else {
                    Date meetingDate = Date.today().addMonths(1)
                        .addDays(Integer.valueOf(Math.random() * 30));
                    meetingStart = Datetime.newInstance(
                        meetingDate,
                        Time.newInstance(10, 0, 0, 0)
                    );
                    meetingStatus = 'Open';
                }

                meetingsToInsert.add(new Event(
                    ips_Travel_time__c = 15,
                    IPS_participant_related_to_meeting__c = true,
                    WhatId = workTrail.Id,
                    WhoId = participantContactId,
                    RecordTypeId = participantMeetingRecordTypeId,
                    StartDateTime = meetingStart,
                    EndDateTime = meetingStart.addHours(1),
                    IPS_travelTimeFrom__c = 20,
                    Subject = 'Møte med deltaker',
                    IPS_isFromTimeline__c = true,
                    Description = 'Testmøte opprettet automatisk',
                    IPS_Type__c = 'Meeting with Participant',
                    IPS_Status1__c = meetingStatus,
                    ips_uo_Kanal__c = 'Fysisk',
                    ips_Out_in_the_field__c = true,
                    Location = 'Kontoret'
                ));
            }
        }

        insertRecords(meetingsToInsert, 'møter');
    }

    private static void createEmployerMeetings(List<Work_Trail__c> workTrails) {
        Set<Id> workTrailIds = new Set<Id>();
        for (Work_Trail__c workTrail : workTrails) {
            if (workTrail != null
                && (workTrail.RecordType.DeveloperName == CE_TRAIL_RECORD_TYPE
                    || workTrail.RecordType.DeveloperName == JOB_TRAIL_RECORD_TYPE
                    || workTrail.RecordType.DeveloperName == SUPPORTED_EMPLOYMENT_RECORD_TYPE)) {
                workTrailIds.add(workTrail.Id);
            }
        }

        if (workTrailIds.isEmpty()) {
            return;
        }

        Id ipsEmployerRecordTypeId = getRecordTypeId(
            Event.SObjectType,
            EMPLOYER_MEETING_RECORD_TYPE_IPS
        );
        Id uoEmployerRecordTypeId = getRecordTypeId(
            Event.SObjectType,
            EMPLOYER_MEETING_RECORD_TYPE_UO
        );
        Id ceEmployerRecordTypeId = getRecordTypeId(
            Event.SObjectType,
            EMPLOYER_MEETING_RECORD_TYPE_CE
        );

        List<Account> employerAccounts = [
            SELECT Id, Name
            FROM Account
            WHERE IsPersonAccount = false
                AND INT_OrganizationNumber__c != null
            WITH USER_MODE
            ORDER BY Name ASC
        ];

        if (employerAccounts.isEmpty()) {
            return;
        }

        Set<String> employerRecordTypeNames = new Set<String>{
            EMPLOYER_MEETING_RECORD_TYPE_IPS,
            EMPLOYER_MEETING_RECORD_TYPE_UO,
            EMPLOYER_MEETING_RECORD_TYPE_CE
        };

        Map<Id, Integer> employerMeetingCountByWorkTrailId = new Map<Id, Integer>();
        for (Event meeting : [
            SELECT WhatId
            FROM Event
            WHERE WhatId IN :workTrailIds
                AND RecordType.DeveloperName IN :employerRecordTypeNames
            WITH USER_MODE
        ]) {
            Integer meetingCount = employerMeetingCountByWorkTrailId.containsKey(meeting.WhatId)
                ? employerMeetingCountByWorkTrailId.get(meeting.WhatId)
                : 0;
            employerMeetingCountByWorkTrailId.put(meeting.WhatId, meetingCount + 1);
        }

        List<Work_Trail__c> eligibleWorkTrails = new List<Work_Trail__c>();
        for (Work_Trail__c workTrail : workTrails) {
            if (workTrail != null
                && (workTrail.RecordType.DeveloperName == CE_TRAIL_RECORD_TYPE
                    || workTrail.RecordType.DeveloperName == JOB_TRAIL_RECORD_TYPE
                    || workTrail.RecordType.DeveloperName == SUPPORTED_EMPLOYMENT_RECORD_TYPE)) {
                eligibleWorkTrails.add(workTrail);
            }
        }

        List<Event> meetingsToInsert = new List<Event>();
        Integer employerIndex = 0;

        for (Integer trailIndex = 0;
            trailIndex < eligibleWorkTrails.size();
            trailIndex++) {
            Work_Trail__c workTrail = eligibleWorkTrails[trailIndex];
            Integer existingMeetingCount = employerMeetingCountByWorkTrailId.containsKey(workTrail.Id)
                ? employerMeetingCountByWorkTrailId.get(workTrail.Id)
                : 0;

            Integer targetMeetingCount = 2 + Math.mod(trailIndex, 2);
            for (Integer meetingIndex = existingMeetingCount;
                meetingIndex < targetMeetingCount;
                meetingIndex++) {
                Account employerAccount = employerAccounts[
                    Math.mod(employerIndex, employerAccounts.size())
                ];
                employerIndex++;

                Datetime meetingStart;
                String meetingStatus;
                if (meetingIndex == targetMeetingCount - 1) {
                    Date futureDate = Date.today()
                        .addMonths(1)
                        .addDays(Integer.valueOf(Math.random() * 30));
                    meetingStart = Datetime.newInstance(
                        futureDate,
                        Time.newInstance(9 + Math.mod(meetingIndex, 4), 30, 0, 0)
                    );
                    meetingStatus = 'Open';
                } else {
                    Date historicalDate = Date.today()
                        .addMonths(-1 * (targetMeetingCount - meetingIndex))
                        .addDays(Integer.valueOf(Math.random() * 15));
                    meetingStart = Datetime.newInstance(
                        historicalDate,
                        Time.newInstance(8 + Math.mod(meetingIndex, 8), 0, 0, 0)
                    );
                    meetingStatus = 'Completed';
                }

                Id employerMeetingRecordTypeId;
                if (workTrail.RecordType.DeveloperName == JOB_TRAIL_RECORD_TYPE) {
                    employerMeetingRecordTypeId = ipsEmployerRecordTypeId;
                } else if (workTrail.RecordType.DeveloperName == SUPPORTED_EMPLOYMENT_RECORD_TYPE) {
                    employerMeetingRecordTypeId = uoEmployerRecordTypeId;
                } else {
                    employerMeetingRecordTypeId = ceEmployerRecordTypeId;
                }

                Event employerMeeting = new Event(
                    ips_Travel_time__c = 15,
                    IPS_participant_related_to_meeting__c = false,
                    WhatId = workTrail.Id,
                    RelatedToAccount__c = employerAccount.Id,
                    RecordTypeId = employerMeetingRecordTypeId,
                    StartDateTime = meetingStart,
                    EndDateTime = meetingStart.addHours(1),
                    IPS_travelTimeFrom__c = 20,
                    Subject = 'Møte med ' + employerAccount.Name,
                    Description = 'Testarbeidsgivermøte opprettet automatisk',
                    TAG_NoPersonInformation__c = true,
                    IPS_isFromTimeline__c = true,
                    IPS_Type__c = 'Meeting with Employer',
                    IPS_Status1__c = meetingStatus,
                    ips_uo_Kanal__c = 'Fysisk',
                    ips_Out_in_the_field__c = true,
                    Location = 'Hos arbeidsgiver'
                );

                if (workTrail.RecordType.DeveloperName == CE_TRAIL_RECORD_TYPE) {
                    employerMeeting.IPS_Subcategory_Type_UO__c = 'Relationship building';
                } else if (workTrail.RecordType.DeveloperName == JOB_TRAIL_RECORD_TYPE) {
                    employerMeeting.ips_Subcategory_Type_IPS__c = 'Job development';
                } else if (workTrail.RecordType.DeveloperName == SUPPORTED_EMPLOYMENT_RECORD_TYPE) {
                    employerMeeting.IPS_Subcategory_Type_UO__c = 'Relationship building';
                }

                meetingsToInsert.add(employerMeeting);
            }
        }

        insertRecords(meetingsToInsert, 'arbeidsgivermøter');
    }

    private static void createTasks(List<Work_Trail__c> workTrails) {
        Set<Id> workTrailIds = new Set<Id>();
        for (Work_Trail__c workTrail : workTrails) {
            if (workTrail != null
                && (workTrail.RecordType.DeveloperName == CE_TRAIL_RECORD_TYPE
                    || workTrail.RecordType.DeveloperName == JOB_TRAIL_RECORD_TYPE
                    || workTrail.RecordType.DeveloperName == SUPPORTED_EMPLOYMENT_RECORD_TYPE)) {
                workTrailIds.add(workTrail.Id);
            }
        }

        Map<Id, Integer> taskCountByWorkTrailId = new Map<Id, Integer>();
        for (Task task : [
            SELECT WhatId
            FROM Task
            WHERE WhatId IN :workTrailIds
                AND RecordType.DeveloperName = :TASK_RECORD_TYPE
            WITH USER_MODE
        ]) {
            Integer taskCount = taskCountByWorkTrailId.containsKey(task.WhatId)
                ? taskCountByWorkTrailId.get(task.WhatId)
                : 0;
            taskCountByWorkTrailId.put(task.WhatId, taskCount + 1);
        }

        Id taskRecordTypeId = getRecordTypeId(Task.SObjectType, TASK_RECORD_TYPE);
        List<Task> tasksToInsert = new List<Task>();

        List<String> subjects = new List<String>{
            'Opprette CV og søknadsbrev',
            'Kartlegge interesser og jobbønsker',
            'Øve på jobbintervju',
            'Ta kontakt med en arbeidsgiver',
            'Delta på nettverkstreff'
        };

        for (Work_Trail__c workTrail : workTrails) {
            if (workTrail == null
                || (workTrail.RecordType.DeveloperName != CE_TRAIL_RECORD_TYPE
                    && workTrail.RecordType.DeveloperName != JOB_TRAIL_RECORD_TYPE
                    && workTrail.RecordType.DeveloperName != SUPPORTED_EMPLOYMENT_RECORD_TYPE)) {
                continue;
            }

            Integer existingTaskCount = taskCountByWorkTrailId.containsKey(workTrail.Id)
                ? taskCountByWorkTrailId.get(workTrail.Id)
                : 0;

            for (Integer taskIndex = existingTaskCount; taskIndex < subjects.size(); taskIndex++) {
                Date dueDate;
                String status;

                if (taskIndex < subjects.size() - 1) {
                    dueDate = Date.today()
                        .addDays(-120 + (taskIndex * 25)
                        + Integer.valueOf(Math.random() * 10));
                    status = 'Completed';
                } else {
                    dueDate = Date.today()
                        .addDays(30 + Integer.valueOf(Math.random() * 45));
                    status = 'Open';
                }

                tasksToInsert.add(new Task(
                    WhatId = workTrail.Id,
                    RecordTypeId = taskRecordTypeId,
                    Type_of_Task_IPSUO__c = 'Delmål (av hovedmål)',
                    ips_Due_Date_Time__c = Datetime.newInstance(
                        dueDate,
                        Time.newInstance(12, 0, 0, 0)
                    ),
                    ActivityDate = dueDate,
                    Subject = subjects[taskIndex],
                    Status = status
                ));
            }
        }

        insertRecords(tasksToInsert, 'oppgaver');
    }

    private static void createEducation(List<Work_Trail__c> workTrails) {
        Work_Trail__c ipsWorkTrail;
        for (Work_Trail__c workTrail : workTrails) {
            if (workTrail != null
                && workTrail.RecordType.DeveloperName == JOB_TRAIL_RECORD_TYPE) {
                ipsWorkTrail = workTrail;
                break;
            }
        }

        if (ipsWorkTrail == null) {
            return;
        }

        List<ips_Education__c> existingEducation = [
            SELECT Id
            FROM ips_Education__c
            WHERE ips_Work_Trail__c = :ipsWorkTrail.Id
            WITH USER_MODE
            LIMIT 1
        ];

        if (!existingEducation.isEmpty()) {
            return;
        }

        insertRecords(new List<ips_Education__c>{
            new ips_Education__c(
                ips_Work_Trail__c = ipsWorkTrail.Id,
                ips_Education_Subject__c = 'Testutdanning',
                ips_Contact_at_the_Education_Institution__c = 'Utdanningsinstitusjon',
                ips_Form_of_Education__c = 'Full-time Study',
                ips_Status__c = 'Ongoing',
                ips_Start_Date__c = Date.today(),
                ips_End_Date__c = Date.today().addDays(30)
            )
        }, 'utdanning');
    }

    private static void createVocationalEducation(List<Work_Trail__c> workTrails) {
        Work_Trail__c supportedEmploymentWorkTrail;
        for (Work_Trail__c workTrail : workTrails) {
            if (workTrail != null
                && workTrail.RecordType.DeveloperName == SUPPORTED_EMPLOYMENT_RECORD_TYPE) {
                supportedEmploymentWorkTrail = workTrail;
                break;
            }
        }

        if (supportedEmploymentWorkTrail == null) {
            return;
        }

        List<AMS_Vocational_education_and_training__c> existingEducation = [
            SELECT Id
            FROM AMS_Vocational_education_and_training__c
            WHERE AMS_Work_Trail__c = :supportedEmploymentWorkTrail.Id
            WITH USER_MODE
            LIMIT 1
        ];

        if (!existingEducation.isEmpty()) {
            return;
        }

        insertRecords(new List<AMS_Vocational_education_and_training__c>{
            new AMS_Vocational_education_and_training__c(
                AMS_Work_Trail__c = supportedEmploymentWorkTrail.Id,
                AMS_Name_of_the_Education_institution__c = 'Fagskolen for Bygg og Anlegg',
                AMS_Description__c = 'Fag- og yrkesopplæring innen bygg og anlegg',
                AMS_Education_title__c = 'Testfag i bygg og anlegg',
                AMS_Educational_program__c = 'Building and Construction',
                AMS_Status__c = 'Ongoing',
                AMS_Start_Date__c = Date.today(),
                AMS_End_Date__c = Date.today().addDays(30),
                AMS_Form_of_Study__c = 'practice candidate'
            )
        }, 'fag og yrkesopplæring');
    }

    private static void createJobs(List<Work_Trail__c> workTrails) {
        Set<Id> workTrailIds = new Set<Id>();
        for (Work_Trail__c workTrail : workTrails) {
            if (workTrail != null
                && (workTrail.RecordType.DeveloperName == JOB_TRAIL_RECORD_TYPE
                    || workTrail.RecordType.DeveloperName == SUPPORTED_EMPLOYMENT_RECORD_TYPE)) {
                workTrailIds.add(workTrail.Id);
            }
        }

        Map<Id, Integer> jobCountByWorkTrailId = new Map<Id, Integer>();
        for (ips_Job__c job : [
            SELECT ips_Work_Trail__c
            FROM ips_Job__c
            WHERE ips_Work_Trail__c IN :workTrailIds
            WITH USER_MODE
        ]) {
            Integer jobCount = jobCountByWorkTrailId.containsKey(job.ips_Work_Trail__c)
                ? jobCountByWorkTrailId.get(job.ips_Work_Trail__c)
                : 0;
            jobCountByWorkTrailId.put(job.ips_Work_Trail__c, jobCount + 1);
        }

        List<Account> employerAccounts = [
            SELECT Id, Name
            FROM Account
            WHERE IsPersonAccount = false
                AND INT_OrganizationNumber__c != null
            WITH USER_MODE
            ORDER BY Name ASC
        ];

        if (employerAccounts.isEmpty()) {
            employerAccounts.add(getOrCreateEmployerAccount());
        }

        List<ips_Job__c> jobsToInsert = new List<ips_Job__c>();
        Integer employerIndex = 0;

        for (Work_Trail__c workTrail : workTrails) {
            if (workTrail == null
                || (workTrail.RecordType.DeveloperName != JOB_TRAIL_RECORD_TYPE
                    && workTrail.RecordType.DeveloperName != SUPPORTED_EMPLOYMENT_RECORD_TYPE)) {
                continue;
            }

            Integer existingJobCount = jobCountByWorkTrailId.containsKey(workTrail.Id)
                ? jobCountByWorkTrailId.get(workTrail.Id)
                : 0;

            for (Integer jobIndex = existingJobCount; jobIndex < 2; jobIndex++) {
                Account employerAccount = employerAccounts[
                    Math.mod(employerIndex, employerAccounts.size())
                ];
                employerIndex++;

                Boolean isOngoing = jobIndex == 0;

                ips_Job__c job = new ips_Job__c(
                    Name = isOngoing ? 'Pågående testjobb' : 'Planlagt testjobb',
                    ips_Employer__c = employerAccount.Id,
                    ips_Participant__c = workTrail.ips_Participant__c,
                    ips_Work_Trail__c = workTrail.Id,
                    ips_Start_Date__c = isOngoing
                        ? Date.today().addMonths(-2)
                        : Date.today().addDays(30),
                    ips_End_Date__c = isOngoing
                        ? Date.today().addMonths(2)
                        : Date.today().addMonths(4),
                    ips_Form_of_Employment__c = 'Permanent employment',
                    ips_Job_Support__c = 'Test av jobbstøtte hos ' + employerAccount.Name,
                    ips_Number_of_hours__c = 40,
                    ips_Status__c = isOngoing ? 'Ongoing' : 'Planned'
                );
                jobsToInsert.add(job);
            }
        }

        insertRecords(jobsToInsert, 'jobber');
    }

    private static Account getOrCreateEmployerAccount() {
        List<Account> employerAccounts = [
            SELECT Id
            FROM Account
            WHERE IsPersonAccount = false
            WITH USER_MODE
            LIMIT 1
        ];

        if (!employerAccounts.isEmpty()) {
            return employerAccounts[0];
        }

        Account employerAccount = new Account(Name = 'Testarbeidsgiver');
        insertRecords(new List<Account>{ employerAccount }, 'arbeidsgiveraccount');
        return employerAccount;
    }

    private static Id getRecordTypeId(Schema.SObjectType sObjectType, String developerName) {
        Schema.RecordTypeInfo recordTypeInfo =
            sObjectType.getDescribe().getRecordTypeInfosByDeveloperName().get(developerName);

        if (recordTypeInfo == null) {
            throw new DmlException(
                'Fant ikke recordtypen ' + developerName + ' på ' + sObjectType.getDescribe().getName()
            );
        }

        return recordTypeInfo.getRecordTypeId();
    }

    private static void insertRecords(List<SObject> records, String recordDescription) {
        if (records.isEmpty()) {
            return;
        }

        Database.SaveResult[] saveResults = Database.insert(records, false, AccessLevel.USER_MODE);
        for (Database.SaveResult saveResult : saveResults) {
            if (!saveResult.isSuccess()) {
                throw new DmlException(
                    'Kunne ikke opprette ' + recordDescription + ': ' +
                    saveResult.getErrors()[0].getMessage()
                );
            }
        }
    }

    private static void createContactLogs(List<Work_Trail__c> workTrails) {
        Set<Id> workTrailIds = new Set<Id>();
        for (Work_Trail__c workTrail : workTrails) {
            if (workTrail != null
                && (workTrail.RecordType.DeveloperName == JOB_TRAIL_RECORD_TYPE
                    || workTrail.RecordType.DeveloperName == SUPPORTED_EMPLOYMENT_RECORD_TYPE)) {
                workTrailIds.add(workTrail.Id);
            }
        }

        Map<Id, Integer> contactLogCountByWorkTrailId = new Map<Id, Integer>();
        for (Task contactLog : [
            SELECT WhatId
            FROM Task
            WHERE WhatId IN :workTrailIds
                AND RecordType.DeveloperName = :CONTACT_LOG_RECORD_TYPE
            WITH USER_MODE
        ]) {
            Integer contactLogCount = contactLogCountByWorkTrailId.containsKey(contactLog.WhatId)
                ? contactLogCountByWorkTrailId.get(contactLog.WhatId)
                : 0;
            contactLogCountByWorkTrailId.put(contactLog.WhatId, contactLogCount + 1);
        }

        Id contactLogRecordTypeId = getRecordTypeId(
            Task.SObjectType,
            CONTACT_LOG_RECORD_TYPE
        );

        List<String> subjects = new List<String>{
            'Telefonkontakt med deltaker',
            'SMS til deltaker'
        };

        List<Task> contactLogsToInsert = new List<Task>();
        for (Work_Trail__c workTrail : workTrails) {
            if (workTrail == null
                || (workTrail.RecordType.DeveloperName != CE_TRAIL_RECORD_TYPE
                    && workTrail.RecordType.DeveloperName != JOB_TRAIL_RECORD_TYPE
                    && workTrail.RecordType.DeveloperName != SUPPORTED_EMPLOYMENT_RECORD_TYPE)) {
                continue;
            }

            Integer existingContactLogCount = contactLogCountByWorkTrailId.containsKey(workTrail.Id)
                ? contactLogCountByWorkTrailId.get(workTrail.Id)
                : 0;

            for (Integer contactLogIndex = existingContactLogCount;
                contactLogIndex < subjects.size();
                contactLogIndex++) {
                Date contactDate = Date.today()
                    .addDays(-180 + (contactLogIndex * 45)
                    + Integer.valueOf(Math.random() * 20));

                contactLogsToInsert.add(new Task(
                    WhatId = workTrail.Id,
                    RecordTypeId = contactLogRecordTypeId,
                    Type_of_Task_IPSUO__c = 'Logg kontakt',
                    Subject = subjects[contactLogIndex],
                    ActivityDate = contactDate,
                    ips_Due_Date_Time__c = Datetime.newInstance(
                        contactDate,
                        Time.newInstance(12, 0, 0, 0)
                    ),
                    Samtalereferat__c = true,
                    Status = 'Completed'
                ));
            }
        }

        insertRecords(contactLogsToInsert, 'kontaktlogger');
    }

    private static void createCollaborators(List<Work_Trail__c> workTrails) {
        Set<Id> ceWorkTrailIds = new Set<Id>();
        for (Work_Trail__c workTrail : workTrails) {
            if (workTrail != null
                && workTrail.RecordType.DeveloperName == CE_TRAIL_RECORD_TYPE) {
                ceWorkTrailIds.add(workTrail.Id);
            }
        }

        if (ceWorkTrailIds.isEmpty()) {
            return;
        }

        Map<Id, Integer> collaboratorCountByWorkTrailId = new Map<Id, Integer>();
        for (Collaborator__c collaborator : [
            SELECT Work_Trail__c
            FROM Collaborator__c
            WHERE Work_Trail__c IN :ceWorkTrailIds
            WITH USER_MODE
        ]) {
            Integer collaboratorCount = collaboratorCountByWorkTrailId.containsKey(collaborator.Work_Trail__c)
                ? collaboratorCountByWorkTrailId.get(collaborator.Work_Trail__c)
                : 0;
            collaboratorCountByWorkTrailId.put(
                collaborator.Work_Trail__c,
                collaboratorCount + 1
            );
        }

        List<Collaborator__c> collaboratorsToInsert = new List<Collaborator__c>();
        List<String> roles = new List<String>{
            'Foresatt',
            'Mor eller far',
            'Helseforetak',
            'Venn',
            'Behandler'
        };
        List<String> descriptions = new List<String>{
            'Samarbeidspartner for oppfølging og praktiske arbeidsønsker',
            'Familieressurs som støtter gjennomføring i hverdagen',
            'Kontaktperson som kan følge opp helse og tilrettelegging',
            'Person i nettverket som kan støtte motivasjon og sosial kontakt',
            'Faglig samarbeidspartner som følger opp helse og mestring'
        };

        for (Work_Trail__c workTrail : workTrails) {
            if (workTrail == null
                || workTrail.RecordType.DeveloperName != CE_TRAIL_RECORD_TYPE) {
                continue;
            }

            Integer existingCollaboratorCount = collaboratorCountByWorkTrailId.containsKey(workTrail.Id)
                ? collaboratorCountByWorkTrailId.get(workTrail.Id)
                : 0;

            for (Integer collaboratorIndex = existingCollaboratorCount;
                collaboratorIndex < roles.size();
                collaboratorIndex++) {
                collaboratorsToInsert.add(new Collaborator__c(
                    Name = roles[collaboratorIndex] + ' - test',
                    Work_Trail__c = workTrail.Id,
                    Role__c = roles[collaboratorIndex],
                    Description__c = descriptions[collaboratorIndex],
                    Phone__c = '98765431',
                    Email__c = 'test.' + collaboratorIndex + '@example.no',
                    Consent_obtained__c = true
                ));
            }
        }

        insertRecords(collaboratorsToInsert, 'samarbeidspartnere');
    }

    private static void createWorkThemes(List<Work_Trail__c> workTrails) {
        Set<Id> ceWorkTrailIds = new Set<Id>();
        for (Work_Trail__c workTrail : workTrails) {
            if (workTrail != null
                && workTrail.RecordType.DeveloperName == CE_TRAIL_RECORD_TYPE) {
                ceWorkTrailIds.add(workTrail.Id);
            }
        }

        if (ceWorkTrailIds.isEmpty()) {
            return;
        }

        Map<Id, Set<String>> existingThemesByWorkTrailId = new Map<Id, Set<String>>();
        for (CE_Work_Theme__c workTheme : [
            SELECT Work_Trail__c, Main_Theme__c
            FROM CE_Work_Theme__c
            WHERE Work_Trail__c IN :ceWorkTrailIds
            WITH USER_MODE
        ]) {
            Set<String> existingThemes = existingThemesByWorkTrailId.containsKey(workTheme.Work_Trail__c)
                ? existingThemesByWorkTrailId.get(workTheme.Work_Trail__c)
                : new Set<String>();
            if (String.isNotBlank(workTheme.Main_Theme__c)) {
                existingThemes.add(workTheme.Main_Theme__c);
            }
            existingThemesByWorkTrailId.put(workTheme.Work_Trail__c, existingThemes);
        }

        List<String> availableThemes = new List<String>();
        Schema.DescribeFieldResult themeFieldDescription =
            CE_Work_Theme__c.Main_Theme__c.getDescribe();
        for (Schema.PicklistEntry picklistEntry : themeFieldDescription.getPicklistValues()) {
            if (picklistEntry.isActive()) {
                availableThemes.add(picklistEntry.getValue());
            }
        }

        if (availableThemes.isEmpty()) {
            return;
        }

        List<CE_Work_Theme__c> workThemesToInsert = new List<CE_Work_Theme__c>();
        for (Work_Trail__c workTrail : workTrails) {
            if (workTrail == null
                || workTrail.RecordType.DeveloperName != CE_TRAIL_RECORD_TYPE) {
                continue;
            }

            Set<String> selectedThemes = existingThemesByWorkTrailId.containsKey(workTrail.Id)
                ? new Set<String>(existingThemesByWorkTrailId.get(workTrail.Id))
                : new Set<String>();

            Integer attemptCount = 0;
            while (selectedThemes.size() < 5 && attemptCount < 100) {
                Integer randomIndex = Integer.valueOf(Math.random() * availableThemes.size());
                selectedThemes.add(availableThemes[randomIndex]);
                attemptCount++;
            }

            for (String selectedTheme : selectedThemes) {
                if (existingThemesByWorkTrailId.containsKey(workTrail.Id)
                    && existingThemesByWorkTrailId.get(workTrail.Id).contains(selectedTheme)) {
                    continue;
                }

                workThemesToInsert.add(new CE_Work_Theme__c(
                    Name = selectedTheme,
                    Work_Trail__c = workTrail.Id,
                    Main_Theme__c = selectedTheme
                ));
            }
        }

        insertRecords(workThemesToInsert, 'yrkestemaer');
    }

    private static void createDiscoveryOpportunities(List<Work_Trail__c> workTrails) {
        Set<Id> ceWorkTrailIds = new Set<Id>();
        for (Work_Trail__c workTrail : workTrails) {
            if (workTrail != null
                && workTrail.RecordType.DeveloperName == CE_TRAIL_RECORD_TYPE) {
                ceWorkTrailIds.add(workTrail.Id);
            }
        }

        if (ceWorkTrailIds.isEmpty()) {
            return;
        }

        List<CE_Work_Theme__c> workThemes = [
            SELECT Id, Name, Main_Theme__c, Work_Trail__c
            FROM CE_Work_Theme__c
            WHERE Work_Trail__c IN :ceWorkTrailIds
            WITH USER_MODE
            ORDER BY Work_Trail__c, Main_Theme__c
        ];

        if (workThemes.isEmpty()) {
            return;
        }

        Set<Id> workThemeIds = new Set<Id>();
        for (CE_Work_Theme__c workTheme : workThemes) {
            workThemeIds.add(workTheme.Id);
        }

        Map<Id, Integer> opportunityCountByThemeId = new Map<Id, Integer>();
        for (CE_Discovery_Opportunity__c opportunity : [
            SELECT CE_Work_Theme__c
            FROM CE_Discovery_Opportunity__c
            WHERE CE_Work_Theme__c IN :workThemeIds
            WITH USER_MODE
        ]) {
            Integer opportunityCount = opportunityCountByThemeId.containsKey(opportunity.CE_Work_Theme__c)
                ? opportunityCountByThemeId.get(opportunity.CE_Work_Theme__c)
                : 0;
            opportunityCountByThemeId.put(opportunity.CE_Work_Theme__c, opportunityCount + 1);
        }

        List<Account> employerAccounts = [
            SELECT Id, Name
            FROM Account
            WHERE IsPersonAccount = false
            WITH USER_MODE
            ORDER BY Name ASC
        ];

        Map<Id, Work_Trail__c> workTrailById = new Map<Id, Work_Trail__c>(workTrails);
        List<CE_Discovery_Opportunity__c> opportunitiesToInsert =
            new List<CE_Discovery_Opportunity__c>();

        Integer employerIndex = 0;
        for (CE_Work_Theme__c workTheme : workThemes) {
            Integer existingOpportunityCount = opportunityCountByThemeId.containsKey(workTheme.Id)
                ? opportunityCountByThemeId.get(workTheme.Id)
                : 0;

            for (Integer opportunityIndex = existingOpportunityCount;
                opportunityIndex < 2;
                opportunityIndex++) {
                String themeName = String.isNotBlank(workTheme.Main_Theme__c)
                    ? workTheme.Main_Theme__c
                    : workTheme.Name;

                CE_Discovery_Opportunity__c opportunity =
                    new CE_Discovery_Opportunity__c(
                        Name = themeName + ' - mulighet ' + (opportunityIndex + 1),
                        Work_Trail__c = workTheme.Work_Trail__c,
                        CE_Work_Theme__c = workTheme.Id,
                        CE_Status__c = 'Open',
                        Description__c = 'Utforske muligheter innen ' + themeName
                            + ' gjennom praktiske oppgaver og tett oppfølging.',
                        Potential_work_tasks__c = 'Kartlegge faste og uregelmessige oppgaver som kan bidra til '
                            + themeName + ' og frigjøre tid for ansatte.',
                        Unmet_needs__c = 'Identifisere oppgaver som i dag blir utsatt eller organisert ulikt, og som kan løses gjennom praktisk tilrettelegging innen '
                            + themeName + '.',
                        Required_skills__c = 'Oppgaven krever pålitelighet, evne til å følge faste rutiner, god kommunikasjon og interesse for '
                            + themeName + '.',
                        Work_environment__c = 'Arbeidsmiljøet bør ha tydelige oppgaver, en veileder med oversikt og mulighet for ro og struktur.',
                        Work_pace_and_routines__c = 'Arbeidstempo og rutiner bør tilpasses en jevn innføring, tydelige pauser og forutsigbar oppfølging.',
                        Collaboration_and_Interaction__c = 'Arbeidsgiver og kolleger skal gi tydelig beskjed, forventninger og kontinuerlig oppfølging.',
                        Work_place_support__c = 'Fast veileder, tydelig introduksjon og jevn oppfølging ved nye oppgaver.',
                        Value_to_the_employer__c = 'Løser konkrete behov, bidrar til forutsigbarhet og kan frigjøre tid for andre ansatte.',
                        Employer_perspective__c = 'Arbeidsgiveren ønsker å utforske muligheten og vurderer videre samarbeid etter en avgrenset prøveperiode.',
                        Users_perspective__c = 'Jobbsøker ønsker å utforske muligheten og vurderer en tilrettelagt arbeidsavtale.',
                        Information_to_share__c = 'Relevant kompetanse, arbeidsønsker, praktiske styrker og nødvendig tilrettelegging.',
                        Information_not_to_share__c = 'Ingen diagnose eller sensitiv helseinformasjon deles uten samtykke.'
                    );

                if (!employerAccounts.isEmpty()) {
                    Account employerAccount = employerAccounts[
                        Math.mod(employerIndex, employerAccounts.size())
                    ];
                    opportunity.CE_RelatedToAccount__c = employerAccount.Id;
                    employerIndex++;
                }

                if (workTrailById.containsKey(workTheme.Work_Trail__c)
                    && workTrailById.get(workTheme.Work_Trail__c).OwnerId != null) {
                    opportunity.OwnerId = workTrailById.get(workTheme.Work_Trail__c).OwnerId;
                }

                opportunitiesToInsert.add(opportunity);
            }
        }

        insertRecords(opportunitiesToInsert, 'utforskningsmuligheter');
    }

    private static String getParticipantAddress(Account personAccount) {
        List<String> addressParts = new List<String>();

        if (String.isNotBlank(personAccount.CRM_Person__r.INT_ResidentialAddress__c)) {
            addressParts.add(personAccount.CRM_Person__r.INT_ResidentialAddress__c);
        }
        if (String.isNotBlank(personAccount.CRM_Person__r.INT_ResidentialZipCode__c)) {
            addressParts.add(personAccount.CRM_Person__r.INT_ResidentialZipCode__c);
        }

        return addressParts.isEmpty() ? null : String.join(addressParts, ', ');
    }

    private static String calculateBirthDateFromPersonNumber(String personNumber) {
        if (String.isBlank(personNumber) || personNumber.length() < 6) {
            return null;
        }

        Integer day = Integer.valueOf(personNumber.substring(0, 2));
        Integer month = Integer.valueOf(personNumber.substring(2, 4));
        Integer twoDigitYear = Integer.valueOf(personNumber.substring(4, 6));

        if (day < 1 || day > 31 || month < 1 || month > 12) {
            return null;
        }

        Integer birthYear;
        if (twoDigitYear >= 25) {
            birthYear = 1900 + twoDigitYear;
        } else {
            birthYear = 2000 + twoDigitYear;
        }

        return String.valueOf(Date.newInstance(birthYear, month, day));
    }
}

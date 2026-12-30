public with sharing class IPS_ParticipantPortalActivityController {

    private static final List<String> CONTRACT_WORK = new List<String>{
        'Freelance / self-employed',
        'Permanent employment',
        'Temporary employment',
        'Zero hours contrac'
    };

    /*All Completed Logs that is connected with worktrail
     * */
    @AuraEnabled(cacheable=true)
    public static List<IPS_ParticipantPortalTask> getParticipantsLogs(String recordId) {
        Id trailRecordId = recordId;

        List<IPS_ParticipantPortalTask> wrapperList = new List<IPS_ParticipantPortalTask>();
        wrapperList = getLogs(trailRecordId);
        return wrapperList;
    }

    private static List<IPS_ParticipantPortalTask> getLogs(Id trailRecordId) {
        List<IPS_ParticipantPortalTask> tempWrapperList = new List<IPS_ParticipantPortalTask>();
        List<Task> tempTaskList = new List<Task>();
        tempTaskList = [
            SELECT id, ActivityDate, IPS_subjectAndDate__c, Description
            FROM Task
            WHERE
                WhatId = :trailRecordId
                AND Type_of_Task_IPSUO__c = 'Logg kontakt'
                AND Samtalereferat__c = TRUE
                AND Status = 'Completed'
            ORDER BY ActivityDate DESC
        ];

        for (Task t : tempTaskList) {
            IPS_ParticipantPortalTask tempList = new IPS_ParticipantPortalTask();
            tempList.Emne = t.IPS_subjectAndDate__c;
            tempList.ForfallsDato = IPS_ParticipantPortalUtility.formatDate(t.ActivityDate);
            tempList.ReferatKommentar = t.Description;
            tempList.OppgaveId = t.id;
            tempWrapperList.add(tempList);
        }
        return tempWrapperList;
    }

    /*
     * Open goals that is connected with participants worktrail
     * Used in ips_ParticipantPortal lwc
     * Portal Activity
     * */
    @AuraEnabled(cacheable=true)
    public static List<IPS_ParticipantPortalTask> getParticipantsOpenGoals(String recordId) {
        Id trailRecordId = recordId;

        List<IPS_ParticipantPortalTask> wrapperList = new List<IPS_ParticipantPortalTask>();
        wrapperList = getOpenGoals(trailRecordId);
        return wrapperList;
    }

    private static List<IPS_ParticipantPortalTask> getOpenGoals(Id trailRecordId) {
        List<IPS_ParticipantPortalTask> tempWrapperList = new List<IPS_ParticipantPortalTask>();

        List<Task> tempTaskList = new List<Task>();
        tempTaskList = [
            SELECT id, ActivityDate, Subject, Description
            FROM Task
            WHERE WhatId = :trailRecordId AND Type_of_Task_IPSUO__c = 'Delmål (av hovedmål)' AND Status = 'Open'
            ORDER BY ActivityDate ASC
        ];

        for (Task t : tempTaskList) {
            IPS_ParticipantPortalTask tempList = new IPS_ParticipantPortalTask();
            tempList.Emne = t.subject;
            tempList.ForfallsDato = IPS_ParticipantPortalUtility.formatDate(t.ActivityDate);
            tempList.ReferatKommentar = t.Description;
            tempList.OppgaveId = t.id;
            tempWrapperList.add(tempList);
        }
        return tempWrapperList;
    }

    /*
     * Completed goals that is connected with participants worktrail
     * Used in ips_ParticipantPortal lwc
     * Portal Activity
     * */
    @AuraEnabled(cacheable=true)
    public static List<IPS_ParticipantPortalTask> getParticipantsCompletedGoals(String recordId) {
        Id trailRecordId = recordId;

        List<IPS_ParticipantPortalTask> wrapperList = new List<IPS_ParticipantPortalTask>();
        wrapperList = getCompletedGoals(trailRecordId);
        return wrapperList;
    }

    private static List<IPS_ParticipantPortalTask> getCompletedGoals(Id trailRecordId) {
        List<IPS_ParticipantPortalTask> tempWrapperList = new List<IPS_ParticipantPortalTask>();

        List<Task> tempTaskList = new List<Task>();
        tempTaskList = [
            SELECT id, ActivityDate, CreatedDate, CompletedDateTime, Subject, Description
            FROM Task
            WHERE WhatId = :trailRecordId AND Type_of_Task_IPSUO__c = 'Delmål (av hovedmål)' AND Status = 'Completed'
            ORDER BY ActivityDate ASC
        ];

        for (Task t : tempTaskList) {
            IPS_ParticipantPortalTask tempList = new IPS_ParticipantPortalTask();
            tempList.Emne = t.subject;
            tempList.ForfallsDato = IPS_ParticipantPortalUtility.formatDate(t.ActivityDate);
            tempList.OpprettelsesDato = IPS_ParticipantPortalUtility.formatDate(Date.ValueOf(t.CreatedDate));
            tempList.UtfoertDato = IPS_ParticipantPortalUtility.formatDate(Date.ValueOf(t.CompletedDateTime));
            tempList.ReferatKommentar = t.Description;
            tempList.OppgaveId = t.id;
            tempWrapperList.add(tempList);
        }
        return tempWrapperList;
    }

    /*
     * Open meetings that is connected with participants worktrail
     * Portal Activity
     * */
    @AuraEnabled(cacheable=true)
    public static List<IPS_ParticipantPortalEvent> getParticipantOpenMeetings(String recordId, String contactId) {
        Id trailRecordId = recordId;
        Id participantId = contactId;

        List<IPS_ParticipantPortalEvent> wrapperList = new List<IPS_ParticipantPortalEvent>();
        wrapperList = getOpenMeetings(trailRecordId, participantId);
        return wrapperList;
    }

    private static List<IPS_ParticipantPortalEvent> getOpenMeetings(Id trailRecordId, Id participantId) {
        List<IPS_ParticipantPortalEvent> tempWrapperList = new List<IPS_ParticipantPortalEvent>();

        Date todaysDate = System.today();
        List<Event> tempEventList = new List<Event>();
        tempEventList = [
            SELECT id, IPS_subjectAndDate__c, Location, StartDateTime, EndDateTime, Description, IPS_employerName__c, IPS_educationInstitution__c
            FROM event
            WHERE
                ActivityDate >= :todaysDate
                AND WhoId = :participantId
                AND WhatId = :trailRecordId
                AND IPS_Type__c IN ('Meeting with Participant', 'Meeting with Employer', 'Start up meeting', 'Møte med Utd. Ins.')
                AND IPS_Status1__c = 'Open'
            ORDER BY ActivityDate ASC
        ];

        for (Event t : tempEventList) {
            IPS_ParticipantPortalEvent tempList = new IPS_ParticipantPortalEvent();
            tempList.Emne = t.IPS_subjectAndDate__c;
            tempList.FraTidDato = t.StartDateTime;
            tempList.TilTidDato = t.EndDateTime;
            tempList.ReferatKommentar = t.Description;
            tempList.EventId = t.id;
            tempList.Lokasjon = t.Location;
            tempList.Arbeidsgiver = t.IPS_employerName__c;
            tempList.Utdanningsinstitusjon = t.IPS_educationInstitution__c;
            tempWrapperList.add(tempList);
        }
        return tempWrapperList;
    }

    /*
     * Completed meetings that is connected with participants worktrail
     * Portal Activity
     * */
    @AuraEnabled(cacheable=true)
    public static List<IPS_ParticipantPortalEvent> getParticipantCompletedMeetings(String recordId, String contactId) {
        Id trailRecordId = recordId;
        Id participantId = contactId;

        List<IPS_ParticipantPortalEvent> wrapperList = new List<IPS_ParticipantPortalEvent>();
        wrapperList = getCompletedMeetings(trailRecordId, participantId);
        return wrapperList;
    }

    private static List<IPS_ParticipantPortalEvent> getCompletedMeetings(Id trailRecordId, Id participantId) {
        List<IPS_ParticipantPortalEvent> tempWrapperList = new List<IPS_ParticipantPortalEvent>();

        List<Event> tempEventList = new List<Event>();
        tempEventList = [
            SELECT id, IPS_subjectAndDate__c, Location, StartDateTime, EndDateTime, Description, IPS_employerName__c, IPS_educationInstitution__c
            FROM Event
            WHERE
                WhoId = :participantId
                AND WhatId = :trailRecordId
                AND IPS_Type__c IN ('Meeting with Participant', 'Meeting with Employer', 'Start up meeting', 'Møte med Utd. Ins.')
                AND IPS_Status1__c = 'Completed'
            ORDER BY ActivityDate DESC
        ];

        for (Event t : tempEventList) {
            IPS_ParticipantPortalEvent tempList = new IPS_ParticipantPortalEvent();
            tempList.Emne = t.IPS_subjectAndDate__c;
            tempList.FraTidDato = t.StartDateTime;
            tempList.TilTidDato = t.EndDateTime;
            tempList.ReferatKommentar = t.Description;
            tempList.EventId = t.id;
            tempList.Lokasjon = t.Location;
            tempList.Arbeidsgiver = t.IPS_employerName__c;
            tempList.Utdanningsinstitusjon = t.IPS_educationInstitution__c;
            tempWrapperList.add(tempList);
        }
        return tempWrapperList;
    }

    /*
     * Open jobs that is connected with participants worktrail
     * Portal Activity
     * */
    @AuraEnabled(cacheable=true)
    public static List<IPS_ParticipantPortalJob> getParticipantOpenJobs(String recordId) {
        Id trailRecordId = recordId;

        List<IPS_ParticipantPortalJob> wrapperList = new List<IPS_ParticipantPortalJob>();
        wrapperList = getOpenJobs(trailRecordId);
        return wrapperList;
    }
    private static List<IPS_ParticipantPortalJob> getOpenJobs(Id trailRecordId) {
        List<IPS_ParticipantPortalJob> tempWrapperList = new List<IPS_ParticipantPortalJob>();

        List<ips_Job__c> tempJobList = new List<ips_Job__c>();

        tempJobList = [
            SELECT
                Id,
                IPS_jobSubject__c,
                ips_Start_Date__c,
                ips_End_Date__c,
                ips_Form_of_Employment__c,
                ips_Job_Support__c,
                ips_Number_of_hours__c
            FROM ips_Job__c
            WHERE
                ips_Work_Trail__c = :trailRecordId
                AND ips_Form_of_Employment__c IN (
                    'Freelance / self-employed',
                    'Permanent employment',
                    'Temporary employment',
                    'Zero hours contrac'
                )
                AND ips_Status__c = 'Ongoing'
        ];

        for (ips_Job__c j : tempJobList) {
            IPS_ParticipantPortalJob tempList = new IPS_ParticipantPortalJob();
            tempList.Emne = j.IPS_jobSubject__c;
            tempList.JobbId = j.id;
            tempList.StartDato = j.ips_Start_Date__c;
            tempList.SluttDato = j.ips_End_Date__c;
            tempList.AntallTimerUke = j.ips_Number_of_hours__c;
            tempList.Plan = j.ips_Job_Support__c;
            tempList.Arbeidsform = IPS_ParticipantPortalUtility.formatTypeOf(j.ips_Form_of_Employment__c);
            tempWrapperList.add(tempList);
        }
        return tempWrapperList;
    }

    /*
     * Open job trainings that is connected with participants worktrail
     * Portal Activity
     * */
    @AuraEnabled(cacheable=true)
    public static List<IPS_ParticipantPortalJob> getParticipantOpenJobTrainings(String recordId) {
        Id trailRecordId = recordId;

        List<IPS_ParticipantPortalJob> wrapperList = new List<IPS_ParticipantPortalJob>();
        wrapperList = getOpenJobTrainings(trailRecordId);
        return wrapperList;
    }
    private static List<IPS_ParticipantPortalJob> getOpenJobTrainings(Id trailRecordId) {
        List<IPS_ParticipantPortalJob> tempWrapperList = new List<IPS_ParticipantPortalJob>();

        List<ips_Job__c> tempJobTrainingList = new List<ips_Job__c>();

        tempJobTrainingList = [
            SELECT
                Id,
                IPS_jobSubject__c,
                ips_Start_Date__c,
                ips_End_Date__c,
                ips_Form_of_Employment__c,
                ips_Job_Support__c,
                ips_Number_of_hours__c
            FROM ips_Job__c
            WHERE
                ips_Work_Trail__c = :trailRecordId
                AND ips_Form_of_Employment__c = 'work training'
                AND ips_Status__c = 'Ongoing'
        ];

        for (ips_Job__c j : tempJobTrainingList) {
            IPS_ParticipantPortalJob tempList = new IPS_ParticipantPortalJob();
            tempList.Emne = j.IPS_jobSubject__c;
            tempList.JobbId = j.id;
            tempList.StartDato = j.ips_Start_Date__c;
            tempList.SluttDato = j.ips_End_Date__c;
            tempList.AntallTimerUke = j.ips_Number_of_hours__c;
            tempList.Plan = j.ips_Job_Support__c;
            tempWrapperList.add(tempList);
        }
        return tempWrapperList;
    }


 /*
     * Closed job trainings that is connected with participants worktrail
     * Portal Activity
     * */
    @AuraEnabled(cacheable=true)
    public static List<IPS_ParticipantPortalJob> getParticipantsCompletedJobs(String recordId) {
        Id trailRecordId = recordId;

        List<IPS_ParticipantPortalJob> wrapperList = new List<IPS_ParticipantPortalJob>();
        wrapperList = getCompletedJobs(trailRecordId);
        return wrapperList;
    }
    private static List<IPS_ParticipantPortalJob> getCompletedJobs(Id trailRecordId) {
        List<IPS_ParticipantPortalJob> tempWrapperList = new List<IPS_ParticipantPortalJob>();

        List<ips_Job__c> tempJobList = new List<ips_Job__c>();
        tempJobList = [
            SELECT
                Id,
                IPS_jobSubject__c,
                ips_Start_Date__c,
                ips_End_Date__c,
                ips_Form_of_Employment__c,
                ips_Job_Support__c,
                ips_Number_of_hours__c,
                IPS_UO_Stillingsbeskrivelse__c,
                ips_What_did_work_at_the_workplace__c,
                ips_What_did_not_work_at_the_workplace__c

            FROM ips_Job__c
            WHERE
                ips_Work_Trail__c = :trailRecordId
                AND ips_Form_of_Employment__c IN :CONTRACT_WORK
                AND ips_Status__c = 'Completed'
        ];

        for (ips_Job__c j : tempJobList) {
            IPS_ParticipantPortalJob tempList = new IPS_ParticipantPortalJob();
            tempList.Emne = j.IPS_jobSubject__c;
            tempList.JobbId = j.id;
            tempList.StartDato = j.ips_Start_Date__c;
            tempList.SluttDato = j.ips_End_Date__c;
            tempList.AntallTimerUke = j.ips_Number_of_hours__c;
            tempList.Plan = j.ips_Job_Support__c;
            tempList.Stillingsbeskrivelse = j.IPS_UO_Stillingsbeskrivelse__c;
            tempList.Fungerer = j.ips_What_did_work_at_the_workplace__c;
            tempList.FungererIkke = j.ips_What_did_not_work_at_the_workplace__c;
            tempWrapperList.add(tempList);
        }
        return tempWrapperList;
    }

    /*
     * Open education that is connected with participants worktrail
     * Portal Activity
     * */
    @AuraEnabled(cacheable=true)
    public static List<IPS_ParticipantPortalEducation> getParticipantOpenEducations(String recordId) {
        Id trailRecordId = recordId;

        List<IPS_ParticipantPortalEducation> wrapperList = new List<IPS_ParticipantPortalEducation>();
        wrapperList = getOpenEducations(trailRecordId);
        return wrapperList;
    }
    private static List<IPS_ParticipantPortalEducation> getOpenEducations(Id trailRecordId) {
        List<IPS_ParticipantPortalEducation> tempWrapperList = new List<IPS_ParticipantPortalEducation>();

        List<ips_Education__c> tempEducationList = new List<ips_Education__c>();
        tempEducationList = [
            SELECT
                id,
                Name,
                ips_Name_of_the_Education_Institution__c,
                ips_Start_Date__c,
                ips_End_Date__c,
                ips_Education_Support_Plan__c,
                ips_Form_of_Education__c
            FROM ips_Education__c
            WHERE ips_Work_Trail__c = :trailRecordId AND ips_Status__c = 'Ongoing'
        ];

        for (ips_Education__c e : tempEducationList) {
            IPS_ParticipantPortalEducation tempList = new IPS_ParticipantPortalEducation();
            tempList.UtdanningNavn = e.Name;
            tempList.UtdanningId = e.id;
            tempList.UtdanningSted = e.ips_Name_of_the_Education_Institution__c;
            tempList.Utdanningsform = IPS_ParticipantPortalUtility.formatTypeOf(e.ips_Form_of_Education__c);
            tempList.UtdanningStart = e.ips_Start_Date__c;
            tempList.UtdanningSlutt = e.ips_End_Date__c;
            tempList.Plan = e.ips_Education_Support_Plan__c;
            tempWrapperList.add(tempList);
        }
        return tempWrapperList;
    }

    /*
     * Open AMS education/training that is connected with participants worktrail
     * Portal Activity
     * */
    @AuraEnabled(cacheable=true)
    public static List<IPS_ParticipantPortalEducation> getParticipantOpenEducationTrainingAMS(String recordId) {
        Id trailRecordId = recordId;

        List<IPS_ParticipantPortalEducation> wrapperList = new List<IPS_ParticipantPortalEducation>();
        wrapperList = getOpenEducationsTraining(trailRecordId);
        return wrapperList;
    }
    private static List<IPS_ParticipantPortalEducation> getOpenEducationsTraining(Id trailRecordId) {
        List<IPS_ParticipantPortalEducation> tempWrapperList = new List<IPS_ParticipantPortalEducation>();

        List<AMS_Vocational_education_and_training__c> tempEducationList = new List<AMS_Vocational_education_and_training__c>();
        tempEducationList = [
            SELECT
                id,
                Name,
                AMS_Name_of_the_Education_institution__c,
                AMS_Start_Date__c,
                AMS_End_Date__c,
                AMS_Education_Support_Plan__c,
                AMS_Form_of_Study__c,
                (
                    SELECT
                        Id,
                        Name,
                        AMS_Start_Date__c,
                        AMS_End_Date__c,
                        AMS_Employer__r.Name,
                        Form_Of_Employment__c,
                        AMS_Apprentice_Job_Support_Plan__c,
                        AMS_Status__c,
                        AMS_Number_of_hours_per_week__c
                    FROM Apprentice_Job__r
                    ORDER BY AMS_Start_Date__c DESC
                )
            FROM AMS_Vocational_education_and_training__c
            WHERE AMS_Work_Trail__c = :trailRecordId AND AMS_Status__c = 'Ongoing'
        ];

        for (AMS_Vocational_education_and_training__c e : tempEducationList) {
            IPS_ParticipantPortalEducation tempList = new IPS_ParticipantPortalEducation();
            tempList.UtdanningNavn = e.Name;
            tempList.UtdanningId = e.id;
            tempList.UtdanningSted = e.AMS_Name_of_the_Education_institution__c;
            tempList.Utdanningsform = IPS_ParticipantPortalUtility.formatTypeOf(e.AMS_Form_of_Study__c);
            tempList.UtdanningStart = e.AMS_Start_Date__c;
            tempList.UtdanningSlutt = e.AMS_End_Date__c;
            tempList.Plan = e.AMS_Education_Support_Plan__c;

            //Apprentice jobs
            List<IPS_ParticipantPortalApprentice> jobList = new List<IPS_ParticipantPortalApprentice>();
            for (AMS_Apprentice_Job__c job : e.Apprentice_Job__r) {
                IPS_ParticipantPortalApprentice jobWrapper = new IPS_ParticipantPortalApprentice();
                jobWrapper.Id = job.Id;
                jobWrapper.Name = job.Name;
                jobWrapper.Subject = job.Name + ' - ' + job.AMS_Employer__r.Name;
                jobWrapper.StartDate = job.AMS_Start_Date__c;
                jobWrapper.EndDate = job.AMS_End_Date__c;
                jobWrapper.Employer = job.AMS_Employer__r.Name;
                jobWrapper.NoOfHours = job.AMS_Number_of_hours_per_week__c;
                jobWrapper.FormOfEmployment = IPS_ParticipantPortalUtility.formatTypeOf(job.Form_Of_Employment__c);
                jobWrapper.SupportPlan = job.AMS_Apprentice_Job_Support_Plan__c;
                jobWrapper.Status = IPS_ParticipantPortalUtility.formatJobStatus(job.AMS_Status__c);
                jobList.add(jobWrapper);
            }
            tempList.ApprenticeJobs = jobList;
            tempWrapperList.add(tempList);
        }
        return tempWrapperList;
    }
}

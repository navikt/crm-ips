import { LightningElement, wire, track } from 'lwc';
import { getRecord, getFieldValue } from 'lightning/uiRecordApi';
import { NavigationMixin } from 'lightning/navigation';
import Id from '@salesforce/user/Id';
import USER_ACCOUNT_FIELD from '@salesforce/schema/User.AccountId';
import USER_CONTACT_FIELD from '@salesforce/schema/User.ContactId';
import getParticipantsJobs from '@salesforce/apex/IPS_ParticipantPortalActivityController.getParticipantsCompletedJobs';
import getUserWorkTrailId from '@salesforce/apex/IPS_ParticipantPortalTrailController.getTrail';
/* all logos related to IPS/UO portal */
import IPS_HOME_LOGOS from '@salesforce/resourceUrl/ips_home_logo';

export default class Ips_ParticipantPortalGoals extends NavigationMixin(LightningElement) {

    homeImg = IPS_HOME_LOGOS + '/House.svg';
    jobImg = IPS_HOME_LOGOS + '/EmployerFilled.svg';
    warningIcon = IPS_HOME_LOGOS + '/ExclamationmarkTriangle.svg';
    currentUser = Id;
    @track jobRecords;
    @track record;
    recordIds;
    isJob = false;
    numPops = 2;
    error;

    breadcrumbs = [
        {
            label: 'Mitt jobbspor',
            href: ''
        },
        {
            label: 'mine jobber',
            href: ''
        }
    ];

     @wire(getRecord, {
            recordId: '$currentUser',
            fields: [USER_ACCOUNT_FIELD, USER_CONTACT_FIELD]
        })
        userContactAccount;
    
        get userAccountId() {
            return getFieldValue(this.userContactAccount.data, USER_ACCOUNT_FIELD);
        }
    
        get userContactId() {
            return getFieldValue(this.userContactAccount.data, USER_CONTACT_FIELD);
        }

        get warningText(){
            return 'Det har ikke vært registrert en jobb i ditt jobbspor tidligere. Når det registreres en jobb, og denne avsluttes, vil den bli synlig her.';
        }

    /* Fetch recordId from logged in user */
    @wire(getUserWorkTrailId, { recordId: '$userAccountId' })
    wiredtrail({ error, data }) {
        if (data) {
            this.record = data[0];
            this.recordIds = this.record?.jobbsporId;
        } else if (error) {
            this.error = error;
        }
    }

    /* Get all completed jobs for logged in user */
    @wire(getParticipantsJobs, { recordId: '$recordIds' })
    wiredJobs({ error, data }) {
        if (data) {
            if (data.length > 0) {
                this.jobRecords = data;
                this.isJob = true;
            }
        } else if (error) {
            this.error = error;
        }
    }

    navigateToPage(event) {
        const page = event.target.name;
        this[NavigationMixin.Navigate]({
            type: 'comm__namedPage',
            attributes: {
                name: page
            }
        });
    }
}
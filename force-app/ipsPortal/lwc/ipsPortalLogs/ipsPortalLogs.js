import { LightningElement, wire, track } from 'lwc';
import { getRecord, getFieldValue } from 'lightning/uiRecordApi';
import { NavigationMixin } from 'lightning/navigation';
import Id from '@salesforce/user/Id';
import USER_ACCOUNT_FIELD from '@salesforce/schema/User.AccountId';
import USER_CONTACT_FIELD from '@salesforce/schema/User.ContactId';
import getParticipantsLogs from '@salesforce/apex/IPS_ParticipantPortalActivityController.getParticipantsLogs';
import getUserWorkTrailId from '@salesforce/apex/IPS_ParticipantPortalTrailController.getTrail';
/* all logos related to IPS/UO portal */
import IPS_HOME_LOGOS from '@salesforce/resourceUrl/ips_home_logo';

export default class IpsPortalLogs extends NavigationMixin(LightningElement) {
    homeImg = IPS_HOME_LOGOS + '/House.svg';
    phoneIMG = IPS_HOME_LOGOS + '/Phone.svg';
    warningIcon = IPS_HOME_LOGOS + '/ExclamationmarkTriangle.svg';
    currentUser = Id;
    @track loggRecords;
    @track record;
    recordIds;
    isLogg = false;
    numPops = 2;
    error;

    breadcrumbs = [
        {
            label: 'Mitt jobbspor',
            href: ''
        },
        {
            label: 'mine samtaler',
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
            return 'Det er ikke registrert referat fra telefonsamtaler med deg. Hvis ikke det er riktig ta kontakt med din jobbspesialist.';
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

    @wire(getParticipantsLogs, { recordId: '$recordIds' })
    wiredLogg({ error, data }) {
        if (data) {
            if (data.length > 0) {
                this.loggRecords = data;
                this.isLogg = true;
            }
        } else if (error) {
            console.log('An error has ocurred');
            console.log(error);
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

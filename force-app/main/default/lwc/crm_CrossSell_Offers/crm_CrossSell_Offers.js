import { LightningElement, api, wire, track } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import { CurrentPageReference } from 'lightning/navigation';//added by pavan crosssell
import myImage from '@salesforce/resourceUrl/CRM_HeroFinCorpLogoDocumentGen';
import CRM_getOfferById from '@salesforce/apex/CRM_CrossSellOffersController.CRM_getOfferById';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import CRM_getCaseContext       from '@salesforce/apex/CRM_CrossSellOffersController.CRM_getCaseContext';
import CRM_getAuthToken         from '@salesforce/apex/CRM_CrossSellOffersController.CRM_getAuthToken';
import CRM_getCrossSellOffers   from '@salesforce/apex/CRM_CrossSellOffersController.CRM_getCrossSellOffers';
import CRM_upsertAndGetOffers   from '@salesforce/apex/CRM_CrossSellOffersController.CRM_upsertAndGetOffers';
import CRM_getExistingOffers    from '@salesforce/apex/CRM_CrossSellOffersController.CRM_getExistingOffers';
import CRM_updatePitchingStatus from '@salesforce/apex/CRM_CrossSellOffersController.CRM_updatePitchingStatus';

// ── Pitching status values ───────────────────────────────────────────────────
const STATUS_NOT_PITCHED    = 'Not Pitched';
const STATUS_INTERESTED     = 'Pitched and Interested';
const STATUS_NOT_INTERESTED = 'Pitched and Not Interested';

// ── UI text / messages ───────────────────────────────────────────────────────
const LABELS = {
    NO_ACTIVE_OFFERS   : 'No active cross sell for pitching.',
    SERVICE_UNAVAILABLE: 'Offer service is temporarily unavailable. Please try again in a few minutes.',
    SELECT_STATUS      : 'Please select a pitching status.',
    REMARKS_MANDATORY  : 'Remarks are mandatory for Not Interested.',
    UNEXPECTED_ERROR   : 'An unexpected error occurred.',
    TOAST_SUCCESS      : 'Success',
    TOAST_INTERESTED   : 'Pitched and Interested saved. A Case has been created. Redirecting\u2026',
    TOAST_NOT_INT      : 'Updated in CRM and Pitched to ELM.',
    ERR_LOAN_TAGGED    : 'not tagged',
    ERR_LMS_APP        : 'LMS Application',
    TITLE_LOAN_ERROR   : 'Loan Not Tagged',
    TITLE_NO_OFFERS    : 'No Offers Found'
};

// ── CSS class names ──────────────────────────────────────────────────────────
const CARD_DEFAULT  = 'offer-card';
const CARD_SELECTED = 'offer-card offer-card--selected';
const DASH          = '\u2014';

// ── Misc ─────────────────────────────────────────────────────────────────────
const PITCHED_WINDOW_DAYS = 30;
const CARDS_PER_PAGE      = 1;   // Section 1 pagination (testing: 1 per page)

export default class CRM_CrossSellOffers extends NavigationMixin(LightningElement) {
    logoUrl = myImage;
    @api recordId;
    @api objectApiName;

    @track offers    = [];
    @track isLoading = false;
    @track error     = null;

    // selection / detail
    @track selectedOfferId = null;
    @track selectedTenure  = null;

    // Section 1 pagination
    @track currentPage = 1;

    // modal state
    @track showModal    = false;
    @track modalOffer   = null;
    @track modalStatus  = STATUS_NOT_PITCHED;
    @track modalRemarks = '';
    @track isSaving     = false;
    @track modalError   = null;

    loanOpportunityId = null;
    applicationId     = null;
    customerId        = null;
    emailOfferId = null;//added by pavan crosssell
    isEmailFlow = false;
    isEmailSuccess = false;

    // -- Wire: Case context --
    @wire(CRM_getCaseContext, { recordId: '$recordId', objectApiName: '$objectApiName' })
    wiredContext({ data, error }) {
        if (this.isEmailFlow) {
            return;
        }
        if (data) {
            if (!data.hasLoan) {
                this.error = data.errorMessage;
            } else {
                this.applicationId     = data.applicationId;
                this.loanOpportunityId = data.loanOpportunityId;
                this.customerId        = data.customerId;
                this.loadOffers();
            }
        } else if (error) {
            console.error('### CXS DEBUG | wire error =', JSON.stringify(error));
            this.error = this.extractError(error);
        }
    }


    async loadOffers() {
        this.isLoading = true;
        this.error     = null;
        this.offers    = [];
        this.selectedOfferId = null;
        this.currentPage     = 1;

        try {
            await this.fetchAndUpsert();
        } catch (calloutErr) {

            try {
                const existing = await CRM_getExistingOffers({ loanOpportunityId: this.loanOpportunityId });
                this.offers = (existing || []).map(rec => this.mapSFRecord(rec));
            } catch (sfErr) {
                this.offers = [];
            }

            if (this.offers.length === 0) {
                this.error = this.extractError(calloutErr);
            }
        }


        if (!this.error && this.pitchableOffers.length === 0 && this.pitchedOffers.length === 0) {
            this.error = LABELS.NO_ACTIVE_OFFERS;
        }

        this.isLoading = false;
    }

    async fetchAndUpsert() {
        // a. Auth token
        const token = await CRM_getAuthToken();

        // b. Fetch offers JSON from ELM for this application
        const rawJson = await CRM_getCrossSellOffers({
            applicationId: this.applicationId,
            bearerToken  : token
        });

        // c. Upsert into Salesforce (by offerId) and get back stored records
        const sfRecords = await CRM_upsertAndGetOffers({
            rawJson          : rawJson,
            loanOpportunityId: this.loanOpportunityId,
            caseId           : this.recordId,
            customerId       : this.customerId
        });

        this.offers = (sfRecords || []).map(rec => this.mapSFRecord(rec));
    }

    // -- Map SF record -> display object --
    mapSFRecord(record) {
        const fmt = value => (value != null && !isNaN(value))
            ? Number(value).toLocaleString('en-IN', { maximumFractionDigits: 0 })
            : DASH;
        const txt = value => (value != null && value !== '') ? value : DASH;

        const status    = record.CRM_Cross_Sell_Status__c || STATUS_NOT_PITCHED;
        const isPitched = status !== STATUS_NOT_PITCHED;

        const subOffers = [];
        const addTenure = (months, value) => {
            if (value != null) subOffers.push({ tenure: months, amount: fmt(value) });
        };
        addTenure(12, record.CRM_Tenure_12_Months__c);
        addTenure(24, record.CRM_Tenure_24_Months__c);
        addTenure(30, record.CRM_Tenure_30_Months__c);
        addTenure(36, record.CRM_Tenure_36_Months__c);
        addTenure(48, record.CRM_Tenure_48_Months__c);

        const isSelected = record.Id === this.selectedOfferId;

        return {
            id           : record.Id,
            sfId         : record.Id,
            offerId      : record.CRM_Cross_SellOffer_Id__c,
            productName  : txt(record.CRM_Cross_Sell_Product_Name__c),
            agency       : txt(record.CRM_Agency__c),
            customerName : txt(record.CRM_Customer_Name__c),
            minAmtFmt    : fmt(record.CRM_Minimum_Loan_Amount__c),
            maxAmtFmt    : fmt(record.CRM_Eligible_Amount__c),
            agencyName   : txt(record.CRM_Agency__c),
            offerEndDate : txt(record.CRM_Expiry_Date__c),
            disposition  : txt(record.CRM_Disposition__c),
            cityName     : txt(record.CRM_City_of_Purchase__c),
            stateName    : txt(record.CRM_Location__c),
            agreementNo  : txt(record.CRM_Agreement_ID__c),
            eligAmtFmt   : fmt(record.CRM_Eligible_Amount__c),
            maturityDate : txt(record.CRM_LPL_MaturityDate__c),
            businessDate : txt(record.CRM_Extraction_Date__c),
            amt12mFmt : fmt(record.CRM_Tenure_12_Months__c),
            amt24mFmt : fmt(record.CRM_Tenure_24_Months__c),
            amt30mFmt : fmt(record.CRM_Tenure_30_Months__c),
            amt36mFmt : fmt(record.CRM_Tenure_36_Months__c),
            amt48mFmt : fmt(record.CRM_Tenure_48_Months__c),
            subOffers,
            subOffersExist : subOffers.length > 0,
            status,
            isPitched,
            pitchedDate : record.CRM_Pitching_Time__c || record.LastModifiedDate || null,
            remarks    : record.CRM_Remarks__c || '',
            isSelected,
            cardClass  : isSelected ? CARD_SELECTED : CARD_DEFAULT
        };
    }

    // -- Section getters --
    get pitchableOffers() { return this.offers.filter(offer => !offer.isPitched); }

    get pitchedOffers() {
        // Only show pitched offers from the last 30 days (today - 30)
        const cutoff = new Date();
        cutoff.setDate(cutoff.getDate() - PITCHED_WINDOW_DAYS);
        return this.offers.filter(offer => {
            if (!offer.isPitched) return false;
            if (!offer.pitchedDate) return false;
            return new Date(offer.pitchedDate) >= cutoff;
        });
    }

    get hasPitchable() { return this.pitchableOffers.length > 0; }
    get hasPitched()   { return this.pitchedOffers.length > 0; }

    get pitchableCountLabel() {
        const count = this.pitchableOffers.length;
        return count + ' Offer' + (count !== 1 ? 's' : '') + ' to Pitch';
    }

    // -- Section 1 pagination --
    get totalPages() {
        return Math.max(1, Math.ceil(this.pitchableOffers.length / CARDS_PER_PAGE));
    }

    // Offers shown on the current page only
    get pagedOffers() {
        const start = (this.currentPage - 1) * CARDS_PER_PAGE;
        return this.pitchableOffers.slice(start, start + CARDS_PER_PAGE);
    }

    // Pagination bar shows only when there is more than one page
    get showPagination() {
        return this.pitchableOffers.length > CARDS_PER_PAGE;
    }

    get pageLabel() {
        return this.currentPage + ' of ' + this.totalPages;
    }

    get isFirstPage() { return this.currentPage <= 1; }
    get isLastPage()  { return this.currentPage >= this.totalPages; }

    handlePrevPage() {
        if (this.currentPage > 1) this.currentPage -= 1;
    }
    handleNextPage() {
        if (this.currentPage < this.totalPages) this.currentPage += 1;
    }

    // -- Card click: route to the Cross Sell record (full data on the record) --
    handleOfferSelect(event) {
        const recId = event.currentTarget.dataset.sfid;
        if (!recId) return;
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId: recId,
                objectApiName: 'CRM_Cross_Sell__c',
                actionName: 'view'
            }
        });
    }

    // -- Pitch button --
    //Started by pavan LCPS-1093
     @wire(CurrentPageReference)
        getPageReference(pageRef) {
            if (!pageRef) {
                return;
            }

            const offerId =
                pageRef.state?.offerId ||
                pageRef.state?.c__offerId;

            if (!offerId || offerId === this.emailOfferId) {
                return;
            }
            this.isEmailFlow = true;
            this.emailOfferId = offerId;
            this.loadOfferFromEmail();
        }
        async loadOfferFromEmail() {
            this.isLoading = true;
            this.error = null;
            this.isEmailSuccess = false;
            this.offers = [];

            try {
                const record = await CRM_getOfferById({
                    crossSellId: this.emailOfferId
                });

                if (!record) {
                    this.error = LABELS.NO_ACTIVE_OFFERS;
                    return;
                }

                // Required for your existing handleSave()
                this.loanOpportunityId = record.CRM_Loan_Opportunity__c;
                this.applicationId     = record.CRM_App_ID__c;
                this.customerId        = record.CRM_Customer__c;

                this.offers = [
                    this.mapSFRecord(record)
                ];

                await this.submitInterestedFromEmail(record);

            } catch (err) {
                console.error('Email offer loading error:', err);
                this.error = this.extractError(err);
                 this.isEmailSuccess = false;

            } finally {
                this.isLoading = false;
            }
        }
        async submitInterestedFromEmail(record) {

            try {
                const newCaseId = await CRM_updatePitchingStatus({
                    crossSellId       : record.Id,
                    status            : STATUS_INTERESTED,
                    remarks           : '',
                    loanOpportunityId : record.CRM_Loan_Opportunity__c,
                    isEmailInterest   : true,
                    suppliedEmail: record.CRM_Loan_Opportunity__r?.Account?.PersonEmail
                });

                 console.log(
                    'Supplied Email --> ' +
                    record.CRM_Loan_Opportunity__r?.Account?.PersonEmail
                );

                this.error = null;
                this.showModal = false;
                this.isEmailSuccess = true;

            } catch (err) {
                 const errorMessage = this.extractError(err);
                if (
                    errorMessage &&
                    errorMessage.includes('Pitched and Interested')
                ) {
                    this.error = null;
                    this.showModal = false;
                    this.isEmailSuccess = true;
                    return;
                }

                // Actual unexpected error
                this.error = errorMessage;
                this.isEmailSuccess = false;
            }
        }
    handleEditClick(event) {
        event.stopPropagation();
        const sfId  = event.currentTarget.dataset.sfid;
         this.openPitchModal(sfId);
        }

        openPitchModal(sfId) {
            const offer = this.offers.find(item => item.sfId === sfId) || null;

            if (!offer) {
                return;
            }

            this.modalOffer = offer;
            this.modalStatus = STATUS_NOT_PITCHED;
            this.modalRemarks = '';
            this.modalError = null;
            this.showModal = true;
        }
        //Ended by pavan LCPS-1093

    handleModalClose() {
        this.showModal  = false;
        this.modalOffer = null;
        this.modalError = null;
    }

    handleStatusChange(event) {
        this.modalStatus = event.detail.value;
        if (this.modalStatus === STATUS_INTERESTED) this.modalRemarks = '';
    }

    handleRemarksChange(event) {
        this.modalRemarks = event.target.value;
    }

    handleTenureChange(event) {
        this.selectedTenure = event.detail.value;
    }

    async handleSave() {
        this.modalError = null;
        if (!this.modalStatus || this.modalStatus === STATUS_NOT_PITCHED) {
            this.modalError = LABELS.SELECT_STATUS;
            return;
        }
        if (this.modalStatus === STATUS_NOT_INTERESTED && !this.modalRemarks.trim()) {
            this.modalError = LABELS.REMARKS_MANDATORY;
            return;
        }
        this.isSaving = true;
        try {
            const newCaseId = await CRM_updatePitchingStatus({
                crossSellId      : this.modalOffer.sfId,
                status           : this.modalStatus,
                remarks          : this.modalRemarks,
                loanOpportunityId: this.loanOpportunityId,
                isEmailInterest   : false,
                suppliedEmail: null
            });

            const updated = await CRM_getExistingOffers({ loanOpportunityId: this.loanOpportunityId });
            this.offers   = (updated || []).map(rec => this.mapSFRecord(rec));
            this.selectedOfferId = null;
            this.showModal = false;
            if (this.currentPage > this.totalPages) this.currentPage = this.totalPages;

            if (this.modalStatus === STATUS_INTERESTED) {
                // Interested -> Case created, navigate to it
                this.dispatchEvent(new ShowToastEvent({
                    title  : LABELS.TOAST_SUCCESS,
                    message: LABELS.TOAST_INTERESTED,
                    variant: 'success'
                }));
                if (newCaseId) {
                    this[NavigationMixin.Navigate]({
                        type: 'standard__recordPage',
                        attributes: {
                            recordId: newCaseId,
                            objectApiName: 'Case',
                            actionName: 'view'
                        }
                    });
                }
            } else {
                // Not Interested -> simple success toast
                this.dispatchEvent(new ShowToastEvent({
                    title  : LABELS.TOAST_SUCCESS,
                    message: LABELS.TOAST_NOT_INT,
                    variant: 'success'
                }));
            }
        } catch (err) {
            this.modalError = this.extractError(err);
        } finally {
            this.isSaving = false;
        }
    }

    // -- Navigate to pitched record (view) --
    handleRowNavigate(event) {
        const recId = event.currentTarget.dataset.id;
        if (!recId) return;
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId: recId,
                objectApiName: 'CRM_Cross_Sell__c',
                actionName: 'view'
            }
        });
    }

    handleRefresh() {
        this.loadOffers();
    }

    // -- Getters --
    get hasError() { return !!this.error; }

    get selectedOffer() {
        return this.pitchableOffers.find(offer => offer.id === this.selectedOfferId) || null;
    }
    get tenureOptions() {
        const offer = this.selectedOffer;
        if (!offer || !offer.subOffers) return [];
        return offer.subOffers.map(sub => ({ label: sub.tenure + ' Months', value: String(sub.tenure) }));
    }
    get selectedSubOffer() {
        const offer = this.selectedOffer;
        if (!offer || !this.selectedTenure) return null;
        return offer.subOffers.find(sub => String(sub.tenure) === String(this.selectedTenure)) || null;
    }

    get isLoanError() {
        return this.error && (this.error.includes(LABELS.ERR_LOAN_TAGGED) || this.error.includes(LABELS.ERR_LMS_APP));
    }
    get errorTitle()    { return this.isLoanError ? LABELS.TITLE_LOAN_ERROR : LABELS.TITLE_NO_OFFERS; }
    get errorIcon()     { return this.isLoanError ? 'utility:warning' : 'utility:info_alt'; }
    get errorBoxClass() { return this.isLoanError ? 'crm-error crm-error--warn' : 'crm-error crm-error--info'; }

    get statusOptions() {
        return [
            { label: STATUS_INTERESTED,     value: STATUS_INTERESTED },
            { label: STATUS_NOT_INTERESTED, value: STATUS_NOT_INTERESTED }
        ];
    }
    get showRemarksInput() {
        return this.modalStatus === STATUS_NOT_INTERESTED;
    }

    // -- Util --
    extractError(err) {
        let msg = '';
        if (typeof err === 'string') msg = err;
        else if (err && err.body && err.body.message) msg = err.body.message;
        else if (err && err.message) msg = err.message;
        else msg = LABELS.UNEXPECTED_ERROR;

        // If the API returned an HTML page (e.g. 503/gateway error), don't dump
        // raw HTML to the user — show a clean, friendly message instead.
        const lower = msg.toLowerCase();
        if (lower.includes('<html') || lower.includes('503') || lower.includes('service temporarily unavailable')) {
            return LABELS.SERVICE_UNAVAILABLE;
        }

        try {
            const start = msg.indexOf('{');
            if (start !== -1) {
                const parsed = JSON.parse(msg.substring(start));
                if (parsed.detail)  return parsed.detail;
                if (parsed.message) return parsed.message;
            }
        } catch (e) { /* not JSON */ }
        return msg.replace(/^[^:]+\[\d+\]:\s*/, '').trim() || msg;
    }
}
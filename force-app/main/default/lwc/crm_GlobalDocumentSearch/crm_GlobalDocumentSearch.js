import { LightningElement, track, api } from 'lwc';
import searchDocuments from '@salesforce/apex/CRM_GlobalDocSearchController.searchDocuments';
import getUrl from '@salesforce/apex/CRM_GlobalDocSearchController.getSignedURL';

export default class CrmGlobalDocumentSearch extends LightningElement {
    @api recordId;
    @track caseNumber = '';
    @track searchResult;
    @track errorMessage;
    @track isLoading = false;
    @track hasSearched = false;

    // Computed properties
    get hasCaseDocuments() {
        return this.searchResult && this.searchResult.caseDocuments && this.searchResult.caseDocuments.length > 0;
    }

    get hasTaskDocuments() {
        return this.searchResult && this.searchResult.taskDocuments && this.searchResult.taskDocuments.length > 0;
    }

    get hasEmailDocuments() {
        return this.searchResult && this.searchResult.emailDocuments && this.searchResult.emailDocuments.length > 0;
    }

    get hasAnyDocuments() {
        return this.hasCaseDocuments || this.hasTaskDocuments || this.hasEmailDocuments;
    }

    get noDocumentsFound() {
        return this.hasSearched && !this.hasAnyDocuments && !this.errorMessage;
    }

    get isSearchDisabled() {
        return !this.caseNumber || this.caseNumber.trim() === '' || this.isLoading;
    }

    get caseId() {
        return this.searchResult ? this.searchResult.caseId : null;
    }

    handleCaseNumberChange(event) {
        this.caseNumber = event.target.value;
    }

    handleKeyPress(event) {
        if (event.key === 'Enter' && !this.isSearchDisabled) {
            this.handleSearch();
        }
    }

    handleSearch() {
        if (this.isSearchDisabled) return;

        this.isLoading = true;
        this.hasSearched = true;
        this.errorMessage = null;
        this.searchResult = null;

        searchDocuments({ searchInput: this.caseNumber.trim() })
            .then((result) => {
                if (result.errorMessage) {
                    this.errorMessage = result.errorMessage;
                } else {
                    this.searchResult = result;
                }
                this.isLoading = false;
            })
            .catch((error) => {
                this.errorMessage = error.body ? error.body.message : 'An error occurred while searching documents.';
                this.isLoading = false;
            });
    }

    handleDocumentClick(event) {
        const fileKey = event.target.label;
        const sourceId = event.target.dataset.sourceid;
        const checkResult = event.target.dataset.checkresult === 'true';

        // Use case ID for signed URL generation
        const recordIdForUrl = this.caseId || sourceId;

        getUrl({ fileKey: fileKey, expires: 86400, method: 'GET', recordId: recordIdForUrl, checkResult: checkResult })
            .then((result) => {
                if (result) {
                    window.open(result, '_blank');
                }
            })
            .catch((error) => {
                console.error('Error getting signed URL:', error);
            });
    }

    handleClear() {
        this.caseNumber = '';
        this.searchResult = null;
        this.errorMessage = null;
        this.hasSearched = false;
    }
}
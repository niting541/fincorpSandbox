import { LightningElement, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getDepartmentalTasks  from '@salesforce/apex/CRM_PaytmTaskController.getDepartmentalTasks';
import updateDepartmentalTask from '@salesforce/apex/CRM_PaytmTaskController.updateDepartmentalTask';
import uploadFilesToRecord    from '@salesforce/apex/CRM_PaytmTaskController.uploadFilesToRecord';
import getAttachedFiles       from '@salesforce/apex/CRM_PaytmTaskController.getAttachedFiles';

const PAGE_SIZE = 20;

// File extension → SLDS icon mapping
const EXT_ICON_MAP = {
    pdf  : 'doctype:pdf',
    doc  : 'doctype:word',
    docx : 'doctype:word',
    xls  : 'doctype:excel',
    xlsx : 'doctype:excel',
    png  : 'doctype:image',
    jpg  : 'doctype:image',
    jpeg : 'doctype:image',
    txt  : 'doctype:txt',
    msg  : 'doctype:email',
    ppt  : 'doctype:ppt',
    pptx : 'doctype:ppt',
    zip  : 'doctype:zip',
};

function getIconName(ext) {
    return EXT_ICON_MAP[ext] || 'doctype:unknown';
}

function formatSize(bytes) {
    if (!bytes)          return '—';
    if (bytes < 1024)    return bytes + ' B';
    if (bytes < 1048576) return (bytes / 1024).toFixed(1) + ' KB';
    return (bytes / 1048576).toFixed(1) + ' MB';
}

export default class CrmPaytmTaskLists extends LightningElement {

    // ─── List State ───────────────────────────────────────────────────────────
    @track tasks        = [];
    @track isLoading    = true;
    @track hasError     = false;
    @track errorMessage = '';

    // ─── Pagination ───────────────────────────────────────────────────────────
    @track pageNumber   = 1;
    @track totalRecords = 0;
    @track totalPages   = 0;

    // ─── Filter State ─────────────────────────────────────────────────────────
    @track filterLoanAccountNo = '';
    @track filterApplicationId = '';
    _filterTimer;

    // ─── Modal State ──────────────────────────────────────────────────────────
    @track showModal       = false;
    @track selectedTask    = {};
    @track editDescription = '';
    @track isSaving        = false;

    // ─── Attached Files ───────────────────────────────────────────────────────
    @track attachedFiles   = [];
    @track isLoadingFiles  = false;

    // ─── File Staging ─────────────────────────────────────────────────────────
    @track stagedFiles = [];
    @track isDragOver  = false;

    // ─── Lifecycle ────────────────────────────────────────────────────────────
    connectedCallback() {
        this._navStyle = document.createElement('style');
        this._navStyle.id = 'paytm-hide-nav';
        this._navStyle.innerHTML = `
            .slds-global-header { display: none !important; }
            .forceSearchAssistant { display: none !important; }
        `;
        document.head.appendChild(this._navStyle);
        this._loadTasks();
    }

    disconnectedCallback() {
        const el = document.getElementById('paytm-hide-nav');
        if (el) el.remove();
    }

    // ─── Load Tasks ───────────────────────────────────────────────────────────
    _loadTasks() {
        this.isLoading = true;
        this.hasError  = false;

        getDepartmentalTasks({
            filterLoanAccountNo: this.filterLoanAccountNo,
            filterApplicationId: this.filterApplicationId,
            pageNumber:          this.pageNumber
        })
        .then(result => {
            this.tasks = result.tasks.map(task => ({
                Id:                           task.Id,
                Name:                         task.Name,
                loanAccountNo:                task.loanAccountNo                || '—',
                applicationId:                task.applicationId                || '—',
                CRM_Description__c:           task.CRM_Description__c           || '',
                CRM_Customer_Issue__c:        task.CRM_Customer_Issue__c        || '',
                CRM_Customer_Expectations__c: task.CRM_Customer_Expectations__c || '',
                accountName:                  task.accountName                  || '—',
                subQueryDescription:          task.subQueryDescription          || '—'
            }));
            this.totalRecords = result.totalRecords;
            this.totalPages   = result.totalPages;
        })
        .catch(error => {
            this.hasError     = true;
            this.errorMessage = error.body ? error.body.message : 'Unknown error occurred.';
        })
        .finally(() => {
            this.isLoading = false;
        });
    }

    // ─── Load Attached Files ──────────────────────────────────────────────────
    _loadAttachedFiles(recordId) {
        this.isLoadingFiles = true;
        this.attachedFiles  = [];

        getAttachedFiles({ recordId })
        .then(result => {
            this.attachedFiles = result.map(f => ({
                documentId  : f.documentId,
                title       : f.title,
                extension   : f.extension || 'bin',
                sizeLabel   : formatSize(f.size),
                iconName    : getIconName(f.extension || ''),
                downloadUrl : `/sfc/servlet.shepherd/document/download/${f.documentId}`
            }));
        })
        .catch(error => {
            this.showToast('Error', error.body ? error.body.message : 'Could not load files.', 'error');
        })
        .finally(() => {
            this.isLoadingFiles = false;
        });
    }

    // ─── Computed ─────────────────────────────────────────────────────────────
    get hasTasks()              { return !this.isLoading && !this.hasError && this.tasks.length > 0; }
    get isEmpty()                { return !this.isLoading && !this.hasError && this.tasks.length === 0; }
    get hasStagedFiles()         { return this.stagedFiles.length > 0; }
    get hasAttachedFiles()       { return this.attachedFiles.length > 0; }
    get dropZoneClass()          { return this.isDragOver ? 'drop-zone drag-over' : 'drop-zone'; }
    get hasExistingDescription() { return !!(this.selectedTask && this.selectedTask.CRM_Description__c); }

    // Pagination
    get isPrevDisabled() { return this.pageNumber <= 1; }
    get isNextDisabled() { return this.pageNumber >= this.totalPages; }
    get pageInfo()       { return `Page ${this.pageNumber} of ${this.totalPages} (${this.totalRecords} records)`; }
    get showPagination() { return this.totalPages > 1; }
    get startRecord()    { return ((this.pageNumber - 1) * PAGE_SIZE) + 1; }
    get endRecord()      { return Math.min(this.pageNumber * PAGE_SIZE, this.totalRecords); }

    // ─── Filter Handlers (debounced) ──────────────────────────────────────────
    handleFilterLoanAccountNo(e) {
        this.filterLoanAccountNo = e.detail.value;
        this._debounceFilter();
    }
    handleFilterApplicationId(e) {
        this.filterApplicationId = e.detail.value;
        this._debounceFilter();
    }
    _debounceFilter() {
        clearTimeout(this._filterTimer);
        this._filterTimer = setTimeout(() => {
            this.pageNumber = 1;
            this._loadTasks();
        }, 400);
    }
    handleClearFilters() {
        this.filterLoanAccountNo = '';
        this.filterApplicationId = '';
        this.pageNumber          = 1;
        this._loadTasks();
    }

    // ─── Pagination Handlers ──────────────────────────────────────────────────
    handlePrevPage() {
        if (this.pageNumber > 1) { this.pageNumber--; this._loadTasks(); }
    }
    handleNextPage() {
        if (this.pageNumber < this.totalPages) { this.pageNumber++; this._loadTasks(); }
    }

    // ─── Refresh ──────────────────────────────────────────────────────────────
    handleRefresh() {
        this.pageNumber = 1;
        this._loadTasks();
    }

    // ─── Modal Handlers ───────────────────────────────────────────────────────
    handleRowClick(e)  { this._openModal(e.currentTarget.dataset.id); }
    handleEditClick(e) { this._openModal(e.currentTarget.dataset.id); }

    _openModal(taskId) {
        const found = this.tasks.find(t => t.Id === taskId);
        if (found) {
            this.selectedTask    = { ...found };
            this.editDescription = '';
            this.stagedFiles     = [];
            this.showModal       = true;
            this._loadAttachedFiles(taskId);
        }
    }
    handleCloseModal() {
        this.showModal       = false;
        this.selectedTask    = {};
        this.editDescription = '';
        this.stagedFiles     = [];
        this.attachedFiles   = [];
    }
    handleBackdropClick() { this.handleCloseModal(); }
    stopPropagation(e)    { e.stopPropagation(); }
    handleDescriptionChange(e) { this.editDescription = e.detail.value; }

    // ─── Drop Zone ────────────────────────────────────────────────────────────
    handleDragOver(e)  { e.preventDefault(); this.isDragOver = true; }
    handleDragLeave()  { this.isDragOver = false; }
    handleDrop(e) {
        e.preventDefault();
        this.isDragOver = false;
        this._stageFiles(Array.from(e.dataTransfer.files));
    }
    handleDropZoneClick() {
        const input = this.template.querySelector('[data-id="fileInput"]');
        if (input) input.click();
    }
    handleFileInputChange(e) {
        this._stageFiles(Array.from(e.target.files));
        e.target.value = '';
    }
    handleRemoveFile(e) {
        const name = e.currentTarget.dataset.name;
        this.stagedFiles = this.stagedFiles.filter(f => f.name !== name);
    }

    // ─── File Staging ─────────────────────────────────────────────────────────
    _stageFiles(files) {
        files.forEach(file => {
            if (this.stagedFiles.find(f => f.name === file.name)) return;
            const reader = new FileReader();
            reader.onload = (ev) => {
                const base64Data = ev.target.result.split(',')[1];
                this.stagedFiles = [
                    ...this.stagedFiles,
                    {
                        name:        file.name,
                        sizeLabel:   formatSize(file.size),
                        base64:      base64Data,
                        contentType: file.type || 'application/octet-stream'
                    }
                ];
            };
            reader.readAsDataURL(file);
        });
    }

    // ─── Save ─────────────────────────────────────────────────────────────────
    async handleSave() {
        const remarksField = this.template.querySelector('[data-id="remarksField"]');
        if (remarksField && !remarksField.reportValidity()) {
            this.showToast('Error', 'Remarks cannot be blank.', 'error');
            return;
        }

        this.isSaving = true;
        try {
            await updateDepartmentalTask({
                recordId:    this.selectedTask.Id,
                description: this.editDescription
            });
            if (this.stagedFiles.length > 0) {
                await uploadFilesToRecord({
                    recordId: this.selectedTask.Id,
                    files:    JSON.stringify(this.stagedFiles.map(f => ({
                        fileName:    f.name,
                        base64Data:  f.base64,
                        contentType: f.contentType
                    })))
                });
            }
            this.showToast(
                'Success',
                `Task updated${this.stagedFiles.length > 0 ? ` and ${this.stagedFiles.length} file(s) attached` : ''} successfully!`,
                'success'
            );
            this.handleCloseModal();
            this._loadTasks();
        } catch (error) {
            this.showToast('Error', error.body ? error.body.message : 'Save failed.', 'error');
        } finally {
            this.isSaving = false;
        }
    }

    // ─── Utility ──────────────────────────────────────────────────────────────
    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }
}
import { LightningElement, track, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { refreshApex } from '@salesforce/apex';

import getDepartmentalTasks from '@salesforce/apex/CRM_PaytmTaskController.getDepartmentalTasks';
import updateDepartmentalTask from '@salesforce/apex/CRM_PaytmTaskController.updateDepartmentalTask';
import uploadFilesToRecord   from '@salesforce/apex/CRM_PaytmTaskController.uploadFilesToRecord';

export default class PaytmTaskList extends LightningElement {

    // ─── List State ───────────────────────────────────────────────────────────
    @track tasks       = [];
    @track isLoading   = true;
    @track hasError    = false;
    @track errorMessage = '';

    // ─── Filter State ─────────────────────────────────────────────────────────
    @track filterLoanAccountNo = '';
    @track filterApplicationId = '';

    // ─── Modal State ──────────────────────────────────────────────────────────
    @track showModal       = false;
    @track selectedTask    = {};
    @track editRemarks     = '';
    @track editDescription = '';
    @track isSaving        = false;

    // ─── File Staging ─────────────────────────────────────────────────────────
    // Each entry: { name, sizeLabel, base64, contentType }
    @track stagedFiles = [];
    @track isDragOver  = false;

    _wiredResult;

    // ─── Wire ─────────────────────────────────────────────────────────────────
    @wire(getDepartmentalTasks)
    wiredTasks(result) {
        this._wiredResult = result;
        const { data, error } = result;
        if (data) {
            this.tasks = data.map(task => ({
                Id: task.Id,
                Name: task.Name,
                loanAccountNo: task.CRM_Loan_Opportunity__r
                    ? task.CRM_Loan_Opportunity__r.CRM_LAN_Loan_Account_No__c || '—'
                    : '—',
                applicationId: task.CRM_Loan_Opportunity__r
                    ? task.CRM_Loan_Opportunity__r.CRM_LMS_ApplicationId__c || '—'
                    : '—',
                CRM_Executive_Remarks__c: task.CRM_Executive_Remarks__c || '',
                CRM_Description__c:       task.CRM_Description__c       || ''
            }));
            this.hasError = false;
        } else if (error) {
            this.hasError    = true;
            this.errorMessage = error.body ? error.body.message : 'Unknown error occurred.';
        }
        this.isLoading = false;
    }

    // ─── Computed ─────────────────────────────────────────────────────────────
    get filteredTasks() {
        let result = this.tasks;
        const lan   = this.filterLoanAccountNo.trim().toLowerCase();
        const appId = this.filterApplicationId.trim().toLowerCase();
        if (lan)   result = result.filter(t => t.loanAccountNo !== '—' && t.loanAccountNo.toLowerCase().includes(lan));
        if (appId) result = result.filter(t => t.applicationId !== '—' && t.applicationId.toLowerCase().includes(appId));
        return result;
    }
    get hasTasks()        { return !this.isLoading && !this.hasError && this.tasks.length > 0; }
    get hasFilteredTasks(){ return this.hasTasks && this.filteredTasks.length > 0; }
    get isEmpty()         { return !this.isLoading && !this.hasError && this.tasks.length === 0; }
    get isFilterEmpty()   { return !this.isLoading && !this.hasError && this.tasks.length > 0 && this.filteredTasks.length === 0; }
    get hasStagedFiles()  { return this.stagedFiles.length > 0; }
    get dropZoneClass()   { return this.isDragOver ? 'drop-zone drag-over' : 'drop-zone'; }

    // ─── Filter Handlers ──────────────────────────────────────────────────────
    handleFilterLoanAccountNo(e) { this.filterLoanAccountNo = e.detail.value; }
    handleFilterApplicationId(e) { this.filterApplicationId = e.detail.value; }
    handleClearFilters()          { this.filterLoanAccountNo = ''; this.filterApplicationId = ''; }

    // ─── Modal Handlers ───────────────────────────────────────────────────────
    handleRowClick(e)  { this._openModal(e.currentTarget.dataset.id); }
    handleEditClick(e) { this._openModal(e.currentTarget.dataset.id); }

    _openModal(taskId) {
        const found = this.tasks.find(t => t.Id === taskId);
        if (found) {
            this.selectedTask    = { ...found };
            this.editRemarks     = found.CRM_Executive_Remarks__c;
            this.editDescription = found.CRM_Description__c;
            this.stagedFiles     = [];
            this.showModal       = true;
        }
    }

    handleCloseModal() {
        this.showModal       = false;
        this.selectedTask    = {};
        this.editRemarks     = '';
        this.editDescription = '';
        this.stagedFiles     = [];
    }

    handleBackdropClick() { this.handleCloseModal(); }
    stopPropagation(e)    { e.stopPropagation(); }
    handleRemarksChange(e)     { this.editRemarks     = e.detail.value; }
    handleDescriptionChange(e) { this.editDescription = e.detail.value; }

    // ─── Drop Zone Handlers ───────────────────────────────────────────────────
    handleDragOver(e) {
        e.preventDefault();
        this.isDragOver = true;
    }

    handleDragLeave() {
        this.isDragOver = false;
    }

    handleDrop(e) {
        e.preventDefault();
        this.isDragOver = false;
        const files = Array.from(e.dataTransfer.files);
        this._stageFiles(files);
    }

    handleDropZoneClick() {
        // Programmatically trigger hidden file input
        const input = this.template.querySelector('[data-id="fileInput"]');
        if (input) input.click();
    }

    handleFileInputChange(e) {
        const files = Array.from(e.target.files);
        this._stageFiles(files);
        // Reset input so same file can be re-added if removed
        e.target.value = '';
    }

    handleRemoveFile(e) {
        const name = e.currentTarget.dataset.name;
        this.stagedFiles = this.stagedFiles.filter(f => f.name !== name);
    }

    // ─── File Reading ─────────────────────────────────────────────────────────
    _stageFiles(files) {
        const allowed = [
            'application/pdf',
            'image/png', 'image/jpeg',
            'application/msword',
            'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
            'application/vnd.ms-excel',
            'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
            'text/plain', 'text/csv'
        ];

        files.forEach(file => {
            // Skip duplicates
            if (this.stagedFiles.find(f => f.name === file.name)) return;

            const reader = new FileReader();
            reader.onload = (ev) => {
                // ev.target.result = "data:<type>;base64,<data>"
                const base64Full  = ev.target.result;
                const base64Data  = base64Full.split(',')[1];
                this.stagedFiles  = [
                    ...this.stagedFiles,
                    {
                        name:        file.name,
                        sizeLabel:   this._formatSize(file.size),
                        base64:      base64Data,
                        contentType: file.type || 'application/octet-stream'
                    }
                ];
            };
            reader.readAsDataURL(file);
        });
    }

    _formatSize(bytes) {
        if (bytes < 1024)          return bytes + ' B';
        if (bytes < 1024 * 1024)   return (bytes / 1024).toFixed(1) + ' KB';
        return (bytes / (1024 * 1024)).toFixed(1) + ' MB';
    }

    // ─── Save ─────────────────────────────────────────────────────────────────
    async handleSave() {
        this.isSaving = true;
        try {
            // 1. Update fields
            await updateDepartmentalTask({
                recordId:         this.selectedTask.Id,
                executiveRemarks: this.editRemarks,
                description:      this.editDescription
            });

            // 2. Upload staged files via Apex (SYSTEM_MODE — no user permission needed)
            if (this.stagedFiles.length > 0) {
                const filesPayload = this.stagedFiles.map(f => ({
                    fileName:    f.name,
                    base64Data:  f.base64,
                    contentType: f.contentType
                }));
                await uploadFilesToRecord({
                    recordId: this.selectedTask.Id,
                    files:    JSON.stringify(filesPayload)
                });
            }

            this.showToast(
                'Success',
                `Task updated${this.stagedFiles.length > 0 ? ` and ${this.stagedFiles.length} file(s) attached` : ''} successfully!`,
                'success'
            );

            // Update local list
            this.tasks = this.tasks.map(t =>
                t.Id === this.selectedTask.Id
                    ? { ...t, CRM_Executive_Remarks__c: this.editRemarks, CRM_Description__c: this.editDescription }
                    : t
            );

            this.handleCloseModal();
            refreshApex(this._wiredResult);

        } catch (error) {
            const msg = error.body ? error.body.message : 'An error occurred while saving.';
            this.showToast('Error', msg, 'error');
        } finally {
            this.isSaving = false;
        }
    }

    // ─── Refresh ──────────────────────────────────────────────────────────────
    handleRefresh() {
        this.isLoading = true;
        refreshApex(this._wiredResult).finally(() => { this.isLoading = false; });
    }

    // ─── Utility ──────────────────────────────────────────────────────────────
    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }
}
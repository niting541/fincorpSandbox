import { LightningElement, track, wire } from 'lwc';
import getTopSubQueries from '@salesforce/apex/CRM_TopSubQueryController.getTopSubQueries';
import getFilterOptions from '@salesforce/apex/CRM_TopSubQueryController.getFilterOptions';

export default class CRM_Topsubquerybyproduct extends LightningElement {

    filterOrigin = '';
    filterCrmSource = '';
    filterDateStart = '';
    filterDateEnd = '';
    filterQueryDesc = '';
    filterProductName = '';

    // Picklist options
    originOptions = [];
    sourceOptions = [];
    queryDescOptions = [];
    productOptions = [];

    @track tableData = [];
    @track isLoading = false;
    @track errorMessage = '';

    columns = [
        { label: 'Product', fieldName: 'product', type: 'text' },
        { label: 'Top Sub Query', fieldName: 'topSubQuery', type: 'text' },
        { label: 'Case Count', fieldName: 'caseCount', type: 'number' }
    ];

    // Picklist values wire se load karo
    @wire(getFilterOptions)
    wiredOptions({ data, error }) {
        if (data) {
            this.originOptions = this.buildOptions(data.origins);
            this.sourceOptions = this.buildOptions(data.sources);
            this.queryDescOptions = this.buildOptions(data.queryDescs);
            this.productOptions = this.buildOptions(data.products);
        }
    }

    buildOptions(values) {
        const opts = [{ label: '-- All --', value: '' }];
        if (values) {
            values.forEach(v => opts.push({ label: v, value: v }));
        }
        return opts;
    }

    connectedCallback() {
        this.loadData();
    }

    handleOriginChange(event) { this.filterOrigin = event.detail.value; }
    handleCrmSourceChange(event) { this.filterCrmSource = event.detail.value; }
    handleDateStartChange(event) { this.filterDateStart = event.target.value; }
    handleDateEndChange(event) { this.filterDateEnd = event.target.value; }
    handleQueryDescChange(event) { this.filterQueryDesc = event.detail.value; }
    handleProductNameChange(event) { this.filterProductName = event.detail.value; }

    handleApplyFilters() {
        this.loadData();
    }

    handleReset() {
        this.filterOrigin = '';
        this.filterCrmSource = '';
        this.filterDateStart = '';
        this.filterDateEnd = '';
        this.filterQueryDesc = '';
        this.filterProductName = '';
        this.loadData();
    }

    loadData() {
        this.isLoading = true;
        this.errorMessage = '';
        this.tableData = [];

        getTopSubQueries({
            origin: this.filterOrigin || null,
            crmSource: this.filterCrmSource || null,
            createdDateStart: this.filterDateStart || null,
            createdDateEnd: this.filterDateEnd || null,
            crmQueryDescriptions: this.filterQueryDesc || null,
            crmProductName: this.filterProductName || null
        })
        .then(result => {
            this.tableData = result;
            this.isLoading = false;
        })
        .catch(error => {
            this.errorMessage = error.body ? error.body.message : 'Error loading data.';
            this.isLoading = false;
        });
    }

    get hasData() {
        return this.tableData && this.tableData.length > 0;
    }

    get noData() {
        return !this.isLoading && (!this.tableData || this.tableData.length === 0) && !this.errorMessage;
    }
}
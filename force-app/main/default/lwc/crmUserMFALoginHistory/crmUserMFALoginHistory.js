import { LightningElement, track } from 'lwc';
import mfaUserData from '@salesforce/apex/CRM_User_MFA_Login.getUserList';
import { refreshApex } from '@salesforce/apex';
import MFA_Login_Report from '@salesforce/label/c.CRM_MFA_Login_Report';

export default class WrapperTable extends LightningElement {

    @track columns = [
        { label: 'First Name', fieldName: 'firstName'},
        { label: 'Last Name', fieldName: 'lastName'},
        { label: 'Email', fieldName: 'email'},
        {
            label: 'Last Login Date',
            fieldName: 'loginTime',
            type: 'text'   // 👈 formatted to IST manually
        },
        { label: 'Role Name', fieldName: 'roleName'},
        { label: 'Profile Name', fieldName: 'profileName'}
    ];

    @track error;
    @track data = [];
    @track inputDate;
    @track loginDate;
    label = { MFA_Login_Report };

    connectedCallback() {
        mfaUserData({ selectedLoginDate: this.inputDate })
            .then(result => {
                if (result && result.length > 0) {
                    this.data = result.map(row => {
                        return {
                            ...row,
                            loginTime: this.convertToIST(row.loginTime) // 👈 convert to IST
                        };
                    });
                } else {
                    this.data = [];
                }
            })
            .catch(error => {
                console.error(error);
            });
    }

    callMFAData() {
        let input = this.template.querySelector('lightning-input');
        let inputVal = input.value;
        this.loginDate = inputVal;

        mfaUserData({ selectedLoginDate: this.loginDate })
            .then(result => {
                if (result && result.length > 0) {
                    this.data = result.map(row => {
                        return {
                            ...row,
                            loginTime: this.convertToIST(row.loginTime) // 👈 convert to IST
                        };
                    });
                } else {
                    this.data = [];
                }
            })
            .catch(error => {
                console.error(error);
            });
    }

    // ✅ Corrected Utility: UTC -> IST
    convertToIST(utcDate) {
        if (!utcDate) return '';
        let date = new Date(utcDate);
        return date.toLocaleString('en-IN', {
            weekday: "short",
            year: "numeric",
            month: "short",
            day: "2-digit",
            hour: "2-digit",
            minute: "2-digit",
            second: "2-digit",
            hour12: true,
            timeZone: "Asia/Kolkata"   // 👈 Force IST
        });
    }

    // Refresh
    refreshData() {
        return refreshApex(this.data);
    }

    // Export
    exportUserData() {
        let doc = '<table>';
        doc += '<style>';
        doc += 'table, th, td {';
        doc += '    border: 1px solid black;';
        doc += '    border-collapse: collapse;';
        doc += '}';          
        doc += '</style>';
        doc += '<tr>';
        this.columns.forEach(element => {           
            doc += '<th>'+ element.label +'</th>';          
        });
        doc += '</tr>';

        this.data.forEach(record => {
            doc += '<tr>';
            doc += '<td>'+ record.firstName +'</td>'; 
            doc += '<td>'+ record.lastName +'</td>'; 
            doc += '<td>'+ record.email +'</td>'; 
            doc += '<td>'+ record.loginTime +'</td>';  // 👈 Already IST
            doc += '<td>'+ record.roleName +'</td>'; 
            doc += '<td>'+ record.profileName +'</td>';
            doc += '</tr>';
        });

        doc += '</table>';
        var element = 'data:application/vnd.ms-excel,' + encodeURIComponent(doc);
        let downloadElement = document.createElement('a');
        downloadElement.href = element;
        downloadElement.target = '_self';
        downloadElement.download = 'UserData.xls';
        document.body.appendChild(downloadElement);
        downloadElement.click();
    }
}
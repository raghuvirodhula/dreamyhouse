import { LightningElement, api, wire, track } from 'lwc';
import { getRecord, updateRecord } from 'lightning/uiRecordApi';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import DEMO_DATE_FIELD from '@salesforce/schema/Opportunity.demoDate__c';

const FIELDS = [DEMO_DATE_FIELD];

const MS_PER_DAY = 86_400_000;

export default class OpportunityDemoDate extends LightningElement {
    @api recordId;

    @track _editValue = null;
    @track _mode      = 'read'; // 'read' | 'edit'
    @track isSaving   = false;
    @track error      = null;

    // ── Wire ────────────────────────────────────────────────────────────────

    @wire(getRecord, { recordId: '$recordId', fields: FIELDS })
    wiredRecord({ error, data }) {
        if (data) {
            this.error = null;
        } else if (error) {
            this.error = error;
        }
        this._record = data;
    }

    // ── Computed properties ──────────────────────────────────────────────────

    get demoDateValue() {
        return this._record?.fields?.demoDate__c?.value ?? null;
    }

    get hasDemoDate() {
        return Boolean(this.demoDateValue);
    }

    get formattedDemoDate() {
        if (!this.demoDateValue) return '';
        // demoDate__c is a string 'YYYY-MM-DD' from the wire; parse as UTC to avoid timezone shift
        const [y, m, d] = this.demoDateValue.split('-').map(Number);
        return new Date(y, m - 1, d).toLocaleDateString(undefined, {
            year: 'numeric', month: 'long', day: 'numeric'
        });
    }

    get daysFromToday() {
        if (!this.demoDateValue) return null;
        const [y, m, d] = this.demoDateValue.split('-').map(Number);
        const demo  = new Date(y, m - 1, d);
        const today = new Date();
        today.setHours(0, 0, 0, 0);
        return Math.round((demo - today) / MS_PER_DAY);
    }

    get daysLabel() {
        const diff = this.daysFromToday;
        if (diff === null)  return '';
        if (diff === 0)     return 'Today';
        if (diff === 1)     return 'Tomorrow';
        if (diff === -1)    return 'Yesterday';
        if (diff > 1)       return `In ${diff} days`;
        return `${Math.abs(diff)} days ago`;
    }

    get badgeClass() {
        const diff = this.daysFromToday;
        if (diff === null) return '';
        if (diff < 0)      return 'badge-overdue';
        if (diff <= 7)     return 'badge-soon';
        return 'badge-upcoming';
    }

    get isReadMode() {
        return this._mode === 'read' && !this.isSaving;
    }

    get isEditMode() {
        return this._mode === 'edit' && !this.isSaving;
    }

    get errorMessage() {
        if (!this.error) return '';
        if (this.error.body?.message) return this.error.body.message;
        return JSON.stringify(this.error);
    }

    // ── Handlers ─────────────────────────────────────────────────────────────

    handleEditClick() {
        this._editValue = this.demoDateValue ?? '';
        this._mode      = 'edit';
        this.error      = null;
    }

    handleDateChange(event) {
        this._editValue = event.target.value;
    }

    handleCancel() {
        this._mode      = 'read';
        this._editValue = null;
        this.error      = null;
    }

    handleSave() {
        this.isSaving = true;
        this.error    = null;

        const fields = { Id: this.recordId };
        fields[DEMO_DATE_FIELD.fieldApiName] = this._editValue || null;

        updateRecord({ fields })
            .then(() => {
                this._mode    = 'read';
                this.isSaving = false;
                this.dispatchEvent(new ShowToastEvent({
                    title:   'Success',
                    message: 'Demo Date saved.',
                    variant: 'success'
                }));
            })
            .catch(err => {
                this.error    = err;
                this.isSaving = false;
            });
    }
}

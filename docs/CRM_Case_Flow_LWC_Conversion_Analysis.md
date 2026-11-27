# CRM Retail + Corporate Case Flow → Unified LWC  
## Functional Analysis, Merge Understanding, Effort Estimate & Open Questions

**Status:** Analysis only — no code changes proposed yet  
**Source org:** `aparFHSandbox` / `hfclentUAT`  
**Flows reviewed:** `CRM_Retail_Case_Flow`, `CRM_Corporate_Case_Flow` (Active, API v57, System Mode Without Sharing)  
**Existing shared UI already in use:** `c:crm_Case_Flow_Component`  
**Date:** 20 Nov 2026  

---

## 1. My understanding (as requested)

You want **one LWC** that:

1. Looks and behaves like the current **screen flows** (multi-step wizard: Previous / Next / Submit, conditional screens).
2. Is driven primarily by **Call Log Id** (`tdc_360CTI__Call_Log__c`):
   - Embedded on Call Log record page, **or**
   - Launched from a thin screen flow that only passes Call Log Id.
3. **Only input Id = Call Log Id.** Account / Customer / Opportunity are **fetched from the Call Log** when present; otherwise the agent can search/pick/create.
4. **Merges Retail + Corporate** into one component. Branching is based on **Account / customer type** (Retail vs Corporate), not on which flow button the agent clicked.
5. Must **preserve all existing screen-flow functionality** — no silent drops of validations, queues, FTR/Non-FTR, file uploads, PDD/NOC, advisory, etc.

### Confirmed Call Log → Case context rules (LWC focus)

| Rule | Behaviour |
|---|---|
| Sole launch Id | Only Call Log Id is received. All other lookups are loaded from Call Log or chosen by the agent. |
| Prefill | If Call Log has Account → prefill Customer Name. If Call Log has Opportunity → prefill Loan. |
| Customer Name editable | Always editable. Agent may change Account for the **Case**. |
| Customer change clears Opp | If agent changes Customer → **clear Opportunity** and force re-pick under the new Account. |
| Call Log Account untouched | **Do not update** Call Log’s Account/Customer when Case Account changes. Call Log keeps the **original** customer. |
| Case → Call Log always | Case always stores `CRM_IVR_Call_Log__c` = Call Log Id. |
| **Case Primary (new UI)** | LWC shows a **Case Primary** checkbox. **Default = unchecked.** **Only if checked** → after Case create/update, set Call Log’s `Case__c` to that Case (**overwrite** if Call Log already has a Case). If unchecked → do **not** write Call Log `Case__c`. On **Save+New**, reset Case Primary to **unchecked**. |
| Opportunity filter | Opportunity lookup always filtered to Opportunities related to the **currently selected Account** (schema: Opp → Account). |
| No Opportunity on Call Log | Show Account (if any) + Account-scoped Opportunity lookup (editable). |
| **Save+New** | Keep **Call Log Id + Account + Opportunity** (Opp remains prefilled but **editable**). **Clear Case form** fields for the next Case. |
| LAN / App Id required? | **Not always.** Same as today: driven by Query/Sub-Query + `Case_Flow_Manager__mdt.CRM_LAN_Number_Mandatory__c` and enquiry field sets (`CRM_Enquiry_With_LAN_Mandatory` / `CRM_Enquiry_Without_LAN_Mandatory` / `CRM_Corp_Non_Mandate_AppId_FieldSet`). Context step should allow Continue without Opp when metadata/path allows. |
| No Account and No Loan | Same UX as today’s flow lookups: standard **lookup** to search/select existing records (and create-new where the existing lookup pattern already allows). Not a separate custom “create Account wizard” unless today’s flow already did that. |
| Retail vs Corporate | Derived from the **Case’s selected Account** record type (after any edit), not from Call Log’s original Account if they differ. |

**Important current-state fact:**  
Both flows already share the same case-entry LWC (`crm_Case_Flow_Component`). Most of the “form UI + field validations” already live in LWC. What still lives **only in Flow** is the **orchestrator**: loan selection, metadata stamping, query/sub-query routing, FTR/Non-FTR, queues, PDD/NOC multi-screens, file loops, advisory/IO screens, create vs update, and post-create navigation.

So the conversion is **not** “rewrite the form from scratch”. It is mainly:

> Move the Flow orchestration (Retail ~98 complex elements + Corporate ~43) into one Call-Log-first LWC + Apex controller, while reusing/extending the existing case form LWC.

Retail already **subflows into Corporate** when the customer is Corporate (or `Corp-No Information` with no loan). Your merge idea matches that existing business rule, but with Call Log as the single entry.

---

## 2. How the flows work today (high level)

```
Launch (Account 001 / Opportunity 006 / Case / Retail→Corporate subflow)
        │
        ▼
Resolve Account + Loan (CRM_App_Id__c) + Record Type
        │
        ▼
Enter Case Details  ←── shared LWC crm_Case_Flow_Component
        │
        ▼
Case_Flow_Manager__mdt  (Retail OR Corporate filter)
        │
        ▼
Branch by Query Type / Query / Sub-Query
   ├── Enquiry → FTR + Closed
   ├── Document / Auto Task paths
   ├── NOC / PDD / Loan Closure / Refund / RTO / CIBIL (mostly Retail)
   ├── Registered/Unregistered / HFCL / CC Email / NI closure (Corporate)
   ├── Advisory Issued / IO Compensation (both)
   └── Default Non-FTR + Manual Task flags
        │
        ▼
Create Case  OR  Update Case
        │
        ▼
Optional: file upload loop / Opportunity PDD asset update
        │
        ▼
Navigate to Case (crm_Custom_Navigation_Component)
```

| | Retail | Corporate |
|---|---|---|
| Screens | 24 | ~12–14 |
| Decisions | 49 | 20 |
| Assignments | 63 | 31 |
| Apex actions | 2 (`CRM_RTO_Mail_Authenticaton`, `createFile`) | 0 |
| Subflows | Calls Corporate | None |
| Loops | PDD loop + File loop | None |
| Metadata filter | `CRM_Customer_Type__c = Retail` | `CRM_Customer_Type__c = Corporate` |
| Case Record Type | Retail / Insurance | Corporate |

---

## 3. Entry / launch behaviour today

### Inputs both flows accept

| Variable | Type | Notes |
|---|---|---|
| `recordId` | String | Account (`001…`), Opportunity/Loan (`006…`), or other (Case / empty) |
| `Case_Record` | Case SObject | Working case (in/out). Used heavily for Accept Case / GenAI / email |

Retail also exposes: `CRM_Is_Pdd_Info_Blank`, `CRM_Pdd_Error_Message`, `var_Bank_Account_Number`, `var_IFSC_Code`.

### Branching on `recordId`

1. **Account page** → get Opportunities → if >1 show Select Loan; else auto-pick → set AccountId + App Id.
2. **Opportunity page** → set App Id + AccountId from loan. If Origin=Email + SuppliedEmail → “Accept Case” path.
3. **Default** → loan lookup screen / GenAI skip / RTO domain (Retail) / existing AccountId (Corporate).

### Call Log today

- Flows **do not** take Call Log Id as an input.
- Call Log appears only via `Case.CRM_IVR_Call_Log__c` inside the LWC (when pre-set): Channel=Inbound, Source=Customer, field shown disabled.
- Call Log object already has:
  - `tdc_360CTI__Account__c`
  - `tdc_360CTI__Opportunity__c`
  - `Case__c`
  - Related Object / Related Record Id fields

**Your proposed change (correct direction):** Call Log Id becomes the **only required launch context**; Account/Loan/type are derived.

---

## 4. Shared case form (already LWC) — must keep

`crm_Case_Flow_Component` already covers:

- Query / Sub-Query / Query Type → dynamic field sets from `Case_Flow_Manager__mdt`
- Channel + Source dependent picklists
- Large validation suite (loan status, NOC, foreclosure, maturity, SOA dates, refund instrument + SOA callouts, EMI Hold, duplicates, PAN/phone, alphanumeric chassis/engine/reg, HeroFinCorp email block, corporate source validation, non-serviceable, GenAI flags, escalation type / HFCL date, CC checkbox for Corp doc-gen, IVR Call Log, Person Email for Corporate, Social Media Ticket Id, RBI reference behaviour, etc.)
- Flow navigation events (Next / Back) + outputs (`rec`, `CCEmailValue`, bank/IFSC)

This component should be **reused / embedded** inside the new wizard LWC (or evolved into the wizard), not rebuilt blindly.

---

## 5. Retail flow functionality inventory (must not miss)

### 5.1 Screens

| Screen | Purpose |
|---|---|
| Enter Loan Details | Pick loan when not resolved |
| Select Loan Screen | Multiple loans on Account |
| Enter Case Details | Main form (shared LWC) |
| Claims Documents Status | RC / invoice docs present? (NOC / PDD) |
| Document Upload / UploadFile / Pan / Manual docs | File upload via `crm_Custom_File_Upload` |
| PDD Info Screen | Datatable of PDD + Yes/Update now/Update later |
| Fill PDD Details | Chassis / Engine / Reg No |
| PDD Doc Not Present | Solution Details + Customer Dependency → FTR |
| NOC On Hold Error | Error + Solution Details / Dependency |
| RTO reference Number | Choose NOC vs Closure Letter |
| Loan Active NOC Required Error | Terminal block |
| Loan Closure Screen | SOA updated? Receipt? Bank / Deposit / Amount / Date |
| Refund screen | Refund Amount |
| Advisory Issued | Date, Reason, Amount, BO Office, Nature |
| IO Compensation | Date, Amount, Case No, Reason |
| CIC Source Origin | Bureau Name, Ticket Id, Assign to HFCL Date |
| Case Create Confirmation | Navigate to Case |
| refund Case Create Confirmation | Same for advisory/compensation |
| Error screens | Insert/Update fault, file missing, PDD blank |

### 5.2 Major Retail routing after case form

- **Enquiry** → FTR, Closed, Auto Closure, Activity Type = sub-query
- **Auto-task / Document generation** (SOA, Repayment Schedule, FC Statement, Closure Letter, Welcome Letter, Cancellation Letter, Bank Charges, Document Retrieval, CIBIL, Loan Cancellation, …)
  - Overdraft products (LOC/ROD/DLOC) special block for Welcome Letter / FC Statement
  - Loan Cancellation blocked if first EMI ≥ ~3 months ago
  - Mode of Delivery = Email + SMS for doc-gen
  - Queue: QRU Team for Bank Charges / CIBIL (Request, non-Email, non-Walk-in)
- **FTR request types** (EMI Status Confirmation, Leads, ARC Related, …) — Complaint stays Non-FTR
- **NOC** family: Theft / Wrong Hypothecation / NOC Required / On Hold / RTO Ref → Closure Letter flip
- **PDD Update / Vehicle details** + Opportunity asset update when PDD confirmed correct
- **RTO Authentication Mail Request** + RTO-domain email Apex (`CRM_RTO_Mail_Authenticaton`)
- **No Information / NI-CIBIL** + CIC Portal screen → CIBIL queue
- **Email Updation** Action By / Action Date; auto-closure rules for PPL/MBL/Complaint
- **Loan Closure** payment confirmation task + solution text from receipt
- **PAN Update / Manual Address / Manual Re-KYC** require files
- **Processing of Refund** + bank details from LWC; **Refund Excess/Manual Advice**
- **Advisory Issued / IO Compensation** (owner = current user if not email-to-case)
- **Owner assignment:** Email Queue, QRU Team, QRU Departmental, CIBIL Queue, Insurance Queue
- **Insurance** profile / record type path
- **GenAI / Mobile App Not Logged** skip loan screen
- **Corporate customer handoff** → Corporate subflow

### 5.3 Case fields stamped by Retail flow (beyond LWC form)

Identity: AccountId, CRM_App_Id__c, RecordTypeId (Retail/Insurance), call-back, supplied email, RTO ref  
Metadata: TAT, Auto Closure, Functional Grouping, Manual Task  
Status/resolution: Working/Closed/Customer Pending, FTR/Non-FTR, Accept Case, Activity Type  
Task trigger: `CRM_Case_Action__c` values (Create Task, Payment Confirmation, NOC Approval, RTO NOC Approval, PDD Task, Closure letter)  
Queues/OwnerId, Mode of Delivery, PDD vehicle fields, Advisory/Refund fields, Digi KYC URL (currently set from Bank Name — quirk), etc.

### 5.4 Known Retail quirks (carry forward consciously)

1. Loan Closure solution formula may not bind real screen values (`var_Amount` etc. default to field-name strings) — possible existing bug.
2. NOC On Hold condition may have incomplete right-hand value.
3. RTO Apex output not clearly reassigned into `Case_Record`.
4. Some terminal screens end interview with no create.
5. Label mismatch on product rule (BNPL/PPLD vs PPL/CVL/MBL).

---

## 6. Corporate flow functionality inventory (must not miss)

### 6.1 Screens

| Screen | Purpose |
|---|---|
| Enter Loan / Select Loan | Same idea as Retail |
| Enter Case Details | Shared LWC (+ LAN mandatory flag from metadata) |
| Select Customer Type | Registered (Manual Response) vs Unregistered |
| Task To Be Created | Yes/No (forced No when `showComponents`) |
| Auto Close the Case | HFCL Details Request |
| Bank Account Detail | ICICI foreclosure vs HDFC EMI → `CRM_HFCL_Bank_Account_Details__c` |
| Enter Closure Details | NI-* Request / Corp-No Information → sets `CRM_NOC__c` |
| Advisory / IO Compensation | Same pattern as Retail |
| Case Create Confirmation / DML Error | Navigate / fault |

### 6.2 Major Corporate routing

- **Enquiry** → FTR + Closed
- **Corporate Not Logged + Email** → Registered vs Unregistered  
  - Unregistered → auto-close with “Auto-Closed – Unregistered Email.”, `CRM_Customer_Type__c = false`, Update Case
- **FTR requests:** ARC Related, Retail Loan Related, Lead/Top UP-Retail (Complaint → Non-FTR)
- **Document Related:** SOA, Repayment Schedule, Provisional/Final Interest, Balance Confirmation, Cancellation Letter  
  - `showComponents` forces “No task” when non-FinnOne (or CIF + Repayment Schedule)
  - Yes → `CRM_Case_Action__c = Create Task`, Mode of Delivery Email+SMS
- **HFCL Details** auto-close + optional bank account details
- **CIBIL Related Corporate** → Create Task stamp, **keeps owner** (no CIBIL queue reassignment — unlike Retail)
- **Advisory / IO Compensation**
- **Default** Non-FTR + Manual Task from metadata
- **NI-* closure prompt** and Corp-No Information → `CRM_NOC__c`
- **CC Email capture** on update when LWC checkbox true → first incoming EmailMessage CC → `CRM_Capture_CC_To_Case__c`
- **No queue ownership logic** (unlike Retail)
- **Duplicate check exemption** for Corporate record type (inside Apex used by LWC)

### 6.3 Corporate-only vs Retail-only (merge map)

| Capability | Retail | Corporate |
|---|---|---|
| NOC / PDD / Claims docs / RTO | Yes | No |
| Loan Closure receipt screen | Yes | No |
| Refund amount screen | Yes | No (IO Comp only) |
| File upload loop | Yes | No |
| Queue reassignment | Yes | No |
| Insurance record type | Yes | No |
| GenAI / Mobile skip loan | Yes | Limited / via shared LWC |
| Registered/Unregistered | No | Yes |
| HFCL Details + bank pick | No | Yes |
| CC from EmailMessage | No | Yes |
| NI-* → CRM_NOC__c | No | Yes |
| Doc-gen task Yes/No screen | Auto in Retail | Explicit screen + showComponents |
| Interest certificates / Balance Confirmation | Retail doc list differs | Corporate doc list |
| Metadata Customer Type | Retail | Corporate |
| Subflow to other | Retail → Corporate | — |

---

## 7. Proposed unified LWC behaviour (conceptual — not building yet)

### 7.1 Launch contract

```
@api recordId          // Call Log Id when on Call Log page
@api callLogId         // optional explicit input from thin Flow
```

**Bootstrap Apex:**

1. Load Call Log (Id only) → read `tdc_360CTI__Account__c`, `tdc_360CTI__Opportunity__c` (and display names). **Do not change** Call Log Account/Opportunity/Customer.
2. Seed working Case in memory:
   - `CRM_IVR_Call_Log__c` = Call Log Id
   - `AccountId` = Call Log Account (if any) — **editable**
   - `CRM_App_Id__c` = Call Log Opportunity (if any) — must belong to selected Account; **cleared if Account changes**
   - Origin/Source IVR defaults when Call Log present
3. Resolve `mode` (Retail / Corporate / …) from **currently selected** Account record type.
4. Context UI states:

```
Call Log Id
    │
    ├─ Account ✓  Opportunity ✓  → show both (Account editable; Opp filtered to Account)
    ├─ Account ✓  Opportunity ✗  → Account editable + Account-scoped Opp lookup (Opp optional until query/metadata requires LAN)
    ├─ Account ✗  Opportunity ✓  → rare; load Opp.Account as Customer (editable); changing Account clears Opp
    └─ Account ✗  Opportunity ✗  → same lookup UX as today (search/select; create where standard lookup allows)
```

**Case Primary checkbox (UI on Case form / footer):**
- Label: Case Primary (or agreed label).
- **Default = unchecked.**
- On successful Case save: **if checked** → update Call Log `Case__c` = new/updated Case Id (**overwrite** any existing Call Log Case). **If unchecked** → leave Call Log `Case__c` alone.
- On **Save+New**: reset Case Primary to **unchecked**.

**Save+New behaviour:** after successful Case create, stay in LWC; keep **Call Log Id + Account + Opportunity** (Opp still shown and editable); **clear Case form** for the next Case; Case Primary resets to unchecked.

### 7.2 Wizard steps (screen-flow look & feel)

Shared shell:

1. **Context step** — Customer Name (editable) + Opportunity (Account-filtered lookup, same as today’s flow lookup pattern)
2. Enter Case Details (existing form LWC embedded) + **Case Primary** checkbox
3. Conditional steps by Query/Sub-Query + mode (Retail/Corporate)
4. Commit Case (create/update + files + optional Opportunity asset update); **conditionally** update Call Log `Case__c` only when Case Primary = true
5. Success → Navigate to Case **or** Save+New → keep Call Log + Account + Opp, clear Case form

Retail-only steps stay available only when mode=Retail.  
Corporate-only steps only when mode=Corporate.

### 7.2.1 LAN mandatory — flow fact (not always required)

Your instinct is correct: **LAN is not always required.**

| Path | Behaviour today |
|---|---|
| Enquiry field sets | `CRM_FieldSetController.getFieldSetValue` picks `CRM_Enquiry_Without_LAN_Mandatory` by default; uses `CRM_Enquiry_With_LAN_Mandatory` only when `Case_Flow_Manager__mdt.CRM_LAN_Number_Mandatory__c = true` |
| Corporate enquiry | Uses `CRM_Corp_Non_Mandate_AppId_FieldSet` (App Id not mandated the same way) |
| Request/Complaint field sets | Required flags come from field set + LWC rules (many paths require App Id; some explicitly set Account/App Id Required = false, e.g. Third Party Related, Pre-disbursement, RTO Auth, No Information variants) |
| Corporate flow formula | `getLanMandatory` from metadata, passed into LWC as `fieldSetName` |

**LWC rule:** do not hard-require Opportunity on the context step for every Case; enforce LAN when the selected Query/Sub-Query + metadata/field-set says so (same as flow).

### 7.3 What moves from Flow → Apex

Recommended single Apex controller (or service layer) for:

- Case_Flow_Manager__mdt resolve (by customer type)
- FTR / Non-FTR / status / action / mode of delivery stamping
- Queue Id resolution
- Create vs Update Case
- ContentVersion file create
- PDD query + Opportunity asset update
- EmailMessage CC capture
- RTO authentication invoke
- Transactional error handling

LWC keeps UI wizard + existing form validations.

### 7.4 Existing launchers that still need a decision

Today flows can start from Account / Opportunity / Accept Case / Retail→Corporate.  
After Call-Log-first LWC:

- Keep Account/Opp quick actions calling same LWC with recordId?  
- Or Call Log only for phase 1, keep old flows until parity proven?

---

## 8. Effort estimate (hours)

Assumptions:

- 1 mid/senior Salesforce LWC+Apex developer
- Full functional parity (no dropped branches)
- Reuse `crm_Case_Flow_Component`, `crm_Custom_File_Upload`, `crm_Custom_Navigation_Component`
- Apex tests + scenario UAT matrix
- No redesign of Case_Flow_Manager__mdt model

| # | Workstream | Hours (range) | Notes |
|---|---|---|---|
| 1 | Detailed design + parity checklist (screen-by-screen sign-off) | 8–12 | Includes Retail quirks decisions |
| 2 | Call Log bootstrap Apex + Account type routing + Case Primary writeback | 10–14 | Account-scoped Opp; conditional `Case__c` update |
| 3 | Wizard shell LWC (steps, footer, spinner, back/next, state) | 16–24 | Must feel like Screen Flow |
| 4 | Embed/extend existing Case Form LWC for Call Log-first | 8–12 | IVR defaults, no Acc/Opp inputs |
| 5 | Port **Corporate** post-form orchestration | 16–24 | Customer type, HFCL, task screen, NI, CC |
| 6 | Port **Retail** post-form orchestration (non-NOC/PDD) | 24–32 | Queues, doc-gen, closure, refund, CIBIL, email updation, GenAI |
| 7 | Port **Retail NOC + PDD + file loops + RTO** | 32–40 | Highest risk / most screens |
| 8 | Advisory + IO Compensation (both) | 6–8 | Shared |
| 9 | Apex service + DML + file create + metadata + queues | 24–32 | Replace Flow assignments |
| 10 | Automated Apex/LWC tests | 20–28 | Controllers + key branches |
| 11 | Manual UAT matrix (Retail × Corporate × query families) | 24–32 | Must cover FTR/Non-FTR/queues/files |
| 12 | Flexipage / thin Flow wrapper / cutover / regression | 8–12 | Call Log page + optional Flow |
| | **TOTAL** | **194–268 hrs** | |
| | **Recommended planning figure** | **~220 hrs** | ~27–28 working days (1 FTE) |
| | **Calendar (1 FTE)** | **~5.5–7 weeks** | With UAT/buffer |
| | **Calendar (2 FTE parallel UI+Apex)** | **~3.5–4.5 weeks** | After design lock |

### Effort risk band

| Scope choice | Hours |
|---|---|
| **Full parity (recommended given “miss nothing”)** | **~220 hrs** |
| Phase 1: Call Log + Case form + Enquiry/default create only | ~60–80 hrs |
| Phase 2: Corporate complete | +40–55 hrs |
| Phase 3: Retail advanced (NOC/PDD/files/RTO/closure) | +80–100 hrs |

Phased delivery is safer; full bang-for-buck still needs the ~220 if nothing can be missed.

### What is **not** included in the hours above

- Fixing pre-existing Flow bugs (loan closure formula, NOC On Hold condition, unused RTO output)
- Redesigning field sets / metadata model
- CTI package changes
- Performance tuning for very large picklist/metadata volumes
- Training / change management beyond a short handoff note

---

## 9. Open questions (need your answers before build)

### Answered / clarified
- **Call Log Id only** as input — yes.
- **Prefill** Account/Opp from Call Log when present — yes.
- **Customer Name editable**; Case maps to selected Account — yes.
- **Customer change → clear Opp + force re-pick** — yes.
- **Do not change Call Log Account/Customer** when Case Account changes — yes.
- **Opp lookup always Account-scoped** — yes.
- **No Account + No Loan** → same lookup UX as today — yes.
- **LAN not always required** — confirmed by flow/metadata (`CRM_LAN_Number_Mandatory__c` + enquiry field sets). Enforce per Query/Sub-Query, not globally.
- **Save+New** → keep Call Log + Account + Opportunity (Opp editable); clear Case form — yes.
- **Case Primary checkbox** → only if checked, set Call Log `Case__c` to the saved Case — yes.
- **Case Primary default = unchecked** — yes.
- **Save+New resets Case Primary to unchecked** — yes.
- **Case Primary overwrites** existing Call Log `Case__c` when checked — yes.

### Still open

#### Entry & context
1. **Primary placement:** Call Log record page only, or also Account/Opportunity/Case Accept actions in v1?
2. How do we detect Retail vs Corporate after Account edit? Confirm: selected `Account.RecordType.Name` (`Corporate` / `Corp Not Logged` / Retail / Insurance)?
3. Should **Insurance** stay inside this unified LWC?

#### Save+New
4. After Save+New, stay on LWC (no navigate away) until agent finishes or cancels — correct?
5. Retain Channel/Source on Save+New, or clear those with the Case form?

#### Scope / parity
6. Must v1 include **all** Retail NOC/PDD/RTO/file paths, or phased?
7. Retire both screen flows after cutover, or keep fallback?
8. Corporate Registered/Unregistered for Call Log IVR cases too, or Email-only as today?
9. Keep IVR defaults Source=Customer, Origin=Inbound whenever Call Log Id is present?

#### Behaviour / delivery
10. Duplicate check: keep Corporate exemption?
11. Reproduce Flow quirks exactly, or fix during conversion?
12. Call-Log create-only first, or also Accept Case / GenAI update paths?
13. Target org: UAT first?
14. Big bang vs phased delivery?

---

## 10. Recommended next step (still no build)

1. You answer the remaining questions in §9 (especially 1, 3, 6, 9, 14).
2. I produce a **parity checklist spreadsheet/matrix** (every screen + decision → LWC step / Apex method) for sign-off.
3. Only then start implementation.

---

## 11. Appendix — dependency list (conversion must account for)

**LWCs:** `crm_Case_Flow_Component`, `crm_Custom_File_Upload`, `crm_Custom_Navigation_Component`  

**Apex (already used):**  
`CRM_FieldSetController`, `CRM_RTO_Mail_Authenticaton`, `CRM_InstrumentDetailsController`, `CRM_SoaPreivewForLoanCtrl`, `CRM_DocumentCtrl`, `CRM_SourceAndChannelPicklistCtrl`, duplicate logic via `CRM_CaseTriggerExecution` / FieldSetController  

**Metadata:** `Case_Flow_Manager__mdt` (+ Department Task automation downstream on `CRM_Case_Action__c`)  

**Queues:** `CRM_CIBIL_Queue`, `CRM_QRU_Team`, `CRM_QRU_Departmental`, `CRM_Email_Queue`, `CRM_Insurance_Queue`  

**Objects:** Case, Account, Opportunity (Loan), `CRM_PDD__c`, EmailMessage, ContentVersion, Call Log (`tdc_360CTI__Call_Log__c`)  

**Record types:** Retail, Corporate, Insurance, Not Logged, Corp Not Logged  

---

*End of analysis document. No implementation performed.*

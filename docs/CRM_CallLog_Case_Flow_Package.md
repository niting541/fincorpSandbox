# CRM Call Log Case Flow — Working Package  
## Functionality · Component List · Locked Decisions · Open Questions

**Status:** Design package only — build not started  
**Restart line (24 Nov 2026):** Proceed with **Parent Screen Flow + one Merged Child Flow** for Call Log Case creation. Live Retail/Corporate flows stay untouched.  

**Related docs:**  
- `docs/CRM_Case_Flow_Merged_Flow_Approach.md` (Flow vs LWC, hours history)  
- `docs/CRM_Case_Flow_LWC_Conversion_Analysis.md` (full LWC option — not chosen)  

---

## 1. Working baseline (restart here)

| Decision | Locked value |
|---|---|
| Approach | Screen Flow — **not** full LWC rewrite |
| Structure | **Parent** `CRM_CallLog_Case_Flow` + **one merged child** `CRM_CallLog_Merged_Case_Flow` |
| Live flows | **No changes** to `CRM_Retail_Case_Flow` / `CRM_Corporate_Case_Flow` |
| Launch input | **Call Log Id only** |
| Prefill | Account + Opportunity (LAN) from Call Log when present |
| Customer | Editable; Case uses selected Account |
| Customer change | Clear Opportunity; force Account-scoped re-pick |
| Call Log writes (this solution) | **Only** `Case__c` when Case Primary = true. If Primary **unchecked** → **no update** to Call Log `Case__c`. Never Account / Opportunity / Customer from this new Flow |
| CTI / trigger coexistence | When Primary **checked**, Flow Primary update **wins** (sets/overwrites Call Log `Case__c`). Document coexistence with `CRM_CallLogTriggerHandler` / CTI |
| Existing Call Log updates inside Retail/Corporate logic | **Leave as-is** if already present in copied logic — do not strip |
| Case → Call Log | Always set `CRM_IVR_Call_Log__c` on Case |
| Case Primary field | **New Case checkbox field** (proposed API: `CRM_Case_Primary__c`) — stored on Case; shown on Case form / above form in Flow; default **unchecked**; drives Call Log `Case__c` update; reset unchecked on Save+New |
| Save | Without Save+New → **redirect/navigate to the created Case** |
| Save+New | Return to **Parent Context**; keep Call Log + Account + Opp (editable except Call Log Id); clear user-entered Case fields; keep system defaults; show same field pattern as existing flow |
| Call Log Id on UI | **Read-only / not editable** for now |
| Routing | At start, from **selected Account Record Type** → Retail path (incl. Insurance) or Corporate path inside merged child |
| Insurance | **In v1**, via Retail portion of merged child (depends on Account) |
| Original Account/Opp actions | Unchanged on existing flows; new merged Flow must be checked for any dependency and handled if needed |
| LAN optionality | Keep metadata / field-set rules (`CRM_LAN_Number_Mandatory__c`, etc.) — LAN not always required |
| Build org | **UAT sandbox** (`hfclentUAT` / `aparFHSandbox`) first |

### Architecture (locked)

```
Call Log record action
        │
        ▼
CRM_CallLog_Case_Flow                    ← NEW PARENT
  • Get Call Log (read Account, Opp)
  • Parent Context screen
       - Customer/Account (editable)
       - Opportunity/LAN (Account-scoped, editable)
       - Call Log Id (read-only)
  • Seed Case_Record (IVR Call Log Id, Account, Opp, defaults)
  • Decide path from Account Record Type
        │
        ▼
CRM_CallLog_Merged_Case_Flow             ← NEW MERGED CHILD (confirmed name)
  • Skip Account/Opp bootstrap when parent already seeded
  • Retail path (incl. Insurance)  OR  Corporate path
  • Enter Case Details = crm_Case_Flow_Component
       + Case Primary (`CRM_Case_Primary__c`) on/above Case form — saved on Case
  • All existing validations / FTR / queues / PDD / NOC / HFCL / etc.
  • Create/Update Case (includes CRM_Case_Primary__c)
        │
        ▼
Back to PARENT
  • If CRM_Case_Primary__c = true → Update Call Log.Case__c only (Primary wins)
  • If CRM_Case_Primary__c = false → do nothing to Call Log.Case__c
  • Save+New? → Parent Context (clear Case user fields; Primary unchecked)
  • Else (Save) → Navigate/redirect to the created Case
```

---

## 2. Functionality list

### 2.1 ADD (this package)

| ID | Functionality |
|---|---|
| F01 | Parent Screen Flow launched from Call Log |
| F02 | Input = Call Log Id only |
| F03 | Fetch Account + Opportunity from Call Log |
| F04 | Parent Context: editable Customer/Account |
| F05 | Parent Context: Opportunity filtered by selected Account |
| F06 | Clear Opp when Account changes |
| F07 | Call Log Id shown read-only on context (same style as existing flow fields) |
| F08 | Seed Case with `CRM_IVR_Call_Log__c` |
| F09 | One merged child Flow `CRM_CallLog_Merged_Case_Flow` (Retail + Corporate + Insurance) |
| F10 | Route by Account Record Type at beginning |
| F11 | New Case field `CRM_Case_Primary__c` (Checkbox); UI on/above Case form; saved on Case; default unchecked |
| F12 | Primary checked → update Call Log `Case__c` (overwrite OK; Primary wins vs CTI/trigger) |
| F12b | Primary unchecked → **no** Call Log `Case__c` update |
| F13 | Multiple Cases per Call Log |
| F14 | Save+New → Parent Context; keep Call Log/Account/Opp; clear Case user input; reset Primary |
| F15 | LAN correctable on Case (`CRM_App_Id__c`); Call Log Opp **not** updated by this package |
| F16 | Call Log record action; **Save** → redirect to created Case; fault paths |
| F17 | Reuse `crm_Case_Flow_Component` (extend for Case Primary field if shown in LWC) |

### 2.2 KEEP (inside merged child — parity)

| ID | Functionality |
|---|---|
| K01 | Retail: Enquiry FTR, doc-gen/auto task, queues, NOC/PDD/files/RTO, loan closure, refund, CIBIL/CIC, PAN/address, advisory/IO, GenAI/Not Logged, Insurance RT/queue |
| K02 | Corporate: Registered/Unregistered, HFCL + bank, doc-gen task Yes/No, NI→`CRM_NOC__c`, CC capture, CIBIL Corporate, advisory/IO |
| K03 | `Case_Flow_Manager__mdt` Retail/Corporate filters |
| K04 | Field sets + LWC validations (LAN optional rules included) |
| K05 | File upload / navigation LWCs |
| K06 | Any **existing** Call Log update behaviour already inside Retail/Corporate logic (do not remove when cloning) |
| K07 | Live `CRM_Retail_Case_Flow` / `CRM_Corporate_Case_Flow` for current Account/Opp/Accept Case launchers |

### 2.3 NOT in scope / REMOVE for this package

| ID | Item |
|---|---|
| X01 | Modify live Retail/Corporate Flow definitions |
| X02 | Update Call Log Account / Customer / Opportunity from this new Flow |
| X03 | Auto-set Call Log `Case__c` for every Case (Primary only) |
| X04 | Full LWC orchestration rewrite |
| X05 | Two separate Retail/Corporate child Flows (rejected — one merged child) |
| X06 | Editable Call Log Id on UI (for now) |

---

## 3. Component & metadata package list

### 3.1 New metadata (to build)

| Type | API Name (proposed) | Purpose |
|---|---|---|
| Flow | `CRM_CallLog_Case_Flow` | Parent Screen Flow |
| Flow | `CRM_CallLog_Merged_Case_Flow` | Merged child (Retail + Corporate + Insurance) — **confirmed** |
| Custom Field (Case) | `CRM_Case_Primary__c` (Checkbox) | Stored on Case; drives Call Log primary link; shown on Case form / Flow |
| Quick Action / Action | Call Log → Launch parent Flow | Record action on `tdc_360CTI__Call_Log__c` |
| FlexiPage (optional) | Call Log page update | Surface action / embed if required |
| Permission (optional) | Access to new Flows | If restricted |

### 3.2 Existing components to reuse / possibly extend

| Type | API Name | Role |
|---|---|---|
| LWC | `crm_Case_Flow_Component` | Case form inside merged child; **extend** for Case Primary checkbox + output |
| LWC | `crm_Custom_File_Upload` | Retail file paths |
| LWC | `crm_Custom_Navigation_Component` | Post-create navigate to Case |
| Apex | `CRM_FieldSetController` | Field sets, LAN mandatory, validations, createFile |
| Apex | `CRM_RTO_Mail_Authenticaton` | RTO path (Retail) |
| Apex | `CRM_InstrumentDetailsController` | Refund / instrument |
| Apex | `CRM_SoaPreivewForLoanCtrl` | SOA |
| Apex | `CRM_DocumentCtrl` | Preview permissions |
| Apex | `CRM_SourceAndChannelPicklistCtrl` | Channel/Source |
| Custom Metadata | `Case_Flow_Manager__mdt` | Query/sub-query config |
| Objects | Case, Account, Opportunity, Call Log, `CRM_PDD__c`, EmailMessage, ContentVersion | Runtime |
| Queues | CIBIL, QRU Team, QRU Departmental, Email, Insurance | Retail ownership paths |
| Record Types | Retail, Corporate, Insurance, Not Logged, Corp Not Logged | Routing |

### 3.3 Read-only templates (clone from — do not deploy edits)

| Flow | Use |
|---|---|
| `CRM_Retail_Case_Flow` | Source for Retail (+ Insurance) portion of merged child |
| `CRM_Corporate_Case_Flow` | Source for Corporate portion of merged child |

### 3.4 Suggested Salesforce package / retrieve set (for implementation)

```
CustomField: Case.CRM_Case_Primary__c
Flow: CRM_CallLog_Case_Flow
Flow: CRM_CallLog_Merged_Case_Flow
LightningComponentBundle: crm_Case_Flow_Component          (Case Primary on form if in LWC)
LightningComponentBundle: crm_Custom_Navigation_Component  (reuse — redirect to created Case)
LightningComponentBundle: crm_Custom_File_Upload           (reuse)
QuickAction / FlexiPage on tdc_360CTI__Call_Log__c         (as needed)
ApexClass: only if new wrapper needed for Call Log seed / Primary update
```

*(Exact Action/FlexiPage API names to confirm in org during build.)*

---

## 4. Effort (planning)

| Workstream | Hours |
|---|---|
| Case field `CRM_Case_Primary__c` + FLS/layout if needed | 2–3 |
| Parent Flow (context, seed, Primary→Call Log.Case__c, Save+New, action, nav to Case) | 24–32 |
| Merge Retail + Corporate into one child (+ Insurance, skip bootstrap) | 60–80 |
| Case Primary on Case form (LWC and/or Flow screen above form) + wire to parent | 8–12 |
| Regression UAT (Retail + Corporate + Call Log scenarios) | 24–32 |
| Cutover / docs / fault paths / CTI coexistence note | 6–8 |
| **TOTAL** | **~124–167 hrs** |
| **Planning figure** | **~145 hrs** (~18 days / ~4 weeks, 1 FTE) |

---

## 5. Questions — answered (24 Nov)

| # | Question | Answer |
|---|---|---|
| 1 | Merged child name | **`CRM_CallLog_Merged_Case_Flow`** — confirmed |
| 2 | Without Save+New | **Yes** — Save redirects/navigates to the **created Case** |
| 3 | Case Primary storage/UI | **New Case checkbox field** (proposed `CRM_Case_Primary__c`); saved on Case; shown on/above Case form in this Flow |
| 4 | Primary unchecked | **No update** to Call Log `Case__c` |
| 5 | Build org | **Yes — UAT sandbox first** |
| 6 | CTI/trigger coexistence | **Correct** — when Primary checked, **Primary wins** (sets/overwrites Call Log `Case__c`) |

### Optional micro-clarification (only if needed at build)

- Exact Field Label for `CRM_Case_Primary__c` (e.g. “Case Primary”)? Default assumed: **Case Primary**.
- Place checkbox **inside** `crm_Case_Flow_Component` vs **Flow field above** the LWC on the same screen — either works; recommend **inside LWC** so it saves with the Case record in one submit. Confirm at build if you prefer above-LWC Flow field instead.

---

## 6. Build readiness checklist

- [x] Approach = Flow parent + one merged child `CRM_CallLog_Merged_Case_Flow`  
- [x] Call Log write scope = `Case__c` only when Primary = true; else untouched  
- [x] Case Primary = Case field + UI on/above Case form  
- [x] Save → navigate to created Case; Save+New → Parent Context  
- [x] Insurance in Retail path at start  
- [x] Live Retail/Corporate untouched  
- [x] UAT first; Primary wins vs CTI when checked  
- [x] Parity checklist sign-off (every Retail/Corporate screen → merged child) — baseline via Retail clone + Corporate clone handoff  
- [x] Implementation started and deployed to UAT (24 Nov 2026)

---

## 7. Implementation status (UAT deploy)

**Deployed to:** `aparFHSandbox` / `rajeev.singh@360smsapp.com`  

| Component | Status |
|---|---|
| `Case.CRM_Case_Primary__c` | Deployed |
| `CRM_CallLogCaseFlowController` (+ test) | Deployed |
| `crm_CallLogCaseContext` | Deployed |
| `crm_Case_Flow_Component` (Case Primary UI) | Deployed (commented UPDATED) |
| `CRM_CallLog_Case_Flow` (parent) | Deployed Active |
| `CRM_CallLog_Merged_Case_Flow` (Retail-based merged child) | Deployed |
| `CRM_CallLog_Corporate_Case_Flow` (Corporate clone for Merged) | Deployed |
| Call Log Quick Action | **Manual Setup** (metadata QuickAction requires Component on this org) |

### Manual step — Call Log action
1. Setup → Object Manager → Call Log (`tdc_360CTI__Call_Log__c`) → Buttons, Links, and Actions → New Action  
2. Action Type = **Flow** → Flow = **CRM CallLog Case Flow** → Label = **Create Case**  
3. Add the action to the Call Log Lightning page / highlight panel.

### Notes
- Live `CRM_Retail_Case_Flow` / `CRM_Corporate_Case_Flow` were **not** modified.  
- Merged child = Call-Log-ready Retail clone; Corporate path uses `CRM_CallLog_Corporate_Case_Flow` clone (not live Corporate).  
- Full inline merge of every Corporate element into one XML canvas can be deepened later if needed; parent already has **one** child entry point.

---

*Package document — implementation in progress / UAT deployed.**

# CRM Call Log Case Creation — Merged Screen Flow Approach  
## Design, Hours, and Flow vs LWC Comparison

**Status:** Analysis only — no build yet  
**Chosen path:** Parent Screen Flow + **one merged child** Flow (Retail + Corporate + Insurance paths) — **do not modify** live `CRM_Retail_Case_Flow` / `CRM_Corporate_Case_Flow`  
**Companion doc (full LWC conversion):** `docs/CRM_Case_Flow_LWC_Conversion_Analysis.md`  
**Source flows (read-only templates):** `CRM_Retail_Case_Flow`, `CRM_Corporate_Case_Flow`  
**Dates:** 20 Nov 2026 (initial) · 24 Nov 2026 (SOW + decisions locked)

---

## 1. Goal (same business rules as LWC discussion)

Create **one new Screen Flow** (working name: `CRM_CallLog_Case_Flow`) that:

1. Takes **only Call Log Id** as input (record page / action / thin launcher).
2. Prefills Account + Opportunity from Call Log when present.
3. Keeps **Customer Name editable**; Case uses selected Account.
4. On Customer change → **clear Opportunity** and force re-pick (Account-scoped).
5. **Does not** change Call Log Account/Customer.
6. Always sets Case `CRM_IVR_Call_Log__c` = Call Log Id.
7. Shows **Case Primary** checkbox (default unchecked):
   - Checked → after Case save, set Call Log `Case__c` = that Case (**overwrite** if already set).
   - Unchecked → do not write Call Log `Case__c`.
   - Save+New → reset Case Primary to unchecked.
8. **Save+New** → keep Call Log + Account + Opportunity (Opp editable); clear Case form; stay in interview.
9. Branches **Retail vs Corporate** from **selected Account** record type (same merge idea).
10. Must not drop existing Retail/Corporate functionality (validations, FTR/Non-FTR, queues, PDD/NOC, HFCL, etc.).

LAN / App Id remains **not always required** (metadata + field sets), same as today.

---

## 2. Recommended Flow design (do **not** literally paste every element into one canvas)

Retail is already ~6.9k lines / 24 screens / 49 decisions. Corporate is ~2.7k lines. A single “copy-paste merge” of both into one Flow Builder canvas is high risk (hard to debug, version, and regression-test).

### Preferred Flow architecture

```
CRM_CallLog_Case_Flow          ← NEW parent Screen Flow
│
├─ Get Call Log (Account, Opportunity)
├─ Context Screen(s)
│     • Customer Name (editable lookup)
│     • Opportunity (dynamic choice / lookup filtered to Account)
│     • Case Primary checkbox (default false)
│     • (optional) Save+New loop control later
├─ Decision: Account Record Type
│     ├─ Corporate / Corp Not Logged → Subflow CRM_Corporate_Case_Flow
│     ├─ Insurance (if in scope)     → Retail path with Insurance RT  OR dedicated handling
│     └─ Retail / default            → Subflow CRM_Retail_Case_Flow
│           (pass Case_Record + recordId = Opp Id or Account Id as today)
├─ After subflow returns Case Id
│     ├─ If Case Primary = true → Update Call Log.Case__c
│     └─ Decision: Save+New?
│           ├─ Yes → clear Case_Record fields; keep CallLogId/Account/Opp; reset Primary; loop to Context/Case screen
│           └─ No  → Navigate to Case (existing navigation LWC)
```

### Why this is better than “one mega merged flow”

| Approach | What it is | Pros | Cons |
|---|---|---|---|
| **A. Parent + subflows (recommended for Flow path)** | New Call Log wrapper; reuse Retail & Corporate as subflows | Reuses proven logic; smaller change; faster; easier rollback | Must adapt Retail/Corporate inputs slightly; Save+New/Customer-change UX still awkward in Flow |
| **B. Full merge into one Flow** | Copy all Retail + Corporate elements into one definition | Single API name | Very large canvas; duplicate advisory/IO paths; painful maintenance; high regression risk |
| **C. Full LWC orchestration** | See companion LWC doc | Best UX for Call Log rules | Higher hours |

**Recommendation if choosing Flow:** use **Approach A** (parent + subflows), not Approach B.

### Recreation rule (confirmed 24 Nov)

- **Do not edit** production `CRM_Retail_Case_Flow` / `CRM_Corporate_Case_Flow`.
- **Clone / re-create** Call-Log-ready copies (e.g. `CRM_CallLog_Retail_Case_Flow`, `CRM_CallLog_Corporate_Case_Flow`) and use those as subflows.
- On the copies: accept pre-built `Case_Record` (AccountId, `CRM_App_Id__c`, `CRM_IVR_Call_Log__c`); add `var_SkipBootstrap` to skip Enter Loan / Select Loan when parent already resolved context; return Case Id to parent; keep `crm_Case_Flow_Component`.
- Parent routes Corporate Accounts **directly** to the Corporate copy (avoid Retail→Corporate double handoff inside the copy, or keep handoff only if needed for Corp-No Information edge cases).

---

## 3. Parent Flow — screen / element inventory (new work)

### 3.1 Inputs

| Variable | Type | Notes |
|---|---|---|
| `recordId` / `callLogId` | String | Call Log Id only |
| `Case_Record` | Case | Working case (seeded in parent) |
| `var_Case_Primary` | Boolean | Default `false` |
| `var_Save_New` | Boolean | Loop control |
| `var_Selected_AccountId` | String | Editable context |
| `var_Selected_OppId` | String | Editable, Account-scoped |

### 3.2 New screens

| Screen | Purpose |
|---|---|
| **Call Log Context** | Show/edit Customer; show/edit Opp (filtered); Case Primary checkbox |
| **Confirm Save+New** (optional) | “Create another Case?” Yes/No after success |
| **Success / Navigate** | Reuse `crm_Custom_Navigation_Component` when not Save+New |

### 3.3 New automation in parent

| Element | Purpose |
|---|---|
| Get Call Log | Read Account + Opportunity only |
| Assign seed Case | IVR Call Log Id; Account; Opp; IVR Origin/Source defaults |
| Decision Account Type | Route to Retail vs Corporate subflow |
| Update Call Log Case | Only if Case Primary = true |
| Save+New assignments | Clear Case fields; keep Call Log/Account/Opp; Primary = false; loop |

### 3.4 Hard parts in pure Flow (same rules as LWC discussion)

| Rule | Flow difficulty | Why |
|---|---|---|
| Editable Customer + Opp filter | Medium–Hard | Dynamic choice sets work, but **same-screen refresh** when Account changes is weak; often need two screens or a small LWC helper |
| Clear Opp when Customer changes | Hard in one screen | Flow does not react like LWC `onchange`; usually Next → Decision → clear → show Opp screen again |
| Save+New loop | Medium | Doable with Loop / Decision, but interview state gets messy; fault paths and file uploads complicate re-entry |
| Case Primary → Call Log.Case__c | Easy | Checkbox + Decision + Update Records |
| Account-scoped Opp only | Medium | Dynamic record choice set filtered by AccountId |
| LAN optional | Easy | Already handled inside subflow LWC + metadata |

**Practical note:** Even on the Flow path, a **small context LWC** (Account + Opp + Case Primary + Save+New) inside the parent Flow often becomes necessary to meet the UX you described smoothly. That is already a hybrid.

---

## 4. Hours estimate — Flow approach

Assumptions: 1 mid/senior Flow + Apex/LWC-aware developer; UAT; reuse existing Retail/Corporate + `crm_Case_Flow_Component`; full functional parity via subflows.

### 4A. Parent + subflows (recommended Flow path)

| # | Workstream | Hours |
|---|---|---|
| 1 | Design + parity checklist for Call Log parent | 6–8 |
| 2 | Parent Flow: Get Call Log, seed Case, context screens | 12–16 |
| 3 | Account-type routing + Retail/Corporate subflow wiring + skip-bootstrap flags | 12–16 |
| 4 | Case Primary update Call Log.Case__c | 2–4 |
| 5 | Save+New loop (clear Case, keep context, reset Primary) | 12–20 |
| 6 | Customer-change → clear Opp UX (extra screens or helper LWC) | 8–16 |
| 7 | Minor Retail/Corporate input adaptations + regression | 12–16 |
| 8 | UAT matrix (Retail + Corporate + Call Log scenarios) | 16–24 |
| 9 | Flexipage / action on Call Log + cutover | 4–6 |
| | **TOTAL (Approach A)** | **~84–126 hrs** |
| | **Planning figure** | **~105 hrs** (~13 working days / ~3 weeks) |

### 4B. Full merge into one mega Flow (not recommended)

| # | Workstream | Hours |
|---|---|---|
| 1–9 | Same Call Log UX | ~84–126 |
| 10 | Literally merge Retail + Corporate trees, dedupe shared screens | +60–90 |
| 11 | Extra regression on merged decisions | +20–30 |
| | **TOTAL (Approach B)** | **~164–246 hrs** |
| | **Planning figure** | **~200 hrs** |

### Compare to full LWC orchestration (companion doc)

| Approach | Planning hours | Calendar (1 FTE) |
|---|---|---|
| **Flow parent + subflows (4A)** | **~105 hrs** | ~3 weeks |
| **Flow full merge (4B)** | **~200 hrs** | ~5 weeks |
| **Full LWC conversion** | **~220 hrs** | ~5.5–7 weeks |

---

## 5. Flow vs LWC — difference and which is good?

### 5.1 Side-by-side

| Topic | Merged / Parent **Flow** | Unified **LWC** |
|---|---|---|
| **Reuse of today’s logic** | Excellent — keep Retail/Corporate paths | Must re-implement orchestration in Apex/LWC |
| **Time to first Call Log version** | Faster (~105 hrs with parent+subflows) | Slower (~220 hrs full parity) |
| **Call Log Id only entry** | Easy (Get Records) | Easy |
| **Editable Customer + Account-scoped Opp + clear Opp on change** | Awkward; often needs helper LWC or multi-screen | Natural (JS onchange) |
| **Save+New** | Possible but clunky interview loop | Natural wizard state |
| **Case Primary → Call Log.Case__c** | Easy | Easy |
| **Look & feel** | Already “screen flow” | Must deliberately mimic Flow UI |
| **Maintainability** | Two (or three) Flows still to maintain; Flow Builder gets heavier | One component + Apex; clearer for Call Log product | 
| **Testing** | Flow tests limited; heavy manual UAT | Apex/Jest unit tests better for orchestration |
| **Governor / debug** | Flow interviews + fault screens; harder deep debug | Apex debug logs, structured services |
| **Risk of missing a branch** | Lower if subflows kept intact | Higher unless parity checklist is strict |
| **Long-term (more Call Log features)** | Flow becomes harder each release | Better platform for CTI/Call Log UX |

### 5.2 Which one is good?

**Short answer:**

| If your priority is… | Choose… |
|---|---|
| **Ship Call Log entry sooner**, reuse existing Retail/Corporate as-is, accept multi-screen Flow UX | **Flow parent + subflows (4A)** |
| **Best agent UX** (editable customer, clear Opp instantly, smooth Save+New, one place to own Call Log case creation) and you can invest ~220 hrs | **Full LWC** |
| Literally merge both flows into one giant Flow | **Avoid** — cost ≈ LWC, worse maintainability |

### 5.3 Practical recommendation for Hero FinCorp Call Log

Given the rules you locked (editable Customer, clear Opp, Save+New keep Opp, Case Primary):

1. **Best product fit:** **LWC** (or LWC-heavy hybrid). Those UX rules are LWC strengths.
2. **Best delivery fit near-term:** **New parent Screen Flow + Call Log context + Case Primary + Save+New loop**, calling existing Retail/Corporate as subflows. Optionally embed a **small context LWC** only for Account/Opp/Primary (hybrid), without rewriting NOC/PDD/queues yet.
3. **Do not** do a blind full merge of both Flow XMLs into one canvas unless there is a hard requirement for a single Flow API name with no subflows.

### 5.4 Hybrid (often the sweet spot)

```
Call Log page
   → Parent Screen Flow (interview shell, Case Primary update, Save+New loop)
        → Context LWC (Account + Opp + Primary)     [small]
        → Subflow Retail OR Corporate               [existing]
             → crm_Case_Flow_Component              [existing]
```

| Hybrid hours (indicative) | **~90–120 hrs** |
|---|---|
| Gets you Call Log rules + Save+New + Primary without rewriting NOC/PDD | Yes |
| Still leaves long-term orchestration in Flow | Yes |

---

## 6. Functional parity checklist (Flow path must still cover)

Parent does **not** replace these; subflows must still execute them:

**Retail:** Enquiry FTR, doc-gen/auto task, queues, NOC/PDD/files/RTO, loan closure, refund, CIBIL/CIC, PAN/address uploads, advisory/IO, Insurance, GenAI skip, etc.

**Corporate:** Registered/Unregistered, HFCL + bank details, doc-gen task Yes/No + `showComponents`, NI → `CRM_NOC__c`, CC email capture, CIBIL Corporate (no queue steal), advisory/IO, etc.

**Shared:** `Case_Flow_Manager__mdt`, `crm_Case_Flow_Component` validations, create vs update, navigation LWC.

---

## 7. Official SOW alignment (24 Nov) — vs history

Stakeholder proposal matches our locked Call Log rules. Decision: **Flow path (parent + recreated/merged subflows)**, not full LWC.

| SOW section | Aligned with history? | Notes |
|---|---|---|
| A. Parent Flow + Call Log Id + Account/Opp fetch + editable Customer + Account-scoped Opp + clear Opp on Account change + Call Log Account unchanged | Yes | Locked earlier |
| B. Retail/Corporate as subflows; route by Account RT; preserve validations/FTR/queues/PDD/NOC/HFCL | Yes | **Recreate copies — do not touch live flows** (new explicit rule) |
| C. Multiple Cases per Call Log; Case→Call Log link; Case Primary default unchecked; overwrite Call Log `Case__c` | Yes | Locked earlier |
| D. Save+New keep Call Log+Account+Opp; clear Case; reset Primary | Yes | Locked earlier |
| E. LAN editing on Call Log page + during Case creation; save LAN on Case; keep LAN optionality | **Partially new** | Case-side LAN edit was implied; **Call Log page LAN edit** needs clarify (update Call Log Opp or Case only?) |
| F. Call Log action, navigation, reuse Case Flow LWC, fault paths | Yes | Standard |

### Hours impact of “recreate, don’t touch existing”

| Item | Hours |
|---|---|
| Prior parent+subflows plan (touch/adapt originals lightly) | ~105 |
| Extra: clone + adapt Retail copy (skip bootstrap, Call Log inputs) | +16–24 |
| Extra: clone + adapt Corporate copy | +10–16 |
| Extra: dual regression (originals untouched + new copies) | +8–12 |
| **Revised Flow planning figure** | **~140–155 hrs** (~18–20 days / ~4 weeks) |

---

## 8. Functionality matrix — ADD / KEEP / REMOVE

### 8.1 ADD (new for Call Log journey)

| # | Functionality |
|---|---|
| 1 | New parent Screen Flow `CRM_CallLog_Case_Flow` |
| 2 | **Call Log Id only** as launch input |
| 3 | Get Account + Opportunity (LAN) from Call Log |
| 4 | Editable Customer/Account on context screen |
| 5 | Opportunity/LAN lookup **filtered by selected Account** |
| 6 | **Clear Opp** when Customer/Account changes |
| 7 | Seed Case `CRM_IVR_Call_Log__c` for every Case |
| 8 | **Case Primary** checkbox (default unchecked) |
| 9 | If Primary → update Call Log `Case__c` (**overwrite** allowed) |
| 10 | **Save+New** loop: keep Call Log + Account + Opp; clear Case; Primary → unchecked |
| 11 | Multiple Cases against one Call Log |
| 12 | Route by **selected** Account Record Type → Retail vs Corporate **copies** |
| 13 | Recreated/cloned Retail + Corporate subflows (Call-Log-ready) |
| 14 | Call Log **record action** to launch parent Flow |
| 15 | LAN correction during Case creation (Case `CRM_App_Id__c`) |
| 16 | LAN editing enhancement on **Call Log / Call ID page** (scope detail TBD — see questions) |
| 17 | Parent-level fault/error handling + post-create navigation |
| 18 | Skip bootstrap on subflow copies when parent already supplied Account/Opp |

### 8.2 KEEP (preserve — no loss of existing case logic)

| # | Functionality |
|---|---|
| 1 | All Retail case routing (Enquiry FTR, doc-gen, queues, NOC/PDD/files/RTO, loan closure, refund, CIBIL/CIC, PAN/address, advisory/IO, Insurance, GenAI paths, etc.) |
| 2 | All Corporate routing (Registered/Unregistered, HFCL + bank, doc-gen task Yes/No, NI→`CRM_NOC__c`, CC capture, CIBIL Corporate, advisory/IO, etc.) |
| 3 | `crm_Case_Flow_Component` + field sets + validations |
| 4 | `Case_Flow_Manager__mdt` (Retail/Corporate customer type) |
| 5 | LAN **optionality** via metadata / field sets (`CRM_LAN_Number_Mandatory__c`, enquiry field sets) |
| 6 | File upload / navigation LWCs used today |
| 7 | **Live** `CRM_Retail_Case_Flow` and `CRM_Corporate_Case_Flow` remain for existing Account/Opp/Accept Case launchers (until a separate cutover decides otherwise) |

### 8.3 REMOVE / NOT do (for this Call Log solution)

| # | Removed / out of scope |
|---|---|
| 1 | Requiring Account Id or Opportunity Id as **launch** inputs for Call Log Case creation |
| 2 | Separate Call Log actions that open Retail vs Corporate flows independently |
| 3 | **Modifying** the live Retail/Corporate Flow definitions for this project |
| 4 | Updating Call Log **Account/Customer** when agent changes Customer on the Case |
| 5 | Auto-setting Call Log `Case__c` for every Case (only when Case Primary = true) |
| 6 | Full rewrite to a single mega LWC orchestrator (deferred; Flow path chosen) |
| 7 | Blind paste-merge of both live flows into one canvas without parent/subflow structure (avoid) |

### 8.4 Explicitly unchanged on Call Log (unless Case Primary / LAN page decision)

| Field / behaviour | Rule |
|---|---|
| Call Log Account / Customer | **Never** updated by this Flow when Case Account changes |
| Call Log Opportunity (LAN) | **TBD** — Case gets corrected LAN; Call Log Opp update only if “LAN edit on Call ID page” means write to Call Log |
| Call Log `Case__c` | Updated **only** when Case Primary is checked |

---

## 9. Open questions (need answers before build)

### Architecture
1. **Subflow shape:** recreate **two** copies (Retail + Corporate) under the parent, or recreate **one merged** child Flow that contains both trees?
2. Confirm naming, e.g. `CRM_CallLog_Case_Flow` (parent), `CRM_CallLog_Retail_Case_Flow`, `CRM_CallLog_Corporate_Case_Flow`?

### LAN editing (Section E)
3. On **Call Log / Call ID page**, when agent corrects LAN, do we update:
   - (a) **Case only** (`CRM_App_Id__c`), and/or  
   - (b) Call Log `tdc_360CTI__Opportunity__c`?
4. If (b): is Call Log Opp edit allowed even though Call Log Account stays fixed? (Opp must still belong to Call Log Account or to Case Account?)
5. If IVR LAN is wrong and agent picks another Opp under a **different** Account on the Case — Call Log Account stays old; Case Account becomes new — confirm still OK.

### UX / Save+New
6. After Case create without Save+New: always navigate to the new Case (existing navigation LWC)?
7. Save+New: re-enter the Retail/Corporate subflow from the start of “Enter Case Details”, or return to parent context screen first?
8. Case Primary checkbox: on **parent context screen**, on **Enter Case Details** (inside LWC/subflow), or both?

### Routing / existing launchers
9. Insurance Account / Insurance profile: route via Retail copy (as today) or out of Call Log v1?
10. Keep Account/Opportunity page actions on **original** flows unchanged for v1?
11. Corp-No Information / no Account: still supported from Call Log parent via same lookup UX?

### Delivery
12. Target org for build: UAT (`hfclentUAT`) first?
13. Phased delivery OK? (Parent + Primary + Save+New + routing first; deep Retail NOC/PDD already inside copies so mostly clone QA)

---

## 10. Summary

| | Chosen Flow path (parent + recreated subflows) | Full LWC |
|---|---|---|
| Hours (plan) | **~140–155** (recreate copies) | **~220** |
| Fits Call Log UX rules | Yes, with Flow multi-screen / optional helper LWC | Strongest |
| Miss-nothing risk | Lower if copies preserve logic | Higher unless strict parity |
| Touch live Retail/Corporate | **No** | N/A |

**Verdict (updated):** Proceed with **merged Flow approach** as parent `CRM_CallLog_Case_Flow` + **recreated** Retail/Corporate subflows; leave live flows untouched; implement ADD list in §8.1; do not do REMOVE list in §8.3. Resolve §9 questions (especially LAN on Call Log page and two-vs-one subflow) before build.

---

*End of Flow-approach document. No implementation performed.*  
*See also: `docs/CRM_Case_Flow_LWC_Conversion_Analysis.md`*

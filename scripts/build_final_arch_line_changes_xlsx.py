import subprocess
from openpyxl import Workbook
from openpyxl.styles import Font, PatternFill, Alignment, Border, Side
from pathlib import Path

repo = Path(r'c:\Users\Nitin Gupta\SandFincorp')
files = [
    'force-app/main/default/classes/CRM_CallLogTriggerHandler.cls',
    'force-app/main/default/classes/CRM_CallLogTriggerHandlerTest.cls',
    'force-app/main/default/classes/CRM_CallLogCaseQueueable.cls',
    'force-app/main/default/classes/CRM_CaseTriggerExecution.cls',
    'force-app/main/default/classes/CRM_CaseTriggerHandler.cls',
    'force-app/main/default/flows/CRM_Case_Primary_Update_Call_Log.flow-meta.xml',
]
diff = subprocess.check_output(
    ['git', 'diff', 'HEAD', '--'] + files,
    cwd=repo,
    text=True,
    encoding='utf-8',
    errors='replace',
)

flow_path = repo / 'force-app/main/default/flows/CRM_Case_Primary_Update_Call_Log.flow-meta.xml'
tracked = subprocess.run(
    ['git', 'ls-files', '--error-unmatch', str(flow_path.relative_to(repo))],
    cwd=repo,
    capture_output=True,
)
if flow_path.exists() and tracked.returncode != 0:
    flow_text = flow_path.read_text(encoding='utf-8', errors='replace')
    lines = flow_text.splitlines()
    diff += (
        '\ndiff --git a/force-app/main/default/flows/CRM_Case_Primary_Update_Call_Log.flow-meta.xml '
        'b/force-app/main/default/flows/CRM_Case_Primary_Update_Call_Log.flow-meta.xml\n'
        'new file mode 100644\n'
        '--- /dev/null\n'
        '+++ b/force-app/main/default/flows/CRM_Case_Primary_Update_Call_Log.flow-meta.xml\n'
        f'@@ -0,0 +1,{len(lines)} @@\n'
    )
    for line in lines:
        diff += '+' + line + '\n'

rows = []
current_file = None
old_ln = new_ln = None
hunk_header = ''

for line in diff.splitlines():
    if line.startswith('diff --git'):
        current_file = None
        continue
    if line.startswith('+++ b/'):
        current_file = line[6:]
        continue
    if line.startswith('@@'):
        hunk_header = line
        try:
            parts = line.split(' ')
            old_part = parts[1]
            new_part = parts[2]
            old_ln = int(old_part.split(',')[0][1:]) if old_part != '-0,0' else None
            new_ln = int(new_part.split(',')[0][1:]) if not new_part.startswith('+0') else 1
        except Exception:
            old_ln = new_ln = None
        continue
    if current_file is None:
        continue
    if line.startswith('\\'):
        continue
    if line.startswith('+') and not line.startswith('+++'):
        rows.append({
            'file': current_file.split('/')[-1],
            'change': 'ADDED',
            'old_line': '',
            'new_line': new_ln,
            'before': '',
            'after': line[1:],
            'hunk': hunk_header,
        })
        if new_ln is not None:
            new_ln += 1
    elif line.startswith('-') and not line.startswith('---'):
        rows.append({
            'file': current_file.split('/')[-1],
            'change': 'REMOVED',
            'old_line': old_ln,
            'new_line': '',
            'before': line[1:],
            'after': '',
            'hunk': hunk_header,
        })
        if old_ln is not None:
            old_ln += 1
    elif line.startswith(' '):
        if old_ln is not None:
            old_ln += 1
        if new_ln is not None:
            new_ln += 1

paired = []
i = 0
while i < len(rows):
    r = rows[i]
    if (
        r['change'] == 'REMOVED'
        and i + 1 < len(rows)
        and rows[i + 1]['change'] == 'ADDED'
        and rows[i + 1]['file'] == r['file']
        and rows[i + 1]['hunk'] == r['hunk']
    ):
        a = rows[i + 1]
        paired.append({
            'file': r['file'],
            'change': 'MODIFIED',
            'old_line': r['old_line'],
            'new_line': a['new_line'],
            'before': r['before'],
            'after': a['after'],
            'hunk': r['hunk'],
        })
        i += 2
    else:
        paired.append(r)
        i += 1

wb = Workbook()
header_font = Font(name='Arial', bold=True, size=11, color='FFFFFF')
body_font = Font(name='Arial', size=10)
title_font = Font(name='Arial', bold=True, size=14)
header_fill = PatternFill('solid', fgColor='1F4E79')
add_fill = PatternFill('solid', fgColor='C6EFCE')
rem_fill = PatternFill('solid', fgColor='FFC7CE')
mod_fill = PatternFill('solid', fgColor='FFEB9C')
side = Side(style='thin', color='B0B0B0')
thin = Border(left=side, right=side, top=side, bottom=side)

ws = wb.active
ws.title = 'Summary'
ws['A1'] = 'CRM Call Log architecture — final old vs new (Case trigger stamp)'
ws['A1'].font = title_font
ws.merge_cells('A1:F1')
ws['A2'] = (
    'Baseline: git HEAD + working tree. Call Log.Case__c stamped from Case Apex '
    '(applyCasePrimaryToCallLog). Flow CRM_Case_Primary_Update_Call_Log is Obsolete. '
    'Queueable unused on live path. Task WhatId restore + Account/Opp protect rules kept.'
)
ws['A2'].font = Font(name='Arial', size=9, italic=True)
ws.merge_cells('A2:F2')

summary_blocks = [
    (
        'ADDED',
        'CRM_CaseTriggerExecution.applyCasePrimaryToCallLog',
        'Case after-insert/update: if CRM_Case_Primary__c=true and CRM_IVR_Call_Log__c set → Call Log.Case__c = Case Id.',
        'Flow replacement (same entry filters as CRM_Case_Primary_Update_Call_Log). No Call Log self-DML.',
    ),
    (
        'ADDED',
        'CRM_CaseTriggerHandler AfterInsert / AfterUpdate wire-up',
        'Calls applyCasePrimaryToCallLog on Case after-save (existing Case trigger path).',
        'Only new method + 2 call sites; other Case trigger logic unchanged.',
    ),
    (
        'ADDED',
        'CRM_Case_Primary__c on IVR Case (buildCase)',
        'Primary Case flagged via CaseBuildRequest.isPrimary + resolvePrimaryMultiCaseTemplateKey.',
        'Agent Transferred preferred; else last multi-case key (no list indexing).',
    ),
    (
        'ADDED',
        'clearStalePrimaryFlags',
        'Clears other Cases Primary=true for same Call Log before new primary.',
        'Prevents multiple primary Cases when Agent Transferred arrives later.',
    ),
    (
        'ADDED',
        'shouldRepointCtiTask + repointCtiTasksToPrimaryCase',
        'Cross-object Task.WhatId = primary Case when Related_Task_Id present.',
        'Skips Account+001 and Opportunity+006 protect rules (same as old link path).',
    ),
    (
        'ADDED',
        'CaseBuildRequest wrapper',
        'buildCase(request) with opp/log/template/dates/key/isPrimary.',
        'Replaces long argument list and stamp flag index lists.',
    ),
    (
        'ADDED',
        'Fail-closed Case insert / primary mark / Task',
        'Log to CRM_Integration_Log__c then rethrow.',
        'Before: catch+log and continue (partial success).',
    ),
    (
        'REMOVED',
        'Active Flow CRM_Case_Primary_Update_Call_Log',
        'Flow set to Obsolete; stamp moved to Case trigger method.',
        'Avoids double stamp; Case Apex is the owner of Call Log.Case__c.',
    ),
    (
        'REMOVED',
        'applyCallLogCaseLinks Call Log update',
        'No more update callLogLinks from Call Log after-update.',
        'Call Log.Case__c owned by Case trigger (applyCasePrimaryToCallLog).',
    ),
    (
        'REMOVED',
        'buildCallLogCaseLink',
        'No longer builds Call Log Case__c / Related_* update rows.',
        'Dead after Case Apex owns Case__c stamp.',
    ),
    (
        'REMOVED',
        'shouldOverrideCtiRelatedFields (old)',
        'Removed with Call Log Related_* write path.',
        'Protect logic restored only for Task via shouldRepointCtiTask.',
    ),
    (
        'REMOVED',
        'bypassCallLogAfterUpdate',
        'Bypass only existed for Call Log self-DML re-entry.',
        'No longer needed; Case__c stamp is cross-object from Case trigger.',
    ),
    (
        'REMOVED',
        'CTI_RELATED_OBJECT_* constants + DOCUMENT_GENERATION_RT_ID comment',
        'Unused after Related_* write path removed.',
        'Cleanup / noise removal.',
    ),
    (
        'UNCHANGED',
        'Call Log Account / Opportunity lookups + Related Account/Opp',
        'Not written by Call Log handler (same as protected path before).',
        '360 CTI values remain; only Case__c is stamped via Case trigger.',
    ),
    (
        'UNCHANGED',
        'CRM_CallLogCaseQueueable',
        'Not used on the normal Call Log after-update Case-create path.',
        'Comments only; live stamp is Case trigger, not Queueable.',
    ),
]

headers = ['Type', 'Item', 'What (new / current)', 'Why / before']
for col, h in enumerate(headers, 1):
    cell = ws.cell(3, col, h)
    cell.font = header_font
    cell.fill = header_fill
    cell.alignment = Alignment(wrap_text=True, vertical='center')

for r_idx, block in enumerate(summary_blocks, 4):
    for c_idx, val in enumerate(block, 1):
        cell = ws.cell(r_idx, c_idx, val)
        cell.font = body_font
        cell.alignment = Alignment(wrap_text=True, vertical='top')
        cell.border = thin
        if c_idx == 1:
            if val == 'ADDED':
                cell.fill = add_fill
            elif val == 'REMOVED':
                cell.fill = rem_fill
            else:
                cell.fill = mod_fill

ws.column_dimensions['A'].width = 12
ws.column_dimensions['B'].width = 42
ws.column_dimensions['C'].width = 72
ws.column_dimensions['D'].width = 72
for row in range(4, 4 + len(summary_blocks)):
    ws.row_dimensions[row].height = 48

ws2 = wb.create_sheet('Line_Changes')
line_headers = [
    'File', 'Change', 'Old Line No', 'New Line No',
    'Before (removed / previous)', 'After (added / new)', 'Diff hunk',
]
for col, h in enumerate(line_headers, 1):
    cell = ws2.cell(1, col, h)
    cell.font = header_font
    cell.fill = header_fill
    cell.alignment = Alignment(wrap_text=True, vertical='center')

for r_idx, item in enumerate(paired, 2):
    vals = [
        item['file'],
        item['change'],
        item['old_line'] if item['old_line'] != '' else None,
        item['new_line'] if item['new_line'] != '' else None,
        item['before'] if item['before'] != '' else None,
        item['after'] if item['after'] != '' else None,
        item['hunk'],
    ]
    for c_idx, val in enumerate(vals, 1):
        cell = ws2.cell(r_idx, c_idx, val)
        cell.font = body_font
        cell.alignment = Alignment(wrap_text=True, vertical='top')
        cell.border = thin
        if c_idx == 2:
            if item['change'] == 'ADDED':
                cell.fill = add_fill
            elif item['change'] == 'REMOVED':
                cell.fill = rem_fill
            else:
                cell.fill = mod_fill

ws2.column_dimensions['A'].width = 40
ws2.column_dimensions['B'].width = 12
ws2.column_dimensions['C'].width = 12
ws2.column_dimensions['D'].width = 12
ws2.column_dimensions['E'].width = 70
ws2.column_dimensions['F'].width = 70
ws2.column_dimensions['G'].width = 36
ws2.auto_filter.ref = f'A1:G{max(len(paired), 1) + 1}'
ws2.freeze_panes = 'A2'

ws3 = wb.create_sheet('Added_Removed')
ws3['A1'] = 'Quick checklist — Added'
ws3['A1'].font = Font(name='Arial', bold=True, size=12)
ws3['C1'] = 'Quick checklist — Removed'
ws3['C1'].font = Font(name='Arial', bold=True, size=12)
added = [
    'CRM_CaseTriggerExecution.applyCasePrimaryToCallLog (Flow replacement)',
    'CRM_CaseTriggerHandler AfterInsert/AfterUpdate call sites',
    'CRM_Case_Primary__c set in buildCase',
    'resolvePrimaryMultiCaseTemplateKey',
    'clearStalePrimaryFlags',
    'shouldRepointCtiTask',
    'repointCtiTasksToPrimaryCase (Task.WhatId)',
    'CaseBuildRequest + isPrimary',
    'Fail-closed rethrow after integration log',
]
removed = [
    'Active Flow CRM_Case_Primary_Update_Call_Log (now Obsolete)',
    'Call Log self-update (update callLogLinks)',
    'buildCallLogCaseLink',
    'shouldOverrideCtiRelatedFields (old Related_* writer)',
    'applyCallLogCaseLinks (old combined method)',
    'bypassCallLogAfterUpdate',
    'CTI_RELATED_OBJECT_* constants',
    'DOCUMENT_GENERATION_RT_ID hardcoded comment',
    'Writing Related_Object / Related_Object_Id on Call Log',
    'Queueable on live Case-create / Case__c stamp path',
]
for i, text in enumerate(added, 3):
    ws3.cell(i, 1, 'ADDED').font = body_font
    ws3.cell(i, 1).fill = add_fill
    ws3.cell(i, 2, text).font = body_font
    ws3.cell(i, 1).border = thin
    ws3.cell(i, 2).border = thin
for i, text in enumerate(removed, 3):
    ws3.cell(i, 3, 'REMOVED').font = body_font
    ws3.cell(i, 3).fill = rem_fill
    ws3.cell(i, 4, text).font = body_font
    ws3.cell(i, 3).border = thin
    ws3.cell(i, 4).border = thin
ws3.column_dimensions['A'].width = 10
ws3.column_dimensions['B'].width = 55
ws3.column_dimensions['C'].width = 10
ws3.column_dimensions['D'].width = 60

out = repo / 'CRM_CallLog_Final_Architecture_Line_Changes.xlsx'
wb.save(out)
counts = {k: sum(1 for x in paired if x['change'] == k) for k in ('ADDED', 'REMOVED', 'MODIFIED')}
print(f'Wrote {out}')
print(f'Line change rows: {len(paired)}')
print('Counts:', counts)

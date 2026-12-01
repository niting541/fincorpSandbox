import subprocess
from openpyxl import Workbook
from openpyxl.styles import Font, PatternFill, Alignment, Border, Side
from pathlib import Path

repo = Path(r'c:\Users\Nitin Gupta\SandFincorp')
files = [
    'force-app/main/default/classes/CRM_CallLogTriggerHandler.cls',
    'force-app/main/default/classes/CRM_CallLogTriggerHandlerTest.cls',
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
ws['A1'] = 'CRM Call Log architecture — Case trigger stamps Call Log.Case__c'
ws['A1'].font = title_font
ws.merge_cells('A1:F1')
ws['A2'] = (
    'Current: Case after-insert Apex owns Call Log.Case__c stamp (Agent Transferred preferred, else newest). '
    'No CRM_Case_Primary__c. Flow Obsolete. Deployed to hfclentUAT. Queueable not on live path.'
)
ws['A2'].font = Font(name='Arial', size=9, italic=True)
ws.merge_cells('A2:F2')

summary_blocks = [
    (
        '1',
        'Case after-insert stamp (no checkbox)',
        'ADDED',
        'CRM_CaseTriggerExecution.applyCasePrimaryToCallLog: IVR Cases with CRM_IVR_Call_Log__c → '
        'Call Log.Case__c = Agent Transferred if present, else newest Case. Wired from AfterInsert only.',
        'Replaces Primary checkbox + Flow; no Case field updates after create.',
    ),
    (
        '2',
        'Flow CRM_Case_Primary_Update_Call_Log',
        'REMOVED / Obsolete',
        'Flow status set to Obsolete so Case after-insert alone stamps Case__c.',
        'Avoids double stamp after Apex conversion.',
    ),
    (
        '3',
        'Call Log handler create + Task',
        'ADDED / MODIFIED',
        'Creates Cases with CRM_IVR_Call_Log__c; Opp/Account optional; '
        'repointCtiTasksToPrimaryCase (Account/Opp protect). No Primary checkbox; no Call Log Case__c self-update.',
        'Case__c stamp deferred to Case after-insert Apex.',
    ),
    (
        '4',
        'Queueable',
        'UNCHANGED (unused live)',
        'CRM_CallLogCaseQueueable not used on normal after-update Case-create / stamp path.',
        'Live path: Call Log handler → Case insert → Case after-insert stamp.',
    ),
]

headers = ['#', 'Change area', 'Type', 'What changed (after)', 'Why / before context']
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
        if c_idx == 3:
            text = str(val)
            if text.startswith('ADDED') and 'REMOVED' not in text:
                cell.fill = add_fill
            elif 'REMOVED' in text:
                cell.fill = rem_fill
            else:
                cell.fill = mod_fill

deploy_row = 4 + len(summary_blocks) + 1
ws.cell(deploy_row, 1, 'Deploy metadata').font = Font(name='Arial', bold=True, size=11)
for i, name in enumerate([
    'CRM_CaseTriggerExecution.cls (+ meta)',
    'CRM_CaseTriggerHandler.cls (+ meta)',
    'CRM_CallLogTriggerHandler.cls (+ meta)',
    'CRM_CallLogTriggerHandlerTest.cls (+ meta)',
    'CRM_Case_Primary_Update_Call_Log.flow-meta.xml (Obsolete)',
    'See Line_Changes for working-tree +/- vs git HEAD; Final workbook has full checklist.',
], 1):
    cell = ws.cell(deploy_row + i, 1, name)
    cell.font = Font(name='Arial', size=9, italic=(i == 6))
    ws.merge_cells(start_row=deploy_row + i, start_column=1, end_row=deploy_row + i, end_column=5)

ws.column_dimensions['A'].width = 6
ws.column_dimensions['B'].width = 40
ws.column_dimensions['C'].width = 18
ws.column_dimensions['D'].width = 72
ws.column_dimensions['E'].width = 55
for row in range(4, 4 + len(summary_blocks)):
    ws.row_dimensions[row].height = 60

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

ws3 = wb.create_sheet('Push_Checklist')
ws3['A1'] = 'Manual push checklist'
ws3['A1'].font = title_font
checklist = [
    'Confirm target org (hfclentUAT already has Case stamp method + Obsolete Flow).',
    'Deploy CRM_CaseTriggerExecution + CRM_CaseTriggerHandler.',
    'Deploy Flow as Obsolete (or leave inactive) so it does not double-stamp.',
    'Deploy Call Log handler/tests if Primary/Task changes are not yet in the org.',
    'Smoke: Call Log update creates Case with Primary=true → Call Log.Case__c stamped via Case trigger.',
    'Smoke: manual Case Primary from Call Log Case Flow also stamps Call Log.Case__c.',
    'Confirm Queueable is not required for this stamp path.',
]
ws3['A2'] = 'Step'
ws3['B2'] = 'Action'
ws3['A2'].font = header_font
ws3['A2'].fill = header_fill
ws3['B2'].font = header_font
ws3['B2'].fill = header_fill
for i, text in enumerate(checklist, 1):
    ws3.cell(i + 2, 1, i).font = body_font
    ws3.cell(i + 2, 2, text).font = body_font
    ws3.cell(i + 2, 1).border = thin
    ws3.cell(i + 2, 2).border = thin
ws3.column_dimensions['A'].width = 8
ws3.column_dimensions['B'].width = 100

out = repo / 'CRM_CallLog_Architecture_Line_Changes.xlsx'
wb.save(out)
counts = {k: sum(1 for x in paired if x['change'] == k) for k in ('ADDED', 'REMOVED', 'MODIFIED')}
print(f'Wrote {out}')
print(f'Line change rows: {len(paired)}')
print('Counts:', counts)

"""
Build Excel for CRM_CallLogTriggerHandler (+ Test) changes vs project baseline.
Only Call Log handler-related Apex — no Case trigger classes.
"""
import re
import subprocess
from pathlib import Path
from openpyxl import Workbook
from openpyxl.styles import Font, PatternFill, Alignment, Border, Side

repo = Path(r'c:\Users\Nitin Gupta\SandFincorp')
BASELINE = '791d061'
FILES = [
    'force-app/main/default/classes/CRM_CallLogTriggerHandler.cls',
    'force-app/main/default/classes/CRM_CallLogTriggerHandlerTest.cls',
]

# Curated WHY map: first matching substring in file+before+after wins
WHY_RULES = [
    (r'bypassCallLogAfterUpdate', 'REMOVED: Bypass was only for Call Log self-DML re-entry; Case__c stamp no longer updates Call Log from this handler.'),
    (r'applyCallLogCaseLinks', 'REMOVED: Old path updated Call Log.Case__c / Related_* from Call Log after-update (same-object DML). Replaced by Case Primary flag + Case-side stamp.'),
    (r'buildCallLogCaseLink', 'REMOVED: Built Call Log Case__c and Related_* rows. Dead after stamp moved off Call Log self-DML.'),
    (r'shouldOverrideCtiRelatedFields', 'REMOVED: Guarded writing Related_Object / Related_Object_Id on Call Log. Protect logic kept only for Task via shouldRepointCtiTask.'),
    (r'CTI_RELATED_OBJECT_', 'REMOVED: Constants only used by Related_* Call Log write path.'),
    (r'DOCUMENT_GENERATION_RT_ID', 'REMOVED: Unused hardcoded RT Id comment / noise after Related_* cleanup.'),
    (r'CaseBuildRequest', 'ADDED/MODIFIED: Wrapper for buildCase args (opp, log, template, dates, key, isPrimary) — shorter call sites, no index lists.'),
    (r'isPrimary', 'ADDED: Marks which Case is primary for the Call Log so Case__c can be stamped from Case side.'),
    (r'CRM_Case_Primary__c', 'ADDED: Case field set true on the primary IVR Case; Call Log.Case__c is stamped outside this handler (Case after-save).'),
    (r'clearStalePrimaryFlags', 'ADDED: Clears other Cases Primary=true for same Call Log so only one primary remains (e.g. Agent Transferred later).'),
    (r'resolvePrimaryMultiCaseTemplateKey', 'ADDED: Chooses primary multi-case template — Agent Transferred preferred, else last multi-case key (no list indexing).'),
    (r'shouldRepointCtiTask', 'ADDED: Decide whether Task.WhatId may move to primary Case; skips Account+001 and Opportunity+006.'),
    (r'repointCtiTasksToPrimaryCase', 'ADDED: Cross-object Task.WhatId = primary Case Id when Related_Task_Id present and protect rules allow.'),
    (r'buildCase\(', 'MODIFIED: buildCase now takes CaseBuildRequest and can set CRM_Case_Primary__c.'),
    (r'fail-closed|rethrow|CRM_Integration_Log__c', 'MODIFIED: Fail-closed — log then rethrow on Case insert / primary / Task failures (was catch+continue).'),
    (r'Queueable|CRM_CallLogCaseQueueable', 'UNCHANGED live path: Queueable not used for normal Case create / Case__c stamp.'),
    (r'Case__c', 'Call Log.Case__c: no longer written by this handler; primary Case flag drives external stamp.'),
    (r'@description|header|Call Log', 'MODIFIED: Class header / docs describe Primary flag and that Case__c is not stamped here.'),
    (r'Test|assert|@isTest', 'TEST: Align unit tests with Primary flag, Task repoint, and removal of Call Log self-DML bypass.'),
]

SUMMARY_BLOCKS = [
    (
        'ADDED',
        'CaseBuildRequest + buildCase(request)',
        'Private request wrapper; buildCase sets fields including CRM_Case_Primary__c when isPrimary=true.',
        'Replace long argument lists and remove stamp-index lists; keep Case field mapping clear.',
    ),
    (
        'ADDED',
        'CRM_Case_Primary__c on primary Case',
        'Primary Case flagged at create / mark-existing; Agent Transferred preferred via resolvePrimaryMultiCaseTemplateKey.',
        'Call Log.Case__c must stay populated without same-object Call Log update from this handler.',
    ),
    (
        'ADDED',
        'clearStalePrimaryFlags',
        'Before setting a new primary, clear Primary=true on other Cases for the same Call Log.',
        'Only one primary Case per Call Log when later Agent Transferred / multi-case arrives.',
    ),
    (
        'ADDED',
        'shouldRepointCtiTask + repointCtiTasksToPrimaryCase',
        'After Cases created, Task.WhatId → primary Case when Related_Task_Id set; skip Account/001 and Opp/006.',
        'Restore Task linking that used to live in applyCallLogCaseLinks, without writing Call Log Related_*.',
    ),
    (
        'ADDED',
        'Fail-closed insert / primary / Task',
        'On DML failure: write CRM_Integration_Log__c then rethrow.',
        'Avoid silent partial success (Cases missing, Primary missing, Task not moved).',
    ),
    (
        'REMOVED',
        'applyCallLogCaseLinks + Call Log self-update',
        'No update of Call Log rows from Call Log afterUpdate for Case__c / Related_*.',
        'Reviewer / best practice: do not same-object-update Call Log to stamp Case__c; set Primary on Case instead.',
    ),
    (
        'REMOVED',
        'buildCallLogCaseLink',
        'Helper that built Call Log Case__c + Related_* update sObjects.',
        'Dead once Case__c stamp left this handler.',
    ),
    (
        'REMOVED',
        'shouldOverrideCtiRelatedFields + CTI_RELATED_OBJECT_*',
        'Old guards/constants for writing Related_Object / Related_Object_Id on Call Log.',
        'Related Account/Opp left for 360 CTI; protect rules kept only for Task.',
    ),
    (
        'REMOVED',
        'bypassCallLogAfterUpdate',
        'Static bypass around Call Log self-DML so afterUpdate did not re-run Case create.',
        'No longer needed without Call Log self-update from this handler.',
    ),
    (
        'ADDED',
        'Opportunity / Account optional on Case create',
        'Opp, Account, Related Task/Object do not gate Case create. If Opp present → CRM_App_Id__c + Account; else Account from Call Log Account when set; else create without.',
        'New Loan / product-loan often has no Opportunity; Case create must not depend on Opp/Account/related.',
    ),
    (
        'UNCHANGED',
        'CTI Related Account/Opp fields on Call Log',
        'This handler still does not overwrite CTI Related_Object / Related_Object_Id.',
        'Preserve CTI values; Task WhatId only when Related Task present and not protected.',
    ),
    (
        'NOTE',
        'Case ↔ Call Log linking',
        'Every Case gets CRM_IVR_Call_Log__c = Call Log Id. Primary Case (CRM_Case_Primary__c) stamps Call Log.Case__c via Case after-save Apex.',
        'Same-object Call Log DML removed from Call Log trigger; Flow Obsolete.',
    ),
]


METHOD_DECL = re.compile(
    r'^\s*(?:@[\w]+\s+)*'
    r'(?:public|private|global|protected)\s+'
    r'(?:static\s+)?'
    r'(?:override\s+)?'
    r'(?:[\w.<>,\s\[\]]+?)\s+'
    r'(\w+)\s*\(',
    re.M,
)
INNER_CLASS = re.compile(
    r'^\s*(?:public|private|global|protected)\s+(?:static\s+)?class\s+(\w+)',
    re.M,
)
CLASS_LEVEL = '(class header / fields / constants)'


def build_line_method_map(source: str) -> dict:
    """Map 1-based line number -> method or inner-class name."""
    lines = source.splitlines()
    starts = []  # (line_no_1based, name)
    for m in INNER_CLASS.finditer(source):
        line_no = source[: m.start()].count('\n') + 1
        starts.append((line_no, f'{m.group(1)} (inner class)'))
    for m in METHOD_DECL.finditer(source):
        name = m.group(1)
        if name in ('if', 'for', 'while', 'switch', 'catch'):
            continue
        line_no = source[: m.start()].count('\n') + 1
        starts.append((line_no, name))
    starts.sort(key=lambda x: x[0])

    mapping = {}
    current = CLASS_LEVEL
    idx = 0
    for ln in range(1, len(lines) + 1):
        while idx < len(starts) and starts[idx][0] <= ln:
            current = starts[idx][1]
            idx += 1
        mapping[ln] = current
    return mapping


def load_version(path: str, rev=None) -> str:
    if rev is None:
        return (repo / path).read_text(encoding='utf-8', errors='replace')
    return subprocess.check_output(
        ['git', 'show', f'{rev}:{path}'],
        cwd=repo,
        text=True,
        encoding='utf-8',
        errors='replace',
    )


def method_for_row(item: dict, old_maps: dict, new_maps: dict) -> str:
    fname = item['file']
    path = next((p for p in FILES if p.endswith(fname)), None)
    if path is None:
        return CLASS_LEVEL
    # Prefer new-file method for ADDED/MODIFIED; old-file for REMOVED
    if item['change'] in ('ADDED', 'MODIFIED') and item.get('new_line'):
        return new_maps.get(path, {}).get(item['new_line'], CLASS_LEVEL)
    if item.get('old_line'):
        return old_maps.get(path, {}).get(item['old_line'], CLASS_LEVEL)
    if item.get('new_line'):
        return new_maps.get(path, {}).get(item['new_line'], CLASS_LEVEL)
    # Fallback: infer from code text (useful for fully deleted methods)
    blob = f"{item.get('before','')}\n{item.get('after','')}"
    for pattern, label in [
        (r'applyCallLogCaseLinks', 'applyCallLogCaseLinks'),
        (r'buildCallLogCaseLink', 'buildCallLogCaseLink'),
        (r'shouldOverrideCtiRelatedFields', 'shouldOverrideCtiRelatedFields'),
        (r'bypassCallLogAfterUpdate', 'bypassCallLogAfterUpdate / afterUpdate'),
        (r'CaseBuildRequest', 'CaseBuildRequest (inner class)'),
        (r'clearStalePrimaryFlags', 'clearStalePrimaryFlags'),
        (r'resolvePrimaryMultiCaseTemplateKey', 'resolvePrimaryMultiCaseTemplateKey'),
        (r'shouldRepointCtiTask', 'shouldRepointCtiTask'),
        (r'repointCtiTasksToPrimaryCase', 'repointCtiTasksToPrimaryCase'),
        (r'\bbuildCase\b', 'buildCase'),
        (r'processCallLogsForCases', 'processCallLogsForCases'),
        (r'afterUpdate', 'afterUpdate'),
    ]:
        if re.search(pattern, blob):
            return label
    return CLASS_LEVEL


def why_for(file_name: str, before: str, after: str) -> str:
    blob = f'{file_name}\n{before}\n{after}'
    for pattern, reason in WHY_RULES:
        if re.search(pattern, blob, re.I):
            return reason
    if 'Test' in file_name:
        return 'TEST: Support / adjust coverage for Call Log handler behavior change.'
    return 'MODIFIED: Supporting change for Primary / Task / CaseBuildRequest architecture.'


def is_comment_only_line(text: str) -> bool:
    """True if the code line is only an Apex/Java-style comment (or blank)."""
    if text is None:
        return True
    s = text.strip()
    if not s:
        return True
    # full-line // or /* ... */ or javadoc / * continuation
    if re.match(r'^//', s):
        return True
    if re.match(r'^/\*\*?.*\*/$', s, re.S):
        return True
    if re.match(r'^/\*\*?$', s) or s == '*/':
        return True
    if re.match(r'^\*', s):  # * ... javadoc body
        return True
    return False


def is_comment_only_change(item: dict) -> bool:
    """Drop rows that are only comment/doc changes (no executable code)."""
    before = item.get('before') or ''
    after = item.get('after') or ''
    change = item.get('change')
    if change == 'ADDED':
        return is_comment_only_line(after)
    if change == 'REMOVED':
        return is_comment_only_line(before)
    if change == 'MODIFIED':
        # drop pure comment edits; also drop comment↔code noise where either side is only a comment
        if is_comment_only_line(before) and is_comment_only_line(after):
            return True
        if is_comment_only_line(before) or is_comment_only_line(after):
            return True
    return False


def parse_diff(diff_text: str):
    rows = []
    current_file = None
    old_ln = new_ln = None
    hunk_header = ''
    for line in diff_text.splitlines():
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
                old_part, new_part = parts[1], parts[2]
                old_ln = int(old_part.split(',')[0][1:]) if old_part != '-0,0' else None
                new_ln = int(new_part.split(',')[0][1:]) if not new_part.startswith('+0') else 1
            except Exception:
                old_ln = new_ln = None
            continue
        if current_file is None:
            continue
        if line.startswith('\\'):
            continue
        fname = current_file.split('/')[-1]
        if line.startswith('+') and not line.startswith('+++'):
            rows.append({
                'file': fname,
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
                'file': fname,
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

    return paired


def style_type_cell(cell, change: str):
    if change == 'ADDED' or (isinstance(change, str) and change.startswith('ADDED')):
        cell.fill = add_fill
    elif change == 'REMOVED' or (isinstance(change, str) and 'REMOVED' in change):
        cell.fill = rem_fill
    elif change == 'NOTE':
        cell.fill = note_fill
    else:
        cell.fill = mod_fill


diff = subprocess.check_output(
    ['git', 'diff', f'{BASELINE}...HEAD', '--'] + FILES,
    cwd=repo,
    text=True,
    encoding='utf-8',
    errors='replace',
)
paired = parse_diff(diff)

old_maps = {}
new_maps = {}
for path in FILES:
    old_maps[path] = build_line_method_map(load_version(path, BASELINE))
    new_maps[path] = build_line_method_map(load_version(path, None))

for item in paired:
    item['why'] = why_for(item['file'], item['before'], item['after'])
    item['method'] = method_for_row(item, old_maps, new_maps)

# Prefer new method name when MODIFIED spans rename-ish context
for item in paired:
    if item['change'] == 'MODIFIED' and item.get('new_line'):
        path = next((p for p in FILES if p.endswith(item['file'])), None)
        if path:
            item['method'] = new_maps.get(path, {}).get(item['new_line'], item['method'])

# Exclude comment-only / blank doc lines from Excel
before_count = len(paired)
paired = [item for item in paired if not is_comment_only_change(item)]
print(f'Filtered comment-only rows: {before_count - len(paired)} (kept {len(paired)})')

wb = Workbook()
header_font = Font(name='Arial', bold=True, size=11, color='FFFFFF')
body_font = Font(name='Arial', size=10)
title_font = Font(name='Arial', bold=True, size=14)
header_fill = PatternFill('solid', fgColor='1F4E79')
add_fill = PatternFill('solid', fgColor='C6EFCE')
rem_fill = PatternFill('solid', fgColor='FFC7CE')
mod_fill = PatternFill('solid', fgColor='FFEB9C')
note_fill = PatternFill('solid', fgColor='DDEBF7')
side = Side(style='thin', color='B0B0B0')
thin = Border(left=side, right=side, top=side, bottom=side)

# --- Summary ---
ws = wb.active
ws.title = 'Summary'
ws['A1'] = 'CRM_CallLogTriggerHandler — line changes (today’s architecture)'
ws['A1'].font = title_font
ws.merge_cells('A1:E1')
ws['A2'] = (
    f'Scope: CRM_CallLogTriggerHandler.cls + CRM_CallLogTriggerHandlerTest.cls only. '
    f'Baseline: git {BASELINE} (initial commit) → HEAD. '
    f'Comment-only / blank doc lines excluded. Case trigger / Flow classes not included.'
)
ws['A2'].font = Font(name='Arial', size=9, italic=True)
ws.merge_cells('A2:E2')

headers = ['Type', 'Item', 'What changed', 'Why']
for col, h in enumerate(headers, 1):
    cell = ws.cell(3, col, h)
    cell.font = header_font
    cell.fill = header_fill
    cell.alignment = Alignment(wrap_text=True, vertical='center')

for r_idx, block in enumerate(SUMMARY_BLOCKS, 4):
    for c_idx, val in enumerate(block, 1):
        cell = ws.cell(r_idx, c_idx, val)
        cell.font = body_font
        cell.alignment = Alignment(wrap_text=True, vertical='top')
        cell.border = thin
        if c_idx == 1:
            style_type_cell(cell, val)

counts = {k: sum(1 for x in paired if x['change'] == k) for k in ('ADDED', 'REMOVED', 'MODIFIED')}
stats_row = 4 + len(SUMMARY_BLOCKS) + 1
ws.cell(stats_row, 1, 'Line_Changes totals').font = Font(name='Arial', bold=True, size=11)
ws.cell(stats_row + 1, 1, f"ADDED: {counts['ADDED']}  |  REMOVED: {counts['REMOVED']}  |  MODIFIED: {counts['MODIFIED']}  |  Total rows: {len(paired)}")
ws.cell(stats_row + 1, 1).font = body_font
ws.merge_cells(start_row=stats_row + 1, start_column=1, end_row=stats_row + 1, end_column=4)

ws.column_dimensions['A'].width = 12
ws.column_dimensions['B'].width = 48
ws.column_dimensions['C'].width = 72
ws.column_dimensions['D'].width = 72
for row in range(4, 4 + len(SUMMARY_BLOCKS)):
    ws.row_dimensions[row].height = 52

# --- Line_Changes ---
ws2 = wb.create_sheet('Line_Changes')
line_headers = [
    'File', 'Method / Area', 'Change', 'Old Line No', 'New Line No',
    'Before (removed / previous)', 'After (added / new)', 'Why', 'Diff hunk',
]
for col, h in enumerate(line_headers, 1):
    cell = ws2.cell(1, col, h)
    cell.font = header_font
    cell.fill = header_fill
    cell.alignment = Alignment(wrap_text=True, vertical='center')

# Sort by file then method then change for easier grouping when opened
paired_sorted = sorted(
    paired,
    key=lambda x: (x['file'], x['method'], x['change'], x.get('new_line') or 0, x.get('old_line') or 0),
)

for r_idx, item in enumerate(paired_sorted, 2):
    vals = [
        item['file'],
        item['method'],
        item['change'],
        item['old_line'] if item['old_line'] != '' else None,
        item['new_line'] if item['new_line'] != '' else None,
        item['before'] if item['before'] != '' else None,
        item['after'] if item['after'] != '' else None,
        item['why'],
        item['hunk'],
    ]
    for c_idx, val in enumerate(vals, 1):
        cell = ws2.cell(r_idx, c_idx, val)
        cell.font = body_font
        cell.alignment = Alignment(wrap_text=True, vertical='top')
        cell.border = thin
        if c_idx == 3:
            style_type_cell(cell, item['change'])

ws2.column_dimensions['A'].width = 36
ws2.column_dimensions['B'].width = 40
ws2.column_dimensions['C'].width = 12
ws2.column_dimensions['D'].width = 12
ws2.column_dimensions['E'].width = 12
ws2.column_dimensions['F'].width = 50
ws2.column_dimensions['G'].width = 50
ws2.column_dimensions['H'].width = 50
ws2.column_dimensions['I'].width = 28
ws2.auto_filter.ref = f'A1:I{max(len(paired_sorted), 1) + 1}'
ws2.freeze_panes = 'A2'
ws2.row_dimensions[1].height = 30

# --- By_Method (group rollup) ---
ws_m = wb.create_sheet('By_Method', 1)  # place after Summary
ws_m['A1'] = 'Changes grouped by method / area (filter Line_Changes on Method column for detail)'
ws_m['A1'].font = title_font
ws_m.merge_cells('A1:G1')
ws_m['A2'] = 'Use this sheet to see which methods were touched. AutoFilter on Method in Line_Changes for every line.'
ws_m['A2'].font = Font(name='Arial', size=9, italic=True)
ws_m.merge_cells('A2:G2')

method_headers = [
    'File', 'Method / Area', 'ADDED lines', 'REMOVED lines', 'MODIFIED lines',
    'Total line rows', 'Why (primary)',
]
for col, h in enumerate(method_headers, 1):
    cell = ws_m.cell(3, col, h)
    cell.font = header_font
    cell.fill = header_fill
    cell.alignment = Alignment(wrap_text=True, vertical='center')

from collections import defaultdict
method_stats = defaultdict(lambda: {'ADDED': 0, 'REMOVED': 0, 'MODIFIED': 0, 'whys': []})
for item in paired:
    key = (item['file'], item['method'])
    method_stats[key][item['change']] += 1
    method_stats[key]['whys'].append(item['why'])

def primary_why(whys):
    # Most common why string
    freq = defaultdict(int)
    for w in whys:
        freq[w] += 1
    return max(freq.items(), key=lambda kv: kv[1])[0] if freq else ''

method_rows = []
for (fname, method), st in sorted(method_stats.items(), key=lambda kv: (kv[0][0], kv[0][1])):
    total = st['ADDED'] + st['REMOVED'] + st['MODIFIED']
    method_rows.append((
        fname,
        method,
        st['ADDED'],
        st['REMOVED'],
        st['MODIFIED'],
        total,
        primary_why(st['whys']),
    ))

for r_idx, vals in enumerate(method_rows, 4):
    for c_idx, val in enumerate(vals, 1):
        cell = ws_m.cell(r_idx, c_idx, val)
        cell.font = body_font
        cell.alignment = Alignment(wrap_text=True, vertical='top')
        cell.border = thin
        if c_idx == 3 and val:
            cell.fill = add_fill
        elif c_idx == 4 and val:
            cell.fill = rem_fill
        elif c_idx == 5 and val:
            cell.fill = mod_fill

ws_m.column_dimensions['A'].width = 36
ws_m.column_dimensions['B'].width = 42
ws_m.column_dimensions['C'].width = 14
ws_m.column_dimensions['D'].width = 14
ws_m.column_dimensions['E'].width = 14
ws_m.column_dimensions['F'].width = 14
ws_m.column_dimensions['G'].width = 70
ws_m.auto_filter.ref = f'A3:G{max(len(method_rows), 1) + 3}'
ws_m.freeze_panes = 'A4'

# --- Added_Removed checklist ---
ws3 = wb.create_sheet('Added_Removed')
ws3['A1'] = 'Added in CRM_CallLogTriggerHandler'
ws3['A1'].font = Font(name='Arial', bold=True, size=12)
ws3['C1'] = 'Removed from CRM_CallLogTriggerHandler'
ws3['C1'].font = Font(name='Arial', bold=True, size=12)
added = [
    ('CaseBuildRequest', 'Cleaner buildCase API + isPrimary'),
    ('CRM_Case_Primary__c in buildCase / mark path', 'Flag primary Case for Call Log'),
    ('resolvePrimaryMultiCaseTemplateKey', 'Pick Agent Transferred / last multi key'),
    ('clearStalePrimaryFlags', 'One primary Case per Call Log'),
    ('shouldRepointCtiTask', 'Account/Opp protect for Task'),
    ('repointCtiTasksToPrimaryCase', 'Task.WhatId → primary Case'),
    ('Fail-closed rethrow after integration log', 'No silent partial success'),
    ('Opp/Account optional Case create', 'Link Opp/Account when present; never required'),
    ('Account from Call Log when no Opp', 'buildCase uses tdc_360CTI__Account__c'),
    ('CRM_IVR_Call_Log__c on every Case', 'Case attached to Call Log Id at insert'),
]
removed = [
    ('applyCallLogCaseLinks', 'Call Log self-update for Case__c / Related_*'),
    ('buildCallLogCaseLink', 'Built Call Log stamp / Related rows'),
    ('shouldOverrideCtiRelatedFields', 'Related_* write guard on Call Log'),
    ('bypassCallLogAfterUpdate', 'Recursion bypass for self-DML'),
    ('CTI_RELATED_OBJECT_* constants', 'Unused after Related_* removal'),
    ('Writing Related_Object / Related_Object_Id on Call Log', 'Left to 360 CTI'),
    ('Writing Call Log.Case__c from this handler', 'Stamp moved to Case after-save'),
    ('Opportunity required for Case create', 'Opp no longer gates create (all templates)'),
]
ws3['A2'] = 'Item'
ws3['B2'] = 'Why'
ws3['C2'] = 'Item'
ws3['D2'] = 'Why'
for col in range(1, 5):
    ws3.cell(2, col).font = header_font
    ws3.cell(2, col).fill = header_fill
    ws3.cell(2, col).border = thin

for i, (item, why) in enumerate(added, 3):
    ws3.cell(i, 1, item).font = body_font
    ws3.cell(i, 1).fill = add_fill
    ws3.cell(i, 1).border = thin
    ws3.cell(i, 2, why).font = body_font
    ws3.cell(i, 2).border = thin
for i, (item, why) in enumerate(removed, 3):
    ws3.cell(i, 3, item).font = body_font
    ws3.cell(i, 3).fill = rem_fill
    ws3.cell(i, 3).border = thin
    ws3.cell(i, 4, why).font = body_font
    ws3.cell(i, 4).border = thin

ws3.column_dimensions['A'].width = 48
ws3.column_dimensions['B'].width = 48
ws3.column_dimensions['C'].width = 48
ws3.column_dimensions['D'].width = 48

# --- How_It_Works ---
ws4 = wb.create_sheet('How_It_Works_Now')
ws4['A1'] = 'Current Call Log handler flow (after today’s changes)'
ws4['A1'].font = title_font
ws4.merge_cells('A1:B1')
steps = [
    ('1', 'Call Log afterUpdate qualifies on Call Tag (Opp optional) → create missing IVR Cases.'),
    ('2', 'buildCase sets CRM_IVR_Call_Log__c = Call Log Id; Opp/Account linked only if present.'),
    ('3', 'isPrimary → CRM_Case_Primary__c = true on primary Case; clearStalePrimaryFlags keeps one primary.'),
    ('4', 'repointCtiTasksToPrimaryCase updates Task.WhatId when Related Task allows (optional).'),
    ('5', 'This handler does NOT update Call Log.Case__c (no same-object DML).'),
    ('6', 'Case after-save Apex stamps Call Log.Case__c when CRM_Case_Primary__c is true.'),
]
ws4['A2'] = 'Step'
ws4['B2'] = 'What happens'
ws4['A2'].font = header_font
ws4['A2'].fill = header_fill
ws4['B2'].font = header_font
ws4['B2'].fill = header_fill
for i, (step, text) in enumerate(steps, 3):
    ws4.cell(i, 1, step).font = body_font
    ws4.cell(i, 1).border = thin
    ws4.cell(i, 2, text).font = body_font
    ws4.cell(i, 2).border = thin
    ws4.cell(i, 2).alignment = Alignment(wrap_text=True)
ws4.column_dimensions['A'].width = 8
ws4.column_dimensions['B'].width = 100

outs = [
    repo / 'CRM_CallLog_Handler_Line_Changes.xlsx',
    repo / 'CRM_CallLog_Architecture_Line_Changes.xlsx',
    repo / 'CRM_CallLog_Handler_Line_Changes_v2.xlsx',
]
written = []
for out in outs:
    try:
        wb.save(out)
        written.append(str(out))
    except PermissionError:
        print(f'Skipped (file open/locked): {out}')
print('Wrote:', written)
print(f'Line change rows: {len(paired)}')
print(f'Method groups: {len(method_rows)}')
print('Counts:', counts)
print('Top methods:', sorted(method_rows, key=lambda r: -r[5])[:8])

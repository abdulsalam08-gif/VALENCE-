#!/usr/bin/env python3
"""Clean 15_constraints_indexes.sql: dedup by name + definition, drop PKs on
absent tables. Writes a NEW cleaned file (original preserved)."""
import re
from collections import defaultdict

SRC = '/home/user/valence/schema-recovery/proposed-migrations/15_constraints_indexes.sql'
DST = '/home/user/valence/schema-recovery/proposed-migrations/15_constraints_indexes.cleaned.sql'

# 6 tables absent from live — their PK constraints can't be applied
ABSENT = {'discussions', 'exam_sessions', 'exemption_requests',
          'order_fulfilment_logs', 'practice_quizzes', 'practice_quiz_questions'}

with open(SRC) as f:
    lines = f.readlines()

# Split into header (lines up to and including the PK section marker), body, footer
# We'll process line-by-line, tracking which section we're in.
# Sections: PK (14-155), UNIQUE (156-188), FK (189-285), INDEX (287+)

# --- Index definition duplicate detection ---
# Parse all CREATE INDEX lines to find definition-level dups (table + cols)
index_defs = []  # (lineno, name, table, cols, full_line)
for i, ln in enumerate(lines, 1):
    m = re.match(r'CREATE (?:UNIQUE )?INDEX (\S+) ON public\.(\S+) USING btree \((.*?)\);\s*$', ln.rstrip())
    if m:
        name, table, cols = m.group(1), m.group(2), m.group(3)
        index_defs.append((i, name, table, cols.strip(), ln))

# Group by (table, cols) to find definition-level duplicates
def_dups = defaultdict(list)
for i, name, table, cols, ln in index_defs:
    def_dups[(table, cols)].append((i, name, ln))

print("=== DEFINITION-LEVEL INDEX DUPLICATES (same table + columns) ===")
dup_index_names = set()
for (table, cols), lst in def_dups.items():
    if len(lst) > 1:
        print(f"  {table} ({cols}):")
        for i, name, ln in lst:
            print(f"    line {i}: {name}")
        # keep the FIRST by line number; mark the rest as duplicates to remove
        keep_line = lst[0][0]
        for i, name, ln in lst[1:]:
            dup_index_names.add((name, i))

# --- Name-based constraint duplicates ---
# Track constraint names seen (ADD CONSTRAINT ... PRIMARY KEY / UNIQUE / FOREIGN KEY)
print("\n=== NAME-BASED CONSTRAINT DUPLICATES ===")
seen_constraints = defaultdict(list)
for i, ln in enumerate(lines, 1):
    m = re.search(r'ADD CONSTRAINT (\S+)\s', ln)
    if m:
        seen_constraints[m.group(1)].append((i, ln.rstrip()))

dup_constraint_names = set()
for name, lst in seen_constraints.items():
    if len(lst) > 1:
        print(f"  {name}: lines {[x[0] for x in lst]}")
        keep_line = lst[0][0]
        for i, ln in lst[1:]:
            dup_constraint_names.add((name, i))

# --- Build cleaned output ---
out = []
removed_absent = 0
removed_dup = 0
for i, ln in enumerate(lines, 1):
    # Skip PK constraints for absent tables
    if ln.startswith('ALTER TABLE ONLY') and 'ADD CONSTRAINT' in ln and 'PRIMARY KEY' in ln:
        m = re.search(r'public\.(\w+)', ln)
        if m and m.group(1) in ABSENT:
            removed_absent += 1
            continue
    # Skip duplicate constraint (by name, by line)
    if ln.startswith('ALTER TABLE ONLY') and 'ADD CONSTRAINT' in ln:
        m = re.search(r'ADD CONSTRAINT (\S+)\s', ln)
        if m and (m.group(1), i) in dup_constraint_names:
            removed_dup += 1
            continue
    # Skip duplicate index (by name + line)
    if ln.startswith('CREATE INDEX'):
        m = re.match(r'CREATE (?:UNIQUE )?INDEX (\S+)', ln)
        if m and (m.group(1), i) in dup_index_names:
            removed_dup += 1
            continue
    out.append(ln)

# Prepend a cleaned-version banner
banner = (
    "-- ============================================================================\n"
    "-- CLEANED VERSION — Phase 1C safety audit\n"
    "-- Duplicates removed; PK constraints for 6 absent tables dropped.\n"
    "-- Original 15_constraints_indexes.sql is preserved untouched.\n"
    "-- ============================================================================\n"
)

with open(DST, 'w') as f:
    f.write(banner)
    f.writelines(out)

print(f"\n=== RESULT ===")
print(f"Removed absent-table PKs: {removed_absent}")
print(f"Removed duplicate constraints/indexes: {removed_dup}")
print(f"Original lines: {len(lines)} -> Cleaned lines: {len(out)}")
print(f"Wrote: {DST}")

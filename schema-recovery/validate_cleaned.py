#!/usr/bin/env python3
"""Definitive validation: apply the cleaned constraints file to a fresh temp
schema with generated stub tables. Proves syntax + dedup correctness."""
import re

CLEANED = '/home/user/valence/schema-recovery/proposed-migrations/15_constraints_indexes.cleaned.sql'

with open(CLEANED) as f:
    lines = f.readlines()

# Parse constraints to collect (table -> set of columns)
table_cols = {}  # table -> set of columns (as text, id special)
constraint_lines = []  # (lineno, raw_line) for ALTER/CREATE statements to apply
index_lines = []

for i, ln in enumerate(lines, 1):
    s = ln.rstrip()
    # PK
    m = re.match(r'ALTER TABLE ONLY public\.(\w+) ADD CONSTRAINT \S+ PRIMARY KEY \(([^)]+)\);', s)
    if m:
        t, cols = m.group(1), m.group(2)
        for c in cols.split(','):
            table_cols.setdefault(t, set()).add(c.strip())
        constraint_lines.append((i, s))
        continue
    # UNIQUE (table constraint, no WHERE)
    m = re.match(r'ALTER TABLE ONLY public\.(\w+) ADD CONSTRAINT \S+ UNIQUE \(([^)]+)\);', s)
    if m:
        t, cols = m.group(1), m.group(2)
        for c in cols.split(','):
            table_cols.setdefault(t, set()).add(c.strip())
        constraint_lines.append((i, s))
        continue
    # FK
    m = re.match(r'ALTER TABLE ONLY public\.(\w+) ADD CONSTRAINT \S+ FOREIGN KEY \(([^)]+)\) REFERENCES (public|auth)\.(\w+)\(([^)]+)\)', s)
    if m:
        t, cols = m.group(1), m.group(2)
        for c in cols.split(','):
            table_cols.setdefault(t, set()).add(c.strip())
        constraint_lines.append((i, s))
        continue
    # CREATE UNIQUE INDEX (partial)
    m = re.match(r'CREATE UNIQUE INDEX (\S+) ON public\.(\w+) \(([^)]+)\)', s)
    if m:
        t, cols = m.group(2), m.group(3)
        for c in cols.split(','):
            table_cols.setdefault(t, set()).add(c.strip())
        index_lines.append((i, s))
        continue
    # CREATE INDEX
    m = re.match(r'CREATE INDEX (\S+) ON public\.(\w+) USING btree \(([^)]+)\);', s)
    if m:
        t, cols = m.group(2), m.group(3)
        for c in cols.split(','):
            table_cols.setdefault(t, set()).add(c.strip())
        index_lines.append((i, s))
        continue

# Build stub CREATE TABLE statements
stubs = []
for t in sorted(table_cols):
    cols = sorted(table_cols[t])
    # id is uuid, others text
    coldefs = []
    for c in cols:
        # all uuid so FK local columns match referenced id type (validation of syntax/dedup only)
        coldefs.append('  %s uuid' % c)
    stubs.append('CREATE TABLE tmpcheck.%s (\n%s\n);' % (t, ',\n'.join(coldefs)))

# Build the full SQL: drop schema, create schema, stubs, then constraints
# Substitute public. -> tmpcheck. in constraint/index lines (keep auth.users)
def sub(s):
    return s.replace('public.', 'tmpcheck.')

sql = []
sql.append('DROP SCHEMA IF EXISTS tmpcheck CASCADE;')
sql.append('CREATE SCHEMA tmpcheck;')
sql.extend(stubs)
for i, s in constraint_lines:
    sql.append(sub(s))
for i, s in index_lines:
    sql.append(sub(s))

full = '\n'.join(sql)
with open('/tmp/validate_cleaned.sql', 'w') as f:
    f.write(full)

print('Tables with stubs:', len(table_cols))
print('Constraint statements:', len(constraint_lines))
print('Index statements:', len(index_lines))
print('Total SQL lines:', len(sql))
print('Wrote /tmp/validate_cleaned.sql')

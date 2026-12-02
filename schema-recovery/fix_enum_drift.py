#!/usr/bin/env python3
"""Fix enum-typed columns -> text (matching live) in snapshot + migration files.
Also removes 2 spurious columns absent from live."""
import re
import sys

# (table, column) -> new column definition line (with leading spaces)
REPLACE = {
    'advertising_campaigns': {
        'category': '  category text,',
        'status': "  status text NOT NULL DEFAULT 'draft'::text,",
    },
    'advertising_payments': {
        'status': "  status text NOT NULL DEFAULT 'pending'::text,",
    },
    'advertisers': {
        'category': "  category text NOT NULL DEFAULT 'physical_centre'::text,",
        'verification_status': "  verification_status text NOT NULL DEFAULT 'pending'::text,",
    },
    'announcement_posts': {
        'audience': "  audience text NOT NULL DEFAULT 'public'::text,",
    },
    'institutions': {
        'type': '  type text NOT NULL,',
    },
    'institution_verifications': {
        'status': "  status text NOT NULL DEFAULT 'pending'::text,",
    },
    'payment_transactions': {
        'status': "  status text NOT NULL DEFAULT 'pending'::text,",
    },
    'payments': {
        'status': "  status text NOT NULL DEFAULT 'pending'::text,",
    },
    'professional_credentials': {
        'verification_status': "  verification_status text NOT NULL DEFAULT 'pending'::text,",
    },
    'professional_profiles': {
        'verification_status': "  verification_status text NOT NULL DEFAULT 'pending'::text,",
    },
    'programmes': {
        'code': '  code text NOT NULL,',
    },
    'profiles': {
        'account_type': '  account_type text,',
        'role': "  role text NOT NULL DEFAULT 'member'::text,",
    },
    'tutor_certificates': {
        'verification_status': "  verification_status text NOT NULL DEFAULT 'pending'::text,",
    },
    'tutor_profiles': {
        'verification_status': "  verification_status text NOT NULL DEFAULT 'pending'::text,",
    },
}

# (table, column) -> remove this line entirely (absent from live)
REMOVE = {
    ('payment_transactions', 'payment_purpose'),
    ('programmes', 'institution_category'),
}


def fix_file(path):
    with open(path, 'r') as f:
        lines = f.readlines()

    out = []
    i = 0
    changes = 0
    while i < len(lines):
        line = lines[i]
        m = re.match(r'CREATE TABLE public\.(\w+)\s*\(', line)
        if m:
            table = m.group(1)
            # collect the block until the closing ');'
            block = [line]
            j = i + 1
            while j < len(lines):
                block.append(lines[j])
                if re.search(r'\)\s*;', lines[j]):
                    break
                j += 1
            # process block lines
            new_block = []
            for bl in block:
                cm = re.match(r'^\s*(\w+)\s+', bl)
                if cm and table in REPLACE and cm.group(1) in REPLACE[table]:
                    col = cm.group(1)
                    new_block.append(REPLACE[table][col] + '\n')
                    changes += 1
                elif cm and (table, cm.group(1)) in REMOVE:
                    # remove line
                    changes += 1
                    continue
                else:
                    new_block.append(bl)
            out.extend(new_block)
            i = j + 1
        else:
            out.append(line)
            i += 1

    if changes:
        with open(path, 'w') as f:
            f.writelines(out)
    return changes


files = [
    '/home/user/valence/schema-recovery/live-schema-snapshot/02_tables.sql',
    '/home/user/valence/schema-recovery/proposed-migrations/01_core_identity_tables.sql',
    '/home/user/valence/schema-recovery/proposed-migrations/02_academic_exam_tables.sql',
    '/home/user/valence/schema-recovery/proposed-migrations/03_community_messaging_tables.sql',
    '/home/user/valence/schema-recovery/proposed-migrations/05_advertising_tables.sql',
    '/home/user/valence/schema-recovery/proposed-migrations/06_payments_store_tables.sql',
    '/home/user/valence/schema-recovery/proposed-migrations/08_tutor_professional_tables.sql',
]

total = 0
for f in files:
    c = fix_file(f)
    print(f"{f}: {c} changes")
    total += c
print(f"TOTAL: {total} changes")

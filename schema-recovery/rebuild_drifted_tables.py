#!/usr/bin/env python3
"""Rebuild 7 drifted CREATE TABLE blocks to match live exactly.
Replaces the block from 'CREATE TABLE public.<t> (' through the closing ');'."""
import re

# Correct CREATE TABLE column bodies (matching live exactly)
TABLES = {
    'advertising_campaigns': """  id uuid NOT NULL DEFAULT gen_random_uuid(),
  advertiser_id uuid NOT NULL,
  package_id uuid,
  campaign_name text NOT NULL,
  banner_url text,
  promotional_images text[],
  copy_text text,
  contact_link text,
  target_audiences text[],
  placements text[],
  start_date timestamp with time zone,
  end_date timestamp with time zone,
  status text NOT NULL DEFAULT 'draft'::text,
  paystack_reference text,
  payment_verified_at timestamp with time zone,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  updated_at timestamp with time zone NOT NULL DEFAULT now(),
  weeks integer NOT NULL DEFAULT 1,
  placement_count integer NOT NULL DEFAULT 1,
  total_amount_ngn integer NOT NULL DEFAULT 0,
  category text,
  total_impressions integer NOT NULL DEFAULT 0,
  total_clicks integer NOT NULL DEFAULT 0,
  softcopy_url text""",
    'institutions': """  id uuid NOT NULL DEFAULT gen_random_uuid(),
  name text NOT NULL,
  type text NOT NULL,
  logo_url text,
  location text,
  description text,
  official_representative uuid,
  verification_status text NOT NULL DEFAULT 'pending'::text,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  updated_at timestamp with time zone NOT NULL DEFAULT now()""",
    'payment_transactions': """  id uuid NOT NULL DEFAULT gen_random_uuid(),
  profile_id uuid NOT NULL,
  reference text NOT NULL,
  amount_ngn integer NOT NULL,
  currency text NOT NULL DEFAULT 'NGN'::text,
  payment_type text NOT NULL DEFAULT 'other'::text,
  status text NOT NULL DEFAULT 'pending'::text,
  paystack_reference text,
  paystack_verify_job bigint,
  payload jsonb NOT NULL DEFAULT '{}'::jsonb,
  verified_at timestamp with time zone,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  updated_at timestamp with time zone NOT NULL DEFAULT now()""",
    'professional_credentials': """  id uuid NOT NULL DEFAULT gen_random_uuid(),
  profile_id uuid NOT NULL,
  credential_type text NOT NULL,
  credential_name text NOT NULL,
  issuing_body text,
  certificate_number text,
  verification_status text NOT NULL DEFAULT 'pending'::text,
  verified_by uuid,
  verified_at timestamp with time zone,
  document_url text,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  updated_at timestamp with time zone NOT NULL DEFAULT now()""",
    'professional_profiles': """  id uuid NOT NULL DEFAULT gen_random_uuid(),
  profile_id uuid NOT NULL,
  qualifications text[],
  expertise text[],
  experience text,
  available_hours text,
  preferred_mentee_categories text[],
  verification_status text NOT NULL DEFAULT 'pending'::text,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  updated_at timestamp with time zone NOT NULL DEFAULT now()""",
    'profiles': """  id uuid NOT NULL DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL,
  display_name text,
  username text,
  profile_photo_url text,
  cover_photo_url text,
  biography text,
  user_category text NOT NULL DEFAULT 'general_learner'::text,
  institution_id uuid,
  programme text,
  examination_level text,
  courses text[],
  professional_qualifications text[],
  skills text[],
  interests text[],
  experience text,
  general_location text,
  website text,
  social_links text[],
  full_name text,
  account_type text,
  role text NOT NULL DEFAULT 'member'::text,
  bio text,
  graduation_year text,
  onboarding_completed boolean NOT NULL DEFAULT false,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  updated_at timestamp with time zone NOT NULL DEFAULT now(),
  must_change_password boolean NOT NULL DEFAULT false""",
    'programmes': """  id uuid NOT NULL DEFAULT gen_random_uuid(),
  name text NOT NULL,
  code text NOT NULL,
  description text,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  updated_at timestamp with time zone NOT NULL DEFAULT now()""",
}


def rebuild_block(content, table, body):
    """Replace the CREATE TABLE public.<table> (...) block with the correct body."""
    # find start
    start_re = re.compile(r'^CREATE TABLE public\.' + re.escape(table) + r'\s*\(', re.MULTILINE)
    m = start_re.search(content)
    if not m:
        return content, False
    start = m.start()
    # find the closing ');' after start
    end = content.find(');', m.end())
    if end == -1:
        return content, False
    end += 2  # include ');'
    new_block = 'CREATE TABLE public.' + table + ' (\n' + body + '\n);'
    return content[:start] + new_block + content[end:], True


files = [
    '/home/user/valence/schema-recovery/live-schema-snapshot/02_tables.sql',
    '/home/user/valence/schema-recovery/proposed-migrations/01_core_identity_tables.sql',
    '/home/user/valence/schema-recovery/proposed-migrations/02_academic_exam_tables.sql',
    '/home/user/valence/schema-recovery/proposed-migrations/05_advertising_tables.sql',
    '/home/user/valence/schema-recovery/proposed-migrations/06_payments_store_tables.sql',
    '/home/user/valence/schema-recovery/proposed-migrations/08_tutor_professional_tables.sql',
]

for f in files:
    with open(f, 'r') as fh:
        content = fh.read()
    changed = 0
    for table, body in TABLES.items():
        content, ok = rebuild_block(content, table, body)
        if ok:
            changed += 1
    if changed:
        with open(f, 'w') as fh:
            fh.write(content)
    print(f"{f}: rebuilt {changed} table blocks")

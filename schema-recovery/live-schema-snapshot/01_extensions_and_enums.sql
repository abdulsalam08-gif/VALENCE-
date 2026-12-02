-- ============================================================================
-- VALENCE Phase 1B — Live Schema Snapshot: Extensions & Enum Types
-- Source: live Supabase project gdgeogzmrvxtwdqtlwbu (valence-platform), eu-west-1
-- Method: read-only catalog SELECT (pg_extension, pg_enum). No data exported.
-- Recovered: 2026-11-18. Production DB was not modified.
-- ============================================================================

-- --- Extensions (installed in live DB) ---
CREATE EXTENSION IF NOT EXISTS citext;
CREATE EXTENSION IF NOT EXISTS pgcrypto;
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS pg_net;
-- pg_stat_statements is a Supabase-managed monitoring extension (loaded, not
-- necessarily created via CREATE EXTENSION in a migration). Re-enabled for
-- completeness where the role permits.
-- supabase_vault is Supabase-managed (secrets); not created via migration.

-- --- Application enum types (public schema) ---
-- Note: auth.*, net.*, realtime.*, storage.* enums are Supabase platform
-- internals and are not reproduced here.

CREATE TYPE public.admin_role_type AS ENUM (
  'super_admin', 'exam_authority_admin', 'academic_admin', 'store_admin',
  'verification_admin', 'community_moderator', 'competition_admin', 'ads_finance_admin'
);

CREATE TYPE public.advertiser_category AS ENUM (
  'physical_centre', 'textbook_author', 'textbook_vendor'
);

CREATE TYPE public.announcement_scope AS ENUM (
  'public', 'connections', 'study_group', 'institution', 'programme', 'course', 'professional'
);

CREATE TYPE public.call_status AS ENUM (
  'ringing', 'accepted', 'declined', 'missed', 'ended', 'failed'
);

CREATE TYPE public.campaign_status AS ENUM (
  'draft', 'pending_payment', 'pending_review', 'active', 'paused', 'completed', 'rejected', 'expired'
);

CREATE TYPE public.competition_status AS ENUM (
  'upcoming', 'registration_open', 'qualifiers', 'zonal', 'semifinal', 'finale', 'auditing', 'completed'
);

CREATE TYPE public.institution_category AS ENUM (
  'Federal', 'State', 'Private', 'Polytechnic', 'College', 'Other'
);

CREATE TYPE public.order_fulfilment_status AS ENUM (
  'pending_payment', 'confirmed', 'processing', 'awaiting_stock', 'dispatched', 'delivered', 'cancelled', 'refunded'
);

CREATE TYPE public.payment_purpose AS ENUM (
  'level_unlock', 'online_tuition', 'store_order', 'ad_campaign', 'partner_book_order', 'other'
);

CREATE TYPE public.payment_status AS ENUM (
  'pending', 'verified', 'failed', 'refunded', 'cancelled'
);

CREATE TYPE public.programme_code AS ENUM (
  'ATSWA', 'ICAN', 'TERTIARY', 'GENERAL', 'PROFESSIONAL'
);

CREATE TYPE public.ticket_status AS ENUM (
  'submitted', 'in_review', 'awaiting_user', 'resolved', 'closed'
);

CREATE TYPE public.user_account_type AS ENUM (
  'student', 'professional', 'tutor', 'school_rep', 'advertiser', 'general_learner', 'admin'
);

CREATE TYPE public.verification_status AS ENUM (
  'unsubmitted', 'pending', 'approved', 'rejected', 'suspended'
);

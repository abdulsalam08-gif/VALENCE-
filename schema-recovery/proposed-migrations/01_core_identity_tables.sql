-- ============================================================================
-- VALENCE CANONICAL MIGRATION — Core identity, auth, RBAC, settings, secrets, audit
-- Domain: 01_core_identity
-- Generated: 2026-11-18 from live schema snapshot (source of truth)
-- Order: 01_core_identity (run after all lower-numbered migrations)
-- ============================================================================

CREATE TABLE public.profiles (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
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
  must_change_password boolean NOT NULL DEFAULT false
);

CREATE TABLE public.user_roles (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL,
  role text NOT NULL,
  assigned_by uuid,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  updated_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.admin_section_assignments (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL,
  section_key text NOT NULL,
  active boolean NOT NULL DEFAULT true,
  assigned_by uuid,
  profile_id uuid,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  updated_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.app_secrets (
  name text PRIMARY KEY,
  value text NOT NULL,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  updated_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.platform_settings (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  setting_key text NOT NULL,
  setting_value text,
  description text,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  updated_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.audit_logs (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  actor_profile_id uuid,
  actor_user_id uuid,
  action text NOT NULL,
  entity_type text,
  entity_id uuid,
  details jsonb DEFAULT '{}'::jsonb,
  created_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.profile_photos (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    profile_id uuid NOT NULL,
    url text NOT NULL,
    caption text,
    visibility text NOT NULL DEFAULT 'public'::text,
    is_profile_picture boolean NOT NULL DEFAULT false,
    created_at timestamp with time zone NOT NULL DEFAULT now(),
    updated_at timestamp with time zone NOT NULL DEFAULT now()
);
ALTER TABLE public.profile_photos ADD CONSTRAINT profile_photos_pkey PRIMARY KEY (id);


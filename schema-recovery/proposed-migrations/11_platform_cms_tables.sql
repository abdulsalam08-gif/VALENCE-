-- ============================================================================
-- VALENCE CANONICAL MIGRATION — Platform CMS, delivery zones, FAQs, promotions, verifications
-- Domain: 11_platform_cms
-- Generated: 2026-11-18 from live schema snapshot (source of truth)
-- Order: 11_platform_cms (run after all lower-numbered migrations)
-- ============================================================================

CREATE TABLE public.delivery_zones (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  name text NOT NULL,
  states text[],
  fee_ngn integer NOT NULL,
  is_free boolean NOT NULL DEFAULT false,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  updated_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.faqs (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  question text NOT NULL,
  answer text NOT NULL,
  category text,
  sort_order integer NOT NULL DEFAULT 0,
  is_published boolean NOT NULL DEFAULT true,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  updated_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.promotional_banners (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  title text NOT NULL,
  image_url text,
  link_url text,
  placement text,
  is_active boolean NOT NULL DEFAULT true,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  updated_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.verification_requests (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  profile_id uuid,
  entity_type text NOT NULL DEFAULT 'tutor'::text,
  applicant_name text NOT NULL,
  applicant_email text NOT NULL,
  programme_scope text,
  credentials_summary text,
  assessment_score integer,
  location_or_venue text,
  isbn_or_reg_no text,
  evidence_notes text,
  document_url text,
  status text NOT NULL DEFAULT 'pending'::text,
  admin_note text,
  reviewed_by uuid,
  reviewed_at timestamp with time zone,
  created_at timestamp with time zone NOT NULL DEFAULT now()
);


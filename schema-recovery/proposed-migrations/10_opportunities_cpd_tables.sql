-- ============================================================================
-- VALENCE CANONICAL MIGRATION — Opportunities, applications, CPD webinars
-- Domain: 10_opportunities_cpd
-- Generated: 2026-11-18 from live schema snapshot (source of truth)
-- Order: 10_opportunities_cpd (run after all lower-numbered migrations)
-- ============================================================================

CREATE TABLE public.opportunities (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  title text NOT NULL,
  organisation text,
  category text,
  description text,
  eligibility text,
  deadline timestamp with time zone,
  application_link text,
  supporting_documents text[],
  flyer_url text,
  amount_ngn integer,
  location text,
  status text NOT NULL DEFAULT 'draft'::text,
  published_at timestamp with time zone,
  created_by uuid,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  updated_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.opportunity_applications (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  opportunity_id uuid NOT NULL,
  profile_id uuid NOT NULL,
  application_text text,
  document_urls text[],
  status text NOT NULL DEFAULT 'submitted'::text,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  updated_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.cpd_webinars (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  title text NOT NULL,
  description text,
  webinar_type text NOT NULL DEFAULT 'CPE'::text,
  organiser_profile_id uuid,
  start_time timestamp with time zone,
  end_time timestamp with time zone,
  meeting_link text,
  capacity integer NOT NULL DEFAULT 50,
  cpd_hours numeric(4,1) NOT NULL DEFAULT 1.0,
  status text NOT NULL DEFAULT 'draft'::text,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  updated_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.cpd_webinar_registrations (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  webinar_id uuid NOT NULL,
  profile_id uuid NOT NULL,
  status text NOT NULL DEFAULT 'registered'::text,
  attended_at timestamp with time zone,
  certificate_number text,
  certificate_url text,
  cpd_hours_awarded numeric,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  updated_at timestamp with time zone NOT NULL DEFAULT now()
);


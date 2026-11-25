-- ============================================================================
-- VALENCE CANONICAL MIGRATION — Tutor qualification, professional hub, mentorship, events
-- Domain: 08_tutor_professional
-- Generated: 2026-11-18 from live schema snapshot (source of truth)
-- Order: 08_tutor_professional (run after all lower-numbered migrations)
-- ============================================================================

CREATE TABLE public.tutor_profiles (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  profile_id uuid NOT NULL,
  qualifications text[],
  expertise text[],
  available_hours text,
  preferred_mentee_categories text[],
  verification_status text NOT NULL DEFAULT 'pending'::text,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  updated_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.tutor_assessments (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  tutor_profile_id uuid NOT NULL,
  assessment_date timestamp with time zone NOT NULL DEFAULT now(),
  duration_minutes integer NOT NULL DEFAULT 45,
  pass_score integer NOT NULL DEFAULT 14,
  score_achieved integer,
  status text NOT NULL DEFAULT 'pending'::text,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  updated_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.assessment_questions (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  question_text text NOT NULL,
  correct_answer text NOT NULL,
  explanation text,
  marks integer NOT NULL DEFAULT 1,
  created_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.assessment_attempts (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  tutor_profile_id uuid NOT NULL,
  tutor_assessment_id uuid NOT NULL,
  score_achieved integer,
  status text NOT NULL DEFAULT 'in_progress'::text,
  started_at timestamp with time zone NOT NULL DEFAULT now(),
  completed_at timestamp with time zone,
  created_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.tutor_certificates (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  tutor_profile_id uuid NOT NULL,
  certificate_type text NOT NULL,
  certificate_name text NOT NULL,
  issuing_body text,
  certificate_number text,
  document_url text,
  verification_status text NOT NULL DEFAULT 'pending'::text,
  verified_by uuid,
  verified_at timestamp with time zone,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  updated_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.tutor_rate_requests (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  tutor_profile_id uuid NOT NULL,
  requested_rate text,
  status text NOT NULL DEFAULT 'pending'::text,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  updated_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.professional_profiles (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  profile_id uuid NOT NULL,
  qualifications text[],
  expertise text[],
  experience text,
  available_hours text,
  preferred_mentee_categories text[],
  verification_status text NOT NULL DEFAULT 'pending'::text,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  updated_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.professional_credentials (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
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
  updated_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.professional_verifications (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  profile_id uuid NOT NULL,
  entity_type text NOT NULL DEFAULT 'professional'::text,
  applicant_name text NOT NULL,
  applicant_email text NOT NULL,
  programme_scope text,
  credentials_summary text,
  document_url text,
  status text NOT NULL DEFAULT 'pending'::text,
  admin_note text,
  reviewed_by uuid,
  reviewed_at timestamp with time zone,
  created_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.professional_events (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  title text NOT NULL,
  organisation text,
  event_date date NOT NULL,
  location text,
  description text,
  status text NOT NULL DEFAULT 'draft'::text,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  updated_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.event_registrations (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  event_id uuid NOT NULL,
  profile_id uuid NOT NULL,
  status text NOT NULL DEFAULT 'registered'::text,
  created_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.mentorship_profiles (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  profile_id uuid NOT NULL,
  bio text,
  expertise text[],
  years_of_experience integer,
  qualifications text[],
  status text NOT NULL DEFAULT 'pending'::text,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  updated_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.mentorship_requests (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  mentor_profile_id uuid NOT NULL,
  mentee_profile_id uuid NOT NULL,
  message text,
  status text NOT NULL DEFAULT 'pending'::text,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  updated_at timestamp with time zone NOT NULL DEFAULT now()
);


-- ============================================================================
-- VALENCE CANONICAL MIGRATION — Institutions, programmes, examinations, courses, exemptions
-- Domain: 02_academic_exam
-- Generated: 2026-11-18 from live schema snapshot (source of truth)
-- Order: 02_academic_exam (run after all lower-numbered migrations)
-- ============================================================================

CREATE TABLE public.institutions (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  name text NOT NULL,
  type text NOT NULL,
  logo_url text,
  location text,
  description text,
  official_representative uuid,
  verification_status text NOT NULL DEFAULT 'pending'::text,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  updated_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.institution_members (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  institution_id uuid NOT NULL,
  user_id uuid NOT NULL,
  role text NOT NULL DEFAULT 'member'::text,
  created_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.institution_representatives (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  institution_id uuid NOT NULL,
  user_id uuid NOT NULL,
  full_name text NOT NULL,
  email text NOT NULL,
  role text NOT NULL DEFAULT 'school_rep'::text,
  created_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.institution_verifications (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  institution_id uuid NOT NULL,
  status text NOT NULL DEFAULT 'pending'::text,
  notes text,
  verified_by uuid,
  verified_at timestamp with time zone,
  created_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.programmes (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  name text NOT NULL,
  code text NOT NULL,
  description text,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  updated_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.programme_fee_settings (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  programme_id uuid NOT NULL,
  level_id uuid,
  fee_label text,
  fee_ngn integer NOT NULL DEFAULT 0,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  updated_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.examination_levels (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  programme_id uuid NOT NULL,
  code text NOT NULL,
  level_name text NOT NULL,
  sort_order integer NOT NULL DEFAULT 0,
  created_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.examination_sessions (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    programme_id uuid NOT NULL,
    name text NOT NULL,
    diet text NOT NULL,
    year integer NOT NULL,
    registration_opens timestamp with time zone,
    registration_closes timestamp with time zone,
    exam_starts timestamp with time zone,
    exam_ends timestamp with time zone,
    fee_payment_deadline timestamp with time zone,
    tuition_commencement timestamp with time zone,
    revision_starts timestamp with time zone,
    revision_ends timestamp with time zone,
    mock_exam_date timestamp with time zone,
    class_schedule_start timestamp with time zone,
    status text NOT NULL DEFAULT 'draft'::text,
    is_archived boolean NOT NULL DEFAULT false,
    created_at timestamp with time zone NOT NULL DEFAULT now(),
    updated_at timestamp with time zone NOT NULL DEFAULT now(),
    result_release_date timestamp with time zone,
    result_delay_notice text,
    calendar_synced boolean NOT NULL DEFAULT false,
    calendar_event_id text
);
ALTER TABLE public.examination_sessions ADD CONSTRAINT examination_sessions_pkey PRIMARY KEY (id);

CREATE TABLE public.courses (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  examination_level_id uuid NOT NULL,
  code text NOT NULL,
  title text NOT NULL,
  description text,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  updated_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.course_topics (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  course_id uuid NOT NULL,
  topic_name text NOT NULL,
  topic_order integer NOT NULL DEFAULT 1,
  description text,
  created_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.fee_components (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  examination_level_id uuid NOT NULL,
  component_name text NOT NULL,
  amount_ngn integer NOT NULL,
  sort_order integer NOT NULL DEFAULT 0,
  created_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.enrolments (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  profile_id uuid NOT NULL,
  programme_id uuid NOT NULL,
  examination_level_id uuid NOT NULL,
  enrolled_at timestamp with time zone NOT NULL DEFAULT now(),
  created_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.exemption_qualifications (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  programme_id uuid NOT NULL,
  qualification_code text NOT NULL,
  qualification_name text NOT NULL,
  recognised_body text,
  created_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.exemption_guidelines (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  programme_id uuid,
  qualification_id uuid,
  rule_key text,
  rule_description text NOT NULL,
  grants_exemption boolean NOT NULL DEFAULT false,
  max_exempted_levels integer,
  created_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.exemption_course_mappings (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    qualification_id uuid,
    course_code text NOT NULL,
    course_name text NOT NULL,
    exempted_course_code text,
    exempted_course_name text,
    conditions text,
    notes text,
    created_at timestamp with time zone NOT NULL DEFAULT now(),
    updated_at timestamp with time zone NOT NULL DEFAULT now()
);
ALTER TABLE public.exemption_course_mappings ADD CONSTRAINT exemption_course_mappings_pkey PRIMARY KEY (id);

CREATE TABLE public.assignments (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  classroom_id uuid NOT NULL,
  course_id uuid NOT NULL,
  title text NOT NULL,
  description text,
  due_date timestamp with time zone,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  updated_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.assignment_submissions (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  assignment_id uuid NOT NULL,
  profile_id uuid NOT NULL,
  content text,
  file_url text,
  status text NOT NULL DEFAULT 'submitted'::text,
  grade integer,
  feedback text,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  updated_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.student_profiles (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    profile_id uuid NOT NULL,
    programme text,
    examination_level text,
    enrolled_courses text[],
    institution_id uuid,
    created_at timestamp with time zone NOT NULL DEFAULT now(),
    updated_at timestamp with time zone NOT NULL DEFAULT now()
);
ALTER TABLE public.student_profiles ADD CONSTRAINT student_profiles_pkey PRIMARY KEY (id);
ALTER TABLE public.student_profiles ADD CONSTRAINT student_profiles_profile_id_key UNIQUE (profile_id);


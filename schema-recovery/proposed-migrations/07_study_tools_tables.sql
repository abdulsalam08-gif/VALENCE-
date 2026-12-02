-- ============================================================================
-- VALENCE CANONICAL MIGRATION — Study tools — plans, notes, flashcards, quizzes, AI tutor, resources
-- Domain: 07_study_tools
-- Generated: 2026-11-18 from live schema snapshot (source of truth)
-- Order: 07_study_tools (run after all lower-numbered migrations)
-- ============================================================================

CREATE TABLE public.study_plans (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    profile_id uuid NOT NULL,
    course_id uuid,
    plan_name text NOT NULL,
    focus_area text,
    status text NOT NULL DEFAULT 'active'::text,
    start_date date,
    target_date date,
    description text,
    created_at timestamp with time zone NOT NULL DEFAULT now(),
    updated_at timestamp with time zone NOT NULL DEFAULT now()
);
ALTER TABLE public.study_plans ADD CONSTRAINT study_plans_pkey PRIMARY KEY (id);

CREATE TABLE public.study_sessions (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  profile_id uuid NOT NULL,
  course_id uuid,
  duration_minutes integer NOT NULL DEFAULT 0,
  notes text,
  session_date timestamp with time zone NOT NULL DEFAULT now(),
  created_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.study_sessions_log (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    profile_id uuid NOT NULL,
    course_id uuid,
    subject text,
    duration_minutes integer NOT NULL DEFAULT 0,
    session_date date NOT NULL DEFAULT ((now() AT TIME ZONE 'UTC'::text))::date,
    notes text,
    created_at timestamp with time zone NOT NULL DEFAULT now(),
    updated_at timestamp with time zone NOT NULL DEFAULT now()
);
ALTER TABLE public.study_sessions_log ADD CONSTRAINT study_sessions_log_pkey PRIMARY KEY (id);

CREATE TABLE public.student_notes (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    profile_id uuid NOT NULL,
    course_id uuid,
    title text NOT NULL,
    content text NOT NULL,
    is_pinned boolean NOT NULL DEFAULT false,
    created_at timestamp with time zone NOT NULL DEFAULT now(),
    updated_at timestamp with time zone NOT NULL DEFAULT now()
);
ALTER TABLE public.student_notes ADD CONSTRAINT student_notes_pkey PRIMARY KEY (id);

CREATE TABLE public.flashcard_decks (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    profile_id uuid NOT NULL,
    course_id uuid,
    deck_title text NOT NULL,
    description text,
    cards jsonb NOT NULL DEFAULT '[]'::jsonb,
    created_at timestamp with time zone NOT NULL DEFAULT now(),
    updated_at timestamp with time zone NOT NULL DEFAULT now()
);
ALTER TABLE public.flashcard_decks ADD CONSTRAINT flashcard_decks_pkey PRIMARY KEY (id);

CREATE TABLE public.syllabus_progress (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    profile_id uuid NOT NULL,
    course_id uuid,
    topic_name text NOT NULL,
    chapter_name text,
    status text NOT NULL DEFAULT 'not_started'::text,
    completed_at timestamp with time zone,
    created_at timestamp with time zone NOT NULL DEFAULT now(),
    updated_at timestamp with time zone NOT NULL DEFAULT now()
);
ALTER TABLE public.syllabus_progress ADD CONSTRAINT syllabus_progress_pkey PRIMARY KEY (id);

CREATE TABLE public.reading_progress (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  profile_id uuid NOT NULL,
  course_id uuid,
  topic_id uuid,
  progress_percent integer NOT NULL DEFAULT 0,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  updated_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.practice_quiz_attempts (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  profile_id uuid NOT NULL,
  quiz_id uuid NOT NULL,
  score integer NOT NULL DEFAULT 0,
  answers jsonb DEFAULT '[]'::jsonb,
  created_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.ai_tutor_conversations (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  profile_id uuid NOT NULL,
  title text NOT NULL,
  openai_job bigint,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  updated_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.ai_tutor_messages (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  conversation_id uuid NOT NULL,
  profile_id uuid NOT NULL,
  role text NOT NULL DEFAULT 'user'::text,
  content text NOT NULL,
  steps jsonb,
  created_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.learning_resources (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  title text NOT NULL,
  description text,
  resource_type text,
  resource_url text,
  access_permission text NOT NULL DEFAULT 'public'::text,
  course_id uuid,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  updated_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.video_resources (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  title text NOT NULL,
  description text,
  course_id uuid,
  tutor_profile_id uuid,
  youtube_url text,
  playlist_id text,
  access_permission text NOT NULL DEFAULT 'public'::text,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  updated_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.textbooks (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  title text NOT NULL,
  author text,
  isbn text,
  publisher text,
  price_ngn integer NOT NULL DEFAULT 0,
  description text,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  updated_at timestamp with time zone NOT NULL DEFAULT now()
);


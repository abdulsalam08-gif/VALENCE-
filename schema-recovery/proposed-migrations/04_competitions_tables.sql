-- ============================================================================
-- VALENCE CANONICAL MIGRATION — Competition system — teams, registrations, attempts, results, rewards
-- Domain: 04_competitions
-- Generated: 2026-11-18 from live schema snapshot (source of truth)
-- Order: 04_competitions (run after all lower-numbered migrations)
-- ============================================================================

CREATE TABLE public.competitions (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  name text NOT NULL,
  description text,
  division text,
  status text NOT NULL DEFAULT 'draft'::text,
  duration_minutes integer NOT NULL DEFAULT 60,
  registration_closes timestamp with time zone,
  exam_starts timestamp with time zone,
  exam_ends timestamp with time zone,
  created_by uuid,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  updated_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.competition_categories (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  competition_id uuid NOT NULL,
  name text NOT NULL,
  description text,
  created_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.competition_subjects (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  competition_id uuid NOT NULL,
  name text NOT NULL,
  created_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.competition_rounds (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  competition_id uuid NOT NULL,
  round_name text NOT NULL,
  round_number integer NOT NULL,
  start_time timestamp with time zone,
  end_time timestamp with time zone,
  description text,
  created_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.competition_question_banks (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  competition_id uuid NOT NULL,
  bank_name text NOT NULL,
  description text,
  created_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.competition_questions (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  question_bank_id uuid NOT NULL,
  question_text text NOT NULL,
  question_type text NOT NULL DEFAULT 'mcq'::text,
  marks integer NOT NULL DEFAULT 1,
  difficulty text,
  syllabus_reference text,
  academic_reviewed boolean NOT NULL DEFAULT false,
  created_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.competition_options (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  question_id uuid NOT NULL,
  option_text text NOT NULL,
  is_correct boolean NOT NULL DEFAULT false,
  option_order integer NOT NULL DEFAULT 1,
  created_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.competition_marking_rubrics (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  competition_id uuid NOT NULL,
  rubric_name text NOT NULL,
  rubric_json jsonb,
  created_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.competition_teams (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  competition_id uuid NOT NULL,
  institution_id uuid NOT NULL,
  team_name text NOT NULL,
  created_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.competition_team_members (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  team_id uuid NOT NULL,
  profile_id uuid NOT NULL,
  role text NOT NULL DEFAULT 'competitor'::text,
  status text NOT NULL DEFAULT 'active'::text,
  created_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.competition_registrations (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  competition_id uuid NOT NULL,
  team_id uuid NOT NULL,
  profile_id uuid NOT NULL,
  registration_type text NOT NULL DEFAULT 'individual'::text,
  status text NOT NULL DEFAULT 'registered'::text,
  created_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.competition_attempts (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  competition_id uuid NOT NULL,
  profile_id uuid NOT NULL,
  team_id uuid,
  started_at timestamp with time zone NOT NULL DEFAULT now(),
  submitted_at timestamp with time zone,
  status text NOT NULL DEFAULT 'in_progress'::text,
  time_remaining_seconds integer,
  created_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.competition_answers (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  attempt_id uuid NOT NULL,
  question_id uuid NOT NULL,
  option_id uuid,
  answer text,
  marked boolean NOT NULL DEFAULT false,
  marks_awarded integer,
  created_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.competition_results (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  competition_id uuid NOT NULL,
  attempt_id uuid NOT NULL,
  profile_id uuid NOT NULL,
  total_score integer NOT NULL DEFAULT 0,
  status text NOT NULL DEFAULT 'pending'::text,
  rank_position integer,
  approved_by uuid,
  approved_at timestamp with time zone,
  created_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.competition_marks (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  attempt_id uuid NOT NULL,
  question_id uuid NOT NULL,
  marks_awarded integer NOT NULL DEFAULT 0,
  marked_by uuid,
  marked_at timestamp with time zone NOT NULL DEFAULT now(),
  created_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.competition_leaderboards (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  competition_id uuid NOT NULL,
  profile_id uuid,
  team_id uuid,
  institution_id uuid,
  score integer NOT NULL DEFAULT 0,
  rank_position integer,
  leaderboard_type text NOT NULL DEFAULT 'individual'::text,
  verified boolean NOT NULL DEFAULT false,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  updated_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.competition_rewards (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  competition_id uuid NOT NULL,
  profile_id uuid NOT NULL,
  institution_id uuid,
  placement_rank integer NOT NULL,
  prize_amount_ngn integer NOT NULL,
  status text NOT NULL DEFAULT 'pending'::text,
  audited_by uuid,
  disbursed_at timestamp with time zone,
  created_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.competition_awards (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  competition_id uuid NOT NULL,
  profile_id uuid NOT NULL,
  institution_id uuid,
  award_name text NOT NULL,
  award_type text,
  prize_amount_ngn integer,
  rank_position integer,
  awarded_at timestamp with time zone NOT NULL DEFAULT now(),
  created_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.competition_certificates (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  competition_id uuid NOT NULL,
  profile_id uuid NOT NULL,
  institution_id uuid,
  certificate_number text NOT NULL,
  certificate_url text,
  award_type text,
  rank_position integer,
  issued_at timestamp with time zone NOT NULL DEFAULT now(),
  created_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.competition_appeals (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  result_id uuid NOT NULL,
  profile_id uuid NOT NULL,
  appeal_reason text NOT NULL,
  status text NOT NULL DEFAULT 'pending'::text,
  reviewed_by uuid,
  reviewed_at timestamp with time zone,
  decision_notes text,
  created_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.competition_audit_logs (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  competition_id uuid NOT NULL,
  actor_profile_id uuid,
  action text NOT NULL,
  details jsonb DEFAULT '{}'::jsonb,
  created_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.competition_markers (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  competition_id uuid NOT NULL,
  marker_profile_id uuid NOT NULL,
  assigned_by uuid,
  assigned_at timestamp with time zone NOT NULL DEFAULT now(),
  created_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.competition_schools (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  competition_id uuid NOT NULL,
  institution_id uuid NOT NULL,
  status text NOT NULL DEFAULT 'registered'::text,
  registered_by uuid,
  created_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.arena_matches (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  competition_id uuid NOT NULL,
  team_a_id uuid NOT NULL,
  team_b_id uuid NOT NULL,
  winner_team_id uuid,
  status text NOT NULL DEFAULT 'scheduled'::text,
  played_at timestamp with time zone,
  created_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.school_top_valence_students (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  winner_user_id uuid NOT NULL,
  institution_id uuid NOT NULL,
  competition_id uuid NOT NULL,
  reward_id uuid,
  placement_rank integer NOT NULL,
  prize_amount_ngn integer NOT NULL,
  badge_label text NOT NULL DEFAULT 'Top VALENCE Student'::text,
  profile_spotlight boolean NOT NULL DEFAULT true,
  created_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.hall_of_fame_entries (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    competition_id uuid NOT NULL,
    profile_id uuid NOT NULL,
    institution_id uuid,
    placement_rank integer NOT NULL,
    badge_label text NOT NULL DEFAULT 'Hall of Fame'::text,
    year text,
    created_at timestamp with time zone NOT NULL DEFAULT now()
);
ALTER TABLE public.hall_of_fame_entries ADD CONSTRAINT hall_of_fame_entries_pkey PRIMARY KEY (id);


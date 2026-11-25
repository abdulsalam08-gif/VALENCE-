-- ============================================================================
-- VALENCE LIVE SCHEMA SNAPSHOT — TABLES (STEP 2, READ-ONLY EXPORT)
-- ============================================================================
-- SOURCE: Live Supabase project `gdgeogzmrvxtwdqtlwbu` (valence-platform),
--         eu-west-1, Postgres 17. Extracted read-only via catalog queries
--         (pg_class / pg_attribute / pg_attrdef) on 2026-11-18.
-- SCOPE: Schema definitions only. NO user data, NO secret values included.
-- NOTE: Table DDL captured column-level definitions (name, type, NOT NULL,
--       DEFAULT). Constraints, indexes, triggers, and RLS policies are in
--       separate files (03–06). This is the authoritative live schema.
-- ============================================================================

-- ============================================================================
-- TABLES: a–c (29 tables)
-- ============================================================================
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

CREATE TABLE public.advertiser_verifications (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  advertiser_id uuid NOT NULL,
  status text NOT NULL DEFAULT 'pending'::text,
  notes text,
  verified_by uuid,
  verified_at timestamp with time zone,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  updated_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.advertising_audit_logs (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  campaign_id uuid NOT NULL,
  actor_profile_id uuid,
  action text NOT NULL,
  details jsonb DEFAULT '{}'::jsonb,
  created_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.advertising_campaigns (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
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
  softcopy_url text
);

CREATE TABLE public.advertising_clicks (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  campaign_id uuid NOT NULL,
  click_count integer NOT NULL DEFAULT 0,
  date date NOT NULL DEFAULT (CURRENT_DATE)::date,
  created_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.advertising_enquiries (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  campaign_id uuid NOT NULL,
  advertiser_id uuid NOT NULL,
  student_profile_id uuid NOT NULL,
  message text,
  contact_mode text NOT NULL DEFAULT 'enquiry'::text,
  status text NOT NULL DEFAULT 'new'::text,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  updated_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.advertising_impressions (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  campaign_id uuid NOT NULL,
  impression_count integer NOT NULL DEFAULT 0,
  date date NOT NULL DEFAULT (CURRENT_DATE)::date,
  created_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.advertising_packages (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  name text NOT NULL,
  price_ngn integer NOT NULL,
  duration_days integer NOT NULL DEFAULT 7,
  placements text[],
  banner_sizes text[],
  target_audiences text[],
  campaign_limits integer NOT NULL DEFAULT 1,
  promotional_offers text,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  updated_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.advertising_payments (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  campaign_id uuid NOT NULL,
  amount_ngn integer NOT NULL,
  paystack_reference text NOT NULL,
  status text NOT NULL DEFAULT 'pending'::text,
  paystack_verify_job bigint,
  verified_at timestamp with time zone,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  updated_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.advertising_placements (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  campaign_id uuid NOT NULL,
  placement_name text NOT NULL,
  placement_location text,
  created_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.advertising_reports (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  campaign_id uuid NOT NULL,
  report_type text NOT NULL,
  metrics jsonb DEFAULT '{}'::jsonb,
  generated_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.advertisers (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  profile_id uuid NOT NULL,
  centre_name text NOT NULL,
  category text NOT NULL DEFAULT 'physical_centre'::text,
  logo_url text,
  address text,
  contact_details text,
  website text,
  social_links text[],
  business_description text,
  areas_of_specialisation text[],
  programmes_offered text[],
  credentials text,
  isbn_or_publisher text,
  verification_status text NOT NULL DEFAULT 'pending'::text,
  total_impressions integer NOT NULL DEFAULT 0,
  total_clicks integer NOT NULL DEFAULT 0,
  enquiry_count integer NOT NULL DEFAULT 0,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  updated_at timestamp with time zone NOT NULL DEFAULT now()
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

CREATE TABLE public.announcement_attachments (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  announcement_id uuid NOT NULL,
  file_url text NOT NULL,
  file_name text,
  file_type text,
  created_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.announcement_bookmarks (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  announcement_id uuid NOT NULL,
  profile_id uuid NOT NULL,
  created_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.announcement_comments (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  announcement_id uuid NOT NULL,
  profile_id uuid NOT NULL,
  content text NOT NULL,
  parent_comment_id uuid,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  updated_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.announcement_likes (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  announcement_id uuid NOT NULL,
  profile_id uuid NOT NULL,
  created_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.announcement_posts (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  profile_id uuid NOT NULL,
  institution_id uuid,
  study_group_id uuid,
  title text NOT NULL,
  content text NOT NULL,
  category text,
  audience text NOT NULL DEFAULT 'public'::text,
  programme text,
  course text,
  status text NOT NULL DEFAULT 'published'::text,
  is_official boolean NOT NULL DEFAULT false,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  updated_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.announcement_reports (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  announcement_id uuid NOT NULL,
  reporter_profile_id uuid NOT NULL,
  reason text NOT NULL,
  status text NOT NULL DEFAULT 'pending'::text,
  reviewed_by uuid,
  reviewed_at timestamp with time zone,
  created_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.announcement_shares (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  announcement_id uuid NOT NULL,
  profile_id uuid NOT NULL,
  shared_to text NOT NULL,
  created_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.announcements (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  title text NOT NULL,
  content text NOT NULL,
  published boolean NOT NULL DEFAULT false,
  created_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.app_secrets (
  name text PRIMARY KEY,
  value text NOT NULL,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  updated_at timestamp with time zone NOT NULL DEFAULT now()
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

CREATE TABLE public.assessment_questions (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  question_text text NOT NULL,
  correct_answer text NOT NULL,
  explanation text,
  marks integer NOT NULL DEFAULT 1,
  created_at timestamp with time zone NOT NULL DEFAULT now()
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

CREATE TABLE public.call_sessions (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  conversation_id uuid NOT NULL,
  status text NOT NULL DEFAULT 'ended'::text,
  started_at timestamp with time zone,
  ended_at timestamp with time zone,
  duration_seconds integer,
  created_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.call_signals (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  session_id uuid NOT NULL,
  signal_type text NOT NULL,
  payload jsonb DEFAULT '{}'::jsonb,
  created_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.class_attendance (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  class_schedule_id uuid NOT NULL,
  profile_id uuid NOT NULL,
  status text NOT NULL DEFAULT 'present'::text,
  notes text,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  updated_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.class_schedules (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  classroom_id uuid NOT NULL,
  start_time timestamp with time zone NOT NULL,
  end_time timestamp with time zone NOT NULL,
  status text NOT NULL DEFAULT 'scheduled'::text,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  updated_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.classrooms (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  examination_level_id uuid NOT NULL,
  name text NOT NULL,
  description text,
  tutor_profile_id uuid,
  capacity integer NOT NULL DEFAULT 30,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  updated_at timestamp with time zone NOT NULL DEFAULT now()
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

CREATE TABLE public.competition_audit_logs (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  competition_id uuid NOT NULL,
  actor_profile_id uuid,
  action text NOT NULL,
  details jsonb DEFAULT '{}'::jsonb,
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

CREATE TABLE public.competition_categories (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  competition_id uuid NOT NULL,
  name text NOT NULL,
  description text,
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

CREATE TABLE public.competition_markers (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  competition_id uuid NOT NULL,
  marker_profile_id uuid NOT NULL,
  assigned_by uuid,
  assigned_at timestamp with time zone NOT NULL DEFAULT now(),
  created_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.competition_marking_rubrics (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  competition_id uuid NOT NULL,
  rubric_name text NOT NULL,
  rubric_json jsonb,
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

CREATE TABLE public.competition_options (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  question_id uuid NOT NULL,
  option_text text NOT NULL,
  is_correct boolean NOT NULL DEFAULT false,
  option_order integer NOT NULL DEFAULT 1,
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

CREATE TABLE public.competition_registrations (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  competition_id uuid NOT NULL,
  team_id uuid NOT NULL,
  profile_id uuid NOT NULL,
  registration_type text NOT NULL DEFAULT 'individual'::text,
  status text NOT NULL DEFAULT 'registered'::text,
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

CREATE TABLE public.competition_schools (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  competition_id uuid NOT NULL,
  institution_id uuid NOT NULL,
  status text NOT NULL DEFAULT 'registered'::text,
  registered_by uuid,
  created_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.competition_subjects (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  competition_id uuid NOT NULL,
  name text NOT NULL,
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

CREATE TABLE public.competition_teams (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  competition_id uuid NOT NULL,
  institution_id uuid NOT NULL,
  team_name text NOT NULL,
  created_at timestamp with time zone NOT NULL DEFAULT now()
);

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

CREATE TABLE public.connection_requests (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  sender_profile_id uuid NOT NULL,
  receiver_profile_id uuid NOT NULL,
  status text NOT NULL DEFAULT 'pending'::text,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  updated_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.conversation_members (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  conversation_id uuid NOT NULL,
  profile_id uuid NOT NULL,
  role text NOT NULL DEFAULT 'member'::text,
  muted boolean NOT NULL DEFAULT false,
  last_read_at timestamp with time zone,
  joined_at timestamp with time zone NOT NULL DEFAULT now(),
  created_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.conversations (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  conversation_type text NOT NULL DEFAULT 'direct'::text,
  profile_a_id uuid,
  profile_b_id uuid,
  created_by uuid,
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

CREATE TABLE public.courses (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  examination_level_id uuid NOT NULL,
  code text NOT NULL,
  title text NOT NULL,
  description text,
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

CREATE TABLE public.delivery_zones (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  name text NOT NULL,
  states text[],
  fee_ngn integer NOT NULL,
  is_free boolean NOT NULL DEFAULT false,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  updated_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.discount_rules (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  programme_id uuid NOT NULL,
  level_id uuid,
  min_items integer NOT NULL,
  discount_percent integer NOT NULL,
  description text,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  updated_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.discussion_bookmarks (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  post_id uuid NOT NULL,
  profile_id uuid NOT NULL,
  created_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.discussion_categories (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  name text NOT NULL,
  description text,
  created_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.discussion_comments (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  post_id uuid NOT NULL,
  profile_id uuid NOT NULL,
  content text NOT NULL,
  parent_comment_id uuid,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  updated_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.discussion_likes (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  post_id uuid NOT NULL,
  profile_id uuid NOT NULL,
  created_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.discussion_posts (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  category_id uuid NOT NULL,
  profile_id uuid NOT NULL,
  title text NOT NULL,
  content text NOT NULL,
  status text NOT NULL DEFAULT 'published'::text,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  updated_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.enrolments (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  profile_id uuid NOT NULL,
  programme_id uuid NOT NULL,
  examination_level_id uuid NOT NULL,
  enrolled_at timestamp with time zone NOT NULL DEFAULT now(),
  created_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.event_registrations (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  event_id uuid NOT NULL,
  profile_id uuid NOT NULL,
  status text NOT NULL DEFAULT 'registered'::text,
  created_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.examination_levels (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  programme_id uuid NOT NULL,
  code text NOT NULL,
  level_name text NOT NULL,
  sort_order integer NOT NULL DEFAULT 0,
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

CREATE TABLE public.exemption_qualifications (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  programme_id uuid NOT NULL,
  qualification_code text NOT NULL,
  qualification_name text NOT NULL,
  recognised_body text,
  created_at timestamp with time zone NOT NULL DEFAULT now()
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

CREATE TABLE public.fee_components (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  examination_level_id uuid NOT NULL,
  component_name text NOT NULL,
  amount_ngn integer NOT NULL,
  sort_order integer NOT NULL DEFAULT 0,
  created_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.forum_categories (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  name text NOT NULL,
  description text,
  created_at timestamp with time zone NOT NULL DEFAULT now()
);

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

CREATE TABLE public.live_class_attendance (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  session_id uuid NOT NULL,
  profile_id uuid NOT NULL,
  status text NOT NULL DEFAULT 'present'::text,
  created_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.live_class_sessions (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  classroom_id uuid NOT NULL,
  topic text,
  start_time timestamp with time zone NOT NULL,
  end_time timestamp with time zone,
  meeting_link text,
  status text NOT NULL DEFAULT 'scheduled'::text,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  updated_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.message_attachments (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  message_id uuid NOT NULL,
  file_url text NOT NULL,
  file_type text,
  file_name text,
  created_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.messages (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  conversation_id uuid NOT NULL,
  sender_profile_id uuid NOT NULL,
  content text,
  message_type text NOT NULL DEFAULT 'text'::text,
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

CREATE TABLE public.moderation_reports (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  reporter_profile_id uuid NOT NULL,
  target_type text NOT NULL,
  target_id uuid NOT NULL,
  reason text NOT NULL,
  status text NOT NULL DEFAULT 'pending'::text,
  reviewed_by uuid,
  reviewed_at timestamp with time zone,
  created_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.notifications (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  profile_id uuid NOT NULL,
  title text NOT NULL,
  body text,
  type text,
  data jsonb DEFAULT '{}'::jsonb,
  is_read boolean NOT NULL DEFAULT false,
  created_at timestamp with time zone NOT NULL DEFAULT now()
);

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

CREATE TABLE public.order_items (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  order_id uuid NOT NULL,
  product_id uuid NOT NULL,
  quantity integer NOT NULL DEFAULT 1,
  unit_price_ngn integer NOT NULL,
  line_total_ngn integer NOT NULL,
  created_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.orders (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  profile_id uuid NOT NULL,
  subtotal_ngn integer NOT NULL DEFAULT 0,
  delivery_fee_ngn integer NOT NULL DEFAULT 0,
  total_ngn integer NOT NULL DEFAULT 0,
  delivery_zone_id uuid,
  delivery_address text,
  status text NOT NULL DEFAULT 'unpaid'::text,
  paystack_reference text,
  paid_at timestamp with time zone,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  updated_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.payment_receipts (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  profile_id uuid NOT NULL,
  transaction_id uuid NOT NULL,
  receipt_number text NOT NULL,
  amount_ngn integer NOT NULL,
  receipt_url text,
  created_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.payment_transactions (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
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
  updated_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.payments (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  profile_id uuid NOT NULL,
  amount_ngn integer NOT NULL,
  currency text NOT NULL DEFAULT 'NGN'::text,
  reference text NOT NULL,
  paystack_reference text,
  payment_type text,
  status text NOT NULL DEFAULT 'pending'::text,
  payload jsonb DEFAULT '{}'::jsonb,
  verified_at timestamp with time zone,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  updated_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.paystack_webhook_events (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  event_id text NOT NULL,
  event_type text,
  payload jsonb,
  signature text,
  processed boolean NOT NULL DEFAULT false,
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

CREATE TABLE public.practice_quiz_attempts (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  profile_id uuid NOT NULL,
  quiz_id uuid NOT NULL,
  score integer NOT NULL DEFAULT 0,
  answers jsonb DEFAULT '[]'::jsonb,
  created_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.product_prices (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  product_id uuid NOT NULL,
  price_ngn integer NOT NULL,
  is_active boolean NOT NULL DEFAULT true,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  updated_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.products (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  name text NOT NULL,
  description text,
  product_type text NOT NULL,
  price_ngn integer NOT NULL DEFAULT 0,
  is_available boolean NOT NULL DEFAULT true,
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

CREATE TABLE public.reading_progress (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  profile_id uuid NOT NULL,
  course_id uuid,
  topic_id uuid,
  progress_percent integer NOT NULL DEFAULT 0,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  updated_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.receipts (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  profile_id uuid NOT NULL,
  order_id uuid NOT NULL,
  receipt_number text NOT NULL,
  amount_ngn integer NOT NULL,
  receipt_url text,
  created_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.student_fee_unlocks (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  profile_id uuid NOT NULL,
  programme_id uuid NOT NULL,
  examination_level_id uuid NOT NULL,
  amount_paid_ngn integer NOT NULL DEFAULT 3000,
  paystack_reference text,
  payment_status text NOT NULL DEFAULT 'successful'::text,
  payment_verified_at timestamp with time zone,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  updated_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.study_group_members (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  study_group_id uuid NOT NULL,
  profile_id uuid NOT NULL,
  role text NOT NULL DEFAULT 'member'::text,
  status text NOT NULL DEFAULT 'active'::text,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  updated_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.study_group_messages (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  study_group_id uuid NOT NULL,
  profile_id uuid NOT NULL,
  content text NOT NULL,
  created_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.study_groups (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  name text NOT NULL,
  description text,
  created_by_profile_id uuid NOT NULL,
  institution_id uuid,
  programme text,
  course text,
  examination_level text,
  access_type text NOT NULL DEFAULT 'public'::text,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  updated_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.study_sessions (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  profile_id uuid NOT NULL,
  course_id uuid,
  duration_minutes integer NOT NULL DEFAULT 0,
  notes text,
  session_date timestamp with time zone NOT NULL DEFAULT now(),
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

CREATE TABLE public.tuition_enrolments (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  profile_id uuid NOT NULL,
  examination_level_id uuid NOT NULL,
  course_ids text[],
  enrolled_at timestamp with time zone NOT NULL DEFAULT now(),
  created_at timestamp with time zone NOT NULL DEFAULT now()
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

CREATE TABLE public.tutor_rate_requests (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  tutor_profile_id uuid NOT NULL,
  requested_rate text,
  status text NOT NULL DEFAULT 'pending'::text,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  updated_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.user_blocks (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  blocker_profile_id uuid NOT NULL,
  blocked_profile_id uuid NOT NULL,
  created_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.user_connections (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  profile_a_id uuid NOT NULL,
  profile_b_id uuid NOT NULL,
  status text NOT NULL DEFAULT 'pending'::text,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  updated_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.user_follows (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  follower_profile_id uuid NOT NULL,
  followed_profile_id uuid NOT NULL,
  created_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.user_roles (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL,
  role text NOT NULL,
  assigned_by uuid,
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

-- ============================================================================
-- APPENDIX: 13 TABLES EXPORTED POST-GAP (Step 3 reconciliation)
-- These tables exist in live DB but were missed in the initial batch capture.
-- ============================================================================

-- content_reports
CREATE TABLE public.content_reports (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    reporter_profile_id uuid NOT NULL,
    target_type text NOT NULL,
    target_id uuid NOT NULL,
    reason text NOT NULL,
    description text,
    status text NOT NULL DEFAULT 'pending'::text,
    reviewed_by uuid,
    created_at timestamp with time zone NOT NULL DEFAULT now(),
    updated_at timestamp with time zone NOT NULL DEFAULT now()
);
ALTER TABLE public.content_reports ADD CONSTRAINT content_reports_pkey PRIMARY KEY (id);

-- examination_sessions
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

-- exemption_course_mappings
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

-- flashcard_decks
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

-- forum_replies
CREATE TABLE public.forum_replies (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    thread_id uuid NOT NULL,
    author_profile_id uuid NOT NULL,
    content text NOT NULL,
    created_at timestamp with time zone NOT NULL DEFAULT now(),
    updated_at timestamp with time zone NOT NULL DEFAULT now()
);
ALTER TABLE public.forum_replies ADD CONSTRAINT forum_replies_pkey PRIMARY KEY (id);

-- forum_threads
CREATE TABLE public.forum_threads (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    category_id uuid NOT NULL,
    author_profile_id uuid NOT NULL,
    title text NOT NULL,
    content text NOT NULL,
    is_pinned boolean NOT NULL DEFAULT false,
    status text NOT NULL DEFAULT 'open'::text,
    created_at timestamp with time zone NOT NULL DEFAULT now(),
    updated_at timestamp with time zone NOT NULL DEFAULT now()
);
ALTER TABLE public.forum_threads ADD CONSTRAINT forum_threads_pkey PRIMARY KEY (id);

-- hall_of_fame_entries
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

-- profile_photos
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

-- student_notes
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

-- student_profiles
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

-- study_plans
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

-- study_sessions_log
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

-- syllabus_progress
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

-- ============================================================================
-- END OF TABLE DDL SNAPSHOT
-- Total live tables: 145 (verified via pg_tables catalog query)
-- 140 original + 13 appendix (post-gap)
-- ============================================================================

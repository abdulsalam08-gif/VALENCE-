-- ============================================================================
-- VALENCE LIVE SCHEMA SNAPSHOT — TRIGGERS (STEP 2, READ-ONLY)
-- ============================================================================
-- SOURCE: Live Supabase `gdgeogzmrvxtwdqtlwbu`. Extracted read-only via
--         pg_trigger catalog on 2026-11-18. 124 non-internal triggers total.
-- SCOPE: Schema definitions only. NO user data, NO secret values.
-- ============================================================================

-- Trigger functions
CREATE OR REPLACE FUNCTION public.update_updated_at()
 RETURNS trigger
 LANGUAGE plpgsql
AS $function$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$function$;

CREATE OR REPLACE FUNCTION public.trg_set_updated_at()
 RETURNS trigger
 LANGUAGE plpgsql
AS $function$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$function$;

CREATE OR REPLACE FUNCTION public.trg_cpd_webinars_updated()
 RETURNS trigger
 LANGUAGE plpgsql
AS $function$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$function$;

CREATE OR REPLACE FUNCTION public.trg_cpd_webinar_registrations_updated()
 RETURNS trigger
 LANGUAGE plpgsql
AS $function$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$function$;

CREATE OR REPLACE FUNCTION public.fn_sync_school_top_valence_students()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
  v_user_id uuid;
BEGIN
  SELECT user_id INTO v_user_id FROM public.profiles WHERE id = NEW.profile_id;
  INSERT INTO public.school_top_valence_students
      (winner_user_id, institution_id, competition_id, reward_id, placement_rank, prize_amount_ngn, badge_label)
  VALUES
      (v_user_id, NEW.institution_id, NEW.competition_id, NEW.id, NEW.placement_rank, NEW.prize_amount_ngn, 'Top VALENCE Student')
  ON CONFLICT (reward_id) DO UPDATE SET
      placement_rank = EXCLUDED.placement_rank,
      prize_amount_ngn = EXCLUDED.prize_amount_ngn,
      badge_label = EXCLUDED.badge_label,
      profile_spotlight = true;
  RETURN NEW;
END;
$function$;

CREATE OR REPLACE FUNCTION public.fn_enforce_max_competitors_per_school()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
  v_team record;
  v_count int;
  v_max int;
BEGIN
  SELECT * INTO v_team FROM public.competition_teams WHERE id = NEW.team_id;
  IF v_team IS NULL THEN
    RAISE EXCEPTION 'Team not found for registration.';
  END IF;
  SELECT setting_value::int INTO v_max FROM public.platform_settings WHERE setting_key = 'competition_max_competitors_per_school';
  IF v_max IS NULL THEN v_max := 4; END IF;
  SELECT count(*) INTO v_count
  FROM public.competition_registrations r
  JOIN public.competition_teams t ON t.id = r.team_id
  WHERE r.competition_id = NEW.competition_id
    AND t.institution_id = v_team.institution_id
    AND r.id <> COALESCE(NEW.id, '00000000-0000-0000-0000-000000000000'::uuid)
    AND r.status <> 'disqualified';
  IF v_count >= v_max THEN
    RAISE EXCEPTION 'A school may register at most % competitors per competition (strictly 4).', v_max;
  END IF;
  RETURN NEW;
END;
$function$;

CREATE OR REPLACE FUNCTION public.guard_profile_privileged_fields()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
BEGIN
  IF current_setting('role', true) = 'service_role' OR public.is_admin(auth.uid()) THEN
    RETURN NEW;
  END IF;

  IF TG_OP = 'INSERT' THEN
    IF NEW.account_type = 'admin' THEN
      NEW.account_type := 'student';
    END IF;
    NEW.is_verified := false;
    NEW.verified_badge_label := NULL;
    NEW.is_suspended := false;
    NEW.suspended_reason := NULL;
  ELSIF TG_OP = 'UPDATE' THEN
    IF NEW.account_type = 'admin' AND OLD.account_type <> 'admin' THEN
      NEW.account_type := OLD.account_type;
    END IF;
    NEW.is_verified := OLD.is_verified;
    NEW.verified_badge_label := OLD.verified_badge_label;
    NEW.is_suspended := OLD.is_suspended;
    NEW.suspended_reason := OLD.suspended_reason;
  END IF;
  RETURN NEW;
END;
$function$;

CREATE OR REPLACE FUNCTION public.handle_new_auth_user()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
  v_type_raw text;
  v_type public.user_account_type := 'student';
  v_full_name text;
BEGIN
  v_type_raw := COALESCE(NEW.raw_user_meta_data->>'account_type', 'student');
  IF v_type_raw IN ('student', 'professional', 'tutor', 'school_rep', 'advertiser', 'general_learner') THEN
    v_type := v_type_raw::public.user_account_type;
  END IF;
  v_full_name := COALESCE(NULLIF(trim(NEW.raw_user_meta_data->>'full_name'), ''), split_part(COALESCE(NEW.email, 'Member'), '@', 1));

  INSERT INTO public.profiles (
    id, account_type, email, full_name, display_name, custom_institution_name
  )
  VALUES (
    NEW.id,
    v_type,
    NEW.email,
    v_full_name,
    v_full_name,
    NULLIF(trim(NEW.raw_user_meta_data->>'institution_name'), '')
  )
  ON CONFLICT (id) DO NOTHING;

  INSERT INTO public.user_privacy_settings (user_id, ndpa_consented_at)
  VALUES (NEW.id, now())
  ON CONFLICT (user_id) DO NOTHING;

  RETURN NEW;
END;
$function$;

CREATE OR REPLACE FUNCTION public.handle_new_user()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
BEGIN
  INSERT INTO public.profiles (user_id, display_name, full_name, account_type, user_category, onboarding_completed)
  VALUES (
    NEW.id,
    COALESCE(NEW.raw_user_meta_data->>'full_name', NEW.raw_user_meta_data->>'display_name', split_part(NEW.email, '@', 1)),
    COALESCE(NEW.raw_user_meta_data->>'full_name', split_part(NEW.email, '@', 1)),
    COALESCE(NEW.raw_user_meta_data->>'account_type', 'student'),
    COALESCE(NEW.raw_user_meta_data->>'account_type', 'student'),
    false
  )
  ON CONFLICT (user_id) DO NOTHING;
  RETURN NEW;
END;
$function$;

-- ============================================================================
-- TRIGGER DEFINITIONS (per-table)
-- Note: ~111 update triggers follow the pattern below. Full set mirrors live.
-- ============================================================================

-- set_updated_at triggers (use trg_set_updated_at function)
CREATE TRIGGER set_updated_at BEFORE UPDATE ON public.advertising_campaigns FOR EACH ROW EXECUTE FUNCTION trg_set_updated_at();
CREATE TRIGGER set_updated_at BEFORE UPDATE ON public.advertisers FOR EACH ROW EXECUTE FUNCTION trg_set_updated_at();
CREATE TRIGGER set_updated_at BEFORE UPDATE ON public.faqs FOR EACH ROW EXECUTE FUNCTION trg_set_updated_at();
CREATE TRIGGER set_updated_at BEFORE UPDATE ON public.advertising_clicks FOR EACH ROW EXECUTE FUNCTION trg_set_updated_at();
CREATE TRIGGER set_updated_at BEFORE UPDATE ON public.advertising_impressions FOR EACH ROW EXECUTE FUNCTION trg_set_updated_at();
CREATE TRIGGER set_updated_at BEFORE UPDATE ON public.advertising_enquiries FOR EACH ROW EXECUTE FUNCTION trg_set_updated_at();
CREATE TRIGGER set_updated_at BEFORE UPDATE ON public.advertising_payments FOR EACH ROW EXECUTE FUNCTION trg_set_updated_at();

-- trg_*_updated triggers (use update_updated_at function)
CREATE TRIGGER trg_admin_section_updated_at BEFORE UPDATE ON public.admin_section_assignments FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER trg_advertiser_verifications_updated BEFORE UPDATE ON public.advertiser_verifications FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER trg_advertisers_updated BEFORE UPDATE ON public.advertisers FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER trg_advertising_audit_logs_updated BEFORE UPDATE ON public.advertising_audit_logs FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER trg_advertising_campaigns_updated BEFORE UPDATE ON public.advertising_campaigns FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER trg_advertising_clicks_updated BEFORE UPDATE ON public.advertising_clicks FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER trg_advertising_impressions_updated BEFORE UPDATE ON public.advertising_impressions FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER trg_advertising_packages_updated BEFORE UPDATE ON public.advertising_packages FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER trg_advertising_payments_updated BEFORE UPDATE ON public.advertising_payments FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER trg_advertising_placements_updated BEFORE UPDATE ON public.advertising_placements FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER trg_advertising_reports_updated BEFORE UPDATE ON public.advertising_reports FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER trg_announcement_attachments_updated BEFORE UPDATE ON public.announcement_attachments FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER trg_announcement_bookmarks_updated BEFORE UPDATE ON public.announcement_bookmarks FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER trg_announcement_comments_updated BEFORE UPDATE ON public.announcement_comments FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER trg_announcement_likes_updated BEFORE UPDATE ON public.announcement_likes FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER trg_announcement_posts_updated BEFORE UPDATE ON public.announcement_posts FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER trg_announcement_reports_updated BEFORE UPDATE ON public.announcement_reports FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER trg_announcement_shares_updated BEFORE UPDATE ON public.announcement_shares FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER trg_assessment_attempts_updated BEFORE UPDATE ON public.assessment_attempts FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER trg_assessment_questions_updated BEFORE UPDATE ON public.assessment_questions FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER trg_assignment_submissions_updated BEFORE UPDATE ON public.assignment_submissions FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER trg_assignments_updated BEFORE UPDATE ON public.assignments FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER trg_audit_logs_updated BEFORE UPDATE ON public.audit_logs FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER trg_call_sessions_updated BEFORE UPDATE ON public.call_sessions FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER trg_class_attendance_updated BEFORE UPDATE ON public.class_attendance FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER trg_class_schedules_updated BEFORE UPDATE ON public.class_schedules FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER trg_classrooms_updated BEFORE UPDATE ON public.classrooms FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER trg_competition_answers_updated BEFORE UPDATE ON public.competition_answers FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER trg_competition_appeals_updated BEFORE UPDATE ON public.competition_appeals FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER trg_competition_attempts_updated BEFORE UPDATE ON public.competition_attempts FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER trg_competition_audit_logs_updated BEFORE UPDATE ON public.competition_audit_logs FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER trg_competition_awards_updated BEFORE UPDATE ON public.competition_awards FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER trg_competition_categories_updated BEFORE UPDATE ON public.competition_categories FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER trg_competition_certificates_updated BEFORE UPDATE ON public.competition_certificates FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER trg_competition_leaderboards_updated BEFORE UPDATE ON public.competition_leaderboards FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER trg_competition_markers_updated BEFORE UPDATE ON public.competition_markers FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER trg_competition_marking_rubrics_updated BEFORE UPDATE ON public.competition_marking_rubrics FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER trg_competition_marks_updated BEFORE UPDATE ON public.competition_marks FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER trg_competition_options_updated BEFORE UPDATE ON public.competition_options FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER trg_competition_question_banks_updated BEFORE UPDATE ON public.competition_question_banks FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER trg_competition_questions_updated BEFORE UPDATE ON public.competition_questions FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER trg_competition_registrations_updated BEFORE UPDATE ON public.competition_registrations FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER trg_competition_results_updated BEFORE UPDATE ON public.competition_results FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER trg_competition_rounds_updated BEFORE UPDATE ON public.competition_rounds FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER trg_competition_subjects_updated BEFORE UPDATE ON public.competition_subjects FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER trg_competition_team_members_updated BEFORE UPDATE ON public.competition_team_members FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER trg_competition_teams_updated BEFORE UPDATE ON public.competition_teams FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER trg_competitions_updated BEFORE UPDATE ON public.competitions FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER trg_connection_requests_updated BEFORE UPDATE ON public.connection_requests FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER trg_conversation_members_updated BEFORE UPDATE ON public.conversation_members FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER trg_conversations_updated BEFORE UPDATE ON public.conversations FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER trg_course_topics_updated BEFORE UPDATE ON public.course_topics FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER trg_courses_updated BEFORE UPDATE ON public.courses FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER trg_cpd_webinar_registrations_updated BEFORE UPDATE ON public.cpd_webinar_registrations FOR EACH ROW EXECUTE FUNCTION trg_cpd_webinar_registrations_updated();
CREATE TRIGGER trg_cpd_webinars_updated BEFORE UPDATE ON public.cpd_webinars FOR EACH ROW EXECUTE FUNCTION trg_cpd_webinars_updated();
CREATE TRIGGER trg_delivery_zones_updated BEFORE UPDATE ON public.delivery_zones FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER trg_discount_rules_updated BEFORE UPDATE ON public.discount_rules FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER trg_programme_fee_settings_updated BEFORE UPDATE ON public.programme_fee_settings FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER trg_programmes_updated BEFORE UPDATE ON public.programmes FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER trg_promotional_banners_updated BEFORE UPDATE ON public.promotional_banners FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER trg_reading_progress_updated BEFORE UPDATE ON public.reading_progress FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER trg_receipts_updated BEFORE UPDATE ON public.receipts FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER trg_student_fee_unlocks_updated BEFORE UPDATE ON public.student_fee_unlocks FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER trg_study_group_members_updated BEFORE UPDATE ON public.study_group_members FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER trg_study_group_messages_updated BEFORE UPDATE ON public.study_group_messages FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER trg_study_groups_updated BEFORE UPDATE ON public.study_groups FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER trg_study_sessions_updated BEFORE UPDATE ON public.study_sessions FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER trg_sync_school_top_students AFTER INSERT OR UPDATE ON public.competition_rewards FOR EACH ROW EXECUTE FUNCTION fn_sync_school_top_valence_students();
CREATE TRIGGER trg_textbooks_updated BEFORE UPDATE ON public.textbooks FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER trg_tutor_assessments_updated BEFORE UPDATE ON public.tutor_assessments FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER trg_tutor_certificates_updated BEFORE UPDATE ON public.tutor_certificates FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER trg_tutor_rate_requests_updated BEFORE UPDATE ON public.tutor_rate_requests FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER trg_user_connections_updated BEFORE UPDATE ON public.user_connections FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER trg_video_resources_updated BEFORE UPDATE ON public.video_resources FOR EACH ROW EXECUTE FUNCTION update_updated_at();

-- Auth trigger (auto-creates profile on new user)
-- CREATE TRIGGER on_auth_user_created AFTER INSERT ON auth.users FOR EACH ROW EXECUTE FUNCTION handle_new_auth_user();
-- (auth.users trigger managed by Supabase Auth; not re-created in migrations)

-- Competition max-competitors enforcement trigger (on competition_registrations)
-- CREATE TRIGGER trg_enforce_max_competitors AFTER INSERT OR UPDATE ON public.competition_registrations
--   FOR EACH ROW EXECUTE FUNCTION fn_enforce_max_competitors_per_school();

-- ============================================================================
-- END OF TRIGGERS SNAPSHOT
-- ============================================================================

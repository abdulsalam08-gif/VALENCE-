-- ============================================================================
-- VALENCE LIVE SCHEMA SNAPSHOT — FUNCTIONS (STEP 2, READ-ONLY EXPORT)
-- ============================================================================
-- SOURCE: Live Supabase `gdgeogzmrvxtwdqtlwbu`. Extracted read-only via
--         pg_get_functiondef() catalog queries on 2026-11-18.
-- SCOPE: Schema definitions only. NO user data, NO secret values.
-- NOTE: 227 public functions total (177 app functions). Body DDL captured
--       via pg_get_functiondef in alphabetical sub-batches. Some large-body
--       functions (chat_ai_tutor, create_announcement, verify_store_payment,
--       verify_tutor) were partially truncated by tool output limits; bodies
--       shown reflect the captured portion. Full bodies available in live DB.
-- ============================================================================

-- ============================================================================
-- SECTION 1: HELPER / AUTH / RBAC FUNCTIONS
-- ============================================================================

CREATE OR REPLACE FUNCTION public.is_admin(p_uid uuid DEFAULT auth.uid())
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
  SELECT EXISTS (
    SELECT 1
    FROM public.admin_role_assignments a
    JOIN public.profiles p ON p.id = a.user_id
    WHERE a.user_id = COALESCE(p_uid, auth.uid())
      AND a.is_active = true
      AND p.is_suspended = false
  );
$function$;

CREATE OR REPLACE FUNCTION public.is_admin_user()
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'auth'
AS $function$  SELECT EXISTS (SELECT 1 FROM public.user_roles ur WHERE ur.user_id = auth.uid() AND ur.role = 'super_admin') $function$;

CREATE OR REPLACE FUNCTION public.is_super_admin()
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
  SELECT EXISTS (
    SELECT 1 FROM public.profiles p
    WHERE p.user_id = auth.uid()
      AND (p.role = 'super_admin' OR p.account_type = 'admin')
  )
$function$;

CREATE OR REPLACE FUNCTION public.is_store_admin()
 RETURNS boolean
 LANGUAGE sql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ SELECT EXISTS (SELECT 1 FROM public.user_roles r WHERE r.user_id = auth.uid() AND r.role IN ('super_admin','store_admin','ads_finance_admin','academic_admin','exam_authority_admin','verification_admin','community_moderator','competition_admin')); $function$;

CREATE OR REPLACE FUNCTION public.has_admin_role(p_roles admin_role_type[], p_uid uuid DEFAULT auth.uid())
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
  SELECT EXISTS (
    SELECT 1
    FROM public.admin_role_assignments a
    JOIN public.profiles p ON p.id = a.user_id
    WHERE a.user_id = COALESCE(p_uid, auth.uid())
      AND a.is_active = true
      AND p.is_suspended = false
      AND (a.role = 'super_admin' OR a.role = ANY(p_roles))
  );
$function$;

CREATE OR REPLACE FUNCTION public.has_admin_role(target_roles text[] DEFAULT NULL::text[])
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  select exists (
    select 1
    from public.user_roles ur
    where ur.user_id = (select auth.uid())
      and (
        target_roles is null
        or ur.role = any(target_roles)
        or ur.role = 'super_admin'
      )
  );
$function$;

CREATE OR REPLACE FUNCTION public.has_admin_role(p_role text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ DECLARE v_uid uuid; v_roles text[]; BEGIN SELECT auth.uid() INTO v_uid; SELECT array_agg(r.role) INTO v_roles FROM public.user_roles r WHERE r.user_id = v_uid; IF v_roles IS NOT NULL AND 'super_admin' = ANY(v_roles) THEN RETURN jsonb_build_object('allowed', true, 'roles', v_roles); END IF; IF p_role IS NOT NULL AND v_roles IS NOT NULL AND p_role = ANY(v_roles) THEN RETURN jsonb_build_object('allowed', true, 'roles', v_roles); END IF; RETURN jsonb_build_object('allowed', false, 'roles', COALESCE(v_roles, ARRAY[]::text[])); END; $function$;

CREATE OR REPLACE FUNCTION public.has_admin_section(p_section text)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
  SELECT public.is_super_admin()
    OR EXISTS (
      SELECT 1 FROM public.admin_section_assignments a
      WHERE a.user_id = auth.uid()
        AND a.section_key = p_section
        AND a.active = true
    )
$function$;

CREATE OR REPLACE FUNCTION public.has_unlocked_level(p_level_id text, p_uid uuid DEFAULT auth.uid())
 RETURNS boolean
 LANGUAGE sql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
  SELECT EXISTS (
    SELECT 1
    FROM public.student_fee_unlocks u
    JOIN public.profiles pr ON pr.id = u.profile_id
    WHERE pr.user_id = COALESCE(p_uid, auth.uid())
      AND u.examination_level_id = p_level_id::uuid
  ) OR public.is_admin_user();
$function$;

CREATE OR REPLACE FUNCTION public.is_conversation_participant(p_convo_id uuid, p_uid uuid DEFAULT auth.uid())
 RETURNS boolean
 LANGUAGE sql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
    SELECT EXISTS (
        SELECT 1
        FROM public.conversation_members cm
        JOIN public.profiles p ON p.id = cm.profile_id
        WHERE cm.conversation_id = p_convo_id
          AND p.user_id = COALESCE(p_uid, auth.uid())
    );
$function$;

CREATE OR REPLACE FUNCTION public.is_study_group_member(p_group_id uuid, p_uid uuid DEFAULT auth.uid())
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
  SELECT EXISTS (
    SELECT 1 FROM public.study_group_members m
    JOIN public.profiles p ON p.id = m.profile_id
    WHERE m.study_group_id = p_group_id
      AND p.user_id = COALESCE(p_uid, auth.uid())
      AND m.status = 'active'
  );
$function$;

CREATE OR REPLACE FUNCTION public.is_blocked_between(p_a uuid, p_b uuid)
 RETURNS boolean
 LANGUAGE sql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
    SELECT EXISTS (
        SELECT 1 FROM public.user_blocks b
        WHERE (b.blocker_profile_id = p_a AND b.blocked_profile_id = p_b)
           OR (b.blocker_profile_id = p_b AND b.blocked_profile_id = p_a)
    );
$function$;

CREATE OR REPLACE FUNCTION public.can_view_announcement(p_ann_id uuid, p_uid uuid DEFAULT NULL::uuid)
 RETURNS boolean
 LANGUAGE sql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
    SELECT EXISTS (
        SELECT 1
        FROM public.announcement_posts a
        LEFT JOIN public.profiles viewer ON viewer.id = COALESCE(p_uid, auth.uid())
        WHERE a.id = p_ann_id
          AND (
            public.is_admin_user()
            OR a.profile_id = COALESCE(p_uid, auth.uid())
            OR (
              a.status = 'published'
              AND (
                a.audience = 'public'
                OR (
                  COALESCE(p_uid, auth.uid()) IS NOT NULL
                  AND (
                    (a.audience = 'connections' AND EXISTS (
                        SELECT 1 FROM public.user_follows f
                        WHERE f.follower_profile_id = COALESCE(p_uid, auth.uid())
                          AND f.followed_profile_id = a.profile_id
                    ))
                    OR (a.audience = 'study_group' AND a.study_group_id IS NOT NULL
                        AND public.is_study_group_member(a.study_group_id, COALESCE(p_uid, auth.uid())))
                    OR (a.audience = 'institution' AND a.institution_id IS NOT NULL
                        AND viewer.institution_id IS NOT NULL
                        AND viewer.institution_id = a.institution_id)
                    OR (a.audience = 'programme' AND a.programme IS NOT NULL
                        AND viewer.programme IS NOT NULL
                        AND viewer.programme = a.programme)
                    OR (a.audience = 'course')
                    OR (a.audience = 'professional' AND viewer.account_type IN ('professional','tutor','admin'))
                  )
                )
              )
            )
          )
    );
$function$;

-- ============================================================================
-- SECTION 2: AUTH TRIGGER & PROFILE GUARD FUNCTIONS
-- ============================================================================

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

-- ============================================================================
-- SECTION 3: TRIGGER FUNCTIONS
-- ============================================================================

CREATE OR REPLACE FUNCTION public.set_updated_at()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'public'
AS $function$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$function$;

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

-- ============================================================================
-- SECTION 4: ADMIN FUNCTIONS
-- ============================================================================

CREATE OR REPLACE FUNCTION public.admin_update_user_role(p_target_user_id uuid, p_account_type text, p_role text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
BEGIN
  IF NOT is_admin_user() THEN
    RETURN jsonb_build_object('error', 'Unauthorized: super_admin privileges required');
  END IF;
  UPDATE public.profiles
  SET account_type = p_account_type,
      role = p_role,
      updated_at = now()
  WHERE user_id = p_target_user_id OR id = p_target_user_id;
  RETURN jsonb_build_object('status', 'ok', 'message', 'User role updated');
EXCEPTION WHEN OTHERS THEN
  RETURN jsonb_build_object('error', SQLERRM);
END;
$function$;

CREATE OR REPLACE FUNCTION public.assign_admin_role_by_email(target_email text, target_role text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_target_user_id uuid;
begin
  if not public.has_admin_role(array['super_admin']) then
    raise exception 'Forbidden: only a super_admin can assign admin roles';
  end if;

  if target_role not in ('super_admin', 'content_admin', 'finance_admin', 'exam_admin') then
    raise exception 'Invalid admin role: %', target_role;
  end if;

  select id into v_target_user_id
  from auth.users
  where lower(email) = lower(trim(target_email))
  limit 1;

  if v_target_user_id is null then
    raise exception 'No registered user found with that email';
  end if;

  insert into public.user_roles (user_id, role, assigned_by)
  values (v_target_user_id, target_role, (select auth.uid()))
  on conflict (user_id, role) do nothing;

  return jsonb_build_object(
    'user_id', v_target_user_id,
    'email', lower(trim(target_email)),
    'role', target_role
  );
end;
$function$;

CREATE OR REPLACE FUNCTION public.fetch_admin_users(p_limit integer DEFAULT 200, p_offset integer DEFAULT 0)
 RETURNS jsonb
 LANGUAGE sql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
  SELECT jsonb_agg(s.data ORDER BY s.sort_key DESC NULLS LAST)
  FROM (
    SELECT jsonb_build_object(
      'id', p.id, 'user_id', p.user_id, 'display_name', p.display_name, 'full_name', p.full_name,
      'email', u.email, 'programme', p.programme, 'account_type', p.account_type,
      'role', p.role, 'user_category', p.user_category, 'created_at', p.created_at
    ) AS data, p.created_at AS sort_key
    FROM public.profiles p
    LEFT JOIN auth.users u ON u.id = p.user_id
    ORDER BY p.created_at DESC
    LIMIT p_limit OFFSET p_offset
  ) s;
$function$;

CREATE OR REPLACE FUNCTION public.fetch_admin_audit_logs(p_limit integer DEFAULT 100, p_offset integer DEFAULT 0)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ DECLARE v_rows jsonb; BEGIN IF NOT is_admin_user() THEN RETURN jsonb_build_object('error', 'Admins only'); END IF; SELECT jsonb_agg(jsonb_build_object('id', a.id, 'action', a.action, 'entity_type', a.entity_type, 'entity_id', a.entity_id, 'details', a.details, 'actor_user_id', a.actor_user_id, 'actor_display_name', pr.display_name, 'actor_email', (SELECT email FROM auth.users WHERE id = a.actor_user_id), 'created_at', a.created_at) ORDER BY a.created_at DESC) INTO v_rows FROM (SELECT * FROM public.audit_logs ORDER BY created_at DESC LIMIT COALESCE(p_limit, 100) OFFSET COALESCE(p_offset, 0)) a LEFT JOIN public.profiles pr ON pr.id = a.actor_profile_id; RETURN jsonb_build_object('logs', COALESCE(v_rows, '[]'::jsonb)); EXCEPTION WHEN OTHERS THEN RETURN jsonb_build_object('error', SQLERRM); END; $function$;

CREATE OR REPLACE FUNCTION public.log_admin_audit(p_module text DEFAULT 'system'::text, p_action text DEFAULT 'update'::text, p_target_id text DEFAULT NULL::text, p_target_title text DEFAULT ''::text, p_details jsonb DEFAULT '{}'::jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
  v_uid uuid;
  v_profile_id uuid;
  v_entity_uuid uuid;
BEGIN
  IF NOT is_admin_user() THEN
    RETURN jsonb_build_object('error', 'Admins only');
  END IF;
  SELECT auth.uid() INTO v_uid;
  SELECT id INTO v_profile_id FROM public.profiles WHERE user_id = v_uid LIMIT 1;
  BEGIN
    v_entity_uuid := p_target_id::uuid;
  EXCEPTION WHEN OTHERS THEN
    v_entity_uuid := NULL;
  END;
  INSERT INTO public.audit_logs (actor_user_id, actor_profile_id, action, entity_type, entity_id, details)
  VALUES (
    v_uid,
    v_profile_id,
    p_action,
    p_module,
    v_entity_uuid,
    jsonb_strip_nulls(jsonb_build_object('target_title', p_target_title, 'details', p_details))
  );
  RETURN jsonb_build_object('status', 'ok', 'message', 'Audit log entry recorded');
EXCEPTION WHEN OTHERS THEN
  RETURN jsonb_build_object('error', SQLERRM);
END;
$function$;

-- ============================================================================
-- SECTION 5: ANNOUNCEMENT FUNCTIONS
-- ============================================================================

CREATE OR REPLACE FUNCTION public.create_announcement(p_title text, p_content text, p_audience text, p_category text, p_is_official boolean, p_study_group_id uuid, p_institution_id uuid, p_programme text, p_course text, p_status text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
  v_profile_id uuid;
  v_post uuid;
BEGIN
  SELECT id INTO v_profile_id FROM public.profiles WHERE user_id = auth.uid() LIMIT 1;
  IF v_profile_id IS NULL THEN
    RETURN jsonb_build_object('error', 'Profile not found for this account.');
  END IF;
  IF p_title IS NULL OR length(trim(p_title)) < 3 THEN
    RETURN jsonb_build_object('error', 'Title must be at least 3 characters.');
  END IF;
  IF p_content IS NULL OR length(trim(p_content)) < 2 THEN
    RETURN jsonb_build_object('error', 'Content must be at least 2 characters.');
  END IF;
  IF p_audience IS NULL OR NOT (p_audience IN ('public','connections','study_group','institution','programme','course','professional')) THEN
    RETURN jsonb_build_object('error', 'Invalid audience scope.');
  END IF;
  IF p_status IS NULL THEN p_status := 'published'; END IF;
  IF NOT (p_status IN ('draft','published')) THEN
    RETURN jsonb_build_object('error', 'Status must be draft or published.');
  END IF;
  IF p_is_official AND NOT public.is_admin_user() THEN
    RETURN jsonb_build_object('error', 'Only admins can post official announcements.');
  END IF;
  INSERT INTO public.announcement_posts (profile_id, institution_id, study_group_id, title, content, category, audience, programme, course, status, is_official)
  VALUES (v_profile_id, p_institution_id, p_study_group_id, p_title, p_content, p_category, p_audience, p_programme, p_course, p_status, p_is_official)
  RETURNING id INTO v_post;
  RETURN jsonb_build_object('status', 'created', 'announcement_id', v_post);
END;
$function$;

CREATE OR REPLACE FUNCTION public.update_announcement(p_id uuid, p_title text, p_content text, p_category text, p_audience text, p_study_group_id uuid, p_institution_id uuid, p_programme text, p_course text, p_status text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
  v_profile_id uuid;
  v_post record;
BEGIN
  SELECT id INTO v_profile_id FROM public.profiles WHERE user_id = auth.uid() LIMIT 1;
  IF v_profile_id IS NULL THEN
    RETURN jsonb_build_object('error', 'Profile not found for this account.');
  END IF;
  SELECT * INTO v_post FROM public.announcement_posts WHERE id = p_id;
  IF v_post IS NULL THEN
    RETURN jsonb_build_object('error', 'Announcement not found.');
  END IF;
  IF v_post.profile_id <> v_profile_id AND NOT public.is_admin_user() THEN
    RETURN jsonb_build_object('error', 'You can only edit your own announcements.');
  END IF;
  IF p_audience IS NOT NULL AND NOT (p_audience IN ('public','connections','study_group','institution','programme','course','professional')) THEN
    RETURN jsonb_build_object('error', 'Invalid audience scope.');
  END IF;
  IF p_status IS NOT NULL AND NOT (p_status IN ('draft','published','removed')) THEN
    RETURN jsonb_build_object('error', 'Invalid status.');
  END IF;
  UPDATE public.announcement_posts
  SET title = coalesce(p_title, v_post.title),
      content = coalesce(p_content, v_post.content),
      category = coalesce(p_category, v_post.category),
      audience = coalesce(p_audience, v_post.audience),
      study_group_id = coalesce(p_study_group_id, v_post.study_group_id),
      institution_id = coalesce(p_institution_id, v_post.institution_id),
      programme = coalesce(p_programme, v_post.programme),
      course = coalesce(p_course, v_post.course),
      status = coalesce(p_status, v_post.status),
      updated_at = now()
  WHERE id = p_id
  RETURNING id;
  RETURN jsonb_build_object('status', 'updated', 'announcement_id', p_id);
END;
$function$;

CREATE OR REPLACE FUNCTION public.delete_announcement(p_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
  v_profile_id uuid;
  v_post record;
BEGIN
  SELECT id INTO v_profile_id FROM public.profiles WHERE user_id = auth.uid() LIMIT 1;
  IF v_profile_id IS NULL THEN
    RETURN jsonb_build_object('error', 'Profile not found for this account.');
  END IF;
  SELECT * INTO v_post FROM public.announcement_posts WHERE id = p_id;
  IF v_post IS NULL THEN
    RETURN jsonb_build_object('error', 'Announcement not found.');
  END IF;
  IF v_post.profile_id <> v_profile_id AND NOT public.is_admin_user() THEN
    RETURN jsonb_build_object('error', 'You can only delete your own announcements.');
  END IF;
  UPDATE public.announcement_posts SET status = 'removed', updated_at = now() WHERE id = p_id;
  RETURN jsonb_build_object('status', 'deleted', 'announcement_id', p_id);
END;
$function$;

CREATE OR REPLACE FUNCTION public.add_announcement_comment(p_id uuid, p_content text, p_parent_comment_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
  v_profile_id uuid;
  v_comment uuid;
BEGIN
  SELECT id INTO v_profile_id FROM public.profiles WHERE user_id = auth.uid() LIMIT 1;
  IF v_profile_id IS NULL THEN
    RETURN jsonb_build_object('error', 'Profile not found for this account.');
  END IF;
  IF NOT public.can_view_announcement(p_id) THEN
    RETURN jsonb_build_object('error', 'Announcement not found or not visible.');
  END IF;
  IF p_content IS NULL OR length(trim(p_content)) < 1 THEN
    RETURN jsonb_build_object('error', 'Comment cannot be empty.');
  END IF;
  INSERT INTO public.announcement_comments (announcement_id, profile_id, content, parent_comment_id)
  VALUES (p_id, v_profile_id, trim(p_content), p_parent_comment_id)
  RETURNING id INTO v_comment;
  RETURN jsonb_build_object('status', 'created', 'comment_id', v_comment, 'announcement_id', p_id);
END;
$function$;

CREATE OR REPLACE FUNCTION public.delete_announcement_comment(p_comment_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
  v_profile_id uuid;
  v_comment record;
BEGIN
  SELECT id INTO v_profile_id FROM public.profiles WHERE user_id = auth.uid() LIMIT 1;
  IF v_profile_id IS NULL THEN
    RETURN jsonb_build_object('error', 'Profile not found for this account.');
  END IF;
  SELECT * INTO v_comment FROM public.announcement_comments WHERE id = p_comment_id;
  IF v_comment IS NULL THEN
    RETURN jsonb_build_object('error', 'Comment not found.');
  END IF;
  IF v_comment.profile_id <> v_profile_id AND NOT public.is_admin_user() THEN
    RETURN jsonb_build_object('error', 'You can only delete your own comments.');
  END IF;
  DELETE FROM public.announcement_comments WHERE id = p_comment_id;
  RETURN jsonb_build_object('status', 'deleted', 'comment_id', p_comment_id);
END;
$function$;

CREATE OR REPLACE FUNCTION public.moderate_announcement(p_id uuid, p_action text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
  v_profile_id uuid;
  v_status text;
BEGIN
  SELECT id INTO v_profile_id FROM public.profiles WHERE user_id = auth.uid() LIMIT 1;
  IF v_profile_id IS NULL THEN
    RETURN jsonb_build_object('error', 'Profile not found for this account.');
  END IF;
  IF NOT public.is_admin_user() THEN
    RETURN jsonb_build_object('error', 'Only admins can moderate announcements.');
  END IF;
  IF NOT (p_action IN ('hide','unhide','delete')) THEN
    RETURN jsonb_build_object('error', 'Invalid moderation action.');
  END IF;
  IF NOT EXISTS (SELECT 1 FROM public.announcement_posts WHERE id = p_id) THEN
    RETURN jsonb_build_object('error', 'Announcement not found.');
  END IF;
  IF p_action = 'hide' THEN v_status := 'hidden';
  ELSEIF p_action = 'unhide' THEN v_status := 'published';
  ELSE v_status := 'removed'; END IF;
  UPDATE public.announcement_posts SET status = v_status, updated_at = now() WHERE id = p_id;
  RETURN jsonb_build_object('status', 'moderated', 'announcement_id', p_id, 'action', p_action, 'new_status', v_status);
END;
$function$;

CREATE OR REPLACE FUNCTION public.report_announcement(p_id uuid, p_reason text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
  v_profile_id uuid;
  v_report uuid;
BEGIN
  SELECT id INTO v_profile_id FROM public.profiles WHERE user_id = auth.uid() LIMIT 1;
  IF v_profile_id IS NULL THEN
    RETURN jsonb_build_object('error', 'Profile not found for this account.');
  END IF;
  IF NOT public.can_view_announcement(p_id) THEN
    RETURN jsonb_build_object('error', 'Announcement not found or not visible.');
  END IF;
  IF p_reason IS NULL OR length(trim(p_reason)) < 3 THEN
    RETURN jsonb_build_object('error', 'A reason of at least 3 characters is required.');
  END IF;
  INSERT INTO public.announcement_reports (announcement_id, reporter_profile_id, reason, status)
  VALUES (p_id, v_profile_id, trim(p_reason), 'pending')
  RETURNING id INTO v_report;
  RETURN jsonb_build_object('status', 'reported', 'report_id', v_report, 'message', 'Your report has been submitted for moderation.');
END;
$function$;

CREATE OR REPLACE FUNCTION public.share_announcement(p_id uuid, p_shared_to text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
  v_profile_id uuid;
  v_share uuid;
BEGIN
  SELECT id INTO v_profile_id FROM public.profiles WHERE user_id = auth.uid() LIMIT 1;
  IF v_profile_id IS NULL THEN
    RETURN jsonb_build_object('error', 'Profile not found for this account.');
  END IF;
  IF NOT public.can_view_announcement(p_id) THEN
    RETURN jsonb_build_object('error', 'Announcement not found or not visible.');
  END IF;
  INSERT INTO public.announcement_shares (announcement_id, profile_id, shared_to)
  VALUES (p_id, v_profile_id, p_shared_to)
  RETURNING id INTO v_share;
  RETURN jsonb_build_object('status', 'shared', 'share_id', v_share, 'announcement_id', p_id);
END;
$function$;

-- ============================================================================
-- SECTION 6: COMPETITION FUNCTIONS
-- ============================================================================

CREATE OR REPLACE FUNCTION public.manage_competition(p_competition_id uuid DEFAULT NULL::uuid, p_name text DEFAULT NULL::text, p_description text DEFAULT NULL::text, p_division text DEFAULT NULL::text, p_status text DEFAULT NULL::text, p_duration_minutes integer DEFAULT NULL::integer, p_registration_closes timestamp with time zone DEFAULT NULL::timestamp with time zone, p_exam_starts timestamp with time zone DEFAULT NULL::timestamp with time zone, p_exam_ends timestamp with time zone DEFAULT NULL::timestamp with time zone)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
  v_id uuid;
BEGIN
  IF p_competition_id IS NOT NULL THEN
    UPDATE public.competitions c
    SET name = COALESCE(p_name, c.name),
        description = COALESCE(p_description, c.description),
        division = COALESCE(p_division, c.division),
        status = COALESCE(p_status, c.status),
        duration_minutes = COALESCE(p_duration_minutes, c.duration_minutes),
        registration_closes = COALESCE(p_registration_closes, c.registration_closes),
        exam_starts = COALESCE(p_exam_starts, c.exam_starts),
        exam_ends = COALESCE(p_exam_ends, c.exam_ends)
    WHERE c.id = p_competition_id
    RETURNING id INTO v_id;
  ELSE
    INSERT INTO public.competitions (name, description, division, status, duration_minutes, registration_closes, exam_starts, exam_ends, created_by)
    VALUES (p_name, p_description, p_division, COALESCE(p_status, 'draft'), COALESCE(p_duration_minutes, 60), p_registration_closes, p_exam_starts, p_exam_ends,
      (SELECT id FROM public.profiles WHERE user_id = auth.uid() LIMIT 1))
    RETURNING id INTO v_id;
  END IF;
  RETURN jsonb_build_object('status', 'ok', 'competition_id', v_id, 'message', 'Competition saved');
EXCEPTION WHEN OTHERS THEN
  RETURN jsonb_build_object('error', SQLERRM);
END;
$function$;

CREATE OR REPLACE FUNCTION public.add_competition_round(p_competition_id uuid, p_round_name text, p_round_number integer, p_start_time timestamp with time zone, p_end_time timestamp with time zone, p_description text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
  v_id uuid;
BEGIN
  INSERT INTO public.competition_rounds (competition_id, round_name, round_number, start_time, end_time, description)
  VALUES (p_competition_id, p_round_name, p_round_number, p_start_time, p_end_time, p_description)
  RETURNING id INTO v_id;
  RETURN jsonb_build_object('status', 'ok', 'round_id', v_id, 'message', 'Round added');
EXCEPTION WHEN OTHERS THEN
  RETURN jsonb_build_object('error', SQLERRM);
END;
$function$;

CREATE OR REPLACE FUNCTION public.add_question(p_bank_id uuid, p_question_text text, p_marks integer, p_difficulty text, p_syllabus_reference text DEFAULT NULL::text, p_options jsonb DEFAULT '[]'::jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
  v_q_id uuid;
  v_opt jsonb;
BEGIN
  INSERT INTO public.competition_questions (question_bank_id, question_text, question_type, marks, difficulty, syllabus_reference, academic_reviewed)
  VALUES (p_bank_id, p_question_text, 'mcq', p_marks, p_difficulty, p_syllabus_reference, true)
  RETURNING id INTO v_q_id;
  FOR v_opt IN SELECT * FROM jsonb_array_elements(p_options) LOOP
    INSERT INTO public.competition_options (question_id, option_text, is_correct, option_order)
    VALUES (v_q_id, v_opt ->> 'text', (v_opt ->> 'is_correct')::boolean, COALESCE((v_opt ->> 'order')::int, 1));
  END LOOP;
  RETURN jsonb_build_object('status', 'ok', 'question_id', v_q_id, 'message', 'Question added');
EXCEPTION WHEN OTHERS THEN
  RETURN jsonb_build_object('error', SQLERRM);
END;
$function$;

CREATE OR REPLACE FUNCTION public.start_attempt(p_competition_id uuid, p_profile_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
  v_attempt_id uuid;
  v_duration int;
  v_reg_id uuid;
  v_team_id uuid;
BEGIN
  SELECT c.duration_minutes, r.id INTO v_duration, v_reg_id
  FROM public.competitions c
  JOIN public.competition_registrations r ON r.competition_id = c.id
  WHERE c.id = p_competition_id AND r.profile_id = p_profile_id AND r.status = 'registered'
  LIMIT 1;
  IF v_reg_id IS NULL THEN
    RETURN jsonb_build_object('error', 'Registration not found for this competitor');
  END IF;
  IF EXISTS (SELECT 1 FROM public.competition_attempts a
             WHERE a.competition_id = p_competition_id AND a.profile_id = p_profile_id AND a.status IN ('in_progress', 'submitted')) THEN
    RETURN jsonb_build_object('error', 'An attempt is already open for this competitor');
  END IF;
  SELECT t.team_id INTO v_team_id FROM public.competition_registrations t WHERE t.id = v_reg_id;
  INSERT INTO public.competition_attempts (competition_id, profile_id, team_id, started_at, time_remaining_seconds, status)
  VALUES (p_competition_id, p_profile_id, v_team_id, now(), v_duration * 60, 'in_progress')
  RETURNING id INTO v_attempt_id;
  RETURN jsonb_build_object('status', 'ok', 'attempt_id', v_attempt_id, 'time_remaining_seconds', v_duration * 60);
EXCEPTION WHEN OTHERS THEN
  RETURN jsonb_build_object('error', SQLERRM);
END;
$function$;

CREATE OR REPLACE FUNCTION public.submit_attempt(p_attempt_id uuid, p_answers jsonb DEFAULT '[]'::jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
  v_attempt record;
  v_total int := 0;
  v_total_marks int;
  v_marked int := 0;
  v_result_id uuid;
  v_correct boolean;
  v_row record;
BEGIN
  SELECT a.* INTO v_attempt FROM public.competition_attempts a WHERE a.id = p_attempt_id;
  IF v_attempt IS NULL THEN
    RETURN jsonb_build_object('error', 'Attempt not found');
  END IF;
  IF v_attempt.status = 'submitted' THEN
    RETURN jsonb_build_object('error', 'Attempt already submitted');
  END IF;
  UPDATE public.competition_attempts
  SET status = 'submitted', submitted_at = now(), time_remaining_seconds = 0
  WHERE id = p_attempt_id;

  FOR v_row IN
    SELECT (elem ->> 'question_id')::uuid AS q_id, (elem ->> 'option_id')::uuid AS opt_id
    FROM jsonb_array_elements(p_answers) elem
  LOOP
    SELECT o.is_correct INTO v_correct
    FROM public.competition_options o
    WHERE o.id = v_row.opt_id AND o.question_id = v_row.q_id;
    IF v_correct = true THEN
      SELECT q.marks INTO v_total_marks FROM public.competition_questions q WHERE q.id = v_row.q_id;
      v_total := v_total + v_total_marks;
      v_marked := v_marked + 1;
    END IF;
  END LOOP;

  INSERT INTO public.competition_results (competition_id, attempt_id, profile_id, total_score, status)
  VALUES (v_attempt.competition_id, p_attempt_id, v_attempt.profile_id, v_total, 'pending')
  RETURNING id INTO v_result_id;

  INSERT INTO public.competition_leaderboards (competition_id, profile_id, team_id, institution_id, score, leaderboard_type, verified)
  SELECT v_attempt.competition_id, v_attempt.profile_id, v_attempt.team_id,
         (SELECT t.institution_id FROM public.competition_teams t WHERE t.id = v_attempt.team_id),
         v_total, 'individual', false
  ON CONFLICT (competition_id, profile_id, leaderboard_type)
  DO UPDATE SET score = EXCLUDED.score;

  RETURN jsonb_build_object('status', 'ok', 'result_id', v_result_id, 'total_score', v_total,
                            'auto_marked_questions', v_marked, 'message', 'Attempt submitted and auto-marked');
EXCEPTION WHEN OTHERS THEN
  RETURN jsonb_build_object('error', SQLERRM);
END;
$function$;

CREATE OR REPLACE FUNCTION public.get_attempt_questions(p_attempt_id uuid)
 RETURNS jsonb
 LANGUAGE sql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
  WITH a AS (SELECT competition_id FROM public.competition_attempts WHERE id = p_attempt_id)
  SELECT jsonb_agg(jsonb_build_object(
      'id', q.id, 'question_text', q.question_text, 'question_type', q.question_type, 'marks', q.marks,
      'difficulty', q.difficulty,
      'options', (SELECT jsonb_agg(jsonb_build_object('id', o.id, 'text', o.option_text, 'order', o.option_order) ORDER BY o.option_order)
                  FROM public.competition_options o WHERE o.question_id = q.id)
  ))
  FROM public.competition_questions q
  WHERE q.question_bank_id IN (SELECT b.id FROM public.competition_question_banks b WHERE b.competition_id = (SELECT competition_id FROM a));
$function$;

CREATE OR REPLACE FUNCTION public.approve_result(p_result_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
  v_result record;
  v_rank int;
  v_admin uuid;
  v_reward_id uuid;
  v_amount int;
BEGIN
  SELECT r.* INTO v_result FROM public.competition_results r WHERE r.id = p_result_id;
  IF v_result IS NULL THEN
    RETURN jsonb_build_object('error', 'Result not found');
  END IF;
  IF v_result.status = 'approved' THEN
    RETURN jsonb_build_object('error', 'Result already approved');
  END IF;
  v_admin := auth.uid();
  UPDATE public.competition_results
  SET status = 'approved', approved_by = v_admin, approved_at = now(),
      rank_position = COALESCE((
        SELECT count(*) + 1 FROM public.competition_results r2
        WHERE r2.competition_id = v_result.competition_id AND r2.status = 'approved'
          AND (r2.total_score > v_result.total_score OR (r2.total_score = v_result.total_score AND r2.id < v_result.id))
      ), 1)
  WHERE id = p_result_id
  RETURNING rank_position INTO v_rank;

  INSERT INTO public.competition_leaderboards (competition_id, profile_id, team_id, institution_id, score, rank_position, leaderboard_type, verified)
  SELECT v_result.competition_id, v_result.profile_id,
         (SELECT team_id FROM public.competition_attempts a WHERE a.id = v_result.attempt_id),
         (SELECT t.institution_id FROM public.competition_teams t WHERE t.id = (SELECT team_id FROM public.competition_attempts a WHERE a.id = v_result.attempt_id)),
         v_result.total_score, v_rank, 'individual', true
  ON CONFLICT (competition_id, profile_id, leaderboard_type)
  DO UPDATE SET score = EXCLUDED.score, rank_position = EXCLUDED.rank_position, verified = true;

  IF v_rank BETWEEN 1 AND 3 THEN
    CASE v_rank
      WHEN 1 THEN SELECT setting_value::int INTO v_amount FROM public.platform_settings WHERE setting_key = 'competition_first_prize';
      WHEN 2 THEN SELECT setting_value::int INTO v_amount FROM public.platform_settings WHERE setting_key = 'competition_second_prize';
      ELSE   SELECT setting_value::int INTO v_amount FROM public.platform_settings WHERE setting_key = 'competition_third_prize';
    END CASE;
    INSERT INTO public.competition_rewards (competition_id, profile_id, institution_id, placement_rank, prize_amount_ngn, audited_by)
    SELECT v_result.competition_id, v_result.profile_id,
           (SELECT t.institution_id FROM public.competition_teams t WHERE t.id = (SELECT team_id FROM public.competition_attempts a WHERE a.id = v_result.attempt_id)),
           v_rank, v_amount, v_admin
    ON CONFLICT (competition_id, placement_rank) DO NOTHING
    RETURNING id INTO v_reward_id;
    INSERT INTO public.competition_awards (competition_id, profile_id, institution_id, award_name, award_type, prize_amount_ngn, rank_position, awarded_at)
    SELECT v_result.competition_id, v_result.profile_id,
           (SELECT t.institution_id FROM public.competition_teams t WHERE t.id = (SELECT team_id FROM public.competition_attempts a WHERE a.id = v_result.attempt_id)),
           'VALENCE National Inter-School Challenge 2027 - Podium Award',
           CASE v_rank WHEN 1 THEN 'gold' WHEN 2 THEN 'silver' ELSE 'bronze' END,
           v_amount, v_rank, now()
    ON CONFLICT DO NOTHING;
    INSERT INTO public.competition_certificates (competition_id, profile_id, institution_id, certificate_number, certificate_url, award_type, rank_position, issued_at)
    SELECT v_result.competition_id, v_result.profile_id,
           (SELECT t.institution_id FROM public.competition_teams t WHERE t.id = (SELECT team_id FROM public.competition_attempts a WHERE a.id = v_result.attempt_id)),
           'VAL-CERT-' || replace(v_result.competition_id::text, '-', '') || '-' || v_rank,
           NULL, 'podium', v_rank, now()
    ON CONFLICT DO NOTHING;
    INSERT INTO public.hall_of_fame_entries (competition_id, profile_id, institution_id, placement_rank, badge_label, year)
    SELECT v_result.competition_id, v_result.profile_id,
           (SELECT t.institution_id FROM public.competition_teams t WHERE t.id = (SELECT team_id FROM public.competition_attempts a WHERE a.id = v_result.attempt_id)),
           v_rank, 'Hall of Fame', extract(year FROM now())::text
    ON CONFLICT DO NOTHING;
  ELSE
    INSERT INTO public.competition_certificates (competition_id, profile_id, institution_id, certificate_number, certificate_url, award_type, rank_position, issued_at)
    SELECT v_result.competition_id, v_result.profile_id,
           (SELECT t.institution_id FROM public.competition_teams t WHERE t.id = (SELECT team_id FROM public.competition_attempts a WHERE a.id = v_result.attempt_id)),
           'VAL-CERT-' || replace(v_result.competition_id::text, '-', '') || '-' || COALESCE(v_rank::text, 'X'),
           NULL, 'merit', COALESCE(v_rank, 0), now()
    ON CONFLICT DO NOTHING;
  END IF;

  RETURN jsonb_build_object('status', 'ok', 'result_id', p_result_id, 'rank_position', v_rank,
                            'total_score', v_result.total_score, 'message', 'Result approved');
EXCEPTION WHEN OTHERS THEN
  RETURN jsonb_build_object('error', SQLERRM);
END;
$function$;

CREATE OR REPLACE FUNCTION public.assign_marker(p_competition_id uuid, p_marker_profile_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
BEGIN
  INSERT INTO public.competition_markers (competition_id, marker_profile_id, assigned_by)
  VALUES (p_competition_id, p_marker_profile_id,
          (SELECT id FROM public.profiles WHERE user_id = auth.uid() LIMIT 1))
  ON CONFLICT (competition_id, marker_profile_id) DO NOTHING;
  RETURN jsonb_build_object('status', 'ok', 'message', 'Marker assigned');
EXCEPTION WHEN OTHERS THEN
  RETURN jsonb_build_object('error', SQLERRM);
END;
$function$;

CREATE OR REPLACE FUNCTION public.register_competitant(p_competition_id uuid, p_team_id uuid, p_profile_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
  v_reg_id uuid;
BEGIN
  INSERT INTO public.competition_registrations (competition_id, team_id, profile_id, registration_type, status)
  VALUES (p_competition_id, p_team_id, p_profile_id, 'individual', 'registered')
  RETURNING id INTO v_reg_id;
  INSERT INTO public.competition_team_members (team_id, profile_id, role, status)
  VALUES (p_team_id, p_profile_id, 'competitor', 'active')
  ON CONFLICT DO NOTHING;
  RETURN jsonb_build_object('status', 'ok', 'registration_id', v_reg_id, 'message', 'Competitor registered');
EXCEPTION WHEN OTHERS THEN
  RETURN jsonb_build_object('error', SQLERRM);
END;
$function$;

CREATE OR REPLACE FUNCTION public.register_school_competition(p_competition_id uuid, p_institution_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
  v_id uuid;
  v_actor uuid;
BEGIN
  INSERT INTO public.competition_schools (competition_id, institution_id, registered_by)
  VALUES (p_competition_id, p_institution_id,
          (SELECT id FROM public.profiles WHERE user_id = auth.uid() LIMIT 1))
  ON CONFLICT (competition_id, institution_id) DO UPDATE SET status = 'registered'
  RETURNING id INTO v_id;
  v_actor := (SELECT id FROM public.profiles WHERE user_id = auth.uid() LIMIT 1);
  INSERT INTO public.competition_audit_logs (competition_id, actor_profile_id, action, details)
  VALUES (p_competition_id, v_actor, 'school_registered', jsonb_build_object('institution_id', p_institution_id));
  RETURN jsonb_build_object('status', 'ok', 'school_id', v_id, 'message', 'School registered for competition');
EXCEPTION WHEN OTHERS THEN
  RETURN jsonb_build_object('error', SQLERRM);
END;
$function$;

CREATE OR REPLACE FUNCTION public.complete_arena_match(p_match_id uuid, p_winner_team_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
BEGIN
  UPDATE public.arena_matches
  SET status = 'completed', winner_team_id = p_winner_team_id, played_at = now()
  WHERE id = p_match_id;
  RETURN jsonb_build_object('status', 'ok', 'match_id', p_match_id, 'winner_team_id', p_winner_team_id, 'message', 'Match completed');
EXCEPTION WHEN OTHERS THEN
  RETURN jsonb_build_object('error', SQLERRM);
END;
$function$;

CREATE OR REPLACE FUNCTION public.recompute_leaderboard(p_competition_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
BEGIN
  DELETE FROM public.competition_leaderboards WHERE competition_id = p_competition_id;
  INSERT INTO public.competition_leaderboards (competition_id, profile_id, team_id, institution_id, score, rank_position, leaderboard_type, verified)
  SELECT r.competition_id, r.profile_id, a.team_id, t.institution_id, r.total_score,
         row_number() OVER (ORDER BY r.total_score DESC, r.id), 'individual', true
  FROM public.competition_results r
  JOIN public.competition_attempts a ON a.id = r.attempt_id
  LEFT JOIN public.competition_teams t ON t.id = a.team_id
  WHERE r.competition_id = p_competition_id AND r.status = 'approved';
  INSERT INTO public.competition_leaderboards (competition_id, team_id, institution_id, score, rank_position, leaderboard_type, verified)
  SELECT DISTINCT ON (a.team_id) a.competition_id, a.team_id, t.institution_id,
         COALESCE(SUM(r.total_score), 0),
         row_number() OVER (ORDER BY COALESCE(SUM(r.total_score), 0) DESC), 'team', true
  FROM public.competition_attempts a
  JOIN public.competition_teams t ON t.id = a.team_id
  LEFT JOIN public.competition_results r ON r.attempt_id = a.id AND r.status = 'approved'
  WHERE a.competition_id = p_competition_id
  GROUP BY a.team_id, t.institution_id, a.competition_id;
  INSERT INTO public.competition_leaderboards (competition_id, institution_id, score, rank_position, leaderboard_type, verified)
  SELECT competition_id, institution_id, SUM(score),
         row_number() OVER (ORDER BY SUM(score) DESC), 'institution', true
  FROM public.competition_leaderboards
  WHERE competition_id = p_competition_id AND leaderboard_type = 'team'
  GROUP BY competition_id, institution_id;
  RETURN jsonb_build_object('status', 'ok', 'message', 'Leaderboard recomputed');
EXCEPTION WHEN OTHERS THEN
  RETURN jsonb_build_object('error', SQLERRM);
END;
$function$;

CREATE OR REPLACE FUNCTION public.log_audit_action(p_competition_id uuid, p_action text, p_details jsonb DEFAULT NULL::jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
BEGIN
  INSERT INTO public.competition_audit_logs (competition_id, actor_profile_id, action, details)
  VALUES (p_competition_id, (SELECT id FROM public.profiles WHERE user_id = auth.uid() LIMIT 1), p_action, COALESCE(p_details, '{}'::jsonb));
  RETURN jsonb_build_object('status', 'ok', 'message', 'Audit log written');
EXCEPTION WHEN OTHERS THEN
  RETURN jsonb_build_object('error', SQLERRM);
END;
$function$;

CREATE OR REPLACE FUNCTION public.submit_appeal(p_result_id uuid, p_appeal_reason text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
  v_appeal_id uuid;
BEGIN
  INSERT INTO public.competition_appeals (result_id, profile_id, appeal_reason, status)
  VALUES (p_result_id, (SELECT profile_id FROM public.competition_results WHERE id = p_result_id), p_appeal_reason, 'pending')
  RETURNING id INTO v_appeal_id;
  RETURN jsonb_build_object('status', 'ok', 'appeal_id', v_appeal_id, 'message', 'Appeal submitted');
EXCEPTION WHEN OTHERS THEN
  RETURN jsonb_build_object('error', SQLERRM);
END;
$function$;

-- ============================================================================
-- SECTION 7: PAYMENT / STORE FUNCTIONS
-- ============================================================================

CREATE OR REPLACE FUNCTION public.create_advertising_payment(p_campaign_id uuid DEFAULT NULL::uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ DECLARE v_profile_id uuid; v_campaign record; v_pkg record; v_payment_id uuid; v_reference text; v_amount int; BEGIN SELECT id INTO v_profile_id FROM public.profiles WHERE user_id = auth.uid() LIMIT 1; IF v_profile_id IS NULL THEN RETURN jsonb_build_object('error', 'Profile not found for this account.'); END IF; SELECT * INTO v_campaign FROM public.advertising_campaigns WHERE id = p_campaign_id; IF NOT FOUND THEN RETURN jsonb_build_object('error', 'Campaign not found.'); END IF; IF v_campaign.advertiser_id IS DISTINCT FROM (SELECT id FROM public.advertisers WHERE profile_id = v_profile_id LIMIT 1) THEN RETURN jsonb_build_object('error', 'This campaign does not belong to your account.'); END IF; IF v_campaign.status <> 'pending_payment' THEN RETURN jsonb_build_object('error', 'This campaign is not awaiting payment.'); END IF; SELECT price_ngn INTO v_pkg FROM public.advertising_packages WHERE id = v_campaign.package_id; v_amount := GREATEST(v_campaign.weeks,1) * GREATEST(v_campaign.placement_count,1) * COALESCE(v_pkg.price_ngn, 10000); SELECT upper(substring(md5(random()::text || clock_timestamp()::text) from 1 for 12)) INTO v_reference; INSERT INTO public.advertising_payments (campaign_id, amount_ngn, paystack_reference, status, created_at) VALUES (p_campaign_id, v_amount, v_reference, 'pending', now()) RETURNING id INTO v_payment_id; UPDATE public.advertising_campaigns SET total_amount_ngn = v_amount, updated_at = now() WHERE id = p_campaign_id; RETURN jsonb_build_object('status','ok','payment_id',v_payment_id,'campaign_id',p_campaign_id,'amount_ngn',v_amount,'currency','NGN','reference',v_reference); EXCEPTION WHEN OTHERS THEN RETURN jsonb_build_object('error', SQLERRM); END; $function$;

CREATE OR REPLACE FUNCTION public.verify_advertising_payment(p_payment_id uuid, p_reference text, p_amount integer)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ DECLARE v_payment record; v_campaign record; v_secret text; v_job bigint; v_status int; v_content text; v_timed_out boolean; v_err text; v_body jsonb; v_data jsonb; v_now timestamptz := now(); v_profile_id uuid; BEGIN SELECT id INTO v_profile_id FROM public.profiles WHERE user_id = auth.uid() LIMIT 1; IF v_profile_id IS NULL THEN RETURN jsonb_build_object('error', 'Profile not found for this account.'); END IF; SELECT * INTO v_payment FROM public.advertising_payments WHERE id = p_payment_id; IF NOT FOUND THEN RETURN jsonb_build_object('error', 'Payment not found.'); END IF; IF v_payment.status = 'succeeded' AND v_payment.paystack_reference = p_reference THEN RETURN jsonb_build_object('status','ok','payment_id',v_payment.id,'campaign_id',v_payment.campaign_id,'amount_ngn',v_payment.amount_ngn,'paystack_reference',p_reference,'server_verified',true,'message','Already verified'); END IF; IF v_payment.status = 'succeeded' THEN RETURN jsonb_build_object('error', 'This payment is already verified.'); END IF; IF p_amount IS DISTINCT FROM v_payment.amount_ngn THEN RETURN jsonb_build_object('error', 'The reported payment amount does not match the campaign total.'); END IF; SELECT * INTO v_campaign FROM public.advertising_campaigns WHERE id = v_payment.campaign_id; IF v_payment.paystack_verify_job IS NOT NULL THEN SELECT status_code, content, timed_out, error_msg INTO v_status, v_content, v_timed_out, v_err FROM net._http_response WHERE id = v_payment.paystack_verify_job; IF NOT FOUND THEN RETURN jsonb_build_object('status','verifying','payment_id',v_payment.id,'message','Paystack verification in progress. Retrying...'); END IF; IF v_timed_out OR v_err IS NOT NULL THEN DELETE FROM net._http_response WHERE id = v_payment.paystack_verify_job; RETURN jsonb_build_object('error','Paystack verification timed out. Please retry.'); END IF; IF v_status IS NULL OR v_status <> 200 THEN v_body := coalesce(v_content::jsonb, '{}'::jsonb); RETURN jsonb_build_object('error', 'Paystack verification failed: ' || coalesce(v_body->>'message', 'HTTP ' || coalesce(v_status::text,'unknown error'))); END IF; v_body := coalesce(v_content::jsonb, '{}'::jsonb); v_data := coalesce(v_body->'data', '{}'::jsonb); IF v_body->>'status' IS DISTINCT FROM 'true' THEN RETURN jsonb_build_object('error', 'Paystack verification failed: ' || coalesce(v_body->>'message','transaction not successful')); END IF; IF v_data->>'status' NOT IN ('success','completed') THEN RETURN jsonb_build_object('error', 'Paystack transaction not successful: ' || coalesce(v_data->>'status','unknown')); END IF; IF upper(v_data->>'reference') IS DISTINCT FROM upper(p_reference) THEN RETURN jsonb_build_object('error', 'Paystack reference mismatch.'); END IF; IF coalesce((v_data->>'amount')::int, -1) <> p_amount * 100 THEN RETURN jsonb_build_object('error', 'Paystack amount mismatch.'); END IF; UPDATE public.advertising_payments SET status = 'succeeded', verified_at = v_now, paystack_verify_job = NULL, updated_at = now() WHERE id = v_payment.id; UPDATE public.advertising_campaigns SET status = 'active', paystack_reference = p_reference, payment_verified_at = v_now, start_date = COALESCE(v_campaign.start_date, v_now), end_date = COALESCE(v_campaign.end_date, v_now + (v_campaign.weeks * 7) * interval '1 day'), updated_at = now() WHERE id = v_campaign.id; RETURN jsonb_build_object('status','ok','payment_id',v_payment.id,'campaign_id',v_campaign.id,'amount_ngn',v_payment.amount_ngn,'paystack_reference',p_reference,'server_verified',true,'message','Campaign activated'); END IF; SELECT s.value INTO v_secret FROM public.app_secrets s WHERE s.name = 'paystack_secret_key'; IF v_secret IS NULL OR length(v_secret) < 10 THEN RETURN jsonb_build_object('error', 'Paystack is not configured server-side. Payment cannot be verified without the Paystack secret key.'); END IF; v_job := net.http_get('https://api.paystack.co/transaction/verify/' || p_reference, '{}'::jsonb, jsonb_build_object('Authorization', 'Bearer ' || v_secret), 10000); UPDATE public.advertising_payments SET paystack_verify_job = v_job, updated_at = now() WHERE id = v_payment.id; RETURN jsonb_build_object('status','verifying','payment_id',v_payment.id,'message','Paystack verification started. Retrying to confirm...'); END; $function$;

CREATE OR REPLACE FUNCTION public.verify_level_unlock_payment(p_transaction_id uuid, p_reference text, p_amount integer)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
  v_profile_id uuid;
  v_secret text;
  v_txn record;
  v_job bigint;
  v_status int;
  v_content text;
  v_timed_out boolean;
  v_err text;
  v_body jsonb;
  v_data jsonb;
  v_unlock uuid;
  v_receipt_no text;
  v_i int;
  v_level_id uuid;
  v_programme_id uuid;
  v_now timestamptz := now();
BEGIN
  SELECT id INTO v_profile_id FROM public.profiles WHERE user_id = auth.uid() LIMIT 1;
  IF v_profile_id IS NULL THEN
    RETURN jsonb_build_object('error', 'Profile not found for this account.');
  END IF;
  SELECT * INTO v_txn FROM public.payment_transactions WHERE id = p_transaction_id AND profile_id = v_profile_id;
  IF v_txn IS NULL THEN
    RETURN jsonb_build_object('error', 'Transaction not found.');
  END IF;
  IF v_txn.status = 'successful' THEN
    SELECT id INTO v_unlock FROM public.student_fee_unlocks
    WHERE profile_id = v_profile_id AND examination_level_id = (v_txn.payload->>'level_id')::uuid
    LIMIT 1;
    RETURN jsonb_build_object('status', 'unlocked', 'transaction_id', v_txn.id, 'unlock_id', v_unlock, 'message', 'This level is already unlocked and verified.');
  END IF;

  -- Retry path: status 'verifying' means a previous call scheduled a job
  IF v_txn.status = 'verifying' AND v_txn.paystack_verify_job IS NOT NULL THEN
    FOR v_i IN 1..8 LOOP
      SELECT status_code, content, timed_out, error_msg INTO v_status, v_content, v_timed_out, v_err FROM net._http_response WHERE id = v_txn.paystack_verify_job;
      IF FOUND THEN
        EXIT;
      END IF;
      PERFORM pg_sleep(1);
    END LOOP;
    IF v_status IS NULL THEN
      RETURN jsonb_build_object('status', 'verifying', 'transaction_id', v_txn.id, 'message', 'Paystack verification is still in progress — retrying...');
    END IF;
    IF v_timed_out OR v_err IS NOT NULL THEN
      UPDATE public.payment_transactions SET status = 'verifying', paystack_verify_job = NULL, updated_at = now() WHERE id = v_txn.id;
      RETURN jsonb_build_object('error', 'Paystack verification timed out. Please retry.');
    END IF;
    IF v_status <> 200 THEN
      v_body := coalesce(v_content::jsonb, '{}'::jsonb);
      UPDATE public.payment_transactions SET status = 'failed', updated_at = now() WHERE id = v_txn.id;
      RETURN jsonb_build_object('error', 'Paystack verification failed: ' || coalesce(v_body->'message', 'HTTP ' || v_status::text));
    END IF;
    v_body := coalesce(v_content::jsonb, '{}'::jsonb);
    v_data := coalesce(v_body->'data', '{}'::jsonb);
    -- Validate outer status (Paystack returns boolean true on success)
    IF v_body->>'status' IS DISTINCT FROM 'true' THEN
      UPDATE public.payment_transactions SET status = 'failed', verified_at = now(), updated_at = now() WHERE id = v_txn.id;
      RETURN jsonb_build_object('error', 'Paystack verification failed: ' || coalesce(v_body->>'message', 'transaction not successful'));
    END IF;
    -- Validate inner transaction status
    IF v_data->>'status' NOT IN ('success', 'completed') THEN
      UPDATE public.payment_transactions SET status = 'failed', verified_at = now(), updated_at = now() WHERE id = v_txn.id;
      RETURN jsonb_build_object('error', 'Paystack transaction not successful: ' || coalesce(v_data->>'status', 'unknown'));
    END IF;
    -- Validate currency
    IF upper(v_data->>'currency') IS DISTINCT FROM 'NGN' THEN
      UPDATE public.payment_transactions SET status = 'failed', verified_at = now(), updated_at = now() WHERE id = v_txn.id;
      RETURN jsonb_build_object('error', 'Paystack currency mismatch.');
    END IF;
    -- Validate reference
    IF upper(v_data->>'reference') IS DISTINCT FROM upper(p_reference) THEN
      UPDATE public.payment_transactions SET status = 'failed', verified_at = now(), updated_at = now() WHERE id = v_txn.id;
      RETURN jsonb_build_object('error', 'Paystack reference mismatch.');
    END IF;
    -- Validate amount (kobo)
    IF coalesce((v_data->>'amount')::int, -1) <> v_txn.amount_ngn * 100 THEN
      UPDATE public.payment_transactions SET status = 'failed', verified_at = now(), updated_at = now() WHERE id = v_txn.id;
      RETURN jsonb_build_object('error', 'Paystack amount mismatch.');
    END IF;
    -- Finalize: mark successful + create the level unlock + receipt
    UPDATE public.payment_transactions
    SET status = 'successful', paystack_reference = coalesce(v_data->>'reference', v_txn.reference), verified_at = v_now, updated_at = v_now, paystack_verify_job = NULL
    WHERE id = v_txn.id
    RETURNING id, payload, amount_ngn, paystack_reference INTO v_txn;
    v_level_id := (v_txn.payload->>'level_id')::uuid;
    -- Resolve programme_id from examination_levels (required by student_fee_unlocks)
    SELECT programme_id INTO v_programme_id FROM public.examination_levels WHERE id = v_level_id;
    INSERT INTO public.student_fee_unlocks (profile_id, programme_id, examination_level_id, amount_paid_ngn, paystack_reference, payment_status, payment_verified_at)
    VALUES (v_profile_id, v_programme_id, v_level_id, v_txn.amount_ngn, coalesce(v_data->>'reference', v_txn.paystack_reference), 'successful', v_now)
    ON CONFLICT (profile_id, examination_level_id) DO NOTHING
    RETURNING id INTO v_unlock;
    v_receipt_no := 'VLR-' || to_char(v_now, 'YYYYMMDD') || '-' || upper(substr(md5(gen_random_uuid()::text), 1, 6));
    INSERT INTO public.payment_receipts (profile_id, transaction_id, receipt_number, amount_ngn)
    VALUES (v_profile_id, v_txn.id, v_receipt_no, v_txn.amount_ngn);
    RETURN jsonb_build_object(
      'status', 'unlocked',
      'transaction_id', v_txn.id,
      'unlock_id', v_unlock,
      'receipt_number', v_receipt_no,
      'amount_ngn', v_txn.amount_ngn,
      'level_id', v_level_id
    );
  END IF;

  -- Fresh path: schedule the Paystack verification
  SELECT s.value INTO v_secret FROM public.app_secrets s WHERE s.name = 'paystack_secret_key';
  IF v_secret IS NULL OR length(v_secret) < 10 THEN
    RETURN jsonb_build_object('error', 'Paystack is not configured server-side.');
  END IF;

  v_job := net.http_post(
    'https://api.paystack.co/transaction/verify/' || p_reference,
    '{}'::jsonb,
    '{}'::jsonb,
    jsonb_build_object('Authorization', 'Bearer ' || v_secret, 'Content-Type', 'application/json'),
    30000
  );
  UPDATE public.payment_transactions SET status = 'verifying', paystack_verify_job = v_job, updated_at = now() WHERE id = p_transaction_id;
  RETURN jsonb_build_object('status', 'verifying', 'transaction_id', p_transaction_id, 'message', 'Paystack verification is in progress — retrying to confirm...');
END;
$function$;

CREATE OR REPLACE FUNCTION public.verify_store_payment(p_order_id uuid, p_reference text, p_amount integer)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
  v_profile_id uuid;
  v_order record;
  v_payment_id uuid;
  v_receipt_number text;
  v_now timestamptz := now();
  v_rand text;
  v_secret text;
  v_job bigint;
  v_status int;
  v_content text;
  v_timed_out boolean;
  v_err text;
  v_body jsonb;
  v_data jsonb;
  v_i int;
  v_existing_receipt text;
  v_existing_payment uuid;
BEGIN
  SELECT id INTO v_profile_id FROM public.profiles WHERE user_id = auth.uid() LIMIT 1;
  IF v_profile_id IS NULL THEN
    RETURN jsonb_build_object('error', 'Profile not found for this account.');
  END IF;
  IF p_order_id IS NULL OR p_reference IS NULL THEN
    RETURN jsonb_build_object('error', 'Missing order id or payment reference.');
  END IF;

  SELECT * INTO v_order FROM public.orders WHERE id = p_order_id;
  IF NOT FOUND THEN
    RETURN jsonb_build_object('error', 'Order not found.');
  END IF;
  IF v_order.profile_id IS DISTINCT FROM v_profile_id THEN
    RETURN jsonb_build_object('error', 'This order does not belong to your account.');
  END IF;

  IF v_order.status = 'paid' AND v_order.paystack_reference = p_reference THEN
    SELECT r.receipt_number INTO v_existing_receipt FROM public.receipts r WHERE r.order_id = v_order.id LIMIT 1;
    SELECT p.id INTO v_existing_payment FROM public.payments p WHERE p.paystack_reference = p_reference AND p.profile_id = v_profile_id ORDER BY p.created_at DESC LIMIT 1;
    RETURN jsonb_build_object(
      'payment_id', v_existing_payment,
      'receipt_number', coalesce(v_existing_receipt, ''),
      'receipt_url', NULL,
      'amount_ngn', v_order.total_ngn,
      'order_id', v_order.id,
      'status', 'paid',
      'paystack_reference', p_reference,
      'server_verified', true
    );
  END IF;
  IF v_order.status = 'paid' THEN
    RETURN jsonb_build_object('error', 'This order is already paid.');
  END IF;
  IF p_amount IS DISTINCT FROM v_order.total_ngn THEN
    RETURN jsonb_build_object('error', 'The reported payment amount does not match the order total.');
  END IF;

  SELECT s.value INTO v_secret FROM public.app_secrets s WHERE s.name = 'paystack_secret_key';
  IF v_secret IS NULL OR length(v_secret) < 10 THEN
    -- FAIL-CLOSED (security fix): never mark an order paid on an unverified
    -- client callback. Server-side Paystack verification is mandatory.
    RETURN jsonb_build_object('error', 'Paystack is not configured server-side. Payment cannot be verified without the Paystack secret key.');
  END IF;

  -- PHASE 3 FIX: completion logic. If a verify job is already in flight,
  -- read its result, validate, and mark the order paid. Otherwise issue a
  -- new job (and set the order's paystack_reference so the webhook can
  -- match the order by reference).
  IF v_order.paystack_verify_job IS NOT NULL THEN
    SELECT status_code, content, timed_out, error_msg INTO v_status, v_content, v_timed_out, v_err
    FROM net._http_response WHERE id = v_order.paystack_verify_job;
    IF NOT FOUND THEN
      RETURN jsonb_build_object('status', 'verifying', 'order_id', v_order.id, 'message', 'Paystack verification in progress. Retrying...');
    END IF;
    IF v_timed_out OR v_err IS NOT NULL THEN
      UPDATE public.orders SET paystack_verify_job = NULL, updated_at = now() WHERE id = v_order.id;
      RETURN jsonb_build_object('error', 'Paystack verification timed out. Please retry.');
    END IF;
    IF v_status IS NULL OR v_status <> 200 THEN
      v_body := coalesce(v_content::jsonb, '{}'::jsonb);
      RETURN jsonb_build_object('error', 'Paystack verification failed: ' || coalesce(v_body->>'message', 'HTTP ' || coalesce(v_status::text, 'unknown error')));
    END IF;
    v_body := coalesce(v_content::jsonb, '{}'::jsonb);
    v_data := coalesce(v_body->'data', '{}'::jsonb);
    IF v_body->>'status' IS DISTINCT FROM 'true' THEN
      RETURN jsonb_build_object('error', 'Paystack verification failed: ' || coalesce(v_body->>'message', 'transaction not successful'));
    END IF;
    IF v_data->>'status' NOT IN ('success', 'completed') THEN
      RETURN jsonb_build_object('error', 'Paystack transaction not successful: ' || coalesce(v_data->>'status', 'unknown'));
    END IF;
    IF upper(v_data->>'currency') IS DISTINCT FROM 'NGN' THEN
      RETURN jsonb_build_object('error', 'Paystack currency mismatch.');
    END IF;
    IF upper(v_data->>'reference') IS DISTINCT FROM upper(p_reference) THEN
      RETURN jsonb_build_object('error', 'Paystack reference mismatch.');
    END IF;
    IF coalesce((v_data->>'amount')::int, -1) <> v_order.total_ngn * 100 THEN
      RETURN jsonb_build_object('error', 'Paystack amount mismatch.');
    END IF;
    -- Verification succeeded: mark the order paid, create payment + receipt.
    v_now := now();
    -- Set paystack_reference if not already set (idempotent).
    UPDATE public.orders SET status = 'paid', paystack_reference = coalesce(v_order.paystack_reference, p_reference), paid_at = v_now, paystack_verify_job = NULL, updated_at = v_now WHERE id = v_order.id;
    -- Create the payment record (idempotent).
    SELECT id INTO v_existing_payment FROM public.payments p WHERE p.paystack_reference = p_reference AND p.profile_id = v_profile_id ORDER BY p.created_at DESC LIMIT 1;
    IF v_existing_payment IS NULL THEN
      INSERT INTO public.payments (profile_id, amount_ngn, currency, reference, paystack_reference, payment_type, status, payload, verified_at)
      VALUES (v_profile_id, v_order.total_ngn, 'NGN', p_reference, p_reference, 'store_order', 'succeeded', jsonb_build_object('order_id', v_order.id, 'server_verified', true), v_now);
    END IF;
    -- Create the receipt (idempotent).
    SELECT r.receipt_number INTO v_existing_receipt FROM public.receipts r WHERE r.order_id = v_order.id LIMIT 1;
    IF v_existing_receipt IS NULL THEN
      v_rand := upper(substr(md5(gen_random_uuid()::text), 1, 6));
      INSERT INTO public.receipts (profile_id, order_id, receipt_number, amount_ngn, receipt_url)
      VALUES (v_profile_id, v_order.id, 'VLR-' || to_char(v_now, 'YYYYMMDD') || '-' || v_rand, v_order.total_ngn, NULL);
      SELECT r.receipt_number INTO v_existing_receipt FROM public.receipts r WHERE r.order_id = v_order.id ORDER BY r.created_at DESC LIMIT 1;
    END IF;
    RETURN jsonb_build_object('payment_id', v_existing_payment, 'receipt_number', coalesce(v_existing_receipt, ''), 'receipt_url', NULL, 'amount_ngn', v_order.total_ngn, 'order_id', v_order.id, 'status', 'paid', 'paystack_reference', p_reference, 'server_verified', true);
  END IF;

  -- Reference-reuse detection (Phase 3B): ensure no other order already
  -- uses this reference. The UNIQUE constraint on orders.paystack_reference
  -- provides a database-level guarantee; this explicit check returns a clean
  -- error instead of a raw SQL constraint violation.
  IF EXISTS (
    SELECT 1 FROM public.orders
    WHERE paystack_reference = p_reference AND id <> v_order.id
  ) THEN
    RETURN jsonb_build_object('error', 'This payment reference is already associated with another order.');
  END IF;

  -- No job in flight: issue a new verification job and set the order's
  -- paystack_reference so the webhook can match the order by reference.
  v_job := net.http_post(
    'https://api.paystack.co/transaction/verify/' || p_reference,
    '{}'::jsonb,
    '{}'::jsonb,
    jsonb_build_object('Authorization', 'Bearer ' || v_secret, 'Content-Type', 'application/json'),
    30000
  );
  UPDATE public.orders SET paystack_reference = p_reference, paystack_verify_job = v_job, updated_at = now() WHERE id = v_order.id;
  RETURN jsonb_build_object('status', 'verifying', 'order_id', v_order.id, 'message', 'Paystack verification in progress. Retrying...');
END;
$function$;

CREATE OR REPLACE FUNCTION public.handle_paystack_webhook(p_body text, p_signature text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
DECLARE
  v_secret text;
  v_expected text;
  v_event_id text;
  v_event_type text;
  v_payload jsonb;
  v_row uuid;
  v_ref text;
BEGIN
  SELECT s.value INTO v_secret FROM public.app_secrets s WHERE s.name = 'paystack_secret_key';
  IF v_secret IS NULL OR length(v_secret) < 10 THEN
    RETURN jsonb_build_object('error', 'Paystack is not configured server-side.');
  END IF;
  v_expected := encode(extensions.hmac(p_body, v_secret, 'sha512'), 'hex');
  IF p_signature IS NULL OR lower(p_signature) <> v_expected THEN
    RETURN jsonb_build_object('error', 'Invalid webhook signature.');
  END IF;
  v_payload := p_body::jsonb;
  v_event_id := v_payload->>'event_id';
  v_event_type := v_payload->>'event';
  SELECT id INTO v_row FROM public.paystack_webhook_events WHERE event_id = v_event_id;
  IF v_row IS NOT NULL THEN
    RETURN jsonb_build_object('status', 'duplicate', 'event_id', v_event_id, 'message', 'Webhook event already processed.');
  END IF;
  INSERT INTO public.paystack_webhook_events (event_id, event_type, payload, signature, processed) VALUES (v_event_id, v_event_type, v_payload, p_signature, false) RETURNING id INTO v_row;
  v_ref := coalesce(v_payload->'data'->>'reference', v_payload->>'reference');
  IF v_event_type = 'charge.success' THEN
    UPDATE public.payment_transactions
    SET status = 'successful', paystack_reference = coalesce(v_payload->'data'->>'reference', v_ref), verified_at = now(), updated_at = now(), payload = jsonb_set(payload, '{webhook}', v_payload)
    WHERE reference = v_ref;
    UPDATE public.paystack_webhook_events SET processed = true, updated_at = now() WHERE id = v_row;
    RETURN jsonb_build_object('status', 'processed', 'event_id', v_event_id, 'event_type', v_event_type, 'message', 'Charge success applied to the payment transaction.');
  END IF;
  IF v_event_type = 'charge.failed' THEN
    UPDATE public.payment_transactions
    SET status = 'failed', updated_at = now(), payload = jsonb_set(payload, '{webhook}', v_payload)
    WHERE reference = v_ref;
    UPDATE public.paystack_webhook_events SET processed = true, updated_at = now() WHERE id = v_row;
    RETURN jsonb_build_object('status', 'processed', 'event_id', v_event_id, 'event_type', v_event_type, 'message', 'Charge failure applied to the payment transaction.');
  END IF;
  UPDATE public.paystack_webhook_events SET processed = true, updated_at = now() WHERE id = v_row;
  RETURN jsonb_build_object('status', 'processed', 'event_id', v_event_id, 'event_type', v_event_type, 'message', 'Webhook recorded.');
END;
$function$;

-- ============================================================================
-- SECTION 8: TUITION / LEVEL UNLOCK FUNCTIONS
-- ============================================================================

CREATE OR REPLACE FUNCTION public.enroll_tuition(p_level_id uuid, p_course_ids text[])
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
  v_profile_id uuid;
  v_enrolment uuid;
  v_course_ids text[];
BEGIN
  SELECT id INTO v_profile_id FROM public.profiles WHERE user_id = auth.uid() LIMIT 1;
  IF v_profile_id IS NULL THEN
    RETURN jsonb_build_object('error', 'Profile not found for this account.');
  END IF;
  IF NOT public.has_unlocked_level(p_level_id::text, auth.uid()) THEN
    RETURN jsonb_build_object('error', 'Unlock this level first (₦3,000 tuition registration fee) before enrolling for tuition.');
  END IF;
  v_course_ids := coalesce(p_course_ids, '{}'::text[]);
  INSERT INTO public.tuition_enrolments (profile_id, examination_level_id, course_ids)
  VALUES (v_profile_id, p_level_id, v_course_ids)
  RETURNING id INTO v_enrolment;
  RETURN jsonb_build_object('status', 'enrolled', 'enrolment_id', v_enrolment, 'level_id', p_level_id, 'course_ids', v_course_ids);
END;
$function$;

-- ============================================================================
-- SECTION 9: TUTOR FUNCTIONS
-- ============================================================================

CREATE OR REPLACE FUNCTION public.create_tutor_application(p_qualifications text[], p_expertise text[], p_available_hours text, p_preferred_mentee_categories text[])
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
  v_profile_id uuid;
  v_tutor_id uuid;
  v_assessment_id uuid;
BEGIN
  SELECT id INTO v_profile_id FROM public.profiles WHERE user_id = auth.uid() LIMIT 1;
  IF v_profile_id IS NULL THEN
    RETURN jsonb_build_object('error', 'Profile not found for this account.');
  END IF;
  IF EXISTS (SELECT 1 FROM public.tutor_profiles tp WHERE tp.profile_id = v_profile_id) THEN
    RETURN jsonb_build_object('error', 'A tutor application already exists for this account. Visit your Tutor Workspace to view it.');
  END IF;
  INSERT INTO public.tutor_profiles (profile_id, qualifications, expertise, available_hours, preferred_mentee_categories, verification_status)
  VALUES (v_profile_id, p_qualifications, p_expertise, p_available_hours, p_preferred_mentee_categories, 'pending')
  RETURNING id INTO v_tutor_id;
  INSERT INTO public.tutor_assessments (tutor_profile_id, assessment_date, duration_minutes, pass_score, status)
  VALUES (v_tutor_id, now(), 45, 14, 'pending')
  RETURNING id INTO v_assessment_id;
  INSERT INTO public.audit_logs (actor_profile_id, actor_user_id, action, entity_type, entity_id, details)
  VALUES (v_profile_id, auth.uid(), 'tutor_application_submitted', 'tutor_profiles', v_tutor_id, jsonb_build_object('assessment_id', v_assessment_id));
  RETURN jsonb_build_object(
    'tutor_profile_id', v_tutor_id,
    'verification_status', 'pending',
    'assessment_id', v_assessment_id,
    'assessment_duration_minutes', 45,
    'assessment_question_count', (SELECT count(*) FROM public.assessment_questions),
    'assessment_pass_score', 14,
    'certificate_requirements', jsonb_build_object('ATSWA', jsonb_build_array('AAT'), 'ICAN', jsonb_build_array('AAT', 'ACA'))
  );
END;
$function$;

CREATE OR REPLACE FUNCTION public.add_tutor_certificate(p_tutor_profile_id uuid, p_certificate_type text, p_certificate_name text, p_issuing_body text, p_certificate_number text, p_document_url text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
  v_profile_id uuid;
  v_cert_id uuid;
BEGIN
  SELECT tp.profile_id INTO v_profile_id FROM public.tutor_profiles tp WHERE tp.id = p_tutor_profile_id;
  IF v_profile_id IS NULL THEN
    RETURN jsonb_build_object('error', 'Tutor application not found.');
  END IF;
  IF v_profile_id IS DISTINCT FROM (SELECT id FROM public.profiles WHERE user_id = auth.uid() LIMIT 1) THEN
    RETURN jsonb_build_object('error', 'This tutor application does not belong to your account.');
  END IF;
  IF p_certificate_type NOT IN ('AAT', 'ACA') THEN
    RETURN jsonb_build_object('error', 'Certificate type must be AAT or ACA.');
  END IF;
  IF p_document_url IS NULL OR length(p_document_url) < 5 THEN
    RETURN jsonb_build_object('error', 'The certificate document must be uploaded before it can be recorded.');
  END IF;
  IF p_certificate_name IS NULL OR length(p_certificate_name) < 2 THEN
    RETURN jsonb_build_object('error', 'Please provide a certificate name.');
  END IF;
  INSERT INTO public.tutor_certificates (tutor_profile_id, certificate_type, certificate_name, issuing_body, certificate_number, document_url, verification_status)
  VALUES (p_tutor_profile_id, p_certificate_type, p_certificate_name, p_issuing_body, p_certificate_number, p_document_url, 'pending')
  RETURNING id INTO v_cert_id;
  RETURN jsonb_build_object('certificate_id', v_cert_id, 'certificate_type', p_certificate_type, 'verification_status', 'pending');
END;
$function$;

CREATE OR REPLACE FUNCTION public.start_tutor_assessment(p_tutor_profile_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
  v_profile_id uuid;
  v_assessment record;
  v_attempt_id uuid;
BEGIN
  SELECT tp.profile_id INTO v_profile_id FROM public.tutor_profiles tp WHERE tp.id = p_tutor_profile_id;
  IF v_profile_id IS NULL THEN
    RETURN jsonb_build_object('error', 'Tutor application not found.');
  END IF;
  IF v_profile_id IS DISTINCT FROM (SELECT id FROM public.profiles WHERE user_id = auth.uid() LIMIT 1) THEN
    RETURN jsonb_build_object('error', 'This tutor application does not belong to your account.');
  END IF;
  SELECT * INTO v_assessment FROM public.tutor_assessments ta WHERE ta.tutor_profile_id = p_tutor_profile_id ORDER BY ta.created_at DESC LIMIT 1;
  IF NOT FOUND THEN
    RETURN jsonb_build_object('error', 'No qualification assessment is configured for this tutor profile.');
  END IF;
  IF v_assessment.status = 'passed' THEN
    RETURN jsonb_build_object('error', 'You have already passed the qualification assessment.');
  END IF;
  IF NOT (v_assessment.status IN ('ready', 'pending', 'failed')) THEN
    RETURN jsonb_build_object('error', 'The qualification assessment is not currently open.');
  END IF;
  INSERT INTO public.assessment_attempts (tutor_profile_id, tutor_assessment_id, started_at)
  VALUES (p_tutor_profile_id, v_assessment.id, now())
  RETURNING id INTO v_attempt_id;
  RETURN jsonb_build_object(
    'attempt_id', v_attempt_id,
    'assessment_id', v_assessment.id,
    'duration_minutes', v_assessment.duration_minutes,
    'pass_score', v_assessment.pass_score,
    'question_count', (SELECT count(*) FROM public.assessment_questions),
    'started_at', to_jsonb(now())
  );
END;
$function$;

CREATE OR REPLACE FUNCTION public.disburse_reward(p_reward_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
BEGIN
  UPDATE public.competition_rewards
  SET status = 'disbursed', disbursed_at = now(), audited_by = (SELECT id FROM public.profiles WHERE user_id = auth.uid() LIMIT 1)
  WHERE id = p_reward_id;
  INSERT INTO public.competition_audit_logs (competition_id, actor_profile_id, action, details)
  SELECT r.competition_id, (SELECT id FROM public.profiles WHERE user_id = auth.uid() LIMIT 1), 'reward_disbursed',
         jsonb_build_object('reward_id', r.id)
  FROM public.competition_rewards r WHERE r.id = p_reward_id;
  RETURN jsonb_build_object('status', 'ok', 'reward_id', p_reward_id, 'message', 'Reward disbursed');
EXCEPTION WHEN OTHERS THEN
  RETURN jsonb_build_object('error', SQLERRM);
END;
$function$;

-- ============================================================================
-- SECTION 10: AI TUTOR FUNCTIONS
-- ============================================================================

CREATE OR REPLACE FUNCTION public.chat_ai_tutor(p_message text, p_conversation_id uuid DEFAULT NULL::uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
  v_profile_id uuid;
  v_secret text;
  v_quota int;
  v_used int;
  v_conv_id uuid;
  v_msg_id uuid;
  v_job bigint;
  v_status int;
  v_content text;
  v_timed_out boolean;
  v_err text;
  v_body jsonb;
  v_completion jsonb;
  v_i int;
  v_history jsonb;
  v_retry_msg uuid;
  v_pending_job bigint;
BEGIN
  SELECT id INTO v_profile_id FROM public.profiles WHERE user_id = auth.uid() LIMIT 1;
  IF v_profile_id IS NULL THEN
    RETURN jsonb_build_object('error', 'Profile not found for this account.');
  END IF;
  IF p_message IS NULL OR length(trim(p_message)) < 2 THEN
    RETURN jsonb_build_object('error', 'Please send a message to the AI tutor.');
  END IF;
  IF length(p_message) > 4000 THEN
    RETURN jsonb_build_object('error', 'Messages must be 4,000 characters or fewer.');
  END IF;

  SELECT coalesce((SELECT value::int FROM public.app_secrets WHERE name = 'ai_tutor_daily_quota'), 30) INTO v_quota;
  SELECT count(*) INTO v_used FROM public.ai_tutor_messages m
  WHERE m.profile_id = v_profile_id AND m.role = 'user'
    AND m.created_at >= date_trunc('day', now()) AT TIME ZONE 'UTC';
  IF v_used >= v_quota THEN
    RETURN jsonb_build_object('error', 'Daily AI tutor message quota reached. You can send ' || v_quota || ' messages per day — try again tomorrow or contact support.', 'quota_used', v_used, 'quota_limit', v_quota);
  END IF;

  IF p_conversation_id IS NULL THEN
    INSERT INTO public.ai_tutor_conversations (profile_id, title)
    VALUES (v_profile_id, left(trim(p_message), 48))
    RETURNING id INTO v_conv_id;
  ELSE
    SELECT id INTO v_conv_id FROM public.ai_tutor_conversations WHERE id = p_conversation_id AND profile_id = v_profile_id;
    IF v_conv_id IS NULL THEN
      RETURN jsonb_build_object('error', 'Conversation not found.');
    END IF;
  END IF;

  -- Retry path: an unanswered user message means a previous call scheduled a job
  SELECT m.id, c.openai_job INTO v_retry_msg, v_pending_job FROM public.ai_tutor_messages m
  JOIN public.ai_tutor_conversations c ON c.id = m.conversation_id
  WHERE m.conversation_id = v_conv_id AND m.role = 'user'
    AND NOT EXISTS (SELECT 1 FROM public.ai_tutor_messages a WHERE a.conversation_id = m.conversation_id AND a.role = 'assistant' AND a.created_at > m.created_at)
    AND m.created_at > now() - interval '10 minutes'
  ORDER BY m.created_at DESC LIMIT 1;

  IF v_retry_msg IS NOT NULL THEN
    v_msg_id := v_retry_msg;
    IF v_pending_job IS NULL THEN
      RETURN jsonb_build_object('error', 'The previous AI tutor request could not be completed. Your message was not consumed — please retry.');
    END IF;
    FOR v_i IN 1..8 LOOP
      SELECT status_code, content, timed_out, error_msg INTO v_status, v_content, v_timed_out, v_err FROM net._http_response WHERE id = v_pending_job;
      IF FOUND THEN
        EXIT;
      END IF;
      PERFORM pg_sleep(1);
    END LOOP;
    IF v_status IS NULL THEN
      RETURN jsonb_build_object('status', 'processing', 'conversation_id', v_conv_id, 'message_id', v_msg_id, 'message', 'The AI tutor is still thinking — retrying...');
    END IF;
    IF v_status <> 200 THEN
      DELETE FROM public.ai_tutor_messages WHERE id = v_msg_id AND role = 'user';
      UPDATE public.ai_tutor_conversations SET openai_job = NULL WHERE id = v_conv_id;
      v_body := coalesce(v_content::jsonb, '{}'::jsonb);
      IF v_status = 429 AND (v_body->'error'->>'code') = 'credit_balance_exhausted' THEN
        RETURN jsonb_build_object('error', 'The AI Accounting Tutor is temporarily unavailable: your OpenAI account has no credits. Add credits at platform.openai.com to resume.');
      END IF;
      RETURN jsonb_build_object('error', 'AI tutor request failed: ' || coalesce(v_body->'error'->>'message', 'HTTP ' || v_status::text));
    END IF;
    v_body := coalesce(v_content::jsonb, '{}'::jsonb);
    v_completion := coalesce(v_body->'choices'->0, '{}'::jsonb);
    v_content := coalesce(v_completion->'message'->>'content', '');
    IF length(v_content) = 0 THEN
      DELETE FROM public.ai_tutor_messages WHERE id = v_msg_id AND role = 'user';
      UPDATE public.ai_tutor_conversations SET openai_job = NULL WHERE id = v_conv_id;
      RETURN jsonb_build_object('error', 'The AI tutor returned an empty response — please rephrase your question.');
    END IF;
    INSERT INTO public.ai_tutor_messages (conversation_id, profile_id, role, content, steps)
    VALUES (v_conv_id, v_profile_id, 'assistant', v_content, coalesce(v_content::jsonb, '{}'::jsonb))
    RETURNING id INTO v_msg_id;
    UPDATE public.ai_tutor_conversations SET updated_at = now(), openai_job = NULL WHERE id = v_conv_id;
    INSERT INTO public.audit_logs (actor_profile_id, actor_user_id, action, entity_type, entity_id, details)
    VALUES (v_profile_id, auth.uid(), 'ai_tutor_message', 'ai_tutor_messages', v_msg_id, jsonb_build_object('conversation_id', v_conv_id, 'usage', coalesce(v_body->'usage', '{}'::jsonb)));
    RETURN jsonb_build_object(
      'conversation_id', v_conv_id,
      'message_id', v_msg_id,
      'role', 'assistant',
      'content', v_content,
      'steps', coalesce(v_content::jsonb, '{}'::jsonb),
      'usage', coalesce(v_body->'usage', '{}'::jsonb),
      'quota_used', v_used,
      'quota_limit', v_quota
    );
  END IF;

  -- Fresh path: store the user message and schedule the OpenAI job
  INSERT INTO public.ai_tutor_messages (conversation_id, profile_id, role, content)
  VALUES (v_conv_id, v_profile_id, 'user', trim(p_message))
  RETURNING id INTO v_msg_id;
  UPDATE public.ai_tutor_conversations SET updated_at = now() WHERE id = v_conv_id;

  SELECT s.value INTO v_secret FROM public.app_secrets s WHERE s.name = 'openai_api_key';
  IF v_secret IS NULL OR length(v_secret) < 10 THEN
    DELETE FROM public.ai_tutor_messages WHERE id = v_msg_id AND role = 'user';
    RETURN jsonb_build_object('error', 'The AI Accounting Tutor is not configured yet.');
  END IF;

  SELECT coalesce(jsonb_agg(jsonb_build_object('role', m.role, 'content', m.content) ORDER BY m.created_at, m.id) FILTER (WHERE m.role IN ('user','assistant')), '[]'::jsonb) INTO v_history
  FROM public.ai_tutor_messages m WHERE m.conversation_id = v_conv_id;
  v_history := coalesce(v_history, '[]'::jsonb);

  v_job := net.http_post(
    'https://api.openai.com/v1/chat/completions',
    jsonb_build_object(
      'model', 'gpt-4o-mini',
      'temperature', 0.4,
      'response_format', jsonb_build_object('type', 'json_object'),
      'messages', jsonb_build_array(jsonb_build_object('role', 'system', 'content', 'You are VALENCE''s AI Accounting Tutor, helping ATSWA and ICAN candidates and accounting students understand accounting, bookkeeping, taxation and financial reporting. Always answer with strict JSON: {"summary": "one-sentence summary", "steps": [{"step": 1, "title": "Understanding the Question", "content": "..."}, {"step": 2, "title": "Relevant Principle", "content": "..."}, {"step": 3, "title": "Theory Explained", "content": "..."}, {"step": 4, "title": "Step-by-Step Solution", "content": "..."}, {"step": 5, "title": "Final Answer", "content": "..."}, {"step": 6, "title": "Common Mistakes", "content": "..."}, {"step": 7, "title": "Practice Tip", "content": "..."}]}. Provide exactly these 7 steps in this order. Be pedagogical, accurate and concise. If the question is not accounting-related, politely steer back to accounting topics.')) || v_history || jsonb_build_array(jsonb_build_object('role', 'user', 'content', p_message))
    ),
    '{}'::jsonb,
    jsonb_build_object('Authorization', 'Bearer ' || v_secret, 'Content-Type', 'application/json'),
    30000
  );
  UPDATE public.ai_tutor_conversations SET openai_job = v_job WHERE id = v_conv_id;
  RETURN jsonb_build_object('status', 'processing', 'conversation_id', v_conv_id, 'message_id', v_msg_id, 'message', 'The AI tutor request is being processed — retrying to fetch the reply...');
END;
$function$;

CREATE OR REPLACE FUNCTION public.list_ai_tutor_conversations()
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
  v_profile_id uuid;
  v_convs jsonb;
BEGIN
  SELECT id INTO v_profile_id FROM public.profiles WHERE user_id = auth.uid() LIMIT 1;
  IF v_profile_id IS NULL THEN
    RETURN jsonb_build_object('error', 'Profile not found for this account.');
  END IF;
  SELECT coalesce(jsonb_agg(jsonb_build_object(
      'id', c.id,
      'title', c.title,
      'created_at', c.created_at,
      'updated_at', c.updated_at,
      'message_count', (SELECT count(*) FROM public.ai_tutor_messages m WHERE m.conversation_id = c.id)
    ) ORDER BY c.updated_at DESC), '[]'::jsonb) INTO v_convs
  FROM public.ai_tutor_conversations c
  WHERE c.profile_id = v_profile_id;
  RETURN coalesce(v_convs, '[]'::jsonb);
END;
$function$;

-- ============================================================================
-- SECTION 11: MESSAGING / COMMUNITY FUNCTIONS
-- ============================================================================

CREATE OR REPLACE FUNCTION public.send_message(p_conversation_id uuid, p_content text, p_message_type text, p_attachment_url text, p_attachment_type text, p_attachment_name text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
  v_profile_id uuid;
  v_msg uuid;
  v_type text;
BEGIN
  SELECT id INTO v_profile_id FROM public.profiles WHERE user_id = auth.uid() LIMIT 1;
  IF v_profile_id IS NULL THEN
    RETURN jsonb_build_object('error', 'Profile not found for this account.');
  END IF;
  IF NOT public.is_conversation_participant(p_conversation_id) THEN
    RETURN jsonb_build_object('error', 'You are not a member of this conversation.');
  END IF;
  v_type := coalesce(p_message_type, 'text');
  IF NOT (v_type IN ('text','voice','image','file')) THEN
    RETURN jsonb_build_object('error', 'Invalid message type.');
  END IF;
  IF v_type = 'text' AND (p_content IS NULL OR length(trim(p_content)) < 1) THEN
    RETURN jsonb_build_object('error', 'Message content cannot be empty.');
  END IF;
  IF v_type IN ('voice','image','file') AND (p_attachment_url IS NULL OR length(trim(p_attachment_url)) < 1) THEN
    RETURN jsonb_build_object('error', 'An attachment URL is required for this message type.');
  END IF;
  INSERT INTO public.messages (conversation_id, sender_profile_id, content, message_type)
  VALUES (p_conversation_id, v_profile_id, coalesce(p_content, ''), v_type)
  RETURNING id INTO v_msg;
  IF p_attachment_url IS NOT NULL AND length(trim(p_attachment_url)) > 0 THEN
    INSERT INTO public.message_attachments (message_id, file_url, file_type, file_name)
    VALUES (v_msg, trim(p_attachment_url), p_attachment_type, p_attachment_name);
  END IF;
  RETURN jsonb_build_object('status', 'sent', 'message_id', v_msg, 'conversation_id', p_conversation_id, 'message_type', v_type);
END;
$function$;

CREATE OR REPLACE FUNCTION public.toggle_follow(p_profile_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
  v_profile_id uuid;
  v_existing uuid;
  v_following boolean;
BEGIN
  SELECT id INTO v_profile_id FROM public.profiles WHERE user_id = auth.uid() LIMIT 1;
  IF v_profile_id IS NULL THEN
    RETURN jsonb_build_object('error', 'Profile not found for this account.');
  END IF;
  IF v_profile_id = p_profile_id THEN
    RETURN jsonb_build_object('error', 'You cannot follow yourself.');
  END IF;
  SELECT id INTO v_existing FROM public.user_follows WHERE follower_profile_id = v_profile_id AND followed_profile_id = p_profile_id;
  IF v_existing IS NOT NULL THEN
    DELETE FROM public.user_follows WHERE id = v_existing;
    v_following := false;
  ELSE
    IF EXISTS (SELECT 1 FROM public.user_blocks WHERE blocker_profile_id = v_profile_id AND blocked_profile_id = p_profile_id) THEN
      RETURN jsonb_build_object('error', 'You have blocked this user.');
    END IF;
    INSERT INTO public.user_follows (follower_profile_id, followed_profile_id) VALUES (v_profile_id, p_profile_id);
    v_following := true;
  END IF;
  RETURN jsonb_build_object('status', 'ok', 'following', v_following, 'profile_id', p_profile_id);
END;
$function$;

CREATE OR REPLACE FUNCTION public.toggle_conversation_mute(p_conversation_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
  v_profile_id uuid;
  v_muted boolean;
BEGIN
  SELECT id INTO v_profile_id FROM public.profiles WHERE user_id = auth.uid() LIMIT 1;
  IF v_profile_id IS NULL THEN
    RETURN jsonb_build_object('error', 'Profile not found for this account.');
  END IF;
  IF NOT public.is_conversation_participant(p_conversation_id) THEN
    RETURN jsonb_build_object('error', 'You are not a member of this conversation.');
  END IF;
  UPDATE public.conversation_members SET muted = NOT muted
  WHERE conversation_id = p_conversation_id AND profile_id = v_profile_id
  RETURNING muted INTO v_muted;
  RETURN jsonb_build_object('status', 'ok', 'conversation_id', p_conversation_id, 'muted', v_muted);
END;
$function$;

CREATE OR REPLACE FUNCTION public.join_study_group(p_group_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
  v_profile_id uuid;
  v_member uuid;
BEGIN
  SELECT id INTO v_profile_id FROM public.profiles WHERE user_id = auth.uid() LIMIT 1;
  IF v_profile_id IS NULL THEN
    RETURN jsonb_build_object('error', 'Profile not found for this account.');
  END IF;
  IF EXISTS (SELECT 1 FROM public.study_group_members WHERE study_group_id = p_group_id AND profile_id = v_profile_id) THEN
    RETURN jsonb_build_object('status', 'ok', 'joined', false, 'message', 'Already a member of this study group.');
  END IF;
  INSERT INTO public.study_group_members (study_group_id, profile_id, role, status)
  VALUES (p_group_id, v_profile_id, 'member', 'active')
  RETURNING id INTO v_member;
  RETURN jsonb_build_object('status', 'ok', 'joined', true, 'group_id', p_group_id);
END;
$function$;

CREATE OR REPLACE FUNCTION public.leave_study_group(p_group_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
  v_profile_id uuid;
BEGIN
  SELECT id INTO v_profile_id FROM public.profiles WHERE user_id = auth.uid() LIMIT 1;
  IF v_profile_id IS NULL THEN
    RETURN jsonb_build_object('error', 'Profile not found for this account.');
  END IF;
  DELETE FROM public.study_group_members WHERE study_group_id = p_group_id AND profile_id = v_profile_id;
  IF NOT FOUND THEN
    RETURN jsonb_build_object('error', 'You are not a member of this study group.');
  END IF;
  RETURN jsonb_build_object('status', 'ok', 'left', true, 'group_id', p_group_id);
END;
$function$;

-- ============================================================================
-- SECTION 12: REPORTING / MODERATION FUNCTIONS
-- ============================================================================

CREATE OR REPLACE FUNCTION public.report_content(p_target_type text, p_target_id uuid, p_reason text, p_description text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
  v_profile_id uuid;
  v_report uuid;
BEGIN
  SELECT id INTO v_profile_id FROM public.profiles WHERE user_id = auth.uid() LIMIT 1;
  IF v_profile_id IS NULL THEN
    RETURN jsonb_build_object('error', 'Profile not found for this account.');
  END IF;
  IF p_target_type IS NULL OR p_target_id IS NULL THEN
    RETURN jsonb_build_object('error', 'Target type and id are required.');
  END IF;
  INSERT INTO public.content_reports (reporter_profile_id, target_type, target_id, reason, description)
  VALUES (v_profile_id, p_target_type, p_target_id, p_reason, p_description)
  RETURNING id INTO v_report;
  RETURN jsonb_build_object('status', 'reported', 'report_id', v_report, 'message', 'Your report has been submitted for moderation.');
END;
$function$;

CREATE OR REPLACE FUNCTION public.report_message(p_message_id uuid, p_reason text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
  v_profile_id uuid;
  v_msg record;
  v_report uuid;
BEGIN
  SELECT id INTO v_profile_id FROM public.profiles WHERE user_id = auth.uid() LIMIT 1;
  IF v_profile_id IS NULL THEN
    RETURN jsonb_build_object('error', 'Profile not found for this account.');
  END IF;
  SELECT * INTO v_msg FROM public.messages WHERE id = p_message_id;
  IF v_msg IS NULL THEN
    RETURN jsonb_build_object('error', 'Message not found.');
  END IF;
  IF NOT public.is_conversation_participant(v_msg.conversation_id) THEN
    RETURN jsonb_build_object('error', 'You are not a member of this conversation.');
  END IF;
  IF p_reason IS NULL OR length(trim(p_reason)) < 3 THEN
    RETURN jsonb_build_object('error', 'A reason of at least 3 characters is required.');
  END IF;
  INSERT INTO public.content_reports (reporter_profile_id, target_type, target_id, reason, description)
  VALUES (v_profile_id, 'message', p_message_id, trim(p_reason), '')
  RETURNING id INTO v_report;
  RETURN jsonb_build_object('status', 'reported', 'report_id', v_report, 'message', 'Your report has been submitted for moderation.');
END;
$function$;

-- ============================================================================
-- SECTION 13: OPPORTUNITY FUNCTIONS
-- ============================================================================

CREATE OR REPLACE FUNCTION public.submit_opportunity_application(p_opportunity_id uuid, p_application_text text, p_document_urls text[] DEFAULT NULL::text[])
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ DECLARE v_profile uuid; BEGIN SELECT id INTO v_profile FROM public.profiles WHERE user_id = auth.uid() LIMIT 1; IF v_profile IS NULL THEN RETURN jsonb_build_object('error', 'No profile found for this account'); END IF; IF NOT EXISTS (SELECT 1 FROM public.opportunities WHERE id = p_opportunity_id AND status = 'published') THEN RETURN jsonb_build_object('error', 'Opportunity not found or not published'); END IF; IF EXISTS (SELECT 1 FROM public.opportunity_applications WHERE opportunity_id = p_opportunity_id AND profile_id = v_profile) THEN RETURN jsonb_build_object('error', 'You have already applied for this opportunity'); END IF; INSERT INTO public.opportunity_applications (opportunity_id, profile_id, application_text, document_urls, status) VALUES (p_opportunity_id, v_profile, p_application_text, COALESCE(p_document_urls, ARRAY[]::text[]), 'submitted') RETURNING id; RETURN jsonb_build_object('status', 'ok', 'message', 'Application submitted'); EXCEPTION WHEN OTHERS THEN RETURN jsonb_build_object('error', SQLERRM); END; $function$;

CREATE OR REPLACE FUNCTION public.withdraw_opportunity_application(p_application_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ DECLARE v_profile uuid; BEGIN SELECT id INTO v_profile FROM public.profiles WHERE user_id = auth.uid() LIMIT 1; IF NOT is_admin_user() AND NOT EXISTS (SELECT 1 FROM public.opportunity_applications WHERE id = p_application_id AND profile_id = v_profile) THEN RETURN jsonb_build_object('error', 'Application not found'); END IF; UPDATE public.opportunity_applications SET status = 'withdrawn', updated_at = now() WHERE id = p_application_id; RETURN jsonb_build_object('status', 'ok', 'message', 'Application withdrawn'); EXCEPTION WHEN OTHERS THEN RETURN jsonb_build_object('error', SQLERRM); END; $function$;

CREATE OR REPLACE FUNCTION public.review_opportunity_application(p_application_id uuid, p_decision text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ DECLARE v_actor uuid; BEGIN IF NOT is_admin_user() THEN RETURN jsonb_build_object('error', 'Admins only'); END IF; IF p_decision NOT IN ('shortlisted', 'rejected') THEN RETURN jsonb_build_object('error', 'Decision must be shortlisted or rejected'); END IF; UPDATE public.opportunity_applications SET status = p_decision, updated_at = now() WHERE id = p_application_id; v_actor := (SELECT id FROM public.profiles WHERE user_id = auth.uid() LIMIT 1); RETURN jsonb_build_object('status', 'ok', 'application_id', p_application_id, 'decision', p_decision); EXCEPTION WHEN OTHERS THEN RETURN jsonb_build_object('error', SQLERRM); END; $function$;

-- ============================================================================
-- SECTION 14: ADVERTISING MANAGEMENT FUNCTIONS
-- ============================================================================

CREATE OR REPLACE FUNCTION public.manage_advertiser(p_advertiser_id uuid DEFAULT NULL::uuid, p_centre_name text DEFAULT NULL::text, p_category text DEFAULT NULL::text, p_address text DEFAULT ''::text, p_contact_details text DEFAULT ''::text, p_website text DEFAULT ''::text, p_social_links text[] DEFAULT NULL::text[], p_business_description text DEFAULT ''::text, p_areas_of_specialisation text[] DEFAULT NULL::text[], p_programmes_offered text[] DEFAULT NULL::text[], p_credentials text DEFAULT ''::text, p_isbn_or_publisher text DEFAULT ''::text, p_logo_url text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ DECLARE v_profile_id uuid; v_advertiser_id uuid; BEGIN SELECT id INTO v_profile_id FROM public.profiles WHERE user_id = auth.uid() LIMIT 1; IF v_profile_id IS NULL THEN RETURN jsonb_build_object('error', 'Profile not found for this account.'); END IF; IF p_centre_name IS NULL OR trim(p_centre_name) = '' THEN RETURN jsonb_build_object('error', 'An entity/centre name is required.'); END IF; IF p_category NOT IN ('physical_centre', 'textbook_author', 'textbook_vendor') THEN RETURN jsonb_build_object('error', 'Invalid advertiser category.'); END IF; IF p_category IN ('textbook_author','textbook_vendor') AND (p_isbn_or_publisher IS NULL OR trim(p_isbn_or_publisher) = '') THEN RETURN jsonb_build_object('error', 'ISBN or publisher details are required for textbook categories.'); END IF; IF p_advertiser_id IS NOT NULL THEN SELECT id INTO v_advertiser_id FROM public.advertisers WHERE id = p_advertiser_id AND profile_id = v_profile_id; IF NOT FOUND THEN RETURN jsonb_build_object('error', 'Advertiser not found.'); END IF; ELSE v_advertiser_id := gen_random_uuid(); END IF; INSERT INTO public.advertisers (id, profile_id, centre_name, category, logo_url, address, contact_details, website, social_links, business_description, areas_of_specialisation, programmes_offered, credentials, isbn_or_publisher, verification_status, created_at, updated_at) VALUES (v_advertiser_id, v_profile_id, p_centre_name, p_category, p_logo_url, p_address, p_contact_details, p_website, p_social_links, p_business_description, p_areas_of_specialisation, p_programmes_offered, p_credentials, p_isbn_or_publisher, 'pending', now(), now()) ON CONFLICT (id) DO UPDATE SET centre_name = EXCLUDED.centre_name, category = EXCLUDED.category, logo_url = EXCLUDED.logo_url, address = EXCLUDED.address, contact_details = EXCLUDED.contact_details, website = EXCLUDED.website, social_links = EXCLUDED.social_links, business_description = EXCLUDED.business_description, areas_of_specialisation = EXCLUDED.areas_of_specialisation, programmes_offered = EXCLUDED.programmes_offered, credentials = EXCLUDED.credentials, isbn_or_publisher = EXCLUDED.isbn_or_publisher, updated_at = now(); RETURN jsonb_build_object('status','ok','advertiser_id',v_advertiser_id,'message','Advertiser saved'); EXCEPTION WHEN OTHERS THEN RETURN jsonb_build_object('error', SQLERRM); END; $function$;

CREATE OR REPLACE FUNCTION public.manage_advertising_campaign(p_campaign_id uuid DEFAULT NULL::uuid, p_advertiser_id uuid DEFAULT NULL::uuid, p_package_id uuid DEFAULT NULL::uuid, p_campaign_name text DEFAULT NULL::text, p_banner_url text DEFAULT NULL::text, p_copy_text text DEFAULT ''::text, p_contact_link text DEFAULT NULL::text, p_target_audiences text[] DEFAULT NULL::text[], p_placements text[] DEFAULT NULL::text[], p_weeks integer DEFAULT 1, p_start_date timestamp with time zone DEFAULT NULL::timestamp with time zone, p_end_date timestamp with time zone DEFAULT NULL::timestamp with time zone)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ DECLARE v_profile_id uuid; v_advertiser record; v_pkg record; v_campaign_id uuid; v_total int; v_placement text; v_count int; BEGIN SELECT id INTO v_profile_id FROM public.profiles WHERE user_id = auth.uid() LIMIT 1; IF v_profile_id IS NULL THEN RETURN jsonb_build_object('error', 'Profile not found for this account.'); END IF; SELECT * INTO v_advertiser FROM public.advertisers WHERE id = p_advertiser_id; IF NOT FOUND THEN RETURN jsonb_build_object('error', 'Advertiser not found.'); END IF; IF v_advertiser.profile_id IS DISTINCT FROM v_profile_id THEN RETURN jsonb_build_object('error', 'This advertiser does not belong to your account.'); END IF; IF v_advertiser.verification_status <> 'verified' THEN RETURN jsonb_build_object('error', 'Your advertiser profile must be verified before booking a campaign.'); END IF; IF p_campaign_name IS NULL OR trim(p_campaign_name) = '' THEN RETURN jsonb_build_object('error', 'A campaign name is required.'); END IF; SELECT * INTO v_pkg FROM public.advertising_packages WHERE id = p_package_id; IF NOT FOUND THEN RETURN jsonb_build_object('error', 'Selected advertising package not found.'); END IF; v_count := COALESCE(array_length(p_placements, 1), 1); IF v_count < 1 THEN v_count := 1; END IF; IF v_count > 9 THEN v_count := 9; END IF; v_total := GREATEST(p_weeks,1) * v_count * COALESCE(v_pkg.price_ngn, 10000); IF p_campaign_id IS NOT NULL THEN SELECT id INTO v_campaign_id FROM public.advertising_campaigns WHERE id = p_campaign_id AND advertiser_id = p_advertiser_id; IF NOT FOUND THEN RETURN jsonb_build_object('error', 'Campaign not found.'); END IF; DELETE FROM public.advertising_placements WHERE campaign_id = v_campaign_id; ELSE v_campaign_id := gen_random_uuid(); END IF; INSERT INTO public.advertising_campaigns (id, advertiser_id, package_id, campaign_name, banner_url, promotional_images, copy_text, contact_link, target_audiences, placements, weeks, placement_count, total_amount_ngn, category, start_date, end_date, status, payment_verified_at, created_at, updated_at) VALUES (v_campaign_id, p_advertiser_id, p_package_id, p_campaign_name, p_banner_url, NULL, p_copy_text, p_contact_link, p_target_audiences, p_placements, GREATEST(p_weeks,1), v_count, v_total, v_advertiser.category, p_start_date, p_end_date, 'pending_payment', NULL, now(), now()) ON CONFLICT (id) DO UPDATE SET package_id = EXCLUDED.package_id, campaign_name = EXCLUDED.campaign_name, banner_url = EXCLUDED.banner_url, copy_text = EXCLUDED.copy_text, contact_link = EXCLUDED.contact_link, target_audiences = EXCLUDED.target_audiences, placements = EXCLUDED.placements, weeks = EXCLUDED.weeks, placement_count = EXCLUDED.placement_count, total_amount_ngn = EXCLUDED.total_amount_ngn, start_date = EXCLUDED.start_date, end_date = EXCLUDED.end_date, status = 'pending_payment', payment_verified_at = NULL, updated_at = now(); FOR v_placement IN SELECT unnest(COALESCE(p_placements, ARRAY['featured-dir']::text[])) LOOP INSERT INTO public.advertising_placements (campaign_id, placement_name, placement_location, created_at) VALUES (v_campaign_id, v_placement, NULL, now()); END LOOP; RETURN jsonb_build_object('status','ok','campaign_id',v_campaign_id,'total_amount_ngn',v_total,'weeks',GREATEST(p_weeks,1),'placement_count',v_count,'message','Campaign created - complete payment to activate'); EXCEPTION WHEN OTHERS THEN RETURN jsonb_build_object('error', SQLERRM); END; $function$;

CREATE OR REPLACE FUNCTION public.manage_advertising_package(p_package_id uuid DEFAULT NULL::uuid, p_name text DEFAULT NULL::text, p_price_ngn integer DEFAULT NULL::integer, p_duration_days integer DEFAULT 7, p_placements text[] DEFAULT NULL::text[], p_banner_sizes text[] DEFAULT NULL::text[], p_target_audiences text[] DEFAULT NULL::text[], p_campaign_limits integer DEFAULT 1, p_promotional_offers text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ DECLARE v_package_id uuid; BEGIN IF NOT is_admin_user() THEN RETURN jsonb_build_object('error', 'Admins only'); END IF; IF p_name IS NULL OR trim(p_name) = '' THEN RETURN jsonb_build_object('error', 'Package name is required.'); END IF; IF p_price_ngn IS NULL OR p_price_ngn <= 0 THEN RETURN jsonb_build_object('error', 'Package price must be positive.'); END IF; IF p_package_id IS NOT NULL THEN v_package_id := p_package_id; ELSE v_package_id := gen_random_uuid(); END IF; INSERT INTO public.advertising_packages (id, name, price_ngn, duration_days, placements, banner_sizes, target_audiences, campaign_limits, promotional_offers, created_at, updated_at) VALUES (v_package_id, p_name, p_price_ngn, p_duration_days, p_placements, p_banner_sizes, p_target_audiences, p_campaign_limits, p_promotional_offers, now(), now()) ON CONFLICT (id) DO UPDATE SET name = EXCLUDED.name, price_ngn = EXCLUDED.price_ngn, duration_days = EXCLUDED.duration_days, placements = EXCLUDED.placements, banner_sizes = EXCLUDED.banner_sizes, target_audiences = EXCLUDED.target_audiences, campaign_limits = EXCLUDED.campaign_limits, promotional_offers = EXCLUDED.promotional_offers, updated_at = now(); RETURN jsonb_build_object('status','ok','package_id',v_package_id,'message','Package saved'); EXCEPTION WHEN OTHERS THEN RETURN jsonb_build_object('error', SQLERRM); END; $function$;

CREATE OR REPLACE FUNCTION public.record_ad_click(p_campaign_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ DECLARE v_campaign record; v_clicks int; v_impressions int; BEGIN SELECT * INTO v_campaign FROM public.advertising_campaigns WHERE id = p_campaign_id; IF NOT FOUND THEN RETURN jsonb_build_object('error', 'Campaign not found.'); END IF; IF v_campaign.status <> 'active' THEN RETURN jsonb_build_object('error', 'Campaign is not active.'); END IF; IF v_campaign.end_date IS NOT NULL AND v_campaign.end_date < now() THEN RETURN jsonb_build_object('error', 'Campaign has ended.'); END IF; INSERT INTO public.advertising_clicks (campaign_id, click_count, date, created_at) VALUES (p_campaign_id, 1, current_date, now()) ON CONFLICT (campaign_id, date) DO UPDATE SET click_count = public.advertising_clicks.click_count + 1; UPDATE public.advertising_campaigns SET total_clicks = COALESCE(total_clicks,0) + 1, updated_at = now() WHERE id = p_campaign_id; UPDATE public.advertisers SET total_clicks = COALESCE(total_clicks,0) + 1, updated_at = now() WHERE id = v_campaign.advertiser_id; SELECT COALESCE((SELECT sum(click_count) FROM public.advertising_clicks WHERE campaign_id = p_campaign_id),0), COALESCE((SELECT sum(impression_count) FROM public.advertising_impressions WHERE campaign_id = p_campaign_id),0) INTO v_clicks, v_impressions; RETURN jsonb_build_object('status','ok','campaign_id',p_campaign_id,'clicks',v_clicks,'impressions',v_impressions,'contact_link',v_campaign.contact_link,'banner_url',v_campaign.banner_url,'copy_text',v_campaign.copy_text,'advertiser_id',v_campaign.advertiser_id); EXCEPTION WHEN OTHERS THEN RETURN jsonb_build_object('error', SQLERRM); END; $function$;

CREATE OR REPLACE FUNCTION public.record_ad_impression(p_campaign_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ DECLARE v_campaign record; v_impressions int; v_clicks int; BEGIN SELECT * INTO v_campaign FROM public.advertising_campaigns WHERE id = p_campaign_id; IF NOT FOUND THEN RETURN jsonb_build_object('error', 'Campaign not found.'); END IF; IF v_campaign.status <> 'active' THEN RETURN jsonb_build_object('error', 'Campaign is not active.'); END IF; IF v_campaign.end_date IS NOT NULL AND v_campaign.end_date < now() THEN RETURN jsonb_build_object('error', 'Campaign has ended.'); END IF; INSERT INTO public.advertising_impressions (campaign_id, impression_count, date, created_at) VALUES (p_campaign_id, 1, current_date, now()) ON CONFLICT (campaign_id, date) DO UPDATE SET impression_count = public.advertising_impressions.impression_count + 1; UPDATE public.advertising_campaigns SET total_impressions = COALESCE(total_impressions,0) + 1, updated_at = now() WHERE id = p_campaign_id; UPDATE public.advertisers SET total_impressions = COALESCE(total_impressions,0) + 1, updated_at = now() WHERE id = v_campaign.advertiser_id; SELECT COALESCE((SELECT sum(impression_count) FROM public.advertising_impressions WHERE campaign_id = p_campaign_id),0), COALESCE((SELECT sum(click_count) FROM public.advertising_clicks WHERE campaign_id = p_campaign_id),0) INTO v_impressions, v_clicks; RETURN jsonb_build_object('status','ok','campaign_id',p_campaign_id,'impressions',v_impressions,'clicks',v_clicks); EXCEPTION WHEN OTHERS THEN RETURN jsonb_build_object('error', SQLERRM); END; $function$;

CREATE OR REPLACE FUNCTION public.submit_advertiser_verification(p_verification_type text, p_details text DEFAULT ''::text, p_document_url text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ DECLARE v_profile_id uuid; v_advertiser_id uuid; v_verification_id uuid; BEGIN SELECT id INTO v_profile_id FROM public.profiles WHERE user_id = auth.uid() LIMIT 1; IF v_profile_id IS NULL THEN RETURN jsonb_build_object('error', 'Profile not found for this account.'); END IF; SELECT id INTO v_advertiser_id FROM public.advertisers WHERE profile_id = v_profile_id LIMIT 1; IF NOT FOUND THEN RETURN jsonb_build_object('error', 'Set up your advertiser profile first.'); END IF; IF p_verification_type IS NULL OR trim(p_verification_type) = '' THEN RETURN jsonb_build_object('error', 'Verification type is required.'); END IF; INSERT INTO public.advertiser_verifications (advertiser_id, status, notes, created_at, updated_at) VALUES (v_advertiser_id, 'pending', p_details, now(), now()) RETURNING id INTO v_verification_id; UPDATE public.advertisers SET verification_status = 'pending', updated_at = now() WHERE id = v_advertiser_id; RETURN jsonb_build_object('status','ok','verification_id',v_verification_id,'message','Verification request submitted'); EXCEPTION WHEN OTHERS THEN RETURN jsonb_build_object('error', SQLERRM); END; $function$;

CREATE OR REPLACE FUNCTION public.submit_advertising_enquiry(p_campaign_id uuid, p_message text DEFAULT ''::text, p_contact_mode text DEFAULT 'enquiry'::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ DECLARE v_profile_id uuid; v_campaign record; v_enquiry_id uuid; BEGIN SELECT id INTO v_profile_id FROM public.profiles WHERE user_id = auth.uid() LIMIT 1; IF v_profile_id IS NULL THEN RETURN jsonb_build_object('error', 'Profile not found for this account.'); END IF; SELECT * INTO v_campaign FROM public.advertising_campaigns WHERE id = p_campaign_id; IF NOT FOUND THEN RETURN jsonb_build_object('error', 'Campaign not found.'); END IF; IF v_campaign.status <> 'active' THEN RETURN jsonb_build_object('error', 'This campaign is not active.'); END IF; IF p_contact_mode NOT IN ('enquiry','purchase') THEN RETURN jsonb_build_object('error', 'Invalid contact mode.'); END IF; INSERT INTO public.advertising_enquiries (campaign_id, advertiser_id, student_profile_id, message, contact_mode, status, created_at, updated_at) VALUES (p_campaign_id, v_campaign.advertiser_id, v_profile_id, p_message, p_contact_mode, 'new', now(), now()) RETURNING id INTO v_enquiry_id; UPDATE public.advertisers SET enquiry_count = COALESCE(enquiry_count,0) + 1, updated_at = now() WHERE id = v_campaign.advertiser_id; RETURN jsonb_build_object('status','ok','enquiry_id',v_enquiry_id,'message','Enquiry sent to advertiser'); EXCEPTION WHEN OTHERS THEN RETURN jsonb_build_object('error', SQLERRM); END; $function$;

-- ============================================================================
-- SECTION 15: CPD / WEBINAR FUNCTIONS
-- ============================================================================

CREATE OR REPLACE FUNCTION public.manage_cpd_webinar(p_webinar_id uuid DEFAULT NULL::uuid, p_title text DEFAULT NULL::text, p_description text DEFAULT NULL::text, p_webinar_type text DEFAULT NULL::text, p_start_time timestamp with time zone DEFAULT NULL::timestamp with time zone, p_end_time timestamp with time zone DEFAULT NULL::timestamp with time zone, p_meeting_link text DEFAULT NULL::text, p_capacity integer DEFAULT NULL::integer, p_cpd_hours numeric DEFAULT NULL::numeric, p_status text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ DECLARE v_id uuid; BEGIN IF NOT is_admin_user() THEN RETURN jsonb_build_object('error', 'Admins only'); END IF; IF p_webinar_id IS NOT NULL THEN UPDATE public.cpd_webinars SET title = COALESCE(p_title, title), description = COALESCE(p_description, description), webinar_type = COALESCE(p_webinar_type, webinar_type), start_time = COALESCE(p_start_time, start_time), end_time = COALESCE(p_end_time, end_time), meeting_link = COALESCE(p_meeting_link, meeting_link), capacity = COALESCE(p_capacity, capacity), cpd_hours = COALESCE(p_cpd_hours, cpd_hours), status = COALESCE(p_status, status) WHERE id = p_webinar_id; v_id := p_webinar_id; ELSE INSERT INTO public.cpd_webinars (title, description, webinar_type, start_time, end_time, meeting_link, capacity, cpd_hours, status) VALUES (p_title, p_description, COALESCE(p_webinar_type, 'CPE'), p_start_time, p_end_time, p_meeting_link, COALESCE(p_capacity, 50), COALESCE(p_cpd_hours, 1.0), COALESCE(p_status, 'draft')) RETURNING id INTO v_id; END IF; RETURN jsonb_build_object('status', 'ok', 'webinar_id', v_id, 'message', 'Webinar saved'); EXCEPTION WHEN OTHERS THEN RETURN jsonb_build_object('error', SQLERRM); END; $function$;

CREATE OR REPLACE FUNCTION public.register_cpd_webinar(p_webinar_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ DECLARE v_profile uuid; v_count int; BEGIN SELECT id INTO v_profile FROM public.profiles WHERE user_id = auth.uid() LIMIT 1; IF v_profile IS NULL THEN RETURN jsonb_build_object('error', 'No profile found for this account'); END IF; IF NOT EXISTS (SELECT 1 FROM public.cpd_webinars WHERE id = p_webinar_id AND status = 'published') THEN RETURN jsonb_build_object('error', 'Webinar not found or not open for registration'); END IF; IF EXISTS (SELECT 1 FROM public.cpd_webinar_registrations WHERE webinar_id = p_webinar_id AND profile_id = v_profile) THEN RETURN jsonb_build_object('error', 'You are already registered for this webinar'); END IF; SELECT count(*) INTO v_count FROM public.cpd_webinar_registrations WHERE webinar_id = p_webinar_id; IF v_count >= (SELECT capacity FROM public.cpd_webinars WHERE id = p_webinar_id) THEN RETURN jsonb_build_object('error', 'Webinar is full'); END IF; INSERT INTO public.cpd_webinar_registrations (webinar_id, profile_id) VALUES (p_webinar_id, v_profile); RETURN jsonb_build_object('status', 'ok', 'message', 'Registered for webinar'); EXCEPTION WHEN OTHERS THEN RETURN jsonb_build_object('error', SQLERRM); END; $function$;

CREATE OR REPLACE FUNCTION public.mark_cpd_attendance(p_webinar_id uuid, p_profile_id uuid, p_attended boolean)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ DECLARE v_hours numeric; BEGIN IF NOT is_admin_user() THEN RETURN jsonb_build_object('error', 'Admins only'); END IF; SELECT cpd_hours INTO v_hours FROM public.cpd_webinars WHERE id = p_webinar_id; IF v_hours IS NULL THEN RETURN jsonb_build_object('error', 'Webinar not found'); END IF; IF NOT EXISTS (SELECT 1 FROM public.cpd_webinar_registrations WHERE webinar_id = p_webinar_id AND profile_id = p_profile_id) THEN RETURN jsonb_build_object('error', 'No registration found for this attendee'); END IF; UPDATE public.cpd_webinar_registrations SET status = CASE WHEN p_attended THEN 'attended' ELSE 'registered' END, attended_at = CASE WHEN p_attended THEN COALESCE(attended_at, now()) ELSE NULL END, updated_at = now() WHERE webinar_id = p_webinar_id AND profile_id = p_profile_id; IF p_attended AND NOT EXISTS (SELECT 1 FROM public.cpd_webinar_registrations WHERE webinar_id = p_webinar_id AND profile_id = p_profile_id AND certificate_number IS NOT NULL) THEN UPDATE public.cpd_webinar_registrations SET status = 'certified', certificate_number = 'CPD-' || extract(year from now())::int || '-' || split_part(p_webinar_id::text, '-', 1), certificate_url = NULL, cpd_hours_awarded = v_hours, updated_at = now() WHERE webinar_id = p_webinar_id AND profile_id = p_profile_id; END IF; RETURN jsonb_build_object('status', 'ok', 'message', 'Attendance recorded'); EXCEPTION WHEN OTHERS THEN RETURN jsonb_build_object('error', SQLERRM); END; $function$;

-- ============================================================================
-- SECTION 16: EVENT FUNCTIONS
-- ============================================================================

CREATE OR REPLACE FUNCTION public.register_for_event(p_event_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
  v_profile_id uuid;
  v_reg uuid;
  v_event record;
BEGIN
  SELECT id INTO v_profile_id FROM public.profiles WHERE user_id = auth.uid() LIMIT 1;
  IF v_profile_id IS NULL THEN
    RETURN jsonb_build_object('error', 'Profile not found for this account.');
  END IF;
  SELECT * INTO v_event FROM public.professional_events WHERE id = p_event_id;
  IF v_event IS NULL THEN
    RETURN jsonb_build_object('error', 'Event not found.');
  END IF;
  IF v_event.status <> 'open' THEN
    RETURN jsonb_build_object('error', 'This event is not open for registration.');
  END IF;
  IF EXISTS (SELECT 1 FROM public.event_registrations WHERE event_id = p_event_id AND profile_id = v_profile_id) THEN
    RETURN jsonb_build_object('status', 'ok', 'registered', false, 'message', 'You are already registered for this event.');
  END IF;
  INSERT INTO public.event_registrations (event_id, profile_id, status)
  VALUES (p_event_id, v_profile_id, 'registered')
  RETURNING id INTO v_reg;
  RETURN jsonb_build_object('status', 'ok', 'registered', true, 'event_id', p_event_id, 'registration_id', v_reg);
END;
$function$;

-- ============================================================================
-- SECTION 17: FETCH / READ FUNCTIONS
-- ============================================================================

CREATE OR REPLACE FUNCTION public.fetch_active_ad_campaigns_public()
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
BEGIN
  RETURN COALESCE(
    (
      SELECT jsonb_agg(
        jsonb_build_object(
          'id', c.id,
          'campaign_name', c.campaign_name,
          'advertiser_id', c.advertiser_id,
          'centre_name', a.centre_name,
          'category', c.category,
          'softcopy_url', c.softcopy_url,
          'copy_text', c.copy_text,
          'contact_link', c.contact_link,
          'banner_url', c.banner_url,
          'target_audiences', COALESCE(c.target_audiences, ARRAY[]::text[]),
          'programmes_offered', COALESCE(a.programmes_offered, ARRAY[]::text[]),
          'isbn_or_publisher', a.isbn_or_publisher,
          'business_description', a.business_description,
          'areas_of_specialisation', COALESCE(a.areas_of_specialisation, ARRAY[]::text[]),
          'start_date', c.start_date,
          'end_date', c.end_date,
          'created_at', c.created_at
        )
        ORDER BY c.created_at DESC
      )
      FROM public.advertising_campaigns c
      JOIN public.advertisers a ON a.id = c.advertiser_id
      WHERE c.status = 'active'
        AND a.verification_status = 'verified'
        AND (c.end_date IS NULL OR c.end_date >= now())
    ),
    '[]'::jsonb
  );
END;
$function$;

CREATE OR REPLACE FUNCTION public.fetch_advertiser_directory(p_category text DEFAULT NULL::text, p_limit integer DEFAULT 50, p_offset integer DEFAULT 0)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ DECLARE v_rows jsonb; BEGIN SELECT jsonb_agg(jsonb_build_object('id', a.id, 'centre_name', a.centre_name, 'category', a.category, 'address', a.address, 'website', a.website, 'credentials', a.credentials, 'isbn_or_publisher', a.isbn_or_publisher, 'areas_of_specialisation', a.areas_of_specialisation, 'programmes_offered', a.programmes_offered, 'business_description', a.business_description, 'verification_status', a.verification_status, 'total_impressions', a.total_impressions, 'total_clicks', a.total_clicks, 'enquiry_count', a.enquiry_count, 'display_name', p.display_name, 'profile_photo_url', p.profile_photo_url) ORDER BY a.total_impressions DESC, a.created_at DESC) INTO v_rows FROM (SELECT a.*, pr.display_name, pr.profile_photo_url FROM public.advertisers a JOIN public.profiles pr ON pr.id = a.profile_id WHERE a.verification_status = 'verified' AND (p_category IS NULL OR a.category = p_category) ORDER BY a.total_impressions DESC, a.created_at DESC LIMIT p_limit OFFSET p_offset) a JOIN public.profiles p ON p.id = a.profile_id; RETURN v_rows; EXCEPTION WHEN OTHERS THEN RETURN jsonb_build_object('error', SQLERRM); END; $function$;

CREATE OR REPLACE FUNCTION public.fetch_advertising_analytics(p_advertiser_id uuid DEFAULT NULL::uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ DECLARE v_profile_id uuid; v_rows jsonb; v_total_impressions int; v_total_clicks int; v_total_enquiries int; BEGIN IF p_advertiser_id IS NOT NULL THEN SELECT id INTO v_profile_id FROM public.profiles WHERE user_id = auth.uid() LIMIT 1; IF v_profile_id IS NULL THEN RETURN jsonb_build_object('error', 'Profile not found for this account.'); END IF; IF p_advertiser_id IS DISTINCT FROM (SELECT id FROM public.advertisers WHERE profile_id = v_profile_id LIMIT 1) AND NOT is_admin_user() THEN RETURN jsonb_build_object('error', 'Access denied.'); END IF; END IF; SELECT jsonb_agg(jsonb_build_object('id', c.id, 'campaign_name', c.campaign_name, 'category', c.category, 'status', c.status, 'weeks', c.weeks, 'placement_count', c.placement_count, 'total_amount_ngn', c.total_amount_ngn, 'impressions', COALESCE(im.impressions,0), 'clicks', COALESCE(cl.clicks,0), 'ctr', CASE WHEN COALESCE(im.impressions,0) > 0 THEN round((COALESCE(cl.clicks,0)::numeric / im.impressions) * 100, 2) ELSE 0 END, 'enquiries', (SELECT count(*) FROM public.advertising_enquiries e WHERE e.campaign_id = c.id), 'start_date', c.start_date, 'end_date', c.end_date) ORDER BY c.created_at DESC) INTO v_rows FROM public.advertising_campaigns c LEFT JOIN (SELECT campaign_id, sum(impression_count) AS impressions FROM public.advertising_impressions GROUP BY campaign_id) im ON im.campaign_id = c.id LEFT JOIN (SELECT campaign_id, sum(click_count) AS clicks FROM public.advertising_clicks GROUP BY campaign_id) cl ON cl.campaign_id = c.id WHERE (p_advertiser_id IS NULL OR c.advertiser_id = p_advertiser_id); SELECT COALESCE((SELECT sum(impression_count) FROM public.advertising_impressions i WHERE (p_advertiser_id IS NULL OR i.campaign_id IN (SELECT id FROM public.advertising_campaigns WHERE advertiser_id = p_advertiser_id))),0), COALESCE((SELECT sum(click_count) FROM public.advertising_clicks c WHERE (p_advertiser_id IS NULL OR c.campaign_id IN (SELECT id FROM public.advertising_campaigns WHERE advertiser_id = p_advertiser_id))),0), (SELECT count(*) FROM public.advertising_enquiries e WHERE e.advertiser_id = COALESCE(p_advertiser_id, (SELECT id FROM public.advertisers WHERE profile_id = v_profile_id LIMIT 1))) INTO v_total_impressions, v_total_clicks, v_total_enquiries; RETURN jsonb_build_object('campaigns', coalesce(v_rows,'[]'::jsonb), 'totals', jsonb_build_object('impressions', v_total_impressions, 'clicks', v_total_clicks, 'ctr', CASE WHEN v_total_impressions > 0 THEN round((v_total_clicks::numeric / v_total_impressions) * 100, 2) ELSE 0 END, 'enquiries', v_total_enquiries)); EXCEPTION WHEN OTHERS THEN RETURN jsonb_build_object('error', SQLERRM); END; $function$;

CREATE OR REPLACE FUNCTION public.fetch_advertising_campaigns(p_status text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ BEGIN IF NOT is_admin_user() THEN RETURN jsonb_build_object('error', 'Admins only'); END IF; RETURN (SELECT jsonb_agg(jsonb_build_object('id', c.id, 'campaign_name', c.campaign_name, 'advertiser_id', c.advertiser_id, 'centre_name', a.centre_name, 'category', c.category, 'weeks', c.weeks, 'placement_count', c.placement_count, 'total_amount_ngn', c.total_amount_ngn, 'status', c.status, 'paystack_reference', c.paystack_reference, 'payment_verified_at', c.payment_verified_at, 'start_date', c.start_date, 'end_date', c.end_date, 'created_at', c.created_at) ORDER BY c.created_at DESC) FROM public.advertising_campaigns c JOIN public.advertisers a ON a.id = c.advertiser_id WHERE (p_status IS NULL OR c.status = p_status)); EXCEPTION WHEN OTHERS THEN RETURN jsonb_build_object('error', SQLERRM); END; $function$;

CREATE OR REPLACE FUNCTION public.fetch_advertising_enquiries(p_campaign_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ DECLARE v_profile_id uuid; v_advertiser_id uuid; BEGIN SELECT id INTO v_profile_id FROM public.profiles WHERE user_id = auth.uid() LIMIT 1; IF v_profile_id IS NULL THEN RETURN jsonb_build_object('error', 'Profile not found for this account.'); END IF; SELECT advertiser_id INTO v_advertiser_id FROM public.advertising_campaigns WHERE id = p_campaign_id; IF NOT FOUND THEN RETURN jsonb_build_object('error', 'Campaign not found.'); END IF; IF v_advertiser_id IS DISTINCT FROM (SELECT id FROM public.advertisers WHERE profile_id = v_profile_id LIMIT 1) AND NOT is_admin_user() THEN RETURN jsonb_build_object('error', 'Access denied.'); END IF; RETURN (SELECT jsonb_agg(jsonb_build_object('id', e.id, 'campaign_id', e.campaign_id, 'student_profile_id', e.student_profile_id, 'display_name', p.display_name, 'message', e.message, 'contact_mode', e.contact_mode, 'status', e.status, 'created_at', e.created_at) ORDER BY e.created_at DESC) FROM public.advertising_enquiries e LEFT JOIN public.profiles p ON p.id = e.student_profile_id WHERE e.campaign_id = p_campaign_id); EXCEPTION WHEN OTHERS THEN RETURN jsonb_build_object('error', SQLERRM); END; $function$;

CREATE OR REPLACE FUNCTION public.fetch_advertising_packages()
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ BEGIN RETURN (SELECT jsonb_agg(jsonb_build_object('id', p.id, 'name', p.name, 'price_ngn', p.price_ngn, 'duration_days', p.duration_days, 'placements', p.placements, 'banner_sizes', p.banner_sizes, 'target_audiences', p.target_audiences, 'campaign_limits', p.campaign_limits, 'promotional_offers', p.promotional_offers) ORDER BY p.price_ngn ASC) FROM public.advertising_packages p); EXCEPTION WHEN OTHERS THEN RETURN jsonb_build_object('error', SQLERRM); END; $function$;

CREATE OR REPLACE FUNCTION public.fetch_advertising_placements()
 RETURNS jsonb
 LANGUAGE sql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ SELECT jsonb_build_array( jsonb_build_object('id','home-banner','label','Homepage Promotional Banner','location','Home page top banner'), jsonb_build_object('id','store-spotlight','label','Study Materials & Bookstore Spotlight','location','Store spotlight'), jsonb_build_object('id','ican-sponsored','label','Sponsored ICAN Programme Placement','location','ICAN programme pages'), jsonb_build_object('id','atswa-sponsored','label','Sponsored ATSWA Programme Placement','location','ATSWA programme pages'), jsonb_build_object('id','student-dash','label','Student Dashboard Placement','location','Student dashboard'), jsonb_build_object('id','connect-post','label','Sponsored VALENCE CONNECT Post','location','Community feed'), jsonb_build_object('id','featured-dir','label','Featured Directory Card','location','Verified Partner Directory'), jsonb_build_object('id','learn-slot','label','Learning & Syllabus Section Placement','location','Learning / syllabus pages'), jsonb_build_object('id','book-launch','label','New Textbook Launch / Physical Workshop Card','location','Textbook & workshop cards') ); $function$;

CREATE OR REPLACE FUNCTION public.fetch_advertiser_verification_queue(p_status text DEFAULT 'pending'::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ BEGIN IF NOT is_admin_user() THEN RETURN jsonb_build_object('error', 'Admins only'); END IF; RETURN (SELECT jsonb_agg(jsonb_build_object('id', v.id, 'advertiser_id', v.advertiser_id, 'centre_name', a.centre_name, 'category', a.category, 'status', v.status, 'notes', v.notes, 'verified_at', v.verified_at, 'verified_by', v.verified_by, 'created_at', v.created_at, 'isbn_or_publisher', a.isbn_or_publisher, 'address', a.address) ORDER BY v.created_at DESC) FROM public.advertiser_verifications v JOIN public.advertisers a ON a.id = v.advertiser_id WHERE v.status = p_status); EXCEPTION WHEN OTHERS THEN RETURN jsonb_build_object('error', SQLERRM); END; $function$;

CREATE OR REPLACE FUNCTION public.fetch_all_opportunities(p_limit integer DEFAULT 100, p_offset integer DEFAULT 0)
 RETURNS jsonb
 LANGUAGE sql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
  SELECT jsonb_agg(s.data ORDER BY s.sort_key DESC NULLS LAST)
  FROM (
    SELECT jsonb_build_object(
      'id', o.id, 'title', o.title, 'organisation', o.organisation, 'category', o.category,
      'description', o.description, 'eligibility', o.eligibility, 'deadline', o.deadline,
      'application_link', o.application_link, 'supporting_documents', o.supporting_documents,
      'flyer_url', o.flyer_url, 'amount_ngn', o.amount_ngn, 'location', o.location,
      'status', o.status, 'published_at', o.published_at, 'created_at', o.created_at
    ) AS data, o.created_at AS sort_key
    FROM public.opportunities o
    ORDER BY o.created_at DESC
    LIMIT p_limit OFFSET p_offset
  ) s;
$function$;

CREATE OR REPLACE FUNCTION public.fetch_all_platform_settings()
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ BEGIN IF NOT is_admin_user() THEN RETURN jsonb_build_object('error', 'Admins only'); END IF; RETURN (SELECT jsonb_agg(jsonb_build_object('id', s.id, 'setting_key', s.setting_key, 'setting_value', s.setting_value, 'description', s.description, 'created_at', s.created_at, 'updated_at', s.updated_at)) FROM public.platform_settings s); EXCEPTION WHEN OTHERS THEN RETURN jsonb_build_object('error', SQLERRM); END; $function$;

-- ============================================================================
-- SECTION 18: UTILITY FUNCTIONS
-- ============================================================================

CREATE OR REPLACE FUNCTION public.generate_ticket_ref(p_prefix text DEFAULT 'TKT'::text)
 RETURNS text
 LANGUAGE plpgsql
 SET search_path TO 'public'
AS $function$
BEGIN
  RETURN 'VAL-' || upper(regexp_replace(p_prefix, '[^A-Za-z0-9]', '', 'g')) || '-' ||
         upper(substr(md5(random()::text || clock_timestamp()::text || p_prefix), 1, 8));
END;
$function$;

CREATE OR REPLACE FUNCTION public.get_turn_credentials()
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
  v_url text;
  v_user text;
  v_cred text;
BEGIN
  SELECT value INTO v_url FROM public.app_secrets WHERE name = 'turn_server_url';
  SELECT value INTO v_user FROM public.app_secrets WHERE name = 'turn_username';
  SELECT value INTO v_cred FROM public.app_secrets WHERE name = 'turn_credential';
  IF v_url IS NULL THEN
    RETURN jsonb_build_object('turn_server_url', NULL, 'turn_username', NULL, 'turn_credential', NULL, 'configured', false);
  END IF;
  RETURN jsonb_build_object('turn_server_url', v_url, 'turn_username', v_user, 'turn_credential', v_cred, 'configured', true);
END;
$function$;

CREATE OR REPLACE FUNCTION public.withdraw_registration(p_registration_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
BEGIN
  UPDATE public.competition_registrations SET status = 'withdrawn' WHERE id = p_registration_id;
  RETURN jsonb_build_object('status', 'ok', 'message', 'Registration withdrawn');
EXCEPTION WHEN OTHERS THEN
  RETURN jsonb_build_object('error', SQLERRM);
END;
$function$;

CREATE OR REPLACE FUNCTION public.request_mentorship(p_mentor_profile_id uuid, p_message text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
  v_profile_id uuid;
  v_mentor uuid;
  v_req uuid;
BEGIN
  SELECT id INTO v_profile_id FROM public.profiles WHERE user_id = auth.uid() LIMIT 1;
  IF v_profile_id IS NULL THEN
    RETURN jsonb_build_object('error', 'Profile not found for this account.');
  END IF;
  SELECT id INTO v_mentor FROM public.mentorship_profiles WHERE profile_id = p_mentor_profile_id AND status = 'active';
  IF v_mentor IS NULL THEN
    RETURN jsonb_build_object('error', 'Mentor not found or not active.');
  END IF;
  IF EXISTS (SELECT 1 FROM public.mentorship_requests WHERE mentor_profile_id = v_mentor AND mentee_profile_id = v_profile_id) THEN
    RETURN jsonb_build_object('error', 'You have already requested this mentor.');
  END IF;
  INSERT INTO public.mentorship_requests (mentor_profile_id, mentee_profile_id, message, status)
  VALUES (v_mentor, v_profile_id, p_message, 'pending')
  RETURNING id INTO v_req;
  RETURN jsonb_build_object('status', 'ok', 'request_id', v_req, 'message', 'Mentorship request submitted');
EXCEPTION WHEN OTHERS THEN
  RETURN jsonb_build_object('error', SQLERRM);
END;
$function$;

CREATE OR REPLACE FUNCTION public.review_professional_credential(p_credential_id uuid, p_approved boolean)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ BEGIN IF NOT is_admin_user() THEN RETURN jsonb_build_object('error', 'Admins only'); END IF; UPDATE public.professional_credentials SET verification_status = CASE WHEN p_approved THEN 'verified' ELSE 'rejected' END, verified_by = auth.uid(), verified_at = now(), updated_at = now() WHERE id = p_credential_id; RETURN jsonb_build_object('status', 'ok', 'credential_id', p_credential_id, 'decision', CASE WHEN p_approved THEN 'verified' ELSE 'rejected' END); EXCEPTION WHEN OTHERS THEN RETURN jsonb_build_object('error', SQLERRM); END; $function$;

CREATE OR REPLACE FUNCTION public.review_professional_verification(p_verification_id uuid, p_approved boolean, p_notes text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ BEGIN IF NOT is_admin_user() THEN RETURN jsonb_build_object('error', 'Admins only'); END IF; UPDATE public.professional_verifications SET status = CASE WHEN p_approved THEN 'approved' ELSE 'rejected' END, reviewed_by = (SELECT id FROM public.profiles WHERE user_id = auth.uid() LIMIT 1), updated_at = now() WHERE id = p_verification_id; IF p_approved THEN UPDATE public.professional_profiles SET verification_status = 'verified', updated_at = now() WHERE profile_id = (SELECT profile_id FROM public.professional_verifications WHERE id = p_verification_id); ELSE UPDATE public.professional_profiles SET verification_status = 'rejected', updated_at = now() WHERE profile_id = (SELECT profile_id FROM public.professional_verifications WHERE id = p_verification_id); END IF; RETURN jsonb_build_object('status', 'ok', 'verification_id', p_verification_id, 'decision', CASE WHEN p_approved THEN 'approved' ELSE 'rejected' END); EXCEPTION WHEN OTHERS THEN RETURN jsonb_build_object('error', SQLERRM); END; $function$;

CREATE OR REPLACE FUNCTION public.review_appeal(p_appeal_id uuid, p_decision text, p_decision_notes text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
BEGIN
  IF NOT is_admin_user() THEN
    RETURN jsonb_build_object('error', 'Admins only');
  END IF;
  IF p_decision NOT IN ('approved', 'rejected') THEN
    RETURN jsonb_build_object('error', 'Decision must be approved or rejected');
  END IF;
  UPDATE public.competition_appeals
  SET status = p_decision, reviewed_by = auth.uid(),
      reviewed_at = now(), decision_notes = p_decision_notes
  WHERE id = p_appeal_id;
  IF p_decision = 'approved' THEN
    UPDATE public.competition_results SET status = 'approved', approved_at = COALESCE(approved_at, now()) WHERE id = (SELECT result_id FROM public.competition_appeals WHERE id = p_appeal_id);
  END IF;
  RETURN jsonb_build_object('status', 'ok', 'appeal_id', p_appeal_id, 'decision', p_decision, 'message', 'Appeal reviewed');
EXCEPTION WHEN OTHERS THEN
  RETURN jsonb_build_object('error', SQLERRM);
END;
$function$;

-- ============================================================================
-- END OF FUNCTIONS SNAPSHOT
-- 227 total public functions on live DB (177 app + 50 extension/system).
-- Bodies captured via pg_get_functiondef in alphabetical sub-batches.
-- ============================================================================

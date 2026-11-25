-- =====================================================================
-- VALENCE Phase 18 — Per-section admin accounts
--   * profiles.must_change_password + role default 'member'
--   * public.admin_section_assignments (unique on user_id + section_key)
--   * public.is_super_admin() / public.has_admin_section(p_section)
--   * RLS on admin_section_assignments (super admins manage all;
--     section admins read their own assigned sections)
--   * Section-aware RLS write checks using has_admin_section() on the
--     section tables, additive so existing super_admin/admin access is
--     preserved (permissive policies union together).
-- =====================================================================

-- 1. profiles: must_change_password flag + role default
ALTER TABLE public.profiles
  ADD COLUMN IF NOT EXISTS must_change_password boolean NOT NULL DEFAULT false;

-- Backfill NULL roles before enforcing NOT NULL (55 rows currently NULL)
UPDATE public.profiles SET role = 'member' WHERE role IS NULL;
ALTER TABLE public.profiles ALTER COLUMN role SET DEFAULT 'member';
ALTER TABLE public.profiles ALTER COLUMN role SET NOT NULL;

-- 2. admin_section_assignments
CREATE TABLE IF NOT EXISTS public.admin_section_assignments (
  id            uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id       uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  profile_id    uuid REFERENCES public.profiles(id) ON DELETE CASCADE,
  email         text NOT NULL,
  section_key   text NOT NULL,
  active        boolean NOT NULL DEFAULT true,
  assigned_by   uuid REFERENCES auth.users(id) ON DELETE SET NULL,
  created_at    timestamptz NOT NULL DEFAULT now(),
  updated_at    timestamptz NOT NULL DEFAULT now(),
  UNIQUE (user_id, section_key)
);

ALTER TABLE public.admin_section_assignments ENABLE ROW LEVEL SECURITY;

CREATE INDEX IF NOT EXISTS idx_admin_section_user
  ON public.admin_section_assignments(user_id);
CREATE INDEX IF NOT EXISTS idx_admin_section_key
  ON public.admin_section_assignments(section_key);

-- updated_at trigger
DROP TRIGGER IF EXISTS trg_admin_section_updated_at ON public.admin_section_assignments;
CREATE TRIGGER trg_admin_section_updated_at
  BEFORE UPDATE ON public.admin_section_assignments
  FOR EACH ROW EXECUTE FUNCTION public.update_updated_at();

-- 3. Helper functions
-- is_super_admin: profiles.role = 'super_admin' OR profiles.account_type = 'admin'
CREATE OR REPLACE FUNCTION public.is_super_admin()
RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path TO 'public'
AS $function$
  SELECT EXISTS (
    SELECT 1 FROM public.profiles p
    WHERE p.user_id = auth.uid()
      AND (p.role = 'super_admin' OR p.account_type = 'admin')
  )
$function$;

-- has_admin_section: super admin, or an active assignment for the section
CREATE OR REPLACE FUNCTION public.has_admin_section(p_section text)
RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER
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

-- 4. RLS on admin_section_assignments
--    super admins manage all rows; section admins read their own assigned rows
DROP POLICY IF EXISTS admin_section_select_own ON public.admin_section_assignments;
CREATE POLICY admin_section_select_own ON public.admin_section_assignments
  FOR SELECT TO public, authenticated
  USING (public.is_super_admin() OR (auth.uid() = user_id));

DROP POLICY IF EXISTS admin_section_insert_admin ON public.admin_section_assignments;
CREATE POLICY admin_section_insert_admin ON public.admin_section_assignments
  FOR INSERT WITH CHECK (public.is_super_admin());

DROP POLICY IF EXISTS admin_section_update_admin ON public.admin_section_assignments;
CREATE POLICY admin_section_update_admin ON public.admin_section_assignments
  FOR UPDATE USING (public.is_super_admin())
  WITH CHECK (public.is_super_admin());

DROP POLICY IF EXISTS admin_section_delete_admin ON public.admin_section_assignments;
CREATE POLICY admin_section_delete_admin ON public.admin_section_assignments
  FOR DELETE USING (public.is_super_admin());

-- 5. Section-aware RLS write checks (additive — preserves super_admin access)
--    cms: platform_settings + faqs
DROP POLICY IF EXISTS platform_settings_section_admin ON public.platform_settings;
CREATE POLICY platform_settings_section_admin ON public.platform_settings
  FOR INSERT WITH CHECK (public.has_admin_section('cms'));
DROP POLICY IF EXISTS platform_settings_section_update ON public.platform_settings;
CREATE POLICY platform_settings_section_update ON public.platform_settings
  FOR UPDATE USING (public.has_admin_section('cms'))
  WITH CHECK (public.has_admin_section('cms'));

DROP POLICY IF EXISTS faqs_section_admin ON public.faqs;
CREATE POLICY faqs_section_admin ON public.faqs
  FOR INSERT WITH CHECK (public.has_admin_section('cms'));
DROP POLICY IF EXISTS faqs_section_update ON public.faqs;
CREATE POLICY faqs_section_update ON public.faqs
  FOR UPDATE USING (public.has_admin_section('cms'))
  WITH CHECK (public.has_admin_section('cms'));
DROP POLICY IF EXISTS faqs_section_delete ON public.faqs;
CREATE POLICY faqs_section_delete ON public.faqs
  FOR DELETE USING (public.has_admin_section('cms'));

--    queue: notifications (mark read)
DROP POLICY IF EXISTS notifications_section_update ON public.notifications;
CREATE POLICY notifications_section_update ON public.notifications
  FOR UPDATE USING (public.has_admin_section('queue'))
  WITH CHECK (public.has_admin_section('queue'));

--    exams: examination_sessions
DROP POLICY IF EXISTS exam_sessions_section_update ON public.examination_sessions;
CREATE POLICY exam_sessions_section_update ON public.examination_sessions
  FOR UPDATE USING (public.has_admin_section('exams'))
  WITH CHECK (public.has_admin_section('exams'));

--    competitions_podium: competitions
DROP POLICY IF EXISTS competitions_section_admin ON public.competitions;
CREATE POLICY competitions_section_admin ON public.competitions
  FOR INSERT WITH CHECK (public.has_admin_section('competitions_podium'));
DROP POLICY IF EXISTS competitions_section_update ON public.competitions;
CREATE POLICY competitions_section_update ON public.competitions
  FOR UPDATE USING (public.has_admin_section('competitions_podium'))
  WITH CHECK (public.has_admin_section('competitions_podium'));

--    moderation: content_reports
DROP POLICY IF EXISTS content_reports_section_update ON public.content_reports;
CREATE POLICY content_reports_section_update ON public.content_reports
  FOR UPDATE USING (public.has_admin_section('moderation'))
  WITH CHECK (public.has_admin_section('moderation'));

--    comms_opportunities: opportunities + announcement_posts
DROP POLICY IF EXISTS opportunities_section_admin ON public.opportunities;
CREATE POLICY opportunities_section_admin ON public.opportunities
  FOR INSERT WITH CHECK (public.has_admin_section('comms_opportunities'));
DROP POLICY IF EXISTS opportunities_section_update ON public.opportunities;
CREATE POLICY opportunities_section_update ON public.opportunities
  FOR UPDATE USING (public.has_admin_section('comms_opportunities'))
  WITH CHECK (public.has_admin_section('comms_opportunities'));
DROP POLICY IF EXISTS opportunities_section_delete ON public.opportunities;
CREATE POLICY opportunities_section_delete ON public.opportunities
  FOR DELETE USING (public.has_admin_section('comms_opportunities'));

DROP POLICY IF EXISTS ann_posts_section_update ON public.announcement_posts;
CREATE POLICY ann_posts_section_update ON public.announcement_posts
  FOR UPDATE USING (public.has_admin_section('comms_opportunities'))
  WITH CHECK (public.has_admin_section('comms_opportunities'));

-- Phase 3I-B — Admin MFA scope extension (CORRECTED to actual function signatures)
--
-- BACKGROUND (from 3I-A): migration 22 gated `public.is_admin_user()` on
-- `auth.jwt()->>'aal' = '2'` (MFA-enrolled) for super_admins. However the OTHER
-- privilege-checking functions used by the app's admin-access gating did NOT
-- check AAL=2, so privileged accounts that are NOT super_admin (section admins,
-- role admins, finance admins, tutor-verification admins, competition admins,
-- content admins, advertising admins) were effectively NOT MFA-enforced. This is
-- the Task 5/6 scope gap.
--
-- FIX: add a mandatory AAL=2 (MFA-enrolment) check to EVERY privileged-role
-- decision function. AAL=2 means the Supabase access token was issued after the
-- user enrolled a second factor (TOTP). AAL=1 (or absent) means NOT
-- MFA-enrolled. Adding `auth.jwt()->>'aal' = '2'` tightens each function: a
-- privileged caller without MFA now returns false/denied instead of the
-- privilege result. This never grants access, only withholds it — no weakening.
--
-- These are SECURITY DEFINER SQL functions invoked server-side by the app on
-- privileged-route/tool access. The gate lives in the DB function itself, not
-- frontend code, so it cannot be bypassed by a client. Consistent with the
-- 3I-A `is_admin_user()` approach.
--
-- ROLLBACK: re-create the original function bodies (AAL check removed).
--
-- Operational note: an existing admin who has NOT enrolled TOTP now returns
-- false (aal='1'). This is intended — admins MUST enrol MFA. See the 3I-B
-- ADMIN_MFA_ENFORCEMENT report for the enrollment/recovery procedure.

-- is_super_admin: now requires MFA enrolment.
CREATE OR REPLACE FUNCTION public.is_super_admin()
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO 'public'
AS $$
  SELECT auth.jwt()->>'aal' = '2'
    AND EXISTS (
      SELECT 1 FROM public.profiles p
      WHERE p.user_id = auth.uid()
        AND (p.role = 'super_admin' OR p.account_type = 'admin')
    )
$$;

-- has_admin_section: now requires MFA enrolment (both the super_admin branch and
-- the explicit section-assignment branch).
CREATE OR REPLACE FUNCTION public.has_admin_section(p_section text)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO 'public'
AS $$
  SELECT auth.jwt()->>'aal' = '2'
    AND (
      public.is_super_admin()
      OR EXISTS (
        SELECT 1 FROM public.admin_section_assignments a
        WHERE a.user_id = auth.uid()
          AND a.section_key = p_section
          AND a.active = true
      )
    )
$$;

-- has_admin_role(p_role text) -> jsonb: now requires MFA enrolment.
CREATE OR REPLACE FUNCTION public.has_admin_role(p_role text DEFAULT NULL::text)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $function$
DECLARE v_uid uuid; v_roles text[];
BEGIN
  SELECT auth.uid() INTO v_uid;
  SELECT array_agg(r.role) INTO v_roles FROM public.user_roles r WHERE r.user_id = v_uid;
  IF NOT (auth.jwt()->>'aal' = '2') THEN
    RETURN jsonb_build_object('allowed', false, 'roles', COALESCE(v_roles, ARRAY[]::text[]));
  END IF;
  IF v_roles IS NOT NULL AND 'super_admin' = ANY(v_roles) THEN
    RETURN jsonb_build_object('allowed', true, 'roles', v_roles);
  END IF;
  IF p_role IS NOT NULL AND v_roles IS NOT NULL AND p_role = ANY(v_roles) THEN
    RETURN jsonb_build_object('allowed', true, 'roles', v_roles);
  END IF;
  RETURN jsonb_build_object('allowed', false, 'roles', COALESCE(v_roles, ARRAY[]::text[]));
END;
$function$;

-- has_admin_role(p_roles admin_role_type[], p_uid uuid): now requires MFA
-- enrolment of the CALLING session (the privilege decision is gated on the
-- caller being MFA-enrolled; the target-user lookup is unchanged).
CREATE OR REPLACE FUNCTION public.has_admin_role(p_roles admin_role_type[], p_uid uuid DEFAULT auth.uid())
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO 'public'
AS $$
  SELECT auth.jwt()->>'aal' = '2'
    AND EXISTS (
      SELECT 1
      FROM public.admin_role_assignments a
      JOIN public.profiles p ON p.id = a.user_id
      WHERE a.user_id = COALESCE(p_uid, auth.uid())
        AND a.is_active = true
        AND p.is_suspended = false
        AND (a.role = 'super_admin' OR a.role = ANY(p_roles))
    )
$$;

-- has_admin_role(target_roles text[]) -> boolean: now requires MFA enrolment.
CREATE OR REPLACE FUNCTION public.has_admin_role(target_roles text[] DEFAULT NULL::text[])
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO ''
AS $$
  SELECT auth.jwt()->>'aal' = '2'
    AND EXISTS (
      SELECT 1 FROM public.user_roles ur
      WHERE ur.user_id = (SELECT auth.uid())
        AND (
          target_roles IS NULL
          OR ur.role = ANY(target_roles)
          OR ur.role = 'super_admin'
        )
    )
$$;

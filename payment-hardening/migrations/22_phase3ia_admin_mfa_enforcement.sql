-- PHASE 3I-A — Admin MFA (AAL2) enforcement
-- Staging project bbalabtjwztafugjhmau only.
--
-- Supabase supports TOTP MFA (mfa_totp_enroll_enabled / mfa_totp_verify_enabled
-- are true) but has no native "MFA required for admin role" toggle. This change
-- enforces MFA server-side at the authorization boundary: is_admin_user() now
-- requires the JWT's `aal` claim to be '2' (multi-factor) in addition to holding
-- the super_admin role.
--
-- Impact: every admin RPC and RLS policy that gates on is_admin_user() now
-- requires a multi-factor (AAL=2) session. An admin whose session is AAL=1
-- (MFA not completed) is denied privileged access until they enrol TOTP and
-- complete an MFA-verified sign-in. service_role bypasses RLS and is unaffected.
-- This ADDS a requirement — it does not weaken any existing control.
--
-- Operational note: all super_admin accounts MUST enrol TOTP MFA before this
-- takes effect; otherwise they will be denied admin access until they do.

CREATE OR REPLACE FUNCTION public.is_admin_user()
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO 'public', 'auth'
AS $$
    SELECT auth.jwt()->>'aal' = '2'
      AND EXISTS (
          SELECT 1
          FROM public.user_roles ur
          WHERE ur.user_id = auth.uid()
            AND ur.role = 'super_admin'
      );
$$;

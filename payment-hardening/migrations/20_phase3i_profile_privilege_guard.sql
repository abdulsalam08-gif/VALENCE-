-- PHASE 3I — PROFILE PRIVILEGE-FIELD GUARD (STAGING-VALIDATED)
-- Project: valence-phase2-test (staging bbalabtjwztafugjhmau)
-- Prevents end users from self-assigning privilege via user-editable profile
-- fields (role, account_type) — closes client-side admin-portal escalation.
-- Normal profile edits (full_name, bio, etc.) and unchanged role/account_type
-- re-submits are unaffected. Role management stays on admin_role_assignments /
-- admin_section_assignments RPCs (service/admin-gated).

CREATE OR REPLACE FUNCTION public.guard_profile_privilege_fields()
RETURNS trigger
LANGUAGE plpgsql
AS $function$
BEGIN
  -- Only JWT-bearing (authenticated API) non-service contexts are restricted.
  -- Server-side contexts (no JWT identity, e.g. admin tooling / service RPCs)
  -- remain able to manage these fields through the proper admin paths.
  IF auth.uid() IS NOT NULL
     AND auth.role() <> 'service_role'
     AND (NEW.role IS DISTINCT FROM OLD.role
          OR NEW.account_type IS DISTINCT FROM OLD.account_type) THEN
    RAISE EXCEPTION 'Privilege fields (role, account_type) cannot be modified by end users'
      USING ERRCODE = '42501';
  END IF;
  RETURN NEW;
END;
$function$;

CREATE TRIGGER trg_guard_profile_privilege_fields
BEFORE UPDATE OF role, account_type ON public.profiles
FOR EACH ROW EXECUTE FUNCTION public.guard_profile_privilege_fields();

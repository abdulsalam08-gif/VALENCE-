-- PHASE 3L CRITICAL FIX: server-side profile creation on auth user creation.
-- DEFECT: auth.users trigger 'on_auth_user_created' calls valence_private.new_user(),
-- which writes only legacy tables user_profiles / profile_cards. The frontend uses
-- public.profiles (referenced throughout src/lib/auth.js), but NO trigger called
-- public.handle_new_user() to populate it. Result: profiles=0 for all existing auth
-- users; new users relied on a fragile client-side fallback insert (400ms wait + insert).
--
-- ROOT CAUSE: public.handle_new_user() was never attached to auth.users. Additionally,
--   profiles.user_id had NO unique index, so ON CONFLICT (user_id) would error, and
--   profiles.id default auth.uid() returns NULL in trigger context (NOT NULL violation).
--
-- FIX (non-destructive, additive; staging only; live untouched):
--   1) CREATE UNIQUE INDEX profiles_user_id_key ON profiles(user_id)  -- required for ON CONFLICT
--   2) Rewrite public.handle_new_user(): set id=NEW.id explicitly (auth.uid() is NULL in
--      trigger context), insert into profiles, and also create user_privacy_settings.
--   3) Add trigger trg_auth_user_creates_profile AFTER INSERT ON auth.users calling it.
--      The existing 'on_auth_user_created' trigger is KEPT (legacy user_profiles/profile_cards
--      writes preserved) so no existing behavior breaks. Existing data NOT modified.
--
-- VERIFIED: synthetic signup -> profiles row + user_privacy_settings row auto-created.
-- Test user + rows cleaned up after verification.

CREATE UNIQUE INDEX IF NOT EXISTS profiles_user_id_key ON public.profiles (user_id);

CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $function$
BEGIN
  INSERT INTO public.profiles (
    id, user_id, display_name, full_name, account_type, user_category, onboarding_completed
  )
  VALUES (
    NEW.id,
    NEW.id,
    COALESCE(NEW.raw_user_meta_data->>'full_name', NEW.raw_user_meta_data->>'display_name', split_part(NEW.email, '@', 1)),
    COALESCE(NEW.raw_user_meta_data->>'full_name', split_part(NEW.email, '@', 1)),
    COALESCE(NEW.raw_user_meta_data->>'account_type', 'student'),
    COALESCE(NEW.raw_user_meta_data->>'account_type', 'student'),
    false
  )
  ON CONFLICT (user_id) DO NOTHING;

  INSERT INTO public.user_privacy_settings (user_id, ndpa_consented_at)
  VALUES (NEW.id, now())
  ON CONFLICT (user_id) DO NOTHING;

  RETURN NEW;
END;
$function$;

CREATE TRIGGER trg_auth_user_creates_profile
AFTER INSERT ON auth.users
FOR EACH ROW
EXECUTE FUNCTION public.handle_new_user();

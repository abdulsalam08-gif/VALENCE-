-- Phase 17: Store-admin RLS broadening + product-availability RPC
--
-- Problem:
--   The admin portal's "available" toggle performed a DIRECT table UPDATE
--   (not a SECURITY DEFINER RPC). The products_update_admin policy gated the
--   UPDATE on is_admin_user(), which only returns true for super_admin.
--   Non-super_admin admins (e.g. ads_finance_admin) therefore got:
--     "new row violates row-level security policy for table 'products'"
--   when clicking "available".
--
-- Why the policy change alone was insufficient:
--   PostgREST caches prepared query plans per role. The cached plan for the
--   authenticated role's products UPDATE was built with the OLD is_admin_user()
--   policy and is NOT invalidated by RLS policy DDL, so the corrected policy
--   never took effect on the direct-update path (confirmed via a real
--   authenticated REST session — the debug RPC showed is_store_admin()=true
--   yet the direct PATCH still returned 42501).
--
-- Fix:
--   1. Add is_store_admin() SECURITY DEFINER helper (true for ANY admin role).
--   2. Broaden homepage-driving CMS policies (products, platform_settings,
--      announcement_posts) to accept is_store_admin() — defense in depth,
--      takes effect after PostgREST re-plans / on restart.
--   3. Add manage_product_availability() SECURITY DEFINER RPC and route the
--      admin portal's product availability toggle + note through it. SECURITY
--      DEFINER bypasses the caller's RLS entirely, so it is immune to the
--      cached-plan problem and is consistent with the rest of the CMS.
--   Role assignment (user_roles) intentionally stays super_admin-only.

CREATE OR REPLACE FUNCTION public.is_store_admin()
RETURNS boolean
LANGUAGE sql
SECURITY DEFINER
SET search_path TO 'public'
AS $func$
  SELECT EXISTS (
    SELECT 1
    FROM public.user_roles r
    WHERE r.user_id = auth.uid()
      AND r.role IN (
        'super_admin',
        'store_admin',
        'ads_finance_admin',
        'academic_admin',
        'exam_authority_admin',
        'verification_admin',
        'community_moderator',
        'competition_admin'
      )
  );
$func$;

GRANT EXECUTE ON FUNCTION public.is_store_admin() TO PUBLIC;

-- Product availability toggle + note (admin portal uses this RPC)
CREATE OR REPLACE FUNCTION public.manage_product_availability(
  p_product_id uuid DEFAULT NULL::uuid,
  p_is_available boolean DEFAULT NULL::boolean,
  p_availability_note text DEFAULT NULL::text
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $func$
DECLARE
  v_uid uuid;
  v_exists boolean;
  v_avail boolean;
BEGIN
  IF NOT is_store_admin() THEN
    RETURN jsonb_build_object('error', 'Admins only');
  END IF;
  SELECT auth.uid() INTO v_uid;

  IF p_product_id IS NULL THEN
    RETURN jsonb_build_object('error', 'A product id is required.');
  END IF;
  SELECT EXISTS(SELECT 1 FROM public.products WHERE id = p_product_id) INTO v_exists;
  IF NOT v_exists THEN
    RETURN jsonb_build_object('error', 'Product not found.');
  END IF;

  UPDATE public.products
  SET is_available = COALESCE(p_is_available, is_available),
      availability_note = COALESCE(p_availability_note, availability_note),
      updated_at = now()
  WHERE id = p_product_id;

  SELECT is_available INTO v_avail FROM public.products WHERE id = p_product_id;

  INSERT INTO public.audit_logs (actor_user_id, action, entity_type, entity_id, details)
  VALUES (v_uid, 'manage_product_availability', 'products', p_product_id,
          jsonb_build_object('is_available', v_avail,
                             'availability_note', COALESCE(p_availability_note, '')));

  RETURN jsonb_build_object('status', 'ok', 'product_id', p_product_id, 'is_available', v_avail);
EXCEPTION WHEN OTHERS THEN
  RETURN jsonb_build_object('error', SQLERRM);
END;
$func$;

GRANT EXECUTE ON FUNCTION public.manage_product_availability(uuid, boolean, text) TO PUBLIC;

-- Products: availability toggle + availability note
DROP POLICY IF EXISTS products_update_admin ON public.products;
CREATE POLICY products_update_admin ON public.products FOR UPDATE TO public
USING ((auth.role() = 'service_role'::text) OR public.is_store_admin())
WITH CHECK ((auth.role() = 'service_role'::text) OR public.is_store_admin());

-- Platform settings (drives homepage copy/fees/contact)
DROP POLICY IF EXISTS platform_settings_update_admin ON public.platform_settings;
CREATE POLICY platform_settings_update_admin ON public.platform_settings FOR UPDATE TO public
USING ((auth.role() = 'service_role'::text) OR public.is_store_admin())
WITH CHECK ((auth.role() = 'service_role'::text) OR public.is_store_admin());

DROP POLICY IF EXISTS platform_settings_insert_admin ON public.platform_settings;
CREATE POLICY platform_settings_insert_admin ON public.platform_settings FOR INSERT TO public
WITH CHECK ((auth.role() = 'service_role'::text) OR public.is_store_admin());

-- Announcements (drive homepage feed); owners still manage their own posts
DROP POLICY IF EXISTS ann_posts_update_own ON public.announcement_posts;
CREATE POLICY ann_posts_update_own ON public.announcement_posts FOR UPDATE TO public
USING (
  (profile_id IN (SELECT profiles.id FROM profiles WHERE profiles.user_id = auth.uid()))
  OR ((auth.role() = 'service_role'::text) OR public.is_store_admin())
)
WITH CHECK (
  (profile_id IN (SELECT profiles.id FROM profiles WHERE profiles.user_id = auth.uid()))
  OR ((auth.role() = 'service_role'::text) OR public.is_store_admin())
);

DROP POLICY IF EXISTS ann_posts_insert_own ON public.announcement_posts;
CREATE POLICY ann_posts_insert_own ON public.announcement_posts FOR INSERT TO public
WITH CHECK (
  (profile_id IN (SELECT profiles.id FROM profiles WHERE profiles.user_id = auth.uid()))
  OR ((auth.role() = 'service_role'::text) OR public.is_store_admin())
);

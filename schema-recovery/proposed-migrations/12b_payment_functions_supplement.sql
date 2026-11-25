-- ============================================================================
-- VALENCE CANONICAL MIGRATION — PAYMENT FUNCTIONS SUPPLEMENT (Phase 2)
-- ============================================================================
-- These 5 payment-related functions were called by the frontend but were
-- MISSING from the Phase 1B function capture. Retrieved read-only from the
-- live DB (gdgeogzmrvxtwdqtlwbu) on 2026-11-18 during the Phase 2 payment
-- security audit, and added here to close the completeness gap.
--
-- All are SECURITY DEFINER, plpgsql, search_path 'public'.
-- create_level_unlock_payment / create_store_order only create PENDING
-- transactions/orders (safe — they never mark anything paid).
-- The 3 fetch_* / resolve_* functions are read-only (safe).
-- ============================================================================

CREATE OR REPLACE FUNCTION public.create_level_unlock_payment(p_level_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
  v_profile_id uuid;
  v_level_id uuid;
  v_amount integer;
  v_reference text;
  v_txn uuid;
  v_existing uuid;
BEGIN
  SELECT id INTO v_profile_id FROM public.profiles WHERE user_id = auth.uid() LIMIT 1;
  IF v_profile_id IS NULL THEN
    RETURN jsonb_build_object('error', 'Profile not found for this account.');
  END IF;
  SELECT id, unlock_fee_ngn INTO v_level_id, v_amount FROM public.examination_levels WHERE id = p_level_id;
  IF v_level_id IS NULL THEN
    RETURN jsonb_build_object('error', 'Examination level not found.');
  END IF;
  -- Already unlocked: return the existing unlock instead of a new payment
  SELECT id INTO v_existing FROM public.student_fee_unlocks
  WHERE profile_id = v_profile_id AND examination_level_id = p_level_id
  LIMIT 1;
  IF v_existing IS NOT NULL THEN
    RETURN jsonb_build_object('error', 'Level already unlocked.');
  END IF;
  v_amount := coalesce(v_amount, 3000);
  v_reference := 'LUN-' || upper(substr(md5(gen_random_uuid()::text), 1, 12));
  INSERT INTO public.payment_transactions (profile_id, reference, amount_ngn, payment_type, status, payload)
  VALUES (v_profile_id, v_reference, v_amount, 'level_unlock', 'pending', jsonb_build_object('level_id', p_level_id, 'amount_ngn', v_amount))
  RETURNING id INTO v_txn;
  RETURN jsonb_build_object(
    'transaction_id', v_txn,
    'reference', v_reference,
    'amount_ngn', v_amount,
    'currency', 'NGN',
    'status', 'pending'
  );
END;
$function$;

CREATE OR REPLACE FUNCTION public.create_store_order(p_items jsonb, p_zone_id uuid, p_address text DEFAULT ''::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
  v_profile_id uuid;
  v_user_id uuid;
  v_item jsonb;
  v_product record;
  v_price int;
  v_qty int;
  v_line int;
  v_raw_subtotal int := 0;
  v_discount int := 0;
  v_delivery_fee int;
  v_zone record;
  v_order_id uuid;
  v_cat text;
  v_code text;
  v_atswa_pq_sub int := 0;
  v_atswa_sp_sub int := 0;
  v_ican_pq_sub int := 0;
  v_ican_sp_sub int := 0;
  v_atswa_pq_qty int := 0;
  v_atswa_sp_qty int := 0;
  v_ican_pq_qty int := 0;
  v_distinct_codes text[] := '{}';
  v_discounts jsonb := '[]'::jsonb;
  v_items jsonb := '[]'::jsonb;
  v_d_amt int;
  v_net int;
  v_total int;
BEGIN
  v_user_id := auth.uid();
  SELECT id INTO v_profile_id FROM public.profiles WHERE user_id = v_user_id LIMIT 1;
  IF v_profile_id IS NULL THEN
    RETURN jsonb_build_object('error', 'Profile not found for this account.');
  END IF;
  IF jsonb_array_length(p_items) = 0 THEN
    RETURN jsonb_build_object('error', 'Your cart is empty.');
  END IF;
  IF p_zone_id IS NULL THEN
    RETURN jsonb_build_object('error', 'Please select a delivery zone.');
  END IF;

  FOR v_item IN SELECT * FROM jsonb_array_elements(p_items) LOOP
    SELECT p.id, p.name, p.product_type, p.is_available, el.level_name AS level_name
    INTO v_product
    FROM public.products p
    LEFT JOIN public.examination_levels el ON el.id = p.examination_level_id
    WHERE p.id = (v_item->>'product_id')::uuid;
    IF NOT FOUND THEN
      RETURN jsonb_build_object('error', 'An item in your cart no longer exists.');
    END IF;
    IF NOT v_product.is_available THEN
      RETURN jsonb_build_object('error', v_product.name || ' is currently unavailable.');
    END IF;
    v_qty := (v_item->>'quantity')::int;
    IF v_qty IS NULL OR v_qty < 1 OR v_qty > 50 THEN
      RETURN jsonb_build_object('error', 'Invalid quantity for ' || v_product.name);
    END IF;
    SELECT price_ngn INTO v_price FROM public.product_prices pp WHERE pp.product_id = v_product.id LIMIT 1;
    v_line := COALESCE(v_price, 0) * v_qty;
    v_raw_subtotal := v_raw_subtotal + v_line;

    v_cat := CASE
      WHEN v_product.product_type = 'past_question' AND left(COALESCE(v_product.level_name, ''), 5) = 'ATSWA' THEN 'atswa_past_question'
      WHEN v_product.product_type = 'past_question' THEN 'ican_past_question'
      WHEN left(COALESCE(v_product.level_name, ''), 5) = 'ATSWA' THEN 'atswa_study_pack'
      ELSE 'ican_study_pack'
    END;

    IF v_cat = 'atswa_past_question' THEN v_atswa_pq_sub := v_atswa_pq_sub + v_line; v_atswa_pq_qty := v_atswa_pq_qty + v_qty;
    ELSIF v_cat = 'atswa_study_pack' THEN v_atswa_sp_sub := v_atswa_sp_sub + v_line; v_atswa_sp_qty := v_atswa_sp_qty + v_qty;
    ELSIF v_cat = 'ican_past_question' THEN v_ican_pq_sub := v_ican_pq_sub + v_line; v_ican_pq_qty := v_ican_pq_qty + v_qty;
    ELSIF v_cat = 'ican_study_pack' THEN v_ican_sp_sub := v_ican_sp_sub + v_line;
      v_code := (regexp_match(v_product.name, '\\(([A-Z][A-Z/&]*)\\)'))[1];
      IF v_code IS NOT NULL AND v_code <> ALL(v_distinct_codes) THEN
        v_distinct_codes := v_distinct_codes || v_code;
      END IF;
    END IF;

    v_items := v_items || jsonb_build_object(
      'product_id', v_product.id,
      'name', v_product.name,
      'quantity', v_qty,
      'unit_price_ngn', COALESCE(v_price, 0),
      'line_total_ngn', v_line
    );
  END LOOP;

  IF v_atswa_pq_qty >= 2 AND v_atswa_pq_sub > 0 THEN
    v_d_amt := round(v_atswa_pq_sub * 0.09)::int;
    v_discount := v_discount + v_d_amt;
    v_discounts := v_discounts || jsonb_build_object('id','atswa_past_question','label','ATSWA Past Questions (9% off)','amount',v_d_amt);
  END IF;
  IF v_atswa_sp_qty >= 2 AND v_atswa_sp_sub > 0 THEN
    v_d_amt := round(v_atswa_sp_sub * 0.05)::int;
    v_discount := v_discount + v_d_amt;
    v_discounts := v_discounts || jsonb_build_object('id','atswa_study_pack','label','ATSWA Study Packs (5% off)','amount',v_d_amt);
  END IF;
  IF v_ican_pq_qty >= 2 AND v_ican_pq_sub > 0 THEN
    v_d_amt := round(v_ican_pq_sub * 0.06)::int;
    v_discount := v_discount + v_d_amt;
    v_discounts := v_discounts || jsonb_build_object('id','ican_past_question','label','ICAN Past Questions (6% off)','amount',v_d_amt);
  END IF;
  IF array_length(v_distinct_codes, 1) >= 2 AND v_ican_sp_sub > 0 THEN
    v_d_amt := round(v_ican_sp_sub * 0.07)::int;
    v_discount := v_discount + v_d_amt;
    v_discounts := v_discounts || jsonb_build_object('id','ican_study_pack','label','ICAN Multi-Course Study Pack (7% off)','amount',v_d_amt);
  END IF;

  SELECT z.name, z.fee_ngn INTO v_zone FROM public.delivery_zones z WHERE z.id = p_zone_id;
  IF NOT FOUND THEN
    RETURN jsonb_build_object('error', 'Invalid delivery zone.');
  END IF;
  v_delivery_fee := COALESCE(v_zone.fee_ngn, 0);

  v_net := GREATEST(0, v_raw_subtotal - v_discount);
  v_total := v_net + v_delivery_fee;

  INSERT INTO public.orders (profile_id, subtotal_ngn, delivery_fee_ngn, total_ngn, delivery_zone_id, delivery_address, status)
  VALUES (v_profile_id, v_net, v_delivery_fee, v_total, p_zone_id, p_address, 'pending')
  RETURNING id INTO v_order_id;

  INSERT INTO public.order_items (order_id, product_id, quantity, unit_price_ngn, line_total_ngn)
  SELECT v_order_id, (elem->>'product_id')::uuid, (elem->>'quantity')::int, (elem->>'unit_price_ngn')::int, (elem->>'line_total_ngn')::int
  FROM jsonb_array_elements(v_items) AS elem;

  RETURN jsonb_build_object(
    'order_id', v_order_id,
    'status', 'pending',
    'subtotal_ngn', v_net,
    'discount_ngn', v_discount,
    'delivery_fee_ngn', v_delivery_fee,
    'total_ngn', v_total,
    'currency', 'NGN',
    'applied_discounts', v_discounts,
    'items', v_items
  );
END;
$function$;

CREATE OR REPLACE FUNCTION public.fetch_my_payment_receipts()
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
  v_profile_id uuid;
  v_rows jsonb;
BEGIN
  SELECT id INTO v_profile_id FROM public.profiles WHERE user_id = auth.uid() LIMIT 1;
  IF v_profile_id IS NULL THEN
    RETURN jsonb_build_object('error', 'Profile not found for this account.');
  END IF;
  SELECT coalesce(jsonb_agg(jsonb_build_object(
      'id', r.id,
      'receipt_number', r.receipt_number,
      'amount_ngn', r.amount_ngn,
      'receipt_url', r.receipt_url,
      'transaction_id', r.transaction_id,
      'created_at', r.created_at
    ) ORDER BY r.created_at DESC), '[]'::jsonb) INTO v_rows
  FROM public.payment_receipts r
  WHERE r.profile_id = v_profile_id;
  RETURN coalesce(v_rows, '[]'::jsonb);
END;
$function$;

CREATE OR REPLACE FUNCTION public.fetch_my_tuition_enrolments()
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
  v_profile_id uuid;
  v_rows jsonb;
BEGIN
  SELECT id INTO v_profile_id FROM public.profiles WHERE user_id = auth.uid() LIMIT 1;
  IF v_profile_id IS NULL THEN
    RETURN jsonb_build_object('error', 'Profile not found for this account.');
  END IF;
  SELECT coalesce(jsonb_agg(jsonb_build_object(
      'id', e.id,
      'level_id', e.examination_level_id,
      'level_name', lvl.level_name,
      'level_code', lvl.code,
      'course_ids', e.course_ids,
      'status', e.status,
      'enrolled_at', e.enrolled_at
    ) ORDER BY e.created_at DESC), '[]'::jsonb) INTO v_rows
  FROM public.tuition_enrolments e
  LEFT JOIN public.examination_levels lvl ON lvl.id = e.examination_level_id
  WHERE e.profile_id = v_profile_id;
  RETURN coalesce(v_rows, '[]'::jsonb);
END;
$function$;

CREATE OR REPLACE FUNCTION public.resolve_examination_level(p_level_ref text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
  v_level record;
BEGIN
  IF p_level_ref IS NULL OR length(trim(p_level_ref)) = 0 THEN
    RETURN jsonb_build_object('error', 'Level reference is required.');
  END IF;
  SELECT id, code, level_name AS name, unlock_fee_ngn, programme_id INTO v_level
  FROM public.examination_levels
  WHERE lower(trim(p_level_ref)) = code
     OR (p_level_ref ~ '^[0-9a-fA-F]{8}-' AND id = p_level_ref::uuid);
  IF v_level IS NULL THEN
    RETURN jsonb_build_object('error', 'Examination level not found.');
  END IF;
  RETURN jsonb_build_object(
    'level_id', v_level.id,
    'code', v_level.code,
    'name', v_level.name,
    'unlock_fee_ngn', v_level.unlock_fee_ngn,
    'programme_id', v_level.programme_id
  );
END;
$function$;

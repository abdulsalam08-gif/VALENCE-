-- ============================================================================
-- VALENCE CANONICAL MIGRATION — Payments, orders, store, products, tuition, level unlocks
-- Domain: 06_payments_store
-- Generated: 2026-11-18 from live schema snapshot (source of truth)
-- Order: 06_payments_store (run after all lower-numbered migrations)
-- ============================================================================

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

CREATE TABLE public.payment_receipts (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  profile_id uuid NOT NULL,
  transaction_id uuid NOT NULL,
  receipt_number text NOT NULL,
  amount_ngn integer NOT NULL,
  receipt_url text,
  created_at timestamp with time zone NOT NULL DEFAULT now()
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

CREATE TABLE public.order_items (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  order_id uuid NOT NULL,
  product_id uuid NOT NULL,
  quantity integer NOT NULL DEFAULT 1,
  unit_price_ngn integer NOT NULL,
  line_total_ngn integer NOT NULL,
  created_at timestamp with time zone NOT NULL DEFAULT now()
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

CREATE TABLE public.product_prices (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  product_id uuid NOT NULL,
  price_ngn integer NOT NULL,
  is_active boolean NOT NULL DEFAULT true,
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

CREATE TABLE public.tuition_enrolments (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  profile_id uuid NOT NULL,
  examination_level_id uuid NOT NULL,
  course_ids text[],
  enrolled_at timestamp with time zone NOT NULL DEFAULT now(),
  created_at timestamp with time zone NOT NULL DEFAULT now()
);


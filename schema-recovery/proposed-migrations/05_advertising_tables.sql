-- ============================================================================
-- VALENCE CANONICAL MIGRATION — Advertising engine — advertisers, campaigns, packages, payments, analytics
-- Domain: 05_advertising
-- Generated: 2026-11-18 from live schema snapshot (source of truth)
-- Order: 05_advertising (run after all lower-numbered migrations)
-- ============================================================================

CREATE TABLE public.advertising_packages (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  name text NOT NULL,
  price_ngn integer NOT NULL,
  duration_days integer NOT NULL DEFAULT 7,
  placements text[],
  banner_sizes text[],
  target_audiences text[],
  campaign_limits integer NOT NULL DEFAULT 1,
  promotional_offers text,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  updated_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.advertisers (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  profile_id uuid NOT NULL,
  centre_name text NOT NULL,
  category text NOT NULL DEFAULT 'physical_centre'::text,
  logo_url text,
  address text,
  contact_details text,
  website text,
  social_links text[],
  business_description text,
  areas_of_specialisation text[],
  programmes_offered text[],
  credentials text,
  isbn_or_publisher text,
  verification_status text NOT NULL DEFAULT 'pending'::text,
  total_impressions integer NOT NULL DEFAULT 0,
  total_clicks integer NOT NULL DEFAULT 0,
  enquiry_count integer NOT NULL DEFAULT 0,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  updated_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.advertiser_verifications (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  advertiser_id uuid NOT NULL,
  status text NOT NULL DEFAULT 'pending'::text,
  notes text,
  verified_by uuid,
  verified_at timestamp with time zone,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  updated_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.advertising_campaigns (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  advertiser_id uuid NOT NULL,
  package_id uuid,
  campaign_name text NOT NULL,
  banner_url text,
  promotional_images text[],
  copy_text text,
  contact_link text,
  target_audiences text[],
  placements text[],
  start_date timestamp with time zone,
  end_date timestamp with time zone,
  status text NOT NULL DEFAULT 'draft'::text,
  paystack_reference text,
  payment_verified_at timestamp with time zone,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  updated_at timestamp with time zone NOT NULL DEFAULT now(),
  weeks integer NOT NULL DEFAULT 1,
  placement_count integer NOT NULL DEFAULT 1,
  total_amount_ngn integer NOT NULL DEFAULT 0,
  category text,
  total_impressions integer NOT NULL DEFAULT 0,
  total_clicks integer NOT NULL DEFAULT 0,
  softcopy_url text
);

CREATE TABLE public.advertising_placements (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  campaign_id uuid NOT NULL,
  placement_name text NOT NULL,
  placement_location text,
  created_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.advertising_payments (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  campaign_id uuid NOT NULL,
  amount_ngn integer NOT NULL,
  paystack_reference text NOT NULL,
  status text NOT NULL DEFAULT 'pending'::text,
  paystack_verify_job bigint,
  verified_at timestamp with time zone,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  updated_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.advertising_clicks (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  campaign_id uuid NOT NULL,
  click_count integer NOT NULL DEFAULT 0,
  date date NOT NULL DEFAULT (CURRENT_DATE)::date,
  created_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.advertising_impressions (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  campaign_id uuid NOT NULL,
  impression_count integer NOT NULL DEFAULT 0,
  date date NOT NULL DEFAULT (CURRENT_DATE)::date,
  created_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.advertising_enquiries (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  campaign_id uuid NOT NULL,
  advertiser_id uuid NOT NULL,
  student_profile_id uuid NOT NULL,
  message text,
  contact_mode text NOT NULL DEFAULT 'enquiry'::text,
  status text NOT NULL DEFAULT 'new'::text,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  updated_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.advertising_reports (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  campaign_id uuid NOT NULL,
  report_type text NOT NULL,
  metrics jsonb DEFAULT '{}'::jsonb,
  generated_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE public.advertising_audit_logs (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  campaign_id uuid NOT NULL,
  actor_profile_id uuid,
  action text NOT NULL,
  details jsonb DEFAULT '{}'::jsonb,
  created_at timestamp with time zone NOT NULL DEFAULT now()
);


-- ============================================================================
-- VALENCE Phase 3 — Store Order Verification Completion Fix
-- ============================================================================
-- Independent implementation review (Phase 3, Step 3) discovered that the
-- recovered verify_store_payment RPC was INCOMPLETE: it issued a pg_net
-- verification job and returned "verifying", but had NO completion logic
-- (it never read the job result, never marked the order paid, never created
-- the payment/receipt, and never set the order's paystack_reference).
--
-- Consequences (pre-fix):
--   - The RPC path could never mark a store order paid (the frontend retry
--     loop always received "verifying" and eventually timed out).
--   - The order's paystack_reference stayed NULL, so the webhook could not
--     match the order by reference.
--
-- This migration adds the paystack_verify_job column to orders so the RPC
-- can track the async verification job (mirroring advertising_payments).
-- The rewritten verify_store_payment (in 12_functions.sql) uses it.
--
-- SAFETY: Staging-only migration. NOT applied to the live database.
-- ============================================================================

ALTER TABLE public.orders ADD COLUMN IF NOT EXISTS paystack_verify_job bigint;

-- Index to support job-status lookups during the verify retry loop.
CREATE INDEX IF NOT EXISTS idx_orders_paystack_verify_job
  ON public.orders (paystack_verify_job);

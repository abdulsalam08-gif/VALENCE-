-- ============================================================================
-- VALENCE Phase 2B — Webhook Hardening Migration
-- Adds a DB-level unique constraint on paystack_webhook_events.event_id so
-- webhook deduplication is enforced by the database, not just application
-- logic. Prevents race-condition duplicate inserts of the same event.
--
-- SAFETY: This is a proposed migration for the staging/hardening package.
-- It is NOT applied to the live database. Run only in an isolated staging
-- environment with separate approval.
-- ============================================================================

-- Unique constraint on event_id: each Paystack event_id may be recorded once.
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'paystack_webhook_events_event_id_key'
      AND conrelid = 'public.paystack_webhook_events'::regclass
  ) THEN
    ALTER TABLE public.paystack_webhook_events
      ADD CONSTRAINT paystack_webhook_events_event_id_key UNIQUE (event_id);
  END IF;
END
$$;

-- Index to speed up webhook lookups by reference across payment tables.
-- (Reference-based lookup is the hot path during event processing.)
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_indexes
    WHERE indexname = 'idx_payment_transactions_reference'
      AND tablename = 'paystack_webhook_events'
  ) THEN
    -- Index paystack_reference lookups on the transaction table used by the webhook.
    CREATE INDEX IF NOT EXISTS idx_payment_transactions_reference
      ON public.payment_transactions (reference);
  END IF;
  IF NOT EXISTS (
    SELECT 1 FROM pg_indexes
    WHERE indexname = 'idx_orders_paystack_reference'
  ) THEN
    CREATE INDEX IF NOT EXISTS idx_orders_paystack_reference
      ON public.orders (paystack_reference);
  END IF;
  IF NOT EXISTS (
    SELECT 1 FROM pg_indexes
    WHERE indexname = 'idx_advertising_payments_paystack_reference'
  ) THEN
    CREATE INDEX IF NOT EXISTS idx_advertising_payments_paystack_reference
      ON public.advertising_payments (paystack_reference);
  END IF;
END
$$;

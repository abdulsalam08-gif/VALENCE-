-- ============================================================================
-- VALENCE Phase 3B — Payment Reference Hardening
-- ============================================================================
-- Adds database-level UNIQUE constraints on paystack_reference columns to
-- prevent the same payment reference from being improperly associated with
-- multiple orders, payments, or transactions.
--
-- ANALYSIS (per table):
--
-- 1. orders.paystack_reference (text, NULLABLE)
--    - Existing index: idx_orders_paystack_reference (non-unique, btree)
--    - Existing rows: 0 (no duplicates)
--    - NULL handling: nullable by design (orders created as 'pending' with
--      NULL reference before payment initiation). Postgres UNIQUE allows
--      multiple NULLs (NULL != NULL), so this is safe.
--    - Constraint: orders_paystack_reference_key (UNIQUE)
--
-- 2. advertising_payments.paystack_reference (text, NOT NULL)
--    - ALREADY has UNIQUE constraint: advertising_payments_paystack_reference_key
--    - No action required.
--
-- 3. payment_transactions.paystack_reference (text, NULLABLE)
--    - Existing index: idx_payment_transactions_reference (non-unique, on
--      'reference' column, NOT 'paystack_reference')
--    - Existing rows: 0 (no duplicates)
--    - NULL handling: nullable by design. Postgres UNIQUE allows multiple NULLs.
--    - Constraint: payment_transactions_paystack_reference_key (UNIQUE)
--
-- 4. payments.paystack_reference (text, NULLABLE)
--    - No existing index on paystack_reference
--    - Existing rows: 0 (no duplicates)
--    - NULL handling: nullable by design. Postgres UNIQUE allows multiple NULLs.
--    - Constraint: payments_paystack_reference_key (UNIQUE)
--
-- NOTE: The same reference intentionally appears in BOTH orders.paystack_reference
-- AND payments.paystack_reference for store orders (by design — the payment
-- record mirrors the order's reference). These are DIFFERENT tables, so a
-- UNIQUE constraint on each table independently is correct and does not conflict.
--
-- SAFETY: Staging-only migration. NOT applied to the live database.
-- ============================================================================

-- 1. orders.paystack_reference
CREATE UNIQUE INDEX IF NOT EXISTS orders_paystack_reference_key
  ON public.orders (paystack_reference);

-- 2. payment_transactions.paystack_reference
CREATE UNIQUE INDEX IF NOT EXISTS payment_transactions_paystack_reference_key
  ON public.payment_transactions (paystack_reference);

-- 3. payments.paystack_reference
CREATE UNIQUE INDEX IF NOT EXISTS payments_paystack_reference_key
  ON public.payments (paystack_reference);

-- advertising_payments.paystack_reference already has a UNIQUE constraint
-- (advertising_payments_paystack_reference_key) — no action needed.

-- 5. student_fee_unlocks (profile_id, examination_level_id)
--    - Added during Phase 3B E2E testing: the verify_level_unlock_payment RPC
--      uses ON CONFLICT (profile_id, examination_level_id) DO NOTHING, which
--      requires a UNIQUE constraint. Without it the INSERT failed (42P10).
--    - Existing rows: 0 (no duplicates).
--    - This prevents a student from being granted duplicate unlocks for the
--      same level (defense-in-depth on the idempotency/entitlement boundary).
CREATE UNIQUE INDEX IF NOT EXISTS student_fee_unlocks_profile_level_key
  ON public.student_fee_unlocks (profile_id, examination_level_id);

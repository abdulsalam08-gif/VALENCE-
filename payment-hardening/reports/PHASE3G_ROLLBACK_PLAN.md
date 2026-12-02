# PHASE 3G — ROLLBACK PLAN

**VALENCE — Platform-wide launch preparation**
**Scope:** Production rollback strategy for the payment migration package and platform changes. **NOT EXECUTED.**
**Live project:** `gdgeogzmrvxtwdqtlwbu`.

---

## 1. Rollback Principles

- Rollback in **reverse order** of deployment: Edge Functions → RPCs → indexes/constraints → columns → frontend/config.
- Every migration step is additive and independently reversible.
- **Data safety first:** no migration transforms or deletes existing data; rollback never requires data restoration unless corruption occurred.
- A full DB backup (taken pre-deployment) is the ultimate fallback.

## 2. Trigger Conditions

Roll back if any of the following occur after deployment:

- Store checkout or payment verification fails for legitimate transactions.
- Webhook processing causes incorrect fulfilment (duplicate grants, wrong states).
- RPCs error at scale (42703, permission, or logic errors).
- Migration causes constraint violations on existing data.
- Critical security regression discovered post-deployment.

## 3. Rollback Sequence

### Step 1 — Edge Functions (disable first)
1. Disable/remove `handle-paystack-webhook` (stops new webhook processing immediately — containment).
2. Disable/remove `store-checkout` and `store-verify-payment` (stops new store purchases).
3. Verify no in-flight webhook jobs remain (or note them for manual reconciliation).

**Rationale:** stopping the entry points first prevents further incorrect state changes while the rest is rolled back.

### Step 2 — RPCs
- Drop or disable the deployed RPCs from `12_functions.sql` and `12b_payment_functions_supplement.sql` (or revert to the pre-deployment function definitions).
- Verify frontend write actions fail gracefully (they should surface errors, not corrupt state).

### Step 3 — Indexes & Constraints (migration 16, 18)
- `DROP INDEX IF EXISTS idx_payment_transactions_reference;`
- `DROP INDEX IF EXISTS idx_orders_paystack_reference;`
- `DROP INDEX IF EXISTS idx_advertising_payments_paystack_reference;`
- `DROP INDEX IF EXISTS idx_orders_paystack_verify_job;`
- `DROP INDEX IF EXISTS orders_paystack_reference_key;`
- `DROP INDEX IF EXISTS payment_transactions_paystack_reference_key;`
- `DROP INDEX IF EXISTS payments_paystack_reference_key;`
- `DROP INDEX IF EXISTS student_fee_unlocks_profile_level_key;`
- `ALTER TABLE public.paystack_webhook_events DROP CONSTRAINT IF EXISTS paystack_webhook_events_event_id_key;`

**Note:** dropping UNIQUE constraints removes DB-level dedup/idempotency guarantees — only do this when the application layer is confirmed safe or the rollback is complete.

### Step 4 — Columns
- `ALTER TABLE public.orders DROP COLUMN IF EXISTS paystack_verify_job;`
- `ALTER TABLE public.products DROP COLUMN IF EXISTS examination_level_id;`

**Caution:** dropping `products.examination_level_id` reverts `create_store_order` to broken (it requires the column). Only drop after confirming the pre-migration RPC version is restored, or if store checkout is intentionally disabled.

### Step 5 — Configuration & Frontend
- Revert `PAYSTACK_SECRET_KEY` to the previous value (or remove).
- Revert frontend env vars / Vercel deployment to the previous commit.
- Revert auth `site_url` / `uri_allow_list` if changed.

## 4. Rollback Verification

After each step:
- [ ] Schema state matches the pre-deployment snapshot (columns/indexes/constraints).
- [ ] RPCs return errors (not silent corruption) when called.
- [ ] Edge Functions return 404/disabled.
- [ ] No new payments/orders/unlocks created post-rollback.
- [ ] Existing data intact (spot-check orders, payments, unlocks, receipts).

## 5. Data Corruption Fallback

If rollback reveals data corruption (e.g., duplicate grants, wrong payment states):

1. **Stop all payment entry points** (Edge Functions disabled).
2. **Restore from the pre-deployment backup** into a scratch database; investigate the corruption.
3. **Reconcile** against Paystack's authoritative transaction data.
4. **Re-apply** the corrected state (prefer repair scripts over blind restore, to preserve post-backup legitimate transactions).
5. Document the incident and root cause.

## 6. Rollback Risk Notes

- **UNIQUE constraint drop:** after dropping the reference UNIQUEs, duplicate references could be introduced if the app is re-enabled without the constraints — keep entry points disabled until the schema is re-stabilized.
- **Column drop:** `products.examination_level_id` and `orders.paystack_verify_job` are required by the deployed RPCs — coordinate RPC revert with column drop.
- **Webhook events:** events processed before rollback remain recorded; after rollback, the `paystack_webhook_events` table retains history (rollback does not delete events).
- **Backup restore:** restoring a full backup discards all changes after the backup point — use only for corruption, not for routine rollback.

## 7. Rollback Readiness

- [ ] Pre-deployment backup taken and restore-tested.
- [ ] This plan reviewed and approved.
- [ ] Rollback owner assigned; runbook accessible.
- [ ] Each rollback step independently testable in staging before production use.

**This plan is preparation only — no rollback was executed, and no production changes were made in Phase 3G.**

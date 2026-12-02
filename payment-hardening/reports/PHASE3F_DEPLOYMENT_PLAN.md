# PHASE 3F — DEPLOYMENT PLAN

**VALENCE — Controlled production deployment plan (PREPARED — NOT EXECUTED)**
**Target:** live project `gdgeogzmrvxtwdqtlwbu`. **Validated on:** staging `bbalabtjwztafugjhmau`.
**Date:** 2026-11-18 **Branch:** `phase3f-webhook-resolution-launch-readiness`
**Status:** PLAN ONLY. **No deployment executed. Production deployment requires separate explicit approval.**

---

## 1. Summary

This is a controlled, sequenced deployment plan for applying the Phase 3C/3D/3E payment schema and RPC changes to **production**. The plan is **prepared but NOT executed**. Every step must be explicitly approved and verified before execution. The plan prioritizes **schema-first, RPC-second, Edge Function-last**, with rollback points and smoke tests at each stage.

## 2. Pre-Deployment Checklist

- [ ] **Explicit approval** obtained for production deployment (separate from this plan).
- [ ] **Production project identity verified**: confirm `gdgeogzmrvxtwdqtlwbu` is the intended live project before ANY change.
- [ ] **Change freeze window** scheduled (low-traffic maintenance window for UNIQUE index creation).
- [ ] **Database backup** completed (see Section 3).
- [ ] **Production data duplicate check** run for all UNIQUE indexes to be created (orders/payments/payment_transactions.paystack_reference; student_fee_unlocks profile+level; paystack_webhook_events.event_id). **Zero duplicates required** before creating UNIQUE constraints.
- [ ] **Staging validation confirmed**: Phase 3E genuine test-mode success for all 4 flows; schema review (`PHASE3F_PRODUCTION_SCHEMA_REVIEW.md`) reviewed.
- [ ] **Rollback plan reviewed** (`PHASE3F_ROLLBACK_PLAN.md`) and rollback contacts confirmed.
- [ ] **Monitoring/alerting** confirmed active for payment tables and Edge Function.
- [ ] **Secrets verified** present on live (see Section 6).
- [ ] **Webhook gateway status** checked — if still 404, confirm whether to deploy the webhook Edge Function (it will be unreachable until Supabase resolves the gateway issue; see Section 7).

## 3. Database Backup Considerations

- **Full logical backup** of the live database before any schema change (`pg_dump` or Supabase managed backup).
- **Snapshot the pre-migration state** of the payment tables (orders, payments, receipts, payment_transactions, payment_receipts, student_fee_unlocks, advertising_payments, paystack_webhook_events) for rollback reference.
- **Record current schema** (`\d` of payment tables) to verify rollback completeness.
- Backup verified restorable before proceeding.

## 4. Migration Sequence (Schema-First)

Apply in strict order. Each step is a rollback point.

### Step 4.1 — Add nullable columns (non-blocking)
```sql
ALTER TABLE public.products ADD COLUMN IF NOT EXISTS examination_level_id uuid REFERENCES public.examination_levels(id);
ALTER TABLE public.orders ADD COLUMN IF NOT EXISTS paystack_verify_job bigint;
```
- Non-blocking for existing reads/writes. Fast.

### Step 4.2 — Add lookup indexes (non-unique, non-blocking for reads)
```sql
CREATE INDEX IF NOT EXISTS idx_orders_paystack_verify_job ON public.orders (paystack_verify_job);
CREATE INDEX IF NOT EXISTS idx_payment_transactions_reference ON public.payment_transactions (reference);
CREATE INDEX IF NOT EXISTS idx_orders_paystack_reference ON public.orders (paystack_reference);
CREATE INDEX IF NOT EXISTS idx_advertising_payments_paystack_reference ON public.advertising_payments (paystack_reference);
```

### Step 4.3 — Add UNIQUE constraints/indexes (SCHEDULE IN MAINTENANCE WINDOW)
**Verify zero duplicates first** for each:
```sql
CREATE UNIQUE INDEX IF NOT EXISTS orders_paystack_reference_key ON public.orders (paystack_reference);
CREATE UNIQUE INDEX IF NOT EXISTS payments_paystack_reference_key ON public.payments (paystack_reference);
CREATE UNIQUE INDEX IF NOT EXISTS payment_transactions_paystack_reference_key ON public.payment_transactions (paystack_reference);
CREATE UNIQUE INDEX IF NOT EXISTS student_fee_unlocks_profile_level_key ON public.student_fee_unlocks (profile_id, examination_level_id);
ALTER TABLE public.paystack_webhook_events ADD CONSTRAINT IF NOT EXISTS paystack_webhook_events_event_id_key UNIQUE (event_id);
```
- UNIQUE index creation blocks writes during creation on large tables — **schedule in the maintenance window**.
- If any duplicate is found, **STOP** and resolve before proceeding.

### Step 4.4 — Verify schema
Confirm all columns/indexes/constraints present. Smoke test: `SELECT` from each payment table.

## 5. RPC Deployment Sequence (After Schema)

Deploy RPCs **only after** the schema columns exist (to avoid `42703` failures).

### Step 5.1 — Deploy `12_functions.sql` RPCs
- `verify_store_payment` (with `net.http_get` + completion logic)
- `verify_level_unlock_payment` (with `net.http_get` + fixes)
- `verify_advertising_payment` (with `net.http_get`)
- `create_advertising_payment`
- `enroll_tuition`
- `handle_paystack_webhook` (DB-side helper RPC)

### Step 5.2 — Deploy `12b_payment_functions_supplement.sql` RPCs
- `create_store_order` (with `el.level_name` fix)
- `create_level_unlock_payment`
- `fetch_my_payment_receipts`
- `fetch_my_tuition_enrolments` (with `lvl.level_name` fix)
- `resolve_examination_level` (with `level_name AS name` fix)

### Step 5.3 — Verify RPCs
Confirm each RPC exists and signature is correct. Smoke test create/verify calls in test mode.

## 6. Secret & Payment Configuration

### 6.1 Secrets (live)
- **Edge Function env:** ensure `PAYSTACK_SECRET_KEY`, `SUPABASE_URL`, `SUPABASE_SERVICE_ROLE_KEY` are set on the live Edge Function (via secure secret mechanism — never inlined or printed).
- **DB secret:** ensure `app_secrets.paystack_secret_key` is populated on live (used by verify RPCs). Verify present before smoke tests.
- **Use test Paystack credentials (`sk_test_`) for initial validation; switch to live credentials only after test-mode validation passes and explicit approval.**

### 6.2 Payment configuration
- Confirm Paystack test mode active for initial deployment validation.
- Confirm webhook endpoint URL configured in the Paystack dashboard points to the live Edge Function URL (`https://gdgeogzmrvxtwdqtlwbu.supabase.co/functions/handle-paystack-webhook`).
- **Note:** if the Supabase gateway 404 is unresolved, the webhook endpoint will not be reachable — configure the webhook but confirm gateway status before relying on it (see Section 7).

## 7. Edge Function Deployment Sequence

### Step 7.1 — Deploy `handle-paystack-webhook` Edge Function to live
- Deploy the Phase 3B hardened function body (HMAC-SHA512, fail-closed, dedup, idempotent).
- Set `verify_jwt=false` (correct for HMAC webhook).
- Set env secrets (Section 6.1).

### Step 7.2 — Verify Edge Function reachability
- **Critical:** confirm the live Edge Function URL is reachable (not 404). If the Supabase gateway issue affects live too, the webhook will be unreachable — **do not proceed with webhook-dependent validation until resolved.**
- The synchronous verify RPCs remain functional regardless of the webhook gateway issue.

## 8. Frontend Deployment

- **No frontend code changes required** for the RPC fixes (signatures unchanged).
- If the frontend calls any new/changed RPC, ensure the deployed frontend bundle is the version that calls the corrected RPCs.
- Deploy frontend to production (standard frontend deployment).

## 9. Domain & Redirect Configuration

- Confirm the production domain serves the frontend.
- Confirm Paystack checkout redirects return to the correct production callback/success URL.
- Confirm webhook URL (Paystack dashboard) points to the live Edge Function URL.

## 10. Monitoring

- **Payment table monitoring:** alert on payment failures, orphaned pending transactions, duplicate reference attempts.
- **Edge Function monitoring:** alert on webhook 404/5xx, invocation latency.
- **pg_net job monitoring:** alert on failed/timeout verify jobs.
- **Logging:** ensure webhook events and payment transitions are logged (without secrets).

## 11. Smoke Tests (Test Mode, After Deployment)

Run on production with **test Paystack credentials** (`sk_test_`), in a controlled manner:
1. **Store:** create order → initialize checkout → browser test-card payment → verify → confirm paid/payment/receipt/entitlement.
2. **Level-unlock:** create unlock → initialize → browser payment → verify → confirm successful/unlock/receipt.
3. **Advertising:** create ad payment → initialize → browser payment → verify → confirm succeeded/campaign active.
4. **Tuition:** confirm enrolment after unlock; confirm non-unlocked enrolment rejected.
5. **Idempotency:** duplicate verify → no duplicate fulfilment.
6. **Webhook:** (only if gateway reachable) valid signature → processed; invalid signature → 401; replay → duplicate.

**No real payments. Test mode only.**

## 12. Rollback Procedure

See `PHASE3F_ROLLBACK_PLAN.md` for the detailed rollback plan. Summary:
- Each migration step is a rollback point.
- Schema: drop added columns/indexes/constraints (see rollback plan for exact SQL and warnings).
- RPCs: re-deploy prior versions (note: prior versions were broken — retain fixes unless rolling back a specific defect).
- Edge Function: redeploy prior version.
- **Restore from backup** if data corruption occurs.

## 13. Post-Deployment Checks

- [ ] All RPCs present and signatures correct on live.
- [ ] All schema columns/indexes/constraints present on live.
- [ ] Smoke tests passed (test mode).
- [ ] Webhook reachability confirmed (or documented as blocked).
- [ ] Monitoring alerts active and firing correctly.
- [ ] No errors in payment/Edge Function logs.
- [ ] Production identity re-verified.

## 14. Test Classification

- **Code inspection / plan preparation:** this document.
- **NOT executed:** no deployment, no migration, no live changes. **Production deployment requires separate explicit approval.**

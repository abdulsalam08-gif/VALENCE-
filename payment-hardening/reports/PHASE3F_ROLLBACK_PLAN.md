# PHASE 3F — ROLLBACK PLAN

**VALENCE — Production rollback procedure for Phase 3C/3D/3E deployment**
**Target:** live project `gdgeogzmrvxtwdqtlwbu`. **Date:** 2026-11-18
**Branch:** `phase3f-webhook-resolution-launch-readiness`
**Status:** PLAN ONLY. **No rollback executed.** Triggered only by a deployment defect or explicit decision.

---

## 1. Summary

This plan defines how to roll back each component of the Phase 3C/3D/3E production deployment, in reverse order of deployment. **Rollback is only triggered on a confirmed defect or explicit decision.** Each step is independent and reversible. **Backup restore is the final fallback** for data-corruption scenarios.

## 2. Rollback Principles

- **Reverse deployment order:** Edge Function → RPCs → indexes/constraints → columns.
- **Schema changes are additive** — rollback drops the added objects. **Warning:** dropping columns that RPCs reference will break those RPCs; pair column drops with RPC reverts.
- **Data is preserved** — rollback removes schema objects/RPCs, not payment data. **No payment/entitlement/receipt data is deleted by rollback.**
- **Verify production identity** (`gdgeogzmrvxtwdqtlwbu`) before every rollback step.

## 3. Rollback by Component

### 3.1 Edge Function — `handle-paystack-webhook`
**Trigger:** webhook misbehavior, security concern, or need to revert the function.
- Redeploy the **prior** Edge Function version (from version control / deploy history).
- Retain the same env secrets.
- **Note:** if the prior version is the same hardened body, no change. If reverting to a pre-hardening version, **do not** revert security controls (HMAC verification, fail-closed) — only revert if a specific defect requires it.

### 3.2 RPCs
**Trigger:** RPC defect, incorrect behavior.
- Re-deploy the **prior** version of the affected RPC from version control.
- **Warning:** prior versions of the Phase 3C/3D RPCs were **broken** (incomplete completion logic, wrong column references). Rolling back to them restores the broken state. **Only roll back a specific RPC if it introduces a new defect; otherwise retain the fixes.**
- Affected RPCs: `verify_store_payment`, `verify_level_unlock_payment`, `verify_advertising_payment`, `create_store_order`, `create_level_unlock_payment`, `create_advertising_payment`, `enroll_tuition`, `resolve_examination_level`, `fetch_my_tuition_enrolments`, `fetch_my_payment_receipts`, `handle_paystack_webhook` (RPC).

### 3.3 Indexes & Unique Constraints
**Trigger:** constraint causes insert failures, performance issue, or duplicate conflict.
```sql
DROP INDEX IF EXISTS orders_paystack_reference_key;
DROP INDEX IF EXISTS payments_paystack_reference_key;
DROP INDEX IF EXISTS payment_transactions_paystack_reference_key;
DROP INDEX IF EXISTS student_fee_unlocks_profile_level_key;
DROP INDEX IF EXISTS idx_orders_paystack_verify_job;
DROP INDEX IF EXISTS idx_payment_transactions_reference;
DROP INDEX IF EXISTS idx_orders_paystack_reference;
DROP INDEX IF EXISTS idx_advertising_payments_paystack_reference;
ALTER TABLE public.paystack_webhook_events DROP CONSTRAINT IF EXISTS paystack_webhook_events_event_id_key;
```
- **Non-destructive:** dropping indexes/constraints does not affect data. Safe to re-add later.

### 3.4 Columns
**Trigger:** column causes RPC failure or is no longer needed.
```sql
ALTER TABLE public.orders DROP COLUMN IF EXISTS paystack_verify_job;
ALTER TABLE public.products DROP COLUMN IF EXISTS examination_level_id;
```
- **CRITICAL WARNING:** dropping `orders.paystack_verify_job` breaks `verify_store_payment`; dropping `products.examination_level_id` breaks `create_store_order`. **Pair column drops with reverting the corresponding RPC to a version that does not reference the column.** Otherwise, the RPCs will fail with `42703`.
- **Recommendation:** retain these columns unless a full feature revert is required. They are additive and non-breaking.

## 4. Rollback Sequence (Reverse of Deployment)

1. **Edge Function:** redeploy prior version (if defective).
2. **RPCs:** re-deploy prior versions of affected RPCs (if defective).
3. **Constraints/Indexes:** drop the added UNIQUE constraints and indexes (Section 3.3).
4. **Columns:** drop added columns (Section 3.4) — **only with corresponding RPC revert**.
5. **Verify:** confirm schema and RPCs match the pre-deployment state.

## 5. Backup Restore (Final Fallback)

**Trigger:** data corruption, unintended data modification, or rollback steps insufficient.
- Restore the database from the **pre-deployment backup** (see `PHASE3F_DEPLOYMENT_PLAN.md` Section 3).
- **Warning:** a full backup restore reverts **all** data to the backup point, including any legitimate payments/entitlements created after deployment. **Use only for data-corruption scenarios.**
- After restore, re-verify schema and re-deploy any components needed.

## 6. Rollback Decision Criteria

- **Roll back** if: a deployed RPC fails on live with a new defect; a UNIQUE constraint blocks legitimate inserts; the Edge Function misbehaves; a security concern arises.
- **Do NOT roll back** (retain fixes) if: the issue is the **Supabase gateway 404** (external, not caused by deployment) — rolling back the deployment will not resolve a platform gateway issue.
- **Retain schema columns** unless a full feature revert is explicitly required (additive columns are non-breaking).

## 7. Verification After Rollback

- [ ] Production identity re-verified (`gdgeogzmrvxtwdqtlwbu`).
- [ ] Schema state matches pre-deployment (columns/indexes/constraints).
- [ ] RPCs match pre-deployment versions.
- [ ] Smoke tests pass (or confirm expected state).
- [ ] Monitoring confirms no residual errors.

## 8. Test Classification

- **Code inspection / plan preparation:** this document.
- **NOT executed:** no rollback performed. **No production changes made.**

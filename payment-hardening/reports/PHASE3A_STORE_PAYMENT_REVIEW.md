# PHASE 3A — STORE PAYMENT LIFECYCLE REVIEW

**Date:** 2026-11-18
**Environment:** Staging `bbalabtjwztafugjhmau` (LIVE project `gdgeogzmrvxtwdqtlwbu` NOT modified)
**Branch:** `phase3a-store-payment-repair` (forked from `phase3-staging-deployment`)
**Scope:** Independent inspection of the store payment lifecycle, focusing on the `verify_store_payment` RPC and its asynchronous pg_net verification mechanism.

---

## 1. REVIEW OBJECTIVE

Independently verify (without assuming) whether the store payment lifecycle correctly:
1. Initiates Paystack verification via pg_net
2. Tracks the async verification job ID
3. Retrieves and processes the async Paystack response
4. Updates the order status after success
5. Records payment and receipt records
6. Populates `orders.paystack_reference`
7. Validates reference, amount, currency, and status
8. Triggers entitlement delivery correctly

---

## 2. FILES INSPECTED

| File | Purpose |
|------|---------|
| `schema-recovery/proposed-migrations/12_functions.sql` | Payment RPCs including `verify_store_payment`, `verify_advertising_payment`, `verify_level_unlock_payment`, `handle_paystack_webhook` |
| `payment-hardening/migrations/17_store_order_completion.sql` | Migration adding `orders.paystack_verify_job` column + index |
| `payment-hardening/functions/handle-paystack-webhook/index.ts` | Webhook Edge Function (Phase 3 fix: payload-key mismatch) |
| `src/lib/storeOrders.js` | Frontend `confirmStorePayment` retry loop |
| `schema-recovery/proposed-migrations/06_payments_store_tables.sql` | payments, orders, receipts, payment_transactions tables |
| Staging DB `pg_get_functiondef` output | Actual deployed function definitions |

---

## 3. CONFIRMED DEFECT (ROOT CAUSE)

### 3.1 Finding #2 — CRITICAL: `verify_store_payment` was incomplete

**Pre-fix behavior (confirmed via `pg_get_functiondef` on staging):**

The recovered `verify_store_payment` RPC issued a pg_net verification job via `net.http_post()` and returned `{status: 'verifying'}`, but had **NO completion logic**. It never:

- Read the async result from `net._http_response`
- Marked the order as paid
- Created a payment record
- Created a receipt record
- Set `orders.paystack_reference`

**Consequence:** The frontend `confirmStorePayment` retry loop called `verify_store_payment` repeatedly, always received `{status: 'verifying'}`, and eventually timed out after 10 attempts (30 seconds apart). The order could **never** be confirmed as paid through the RPC path. Additionally, `orders.paystack_reference` remained NULL, meaning the Paystack webhook could not match the order by reference.

**Contrast:** `verify_advertising_payment` and `verify_level_unlock_payment` both have complete completion logic (read `net._http_response`, validate, mark paid/active, create records). Only the store path was broken.

**Verification method:** `pg_get_functiondef(oid)` on staging DB confirmed absence of `net._http_response` read, absence of `paystack_reference` setting, and absence of payment/receipt creation.

### 3.2 Additional Gap Found (Phase 3A): Missing Currency Validation

The repaired `verify_store_payment` (applied in Phase 3) validated status, reference, and amount — but **not currency**. The Paystack verification response includes a `currency` field, and the function should confirm it matches the expected `NGN`. The webhook Edge Function validates currency, but the RPC path did not.

**Phase 3A fix applied:** Added currency validation:
```sql
IF upper(v_data->>'currency') IS DISTINCT FROM 'NGN' THEN
  RETURN jsonb_build_object('error', 'Paystack currency mismatch.');
END IF;
```

---

## 4. FINDING #1 — CRITICAL: Webhook Payload-Key Mismatch (Phase 3, pre-3A)

The webhook Edge Function `handleLevelUnlockSuccess` read `payload.examination_level_id` and `payload.programme_id`, but `create_level_unlock_payment` stores the payload as `{level_id, amount_ngn}`. The webhook could never match level-unlock transactions.

**Phase 3 fix (retained):** Webhook now reads `payload.level_id` (fallback `examination_level_id`), and resolves `programme_id` from the `examination_levels` table when absent.

---

## 5. MIGRATION 17 REVIEW

**File:** `payment-hardening/migrations/17_store_order_completion.sql`

| Check | Result |
|-------|--------|
| SQL correctness | ✅ `ALTER TABLE ... ADD COLUMN IF NOT EXISTS` + `CREATE INDEX IF NOT EXISTS` |
| Idempotency | ✅ Both statements use `IF NOT EXISTS` |
| `paystack_verify_job` column necessary | ✅ Stores pg_net request ID for tracking/recovery, mirroring `advertising_payments` |
| Correctly stores pg_net request ID | ✅ `bigint` type matches `net.http_post()` return value |
| Index usefulness | ✅ `idx_orders_paystack_verify_job` supports job-status lookups during retry |
| Schema compatibility | ✅ No breaking changes; nullable column with default NULL |
| Unintended effects | ✅ None — additive only |

**Verdict:** Migration 17 is correct, necessary, and safe. Applied to staging; NOT applied to production.

---

## 6. LIFECYCLE STEP-BY-STEP VERIFICATION (17 Steps)

| Step | Requirement | `verify_store_payment` (post-fix) | Status |
|------|-------------|----------------------------------|--------|
| 1 | Create order | `create_store_order` RPC (separate function) | ✅ (separate) |
| 2 | Generate unique payment reference | Frontend generates reference, passed to RPC | ✅ |
| 3 | Initiate checkout | Frontend initiates Paystack checkout | ✅ (separate) |
| 4 | Initiate Paystack verify securely | `net.http_post()` with `Authorization: Bearer <secret>` | ✅ |
| 5 | Track async verification request | `orders.paystack_verify_job` stores pg_net request ID | ✅ |
| 6 | Retrieve/process the result | Reads `net._http_response` by job ID | ✅ |
| 7 | Validate reference | `upper(v_data->>'reference') IS DISTINCT FROM upper(p_reference)` | ✅ |
| 8 | Validate amount | `(v_data->>'amount')::int <> v_order.total_ngn * 100` | ✅ |
| 9 | Validate currency | `upper(v_data->>'currency') IS DISTINCT FROM 'NGN'` | ✅ (Phase 3A fix) |
| 10 | Validate status | Checks `status: true` and `data.status IN ('success','completed')` | ✅ |
| 11 | Validate associated order+user | `v_order.profile_id IS DISTINCT FROM v_profile_id` | ✅ |
| 12 | Confirm legitimacy | Server-authoritative Paystack API response required | ✅ |
| 13 | Update order status | `UPDATE orders SET status='paid', paid_at=...` | ✅ |
| 14 | Record payment reference | `UPDATE orders SET paystack_reference=...` | ✅ |
| 15 | Record payment | `INSERT INTO payments ... payment_type='store_order', status='succeeded'` | ✅ |
| 16 | Record receipt | `INSERT INTO receipts ... receipt_number='VLR-...'` | ✅ |
| 17 | Grant entitlement/fulfilment | Order status `paid` triggers frontend access via `fetchStoreOrders` | ✅ |
| — | Prevent duplicate processing | Idempotent checks: existing payment/receipt lookups before insert; `already paid` guard | ✅ |

---

## 7. SECURITY VERIFICATION

| Check | Result |
|-------|--------|
| Server-authoritative payment confirmation | ✅ Order marked paid only after Paystack API response validated |
| Frontend cannot force paid status | ✅ No UPDATE policy on `orders` for authenticated users (RLS) |
| Fail-closed when secret missing | ✅ Returns error, zero state change |
| No trust of pg_net submission/pending as proof | ✅ Only `net._http_response` with HTTP 200 + validated data triggers payment |
| Order ownership verified | ✅ `v_order.profile_id IS DISTINCT FROM v_profile_id` → error |
| Amount cross-checked server-side | ✅ `p_amount IS DISTINCT FROM v_order.total_ngn` → error |

---

## 8. SUMMARY

| Finding | Severity | Status |
|---------|----------|--------|
| `verify_store_payment` incomplete (no completion logic) | CRITICAL | FIXED (Phase 3) + verified on staging |
| Missing currency validation in RPC | MINOR | FIXED (Phase 3A) + verified on staging |
| Webhook payload-key mismatch (level unlock) | CRITICAL | FIXED (Phase 3), retained |
| Migration 17 correctness | INFO | Reviewed, correct, applied to staging only |

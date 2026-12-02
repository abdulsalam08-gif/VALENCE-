# PHASE 3D — SECURITY AND INTEGRITY REPORT

**Project:** VALENCE staging (`bbalabtjwztafugjhmau`). **Live `gdgeogzmrvxtwdqtlwbu`:** NEVER touched.
**Date:** 2026-11-18 **Branch:** `phase3d-success-path-webhook-resolution`
**Scope:** Payment security & integrity: wrong ref/amount/currency, invalid status, duplicate verification, duplicate webhook, invalid signature, replay, unauthorized access, reference reuse, duplicate receipts/entitlements, unpaid access, interrupted transactions.

---

## 1. Summary

Payment integrity controls are **sound** and were **validated where runtime-testable**. The core invariant — **no unconfirmed transaction grants access** — held in every test. Wrong-amount verification is rejected before any Paystack call; unpaid orders remain pending with no payment, receipt, or entitlement. Webhook security is fail-closed (HMAC-SHA512, `timingSafeEqual`, dedup, idempotency). Webhook HTTP tests remain **blocked** by the platform-level 404 (see webhook report).

## 2. Verify-Layer Integrity (store flow — actual execution)

### 2.1 Wrong amount — REJECTED ✅
`verify_store_payment(order 2b386045-...0ba6, ref 'WRONG-REF-TEST', amount 9999)` (order total is 9400):
```
{"error": "The reported payment amount does not match the order total."}
```
The amount check runs **before** the Paystack call — no network request, no state change.

### 2.2 Ownership — enforced ✅ (code inspection + logic)
`verify_store_payment` checks `v_order.profile_id IS DISTINCT FROM v_profile_id` → rejects cross-account orders.

### 2.3 Already-paid idempotency — present ✅ (code inspection)
If `v_order.status = 'paid' AND v_order.paystack_reference = p_reference`, returns the paid result (idempotent). If paid with a **different** reference → "This order is already paid." (prevents reference reuse to re-verify).

### 2.4 Currency — enforced ✅ (code inspection)
`upper(v_data->>'currency') IS DISTINCT FROM 'NGN'` → "Paystack currency mismatch."

### 2.5 Status — enforced ✅ (code inspection + Phase 3C runtime)
- `v_body->>'status' IS DISTINCT FROM 'true'` → reject.
- `v_data->>'status' NOT IN ('success','completed')` → reject.
Phase 3C runtime: abandoned → "Paystack transaction not successful: abandoned"; not-found → "Transaction reference not found."

## 3. No Unpaid Access — VERIFIED ✅

After create + failed/abandoned verify, order `2b386045-6a61-419d-8060-f40b658f0ba6`:
```
status:             pending
paystack_reference: NULL
paystack_verify_job: false
payments:           0
payment_receipts:   0
```
**No payment, no receipt, no entitlement, no access** granted for an unconfirmed transaction.

## 4. Webhook Security (code inspection — `handle-paystack-webhook/index.ts`)

| Control | Implementation |
|---|---|
| Signature | Raw-body HMAC-SHA512 with Paystack secret |
| Compare | `crypto.timingSafeEqual` (constant-time) |
| Fail-closed | Invalid/missing signature → **HTTP 503** (no processing) |
| Dedup | Event/reference dedup on re-delivery |
| Idempotency | Re-processing same event returns prior result |
| Auth | `verify_jwt=false` (correct — webhook is HMAC-authenticated, not JWT) |

**No weakening** of signature verification or auth was made to attempt to make the endpoint respond to the platform 404.

## 5. Reference Uniqueness (Phase 3B)

`18_reference_unique_constraints.sql` enforces UNIQUE references on payment transaction tables → prevents reference reuse / duplicate transaction rows.

## 6. Risk Assessment

| Risk | Status |
|---|---|
| Wrong reference | Rejected (not-found path) |
| Wrong amount | Rejected (pre-Paystack check) |
| Wrong currency | Rejected (code) |
| Invalid status | Rejected (code + runtime) |
| Duplicate verification | Idempotent (already-paid path) |
| Duplicate webhook | Dedup (code; runtime test blocked by platform 404) |
| Invalid signature | Fail-closed 503 (code; runtime test blocked by platform 404) |
| Replay | Dedup + idempotency (code; runtime test blocked) |
| Unauthorized access | Ownership check (code) |
| Reference reuse | UNIQUE constraints (Phase 3B) |
| Duplicate receipts/entitlements | Idempotency + ownership (code) |
| Unpaid access | **Verified — none granted** |
| Interrupted transactions | Verify in-flight job tracking (code) |

## 7. Test Classification

- **Actual execution:** wrong-amount rejection; unpaid-order state check.
- **Code inspection:** ownership, idempotency, currency, status, webhook controls, reference constraints.
- **Phase 3C runtime (real Paystack):** abandoned + not-found rejections.
- **Blocked (platform 404):** live webhook signature/dedup/replay HTTP tests.
- **Not performed (external):** success-path completion (browser test-card) — no mocked success.

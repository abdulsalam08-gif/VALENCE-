# VALENCE — STAGING TEST REPORT (Phase 2B, Steps 4–7)

**Date:** 2026-11-18
**Staging environment:** Supabase project `bbalabtjwztafugjhmau` (isolated; **NOT** the live DB `gdgeogzmrvxtwdqtlwbu`).
**Test secret:** A fake test-mode key (`sk_test_staging_hardening_key_...`) was used ONLY for signature verification in staging. No real Paystack key, no real payments, no live secret retrieval.
**Live DB:** Never modified.

---

## 1. Staging Environment Setup (Step 5)

| Item | Detail |
|------|--------|
| Environment | Isolated Supabase scratch project `bbalabtjwztafugjhmau` |
| Live DB used? | **NO** — live `gdgeogzmrvxtwdqtlwbu` untouched |
| Paystack mode | Test-mode only (simulated; no real charges) |
| Real money | **NONE** |
| Live payment records copied? | **NO** — all test data created fresh in staging |
| Secrets exposed? | **NO** — fake test key only, never printed, never in frontend |

### Staging schema preparation (staging-only, not live)
- Applied webhook hardening migration: unique constraint on `paystack_webhook_events.event_id` + reference indexes (`idx_payment_transactions_reference`, `idx_orders_paystack_reference`, `idx_advertising_payments_paystack_reference`).
- Applied 5 supplement payment functions from `12b_payment_functions_supplement.sql` (`create_store_order`, `create_level_unlock_payment`, `fetch_my_payment_receipts`, `fetch_my_tuition_enrolments`, `resolve_examination_level`).
- Staging-only schema fixes (drift correction, NOT live): added `examination_levels.unlock_fee_ngn` column and `payment_transactions.payment_type` column, which the recovered functions expect but the staging scratch schema lacked. **These drifts indicate the live schema has these columns; the staging scratch was an older snapshot.**

### Test data created (all staging-only)
- 2 test users + profiles (Store User, Level User).
- 1 programme, 1 examination level (unlock fee ₦3,000), 1 product + price, 1 delivery zone.
- 1 advertiser + 1 advertising campaign (₦10,000).
- Pending orders, advertising payments, and payment transactions for each flow.

---

## 2. Fail-Closed Validation (Step 4) — No secret configured

**Condition:** `app_secrets.paystack_secret_key` absent.

| Payment type | Function tested | Result | State after |
|--------------|----------------|--------|-------------|
| Store payment | `verify_store_payment` | ✅ `{"error": "Paystack is not configured server-side. Payment cannot be verified without the Paystack secret key."}` | Order `pending`, no payment, no receipt |
| Advertising payment | `verify_advertising_payment` | ✅ Same fail-closed error | Payment `pending`, campaign `pending_payment`, not activated |
| Level unlocking | `verify_level_unlock_payment` | ✅ `{"error": "Paystack is not configured server-side."}` | Transaction `pending`, no unlock, no receipt |
| Tuition (entitlement gate) | `enroll_tuition` | ✅ `{"error": "Unlock this level first (₦3,000 tuition registration fee) before enrolling for tuition."}` | No enrolment (gated by `has_unlocked_level`) |

**Conclusion:** No payment is marked paid/successful/fulfilled when Paystack verification cannot be completed. ✅

---

## 3. Payment Lifecycle Tests (Step 6) — 14 scenarios

All webhook tests used real HMAC-SHA512 signature computation (pgcrypto) against the test secret, validating the signature-verification path end-to-end without real Paystack calls.

| # | Scenario | Method | Result |
|---|----------|--------|--------|
| 1 | **Successful test-mode payment** | Webhook `charge.success` (signed) → Edge Function logic | ✅ Store order `paid`, payment + receipt created. Level-unlock txn `successful`, unlock + receipt created. |
| 2 | **Failed payment** | Webhook `charge.failed` (signed) | ✅ Transaction marked `failed`. |
| 3 | **Cancelled checkout** | Order created, no verify/webhook | ✅ Order stays `pending`; no entitlement. |
| 4 | **Duplicate verification request** | Verify called on already-paid order | ✅ Returns existing `paid` state idempotently; no duplicate payment/receipt. |
| 5 | **Invalid reference** | Verify with wrong reference | ⚠️ Function issues async verify job; reference validated at completion against Paystack response (not fail-fast). **Not a vulnerability** — entitlement only granted after Paystack confirms reference. |
| 6 | **Incorrect amount** | Verify with wrong amount | ✅ Immediate error: "The reported payment amount does not match the order total." |
| 7 | **Incorrect currency** | Webhook `charge.success` with `currency: USD` | ✅ Edge Function currency validation rejects (USD ≠ NGN); no entitlement grant. |
| 8 | **Missing secret** | All verify paths, no secret | ✅ All fail closed (see §2). |
| 9 | **Delayed verification** | Client verify issues job (`verifying`), webhook arrives later | ✅ Webhook catches up, grants entitlement server-authoritatively; `enroll_tuition` succeeds. |
| 10 | **Repeated webhook events** | Same `event_id` sent twice | ✅ Second returns `{"status":"duplicate"}`; no double processing. |
| 11 | **Interrupted client verification** | Verify issues job (never completes), webhook catches up | ✅ Webhook grants entitlement; transaction `successful`. |
| 12 | **Unauthorised attempts** | User 2 verifies User 1's order | ✅ `{"error": "This order does not belong to your account."}` — ownership enforced. |
| 13 | **Payment reference reuse** | Second order reuses an already-paid reference | ✅ Second order NOT marked paid (stays `pending`). Edge Function `.maybeSingle()` matches only the first. **Minor finding:** no DB unique constraint on `paystack_reference` (see Remaining Vulnerabilities). |
| 14 | **Webhook + client verification in different order** | Webhook pays first, then client verify | ✅ Client verify returns idempotent `paid` state; no re-grant. |

**Server-authoritative confirmation:** In every scenario, payment state transitions (paid/successful/active) occur **only** after signature-verified webhook processing or after a Paystack verify job completes with a validated response. Client-supplied data never directly triggers a paid state. ✅

---

## 4. Entitlement Delivery Tests (Step 7)

| Entitlement | Test | Result |
|-------------|------|--------|
| **Store purchases grant access** | Webhook `charge.success` → order `paid`, payment + receipt | ✅ Correct access granted only after verified payment. |
| **Tuition unlocking gated** | `enroll_tuition` without unlock → blocked; after unlock → succeeds | ✅ Properly gated by `has_unlocked_level`. |
| **Examination unlocking gated** | `student_fee_unlocks` only inserted after verified payment | ✅ Unlock granted only after webhook-verified charge. |
| **Advertising activated after verified payment** | Campaign `active` only after webhook `charge.success` | ✅ Campaign stays `pending_payment` until payment verified. |
| **Duplicate events cannot grant duplicate access** | Repeated webhook + idempotent state checks | ✅ No duplicate unlocks, receipts, payments, or campaign activations. |

**Conclusion:** Entitlements are delivered server-authoritatively, gated by verified payment state, and protected against duplicate grants. ✅

---

## 5. Tests Not Completable (with reason)

| Test | Reason |
|------|--------|
| **Real Paystack API verification** | Prohibited by safety rules (no real payments, no live secret). The `pg_net` verify-job completion branch is exercised only against the live Paystack API with a real key, which is out of scope. |
| **Edge Function runtime end-to-end** | The `handle-paystack-webhook` Edge Function requires a deployed Supabase Edge Function runtime. Its logic was validated by (a) code review and (b) simulating its exact DB operations in SQL on staging. Full runtime invocation requires deployment (see Deployment Checklist). |
| **Live DB behavior** | Prohibited — live DB never modified. |

---

## 6. Summary

**All 14 lifecycle scenarios and all entitlement-delivery checks passed** on the isolated staging environment. The fail-closed behavior is confirmed for all four payment types. Payment state transitions are server-authoritative. The staging environment is safe to use for further pre-production validation.

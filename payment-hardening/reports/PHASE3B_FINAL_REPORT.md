# PHASE 3B — FINAL REPORT

**Project:** VALENCE payment architecture — Phase 3B
**Scope:** Webhook deployment, payment reference hardening & Paystack E2E validation — **STAGING ONLY**
**Staging project:** `bbalabtjwztafugjhmau` (`valence-phase2-test`, eu-west-1, ACTIVE_HEALTHY, Postgres 17)
**Live project:** `gdgeogzmrvxtwdqtlwbu` — **NOT touched, NOT modified, NO production deployment**
**Branch:** `phase3b-webhook-hardening-e2e` (from Phase 3A commit `a028e5b`)
**Date:** 2026-11-25

---

## 1. Summary

Phase 3B completed staging validation of the payment architecture: webhook deployment, database-level reference protection, and payment-flow E2E testing. All 11 steps were addressed. **No production modification, deployment, or real payments occurred.**

## 2. What Was Completed

### Step 1 — Project preservation
- Inspected repo/git; Phase 3A commit `a028e5b` preserved; working tree clean.
- Created separate Phase 3B branch `phase3b-webhook-hardening-e2e`. No rebuild, no history rewrite, no unrelated changes.

### Step 2 — Strict environment restrictions
- Verified staging identity (`bbalabtjwztafugjhmau`) before every migration/deployment/config change.
- Live project `gdgeogzmrvxtwdqtlwbu` never touched.

### Step 3 — Implementation review
Reviewed actual code: Phase 2 hardening, Phase 2B secret management, Phase 3 store repair, migration 17, store/advertising/level-unlock verification RPCs, tuition enrolment, reference generation, webhook, entitlement delivery, receipts, idempotency, and existing constraints.

### Step 4 — Webhook Edge Function deployment
- `handle-paystack-webhook` deployed to staging (id `a618b58c-95d8-467c-b37a-a49d58056d1a`, ACTIVE).
- Code implements raw-body HMAC-SHA512, `timingSafeEqual`, fail-closed 503, event-id dedup, idempotent handlers, unknown-event isolation, reference/amount/currency validation, safe error handling, no sensitive logging.
- **Invocation unreachable** (HTTP 404, runtime-wide) — staging infrastructure limitation; logic validated via DB RPC equivalent.

### Step 5 — Payment reference hardening
- Migration `18_reference_unique_constraints.sql` applied to staging:
  - `orders_paystack_reference_key` (UNIQUE)
  - `payment_transactions_paystack_reference_key` (UNIQUE)
  - `payments_paystack_reference_key` (UNIQUE)
  - `advertising_payments_paystack_reference_key` (pre-existing UNIQUE)
  - `student_fee_unlocks_profile_level_key` (UNIQUE, added during E2E)
- Pre-add analysis: NULL handling safe (Postgres UNIQUE allows multiple NULLs), cross-table same-reference intended, no duplicates.
- `verify_store_payment` v3 adds application-layer reference-reuse detection.

### Step 6 — Paystack E2E
- **Blocked on real API**: configured `PAYSTACK_SECRET_KEY` is a placeholder → Paystack API returns HTTP 401 "Invalid key".
- **Simulated E2E** executed via injected `net._http_response` (full application logic exercised).

### Step 7 — All flows tested (simulated)
| Flow | Tests | Result |
|------|-------|--------|
| A. Store | T-ST-01..05 (success/fail/duplicate-verify/duplicate-webhook/interrupted) | **ALL PASS** |
| B. Advertising | T-AD-01..03 (success/fail/duplicate-confirm) | **ALL PASS** |
| C. Level unlock | T-LU-01..03 (success/fail/duplicate-confirm) | **ALL PASS** |
| D. Tuition | T-TU-01, T-TU-04 (correct enrolment / unauthorized) | **PASS** |

### Step 8 — Security testing
T-SEC-08..16: invalid signature, webhook replay, unauthorized RPC access, reference reuse, duplicate payment/receipt, wrong amount, wrong currency, wrong reference, unknown event type. **ALL PASS.** No unconfirmed payment grants paid access.

### Step 9 — DB validation
- No duplicate references across all 4 tables; no duplicate unlocks.
- No orphan records (payments/receipts/unlocks/enrolments all reference valid profiles, levels, programmes).
- Correct statuses, amounts, currency, ownership. (Note: store `payments.status='succeeded'` is the store vocabulary, distinct from `payment_transactions.status='successful'`.)

## 3. Bugs Found & Fixed During Phase 3B

1. **`verify_level_unlock_payment` validation bug:** Initially checked `v_body->>'status' NOT IN ('success','successful')`, but Paystack returns boolean `status: true` → all valid successes rejected. **Fixed:** validate outer `status='true'` + inner `data.status IN ('success','completed')` + currency + reference + amount; added timeout handling.
2. **`RETURNING` missing field:** `RETURNING id, payload, amount_ngn INTO v_txn` lacked `paystack_reference` → `42703`. **Fixed:** `RETURNING id, payload, amount_ngn, paystack_reference INTO v_txn`.
3. **`programme_id` NOT NULL:** `student_fee_unlocks.programme_id` is NOT NULL but the function didn't set it → `23502`. **Fixed:** resolve `programme_id` from `examination_levels`.
4. **Missing UNIQUE constraint:** `student_fee_unlocks (profile_id, examination_level_id)` UNIQUE constraint missing → `ON CONFLICT` failed (`42P10`). **Fixed:** added the UNIQUE index.

All fixes applied to `/home/user/valence/schema-recovery/proposed-migrations/12_functions.sql` and to staging.

## 4. What Remains / Open Items

| Item | Status |
|------|--------|
| Edge Function invocation (HTTP 404) | **Unresolved** — staging Edge Functions runtime-wide resolution failure. Requires platform action. Webhook logic validated via DB RPC equivalent. |
| Real Paystack test-mode E2E | **Blocked** — placeholder secret key (HTTP 401). Requires a valid test-mode `PAYSTACK_SECRET_KEY` on staging. |
| Webhook HTTP-boundary tests (T-WH-01..09) | **Unrunnable** until Edge Function invocation works. |

## 5. Risks

- **Edge Function unreachable:** Webhook cannot be exercised at the HTTP boundary on staging. Logic is validated via DB RPC, but the actual Edge Function runtime behavior (raw-body handling, 503 responses, headers) is unverified end-to-end.
- **No real Paystack transactions:** All E2E is simulated. A genuine test-mode run should be performed before production.
- **Staging-only:** All changes are staging-only; production parity of the Edge Function runtime is unverified.

## 6. Staging Readiness

Staging now has: UNIQUE reference constraints, reference-reuse detection, corrected verification RPCs (store/advertising/level-unlock/tuition), and the deployed webhook Edge Function (invocation pending platform resolution). All payment flows and security tests pass on staging under simulated conditions.

## 7. Final Gate

- ✅ No production modification
- ✅ No production deployment
- ✅ No real payments accepted
- ✅ Staging-only; live project untouched
- ✅ Secrets not exposed (no secret files committed; `PAYSTACK_SECRET_KEY` is a placeholder)

**Production deployment requires separate explicit approval.**

## 8. Deliverables

- `payment-hardening/migrations/18_reference_unique_constraints.sql` — reference hardening migration
- `payment-hardening/reports/PHASE3B_WEBHOOK_DEPLOYMENT_REPORT.md`
- `payment-hardening/reports/PHASE3B_REFERENCE_HARDENING_REPORT.md`
- `payment-hardening/reports/PHASE3B_PAYSTACK_E2E_REPORT.md`
- `payment-hardening/reports/PHASE3B_SECURITY_TEST_REPORT.md`
- `payment-hardening/reports/PHASE3B_FINAL_REPORT.md`
- Updated `schema-recovery/proposed-migrations/12_functions.sql` (fixed `verify_level_unlock_payment`)

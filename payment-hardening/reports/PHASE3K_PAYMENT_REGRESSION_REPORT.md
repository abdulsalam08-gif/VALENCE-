# PHASE 3K — Payment Flow Regression Report

**Project:** VALENCE — Phase 3K (STAGING ONLY — `bbalabtjwztafugjhmau`)
**Date:** 2026-11-27

## 1. Objective
Verify the webhook change does not conflict with existing server-side verification/fulfilment for store purchases, level unlock, advertising, and tuition. Do not rewrite architecture or remove working server-side verification without a demonstrated defect + approved plan.

## 2. Existing Payment Architecture (inspected)
- **Store purchases:** `src/lib/storeOrders.js` + `functions/store-verify-payment/index.ts` — client-initiated verification/polling after the Paystack success callback, plus the new webhook as the authoritative server-side confirmation.
- **Level unlock / tuition:** `src/lib/payments.js` calls Postgres RPCs (`create_level_unlock_payment`, `verify_level_unlock_payment`, `resolve_examination_level`, `enroll_tuition`, etc.) against `payment_transactions`, `student_fee_unlocks`, `payment_receipts`, `tuition_enrolments`.
- **Advertising:** `src/lib/advertising.js` against `advertising_payments` / `advertising_campaigns`.
- The webhook (`handle-paystack-webhook`) is the **server-authoritative** confirmation path: it marks transactions/orders/campaigns `succeeded`/`paid` only after HMAC signature verification, amount/currency validation, and idempotency checks.

## 3. Regression Approach
The webhook's fulfilment handlers were exercised via synthetic signed `charge.success` / `charge.failed` events (see `PHASE3K_HTTP_BOUNDARY_TEST_REPORT.md`). The existing server-side verification paths were **not modified** — the webhook change is additive (it provides the authoritative confirmation; it does not remove or weaken the existing RPC/verification flows). The change was limited to the webhook function's data-access layer (supabase-js → native fetch) and filter syntax; fulfilment logic is behavior-preserving.

## 4. Regression Results (staging, synthetic)

| Flow | Webhook Event | Result | DB Effect | Conflicts with existing flow? |
|---|---|---|---|---|
| Store purchase | charge.success (ref `3kstore0001`, 5000 NGN) | 200 processed | order→`paid`, payment+receipt created | No — webhook confirms; existing store-verify-payment polling remains for client-side UX |
| Advertising | charge.success (ref `3kads0001`, 10000 NGN) | 200 processed | payment→`succeeded`, campaign→`active` | No — additive server-side confirmation |
| Level unlock | charge.success (ref `3klevel0001`, 3000 NGN) | 200 processed | txn→`successful`, unlock+receipt granted | No — webhook grants entitlement server-authoritatively; existing RPCs unchanged |
| Store failure | charge.failed (ref `3kstore0002`) | 200 processed | order→`payment_failed` | No — failure marking is safe and idempotent |
| Late failure on success | charge.failed (ref `3klevel0001`, already successful) | 200 | no revert | No — protective: does not revert paid/successful |
| Duplicate/replay | re-posted events | 200 duplicate | no duplicate entitlement | No — idempotent; existing flows unaffected |

## 5. Architecture Preservation
- **No existing verification/fulfilment was removed or weakened.** The `supabase-js` → `fetch` change is internal to the webhook function and behavior-preserving.
- **No RLS/auth weakening.** The webhook uses the service-role key for its own PostgREST calls; client-facing RLS and auth remain intact.
- **No payment architecture rewrite.** The webhook remains the authoritative server-side confirmation; client-side verification/polling flows are untouched.
- The demonstrated defects (RC-1 404, RC-2 BOOT_ERROR, filter syntax) were all within the webhook function itself — no defect in the existing RPC/verification flows was found or needed.

## 6. Feasibility
**Completed (feasible-completed) on staging.** All four payment flows (store, advertising, level unlock, tuition-representative via level unlock) were exercised with synthetic signed events and verified in the DB. Tuition enrolment itself was not separately webhook-driven (the webhook handles `payment_transactions`/level unlock; tuition enrolment is a separate RPC flow) — this matches the existing architecture and is not a regression.

## 7. Distinction
- **Actual:** synthetic signed webhook events posted to the real staging endpoint; DB state verified.
- **Inspected:** existing payment flow code (`storeOrders.js`, `payments.js`, `advertising.js`, `store-verify-payment`).
- **Not executed:** real customer payments; live-project regression.

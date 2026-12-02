# PHASE 3F — LAUNCH-READINESS REPORT

**VALENCE — Comprehensive payment launch-readiness review (end-to-end)**
**Project:** staging `bbalabtjwztafugjhmau` (validated). **Live `gdgeogzmrvxtwdqtlwbu`:** NEVER touched.
**Date:** 2026-11-18 **Branch:** `phase3f-webhook-resolution-launch-readiness`
**Scope:** Payment architecture end-to-end. **Verified findings separated from assumptions and unresolved risks.**

---

## 1. Summary

The payment architecture is **substantially validated** on staging: genuine test-mode success + fulfilment for all four flows, strong server-side verification, sound webhook security (by inspection), and complete transaction integrity. **The primary launch blocker is the Supabase Edge Function gateway 404** (platform-level, unresolved), which prevents webhook HTTP-boundary validation. Production schema differences (staging-only additions) must be applied before the payment RPCs function on live. **Production deployment is NOT approved.**

## 2. Verified Findings (evidence-backed)

### 2.1 Payment Security — ✅ VERIFIED
- **Server-side verification is mandatory and fail-closed.** `verify_*` RPCs never mark paid without a real Paystack `/transaction/verify` response confirming `status: success`, `paid_at`, correct amount/currency/reference.
- **Wrong-amount verification rejected** before any Paystack call (store flow, Phase 3D).
- **No unconfirmed transaction grants access.** Abandoned transactions left orders pending with 0 payments/receipts/entitlements (validated Phase 3E/3F).
- **Secrets never exposed.** Paystack secret read from `app_secrets`/env, never printed/inlined/logged.

### 2.2 Server-Side Verification — ✅ VERIFIED
- All three verify RPCs (`verify_store_payment`, `verify_level_unlock_payment`, `verify_advertising_payment`) use `net.http_get` (Phase 3C fix) and validate: outer `status: true`, inner `data.status IN (success, completed)`, currency NGN, reference match, amount match (kobo).
- **Genuine test-mode success confirmed** for store, level-unlock, advertising (Phase 3E).

### 2.3 Webhook Security — ✅ VERIFIED (by code inspection)
- HMAC-SHA512 over **raw body bytes** (before JSON parsing) — covers exact signed bytes.
- **Constant-time** comparison (`timingSafeEqual`).
- **Fail-closed** (503) when secret absent; 401 for missing/invalid signature.
- **Dedup** by `event_id` (DB UNIQUE constraint on staging).
- **Idempotent** state transitions (re-checks current state before granting).
- Payment status from **signed Paystack payload**, not client-supplied.
- **Note:** runtime HTTP-boundary validation is **BLOCKED** by the gateway 404 (see Section 4). Security is verified by inspection, not by live HTTP test.

### 2.4 Transaction Integrity — ✅ VERIFIED
- Reference UNIQUE constraints (Phase 3B) prevent reference reuse on staging.
- Amount/currency/reference validation in verify RPCs.
- Idempotent fulfilment (no duplicate payments/receipts/entitlements on re-verify) — validated for store, level-unlock, advertising.

### 2.5 Duplicate Prevention — ✅ VERIFIED
- `student_fee_unlocks` UNIQUE (profile, level) prevents duplicate unlocks.
- `paystack_webhook_events` UNIQUE (event_id) prevents duplicate webhook processing (staging).
- Verify RPCs check existing payment/receipt before insert (idempotent).

### 2.6 Receipt Integrity — ✅ VERIFIED
- Receipts generated with unique `VLR-YYYYMMDD-XXXXXX` numbers.
- Idempotent (existing-receipt check before insert).
- Store receipts (`receipts`, order_id) and level-unlock receipts (`payment_receipts`, transaction_id) both validated.

### 2.7 Entitlement Integrity — ✅ VERIFIED
- Store: order_items linked to paid order.
- Level-unlock: `student_fee_unlocks` granted only after `successful` verification; `programme_id` resolved from `examination_levels`.
- Advertising: campaign activated only after `succeeded` verification.
- Tuition: enrolment granted only after level unlock (paid); non-unlocked enrolment rejected.

### 2.8 Payment Failure Handling — ✅ VERIFIED
- Abandoned transactions rejected (no access granted).
- `charge.failed` webhook handler marks orders/payments/transactions `failed` (by inspection).
- Verify RPCs set `failed` status on validation failures (non-success status, currency/reference/amount mismatch).

### 2.9 Retry Behaviour — ✅ VERIFIED (RPC path)
- Verify RPCs track in-flight `paystack_verify_job`; retry loop reads the job result and finalizes.
- Idempotent on retry (no duplicate fulfilment).

## 3. Assumptions

- **Webhook logic correctness** (dedup, idempotency, fulfilment handlers) is **verified by code inspection only** — not by live HTTP tests (blocked by gateway 404). The logic is correct by inspection, but live HTTP validation is pending.
- **Production schema** is assumed to match the live snapshot (`schema-recovery/live-schema-snapshot/`). The live snapshot is the source of truth for the staging-vs-live diff documented in `PHASE3F_PRODUCTION_SCHEMA_REVIEW.md`.
- **Paystack test-card behavior** (success card `4084 0840 8408 4081`, 3DS OTP `123456`) is based on Paystack's documented test-mode behavior.

## 4. Unresolved Risks (BLOCKERS / GAPS)

### 4.1 🔴 BLOCKER — Webhook HTTP-boundary validation not performed
- **Cause:** Supabase Edge Function gateway 404 (platform-level, unresolved; see `PHASE3F_SUPABASE_RESOLUTION_REPORT.md`).
- **Impact:** The canonical **async fulfilment path** (webhook) is **unverified at the HTTP boundary**. Signature validation, dedup, replay, and fulfilment handlers are verified by inspection only.
- **Mitigation:** synchronous verify RPCs remain functional (validated). Do not rely on webhook fulfilment to live until the gateway is resolved and HTTP tests pass.

### 4.2 🔴 BLOCKER — Production schema differences (staging-only additions)
- **Cause:** Phase 3C/3D/3B schema changes applied to staging only.
- **Impact:** On live, `verify_store_payment` (missing `orders.paystack_verify_job`) and `create_store_order` (missing `products.examination_level_id`) **would fail**. Reference UNIQUE constraints and webhook event_id UNIQUE are absent.
- **Mitigation:** apply the production migration (see `PHASE3F_PRODUCTION_SCHEMA_REVIEW.md`, `PHASE3F_DEPLOYMENT_PLAN.md`) before deployment. **Not applied.**

### 4.3 🟡 RISK — Webhook dedup race-safety on live
- **Cause:** `paystack_webhook_events.event_id` UNIQUE absent on live (present on staging).
- **Impact:** concurrent duplicate webhook events could double-process on live.
- **Mitigation:** apply migration 16 (event_id UNIQUE) before relying on webhook dedup.

### 4.4 🟡 RISK — No reconciliation process validated
- **Cause:** No automated reconciliation between Paystack and local payment records was tested.
- **Impact:** discrepancies between Paystack and local records could go undetected.
- **Mitigation:** implement/validate a reconciliation job (compare local payments/transactions against Paystack transaction list) before launch. **Not in scope of Phase 3F; recommended as a follow-up.**

### 4.5 🟡 RISK — Monitoring/logging not production-validated
- **Cause:** monitoring/alerting setup is planned (deployment plan Section 10) but not validated on live.
- **Mitigation:** confirm monitoring/alerting before launch.

## 5. Assessment Areas Summary

| Area | Status | Notes |
|---|---|---|
| Payment security | ✅ Verified | Fail-closed, server-side verification |
| Server-side verification | ✅ Verified | net.http_get, full validation |
| Webhook security | ✅ By inspection | HTTP validation BLOCKED (gateway 404) |
| Transaction integrity | ✅ Verified | UNIQUE constraints, validation |
| Duplicate prevention | ✅ Verified | UNIQUE + idempotency |
| Receipt integrity | ✅ Verified | Unique numbers, idempotent |
| Entitlement integrity | ✅ Verified | All 4 flows |
| Payment failure handling | ✅ Verified | Abandoned/failed rejected |
| Retry behaviour | ✅ Verified | Job tracking, idempotent |
| Reconciliation | 🟡 Not validated | Recommended follow-up |
| Monitoring | 🟡 Planned | Not production-validated |
| Logging | 🟡 Planned | Not production-validated |
| Secret management | ✅ Verified | Secrets in env/app_secrets, never exposed |
| Access control | ✅ Verified | Ownership checks, RLS |
| Production migration risks | 🔴 Blocker | Staging-only schema additions required |

## 6. Launch-Readiness Verdict

**NOT READY FOR PRODUCTION LAUNCH.**

**Blocking conditions for launch:**
1. **Supabase Edge Function gateway 404 must be resolved** and webhook HTTP-boundary tests must pass (signature, dedup, replay, fulfilment).
2. **Production schema migration must be applied** (columns, UNIQUE constraints, indexes) and validated.
3. **Production smoke tests** (test mode) must pass for all four flows.

**The payment architecture itself is sound and validated on staging** — the blockers are an external platform issue (webhook gateway) and the not-yet-applied production schema migration. Once the webhook gateway is resolved and the production migration is applied + validated, the payment system is expected to be launch-ready.

## 7. Test Classification

- **Verified:** payment security, server-side verification, transaction integrity, duplicate prevention, receipt/entitlement integrity, failure handling, retry (all backed by staging execution with genuine test-mode transactions or code inspection).
- **By inspection:** webhook security logic (HTTP validation blocked).
- **Assumptions:** webhook runtime behavior, production schema match to snapshot.
- **Unresolved/blocked:** webhook HTTP tests, production migration application, reconciliation, production monitoring.

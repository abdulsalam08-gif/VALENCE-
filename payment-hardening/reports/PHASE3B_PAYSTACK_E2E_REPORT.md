# PHASE 3B — PAYSTACK E2E REPORT

**Project:** VALENCE payment architecture — Phase 3B (staging only)
**Staging project:** `bbalabtjwztafugjhmau`
**Live project:** `gdgeogzmrvxtwdqtlwbu` — **NOT touched, NOT modified**
**Date:** 2026-11-25

## ⚠️ IMPORTANT — TEST MODE DISTINCTION

**No real Paystack transactions were executed.** The configured `PAYSTACK_SECRET_KEY` on staging is a **placeholder**; a direct call to the Paystack API (`GET https://api.paystack.co/transaction?per_page=1`) returned **HTTP 401 "Invalid key"**. Genuine test-mode transactions could not be performed.

All E2E tests below are **SIMULATED**: the Paystack verify response is injected into `net._http_response` for the scheduled `pg_net` job, and the verification RPC reads that injected response. This exercises the full application logic (RPC state transitions, validation, entitlement delivery, receipts, idempotency) without a live Paystack call. **These are NOT real Paystack transactions.**

**Test method:** Issue RPC (schedules `net.http_post` verify job → returns `verifying`) → capture `paystack_verify_job` ID → `UPDATE net._http_response SET status_code, content, timed_out, error_msg WHERE id = <job>` → call verify RPC again (retries, reads response, finalizes).

---

## FLOW A — STORE PURCHASE

| Test ID | Scenario | Expected | Actual | Pass/Fail |
|---------|----------|----------|--------|-----------|
| T-ST-01 | Successful payment | Order → `paid`, payment + receipt created | Order `30000001` `paid`, payment `c7e62e5a-...`, receipt `VLR-20261125-4753BB` | **PASS** |
| T-ST-02 | Failed payment | Rejected: "Transaction not found" | `{"error":"Paystack verification failed: Transaction not found"}` | **PASS** |
| T-ST-03 | Duplicate verify (already paid) | Idempotent: same payment/receipt, no duplicate | `status:paid`, same `payment_id` + `receipt_number` | **PASS** |
| T-ST-04 | Duplicate webhook | First `processed`, second `duplicate` | `processed` then `duplicate` | **PASS** |
| T-ST-05 | Interrupted checkout | Returns `verifying` (not paid) | `{"status":"verifying",...}` | **PASS** |

## FLOW B — ADVERTISING

| Test ID | Scenario | Expected | Actual | Pass/Fail |
|---------|----------|----------|--------|-----------|
| T-AD-01 | Successful advertising payment | Payment `succeeded`, campaign `active` | Campaign `ffff0000-...` `active`, ref `P3B-AD-001`, payment `succeeded` | **PASS** |
| T-AD-02 | Failed advertising payment | Rejected: "Transaction not found" | `{"error":"Paystack verification failed: Transaction not found"}` | **PASS** |
| T-AD-03 | Duplicate confirm | Idempotent: "Already verified" | `{"status":"ok","message":"Already verified","server_verified":true}` | **PASS** |

## FLOW C — EXAMINATION LEVEL UNLOCK

| Test ID | Scenario | Expected | Actual | Pass/Fail |
|---------|----------|----------|--------|-----------|
| T-LU-01 | Successful unlock | `unlocked`, unlock + receipt created | `status:unlocked`, unlock `a3eefd80-...`, receipt `VLR-20261125-08AA57` | **PASS** |
| T-LU-02 | Failed unlock | Rejected: "Transaction not found" | `{"error":"Paystack verification failed: Transaction not found"}` | **PASS** |
| T-LU-03 | Duplicate confirm | Idempotent: "already unlocked and verified" | `{"status":"unlocked","message":"This level is already unlocked and verified."}` | **PASS** |

**Bug found & fixed during Flow C (see Implementation Report):** `verify_level_unlock_payment` initially validated `v_body->>'status' NOT IN ('success','successful')`, but Paystack returns boolean `status: true`. Fixed to validate outer `status='true'` + inner `data.status IN ('success','completed')` + currency + reference + amount. Also added `programme_id` resolution from `examination_levels` (required by `student_fee_unlocks`).

## FLOW D — TUITION ENROLMENT

| Test ID | Scenario | Expected | Actual | Pass/Fail |
|---------|----------|----------|--------|-----------|
| T-TU-01 | Correct enrolment (level unlocked) | `enrolled`, enrolment created | `status:enrolled`, enrolment `e7c1d0eb-...` | **PASS** |
| T-TU-04 | Unauthorized enrolment (level not unlocked) | Rejected: unlock fee required | `{"error":"Unlock this level first (₦3,000 tuition registration fee) before enrolling for tuition."}` | **PASS** |

## Duplicate / Entitlement Verification

| Check | Result |
|-------|--------|
| Re-verify successful store order → payment/receipt counts unchanged | 1 payment, 1 receipt (no duplicate) |
| `student_fee_unlocks` — no duplicate `(profile_id, examination_level_id)` | 0 duplicates |
| `payment_receipts` — no duplicate receipts for a transaction | 0 duplicates |

## Conclusion

All four payment flows (Store, Advertising, Level Unlock, Tuition) **pass** their simulated E2E tests. The application logic for verification, validation, entitlement delivery, receipts, and idempotency is validated. **No real Paystack transactions were executed** — all tests are simulated via injected `net._http_response`. A genuine Paystack test-mode E2E run is blocked by the placeholder secret key and requires a valid test-mode `PAYSTACK_SECRET_KEY` to be configured on staging.

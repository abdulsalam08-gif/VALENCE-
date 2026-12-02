# PHASE 3K — HTTP-Boundary Test Report

**Project:** VALENCE — Phase 3K (STAGING ONLY — `bbalabtjwztafugjhmau`)
**Endpoint:** `https://bbalabtjwztafugjhmau.supabase.co/functions/v1/handle-paystack-webhook`
**Date:** 2026-11-27

## 1. Objective
Validate the webhook's HTTP boundary across 20 cases: valid/invalid/missing signature, malformed JSON, unknown/duplicate events, duplicate txn ref, valid success paths, invalid amount/currency/ref, replay, processing failure, retry, DB failure, safe errors, idempotent reprocessing, no-browser-auth access, and availability/monitoring. Synthetic events only; distinguish actual HTTP tests from simulated/inspected.

## 2. Methodology
- A Python harness (`payment-hardening/3k_http_test_matrix.py`) computed HMAC-SHA512 signatures over exact raw bodies using a known **test** secret set on staging (the real secret is not retrievable via the connector).
- Each case POSTed to the real staging endpoint and recorded HTTP status + response body + latency.
- Synthetic fulfilment rows (profile, advertiser, campaign, advertising_payment, orders, payment_transaction) were created to exercise the store/advertising/level-unlock fulfilment paths, then verified in the DB, then deleted.
- **Actual vs simulated:** every case that returned a status was a real HTTP request to the staging gateway. The events themselves are synthetic Paystack payloads. Case 18 (DB failure) was inspected, not forcibly executed.

## 3. Results Summary
**19 of 20 cases executed as actual HTTP tests; all passed with expected behavior. 1 case (DB failure) inspected, not executed.**

- **Signature gate:** invalid signature → 401; missing signature → 401; malformed JSON (valid sig) → 400; missing reference → 400. All correct, no sensitive data leaked.
- **Fulfilment (charge.success):** store order → `paid` + payment + receipt; advertising → payment `succeeded` + campaign `active`; level unlock → txn `successful` + unlock + receipt. All verified in DB.
- **Idempotency/dedup:** duplicate event_id → 200 "duplicate"; duplicate txn ref → "already paid; not re-granted"; replay/retry → 200 "duplicate". DB confirmed exactly 1 payment, 1 receipt, 1 unlock, 1 txn-receipt (no duplicates).
- **Amount/currency validation:** invalid amount and invalid currency → 200 with no entitlement granted (order NOT marked paid).
- **Failure handling:** charge.failed → order `payment_failed`; charge.failed on already-successful → no revert.
- **Reachability:** endpoint reachable with NO Supabase apikey (Paystack can POST directly); HMAC signature is the sole auth.
- **Availability:** 3 sequential POSTs all reachable, avg ~1.3s (well under 30s timeout).
- **Safe errors:** all error responses are generic; no stack traces, secrets, or internal state exposed (sensitive_leak=False).

## 4. DB State Verification (actual, post-test)
After the fulfilment cases ran, the DB was queried to confirm real state changes (not just HTTP 200s):
- `orders` (3kstore0001) → `paid`; `orders` (3kstore0002) → `payment_failed`.
- `payments` for `3kstore0001` → 1 row; `receipts` for the order → 1 row.
- `advertising_payments` → `succeeded`; `advertising_campaigns` → `active`.
- `payment_transactions` (3klevel0001) → `successful`; `student_fee_unlocks` → 1 row; `payment_receipts` → 1 row.
- `paystack_webhook_events` → 14 rows, all `processed=true`.

## 5. Defects Found & Fixed During Testing
1. **PostgREST filter syntax:** initial rewrite used `col=value`; PostgREST requires `col=eq.value`. This caused DB calls to fail (500). Fixed → all fulfilment cases then passed.
2. (RC-1/RC-2 were resolved before the matrix; see Diagnostic & Hosting Resolution reports.)

## 6. Cleanup
All synthetic test rows, 14 webhook events, and 3 diagnostic probe Edge Functions (`phase3k-route-probe`, `phase3k-boot-probe`, `phase3k-fetch-probe`) were deleted. The `paystack_webhook_events` table returned to empty; only the production `handle-paystack-webhook` function remains.

## 7. Distinction
- **Actual HTTP tests:** cases 1–17, 19, 20.
- **Inspected (not executed):** case 18 (DB failure).
- **Simulated payloads:** all events synthetic; no real Paystack deliveries.
- **Blocked:** none — all executable cases completed.

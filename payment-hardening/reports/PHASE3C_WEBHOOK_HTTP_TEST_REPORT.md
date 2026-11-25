# PHASE 3C — WEBHOOK HTTP-BOUNDARY TEST REPORT

**Project:** VALENCE payment architecture — Phase 3C (staging only)
**Staging project:** `bbalabtjwztafugjhmau`
**Live project:** `gdgeogzmrvxtwdqtlwbu` — **NOT touched**
**Date:** 2026-11-25
**Status:** HTTP-boundary testing **BLOCKED** by platform-level Edge Functions gateway 404. Webhook logic validated via DB RPC equivalent.

---

## 1. Objective

Once webhook invocation works, test the HTTP boundary: valid signature, invalid signature, tampered payload, duplicate webhook, unknown event type, incorrect reference/amount/currency, repeated delivery, failure handling, safe response codes. Distinguish synthetic webhook requests from genuine Paystack webhook events. Confirm webhook + RPC cannot grant duplicate entitlements.

## 2. Prerequisite — Webhook Invocation

Webhook HTTP-boundary testing requires the `handle-paystack-webhook` Edge Function to be invocable at `POST https://bbalabtjwztafugjhmau.supabase.co/functions/handle-paystack-webhook`.

**Result: NOT invocable.** The endpoint returns **HTTP 404** at the Supabase gateway (`sb-gateway-version: 1`, `content-length: 0`), despite the function being ACTIVE (v2, redeployed in Phase 3C). This is a **platform-level Edge Functions routing/provisioning failure**, fully documented in `PHASE3C_WEBHOOK_INVOCATION_REPORT.md`.

**Consequence:** All HTTP-boundary tests (T-WH-01..09) **could not be executed** against the live Edge Function endpoint. No speculative changes were made to force it (the root cause is external to the codebase).

## 3. Required HTTP-Boundary Tests (not runnable)

The following tests are defined but **blocked** until the platform routing issue is resolved:

| Test ID | Scenario | Expected | Status |
|---------|----------|----------|--------|
| T-WH-01 | Valid Paystack signature | `processed` / applied | BLOCKED (404) |
| T-WH-02 | Invalid signature | 401 "Invalid webhook signature." | BLOCKED (404) |
| T-WH-03 | Tampered payload | 401 (signature mismatch) | BLOCKED (404) |
| T-WH-04 | Duplicate webhook (same event_id) | `duplicate` | BLOCKED (404) |
| T-WH-05 | Unknown event type | `processed` "Webhook recorded." (no access grant) | BLOCKED (404) |
| T-WH-06 | Incorrect reference | No entitlement granted | BLOCKED (404) |
| T-WH-07 | Incorrect amount | No entitlement granted | BLOCKED (404) |
| T-WH-08 | Incorrect currency | No entitlement granted | BLOCKED (404) |
| T-WH-09 | Repeated delivery / failure handling | Idempotent, safe codes | BLOCKED (404) |

## 4. Equivalent Logic Validation (DB RPC)

The webhook's core logic is mirrored in the DB RPC `handle_paystack_webhook(p_body text, p_signature text) returns jsonb`. This was exercised in Phase 3B (and the logic is unchanged in Phase 3C). Results (DB RPC, not HTTP boundary):

| Test | Scenario | Result | Pass/Fail |
|------|----------|--------|-----------|
| Signature | Invalid signature | `{"error":"Invalid webhook signature."}` | PASS |
| Dedup | Valid signature, first delivery | `processed` "Charge success applied" | PASS |
| Replay | Same event_id replayed | `duplicate` "Webhook event already processed." | PASS |
| Unknown event | Unknown event type | `processed` "Webhook recorded." — transaction state unchanged (no access grant) | PASS |

**Distinction:** These are **DB RPC tests of the webhook logic**, not HTTP-boundary tests of the Edge Function. They validate the signature/dedup/isolation logic but do not exercise the Edge Function's raw-body handling, HTTP status codes, or runtime behavior at the HTTP boundary.

## 5. Webhook + RPC Duplicate-Entitlement Check

- The webhook handlers are idempotent: each `charge.success` handler re-checks the current state (`order.status='paid'`, `payment.status='succeeded'`, `txn.status='successful'`) before granting, and the `student_fee_unlocks` UNIQUE constraint (`profile_id, examination_level_id`) prevents duplicate unlocks.
- The RPC verification path is likewise idempotent (already-paid/successful returns the existing record without re-granting).
- **Conclusion:** Webhook and RPC verification cannot grant duplicate entitlements (logic-verified; HTTP-boundary confirmation blocked by the 404).

## 6. Synthetic vs Genuine Webhooks

- No **genuine Paystack webhook events** were received (webhook endpoint unreachable; no real payment was completed in test mode to trigger a `charge.success` webhook).
- The DB RPC tests use **synthetic test payloads** with HMAC signatures computed from the test secret — these are controlled test payloads, not genuine Paystack webhook deliveries.

## 7. Conclusion

Webhook HTTP-boundary testing is **blocked** by the platform-level Edge Functions gateway 404 (see Invocation Report). The webhook **logic** is validated via the equivalent DB RPC (signature rejection, dedup, unknown-event isolation, idempotent entitlement delivery). The Edge Function code is correct and preserved. No HTTP-boundary test results are claimed.

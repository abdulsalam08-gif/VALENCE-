# PHASE 3F — WEBHOOK HTTP VALIDATION REPORT

**VALENCE — Webhook HTTP-boundary testing**
**Project:** staging `bbalabtjwztafugjhmau`. **Live `gdgeogzmrvxtwdqtlwbu`:** NEVER touched.
**Date:** 2026-11-18 **Branch:** `phase3f-webhook-resolution-launch-readiness`
**Status:** **BLOCKED.** The Edge Function endpoint returns HTTP 404 (platform-level gateway issue). **No HTTP-boundary test was executed.** No test is claimed to have passed.

---

## 1. Summary

Webhook HTTP-boundary validation **could not be performed** because the `handle-paystack-webhook` Edge Function is **unreachable** (HTTP 404 on authenticated invocations — see `PHASE3F_SUPABASE_RESOLUTION_REPORT.md`). This is an **external dependency**: the tests below can only be executed once Supabase resolves the gateway routing/provisioning issue and the endpoint becomes accessible. **No test result below is claimed as passed.**

## 2. Blocking Condition

- Edge Function `handle-paystack-webhook` (ACTIVE v3, id `a618b58c-95d8-467c-b37a-a49d58056d1a`) returns **HTTP 404 (content-length: 0)** for authenticated `POST` requests.
- The gateway auth layer is active (401 without a valid apikey), but the route is absent (404 with a valid apikey).
- **Until the endpoint is reachable, no HTTP-boundary test can be executed.** RPC-based tests (used in Phase 3E for success-path completion) are **not** substituted for HTTP-boundary tests and are **not** claimed to validate the webhook.

## 3. Intended Test Matrix (to execute once the endpoint is accessible)

Each test below is **NOT executed** in Phase 3F. They are the required webhook HTTP-boundary tests, with the expected behavior based on the function source (`handle-paystack-webhook/index.ts`).

| # | Test | Method / Input | Expected (per function source) | Status |
|---|---|---|---|---|
| 1 | Valid Paystack signature | POST valid body + correct `X-Paystack-Signature` | 200 `processed` (or `duplicate`/`ignored`) | ⛔ BLOCKED |
| 2 | Invalid signature | POST valid body + wrong signature | 401 `{"error":"Invalid webhook signature."}` | ⛔ BLOCKED |
| 3 | Missing signature | POST valid body, no signature header | 401 `{"error":"Missing webhook signature."}` | ⛔ BLOCKED |
| 4 | Tampered request body | POST body altered after signing | 401 `{"error":"Invalid webhook signature."}` | ⛔ BLOCKED |
| 5 | Replay (duplicate event_id) | Resend same event_id | 200 `{"status":"duplicate",...}` (no re-processing) | ⛔ BLOCKED |
| 6 | Duplicate events (concurrent) | Simultaneous same event_id | DB UNIQUE on `event_id` prevents duplicate insert; one `processed`, one `duplicate` | ⛔ BLOCKED |
| 7 | Unknown event type | POST `event` not in charge.success/charge.failed | 200 `{"status":"processed","message":"Webhook recorded."}` | ⛔ BLOCKED |
| 8 | Wrong reference | `charge.success` with unmatched reference | 200 `processed` but no fulfilment (no matching order/payment) | ⛔ BLOCKED |
| 9 | Wrong amount | `charge.success` with mismatched amount | 200 `processed` but fulfilment handler returns null (no fulfilment) | ⛔ BLOCKED |
| 10 | Wrong currency | `charge.success` with non-NGN | 200 `processed` but `validateAmountCurrency` fails (no fulfilment) | ⛔ BLOCKED |
| 11 | Event processing failure (no secret) | POST with secret unset | 503 `{"error":"Paystack webhook verification is not configured."}` | ⛔ BLOCKED |
| 12 | Retry behaviour | Resend after a transient failure | Idempotent — no duplicate fulfilment | ⛔ BLOCKED |
| 13 | Idempotency | Repeat a successful charge.success | `duplicate` on re-delivery; entitlement not re-granted | ⛔ BLOCKED |
| 14 | Appropriate payment fulfilment | Valid `charge.success` for store/level/advertising | Correct fulfilment (order paid / unlock granted / campaign activated) | ⛔ BLOCKED |
| 15 | Wrong HTTP method | GET request | 405 `{"error":"Method not allowed."}` | ⛔ BLOCKED |
| 16 | Invalid JSON payload | POST non-JSON body with valid sig | 400 `{"error":"Invalid webhook payload."}` | ⛔ BLOCKED |

## 4. How Each Test Will Be Executed (once accessible)

For each test, the HTTP request will be sent to `https://bbalabtjwztafugjhmau.supabase.co/functions/handle-paystack-webhook` with a valid `apikey`. The HMAC-SHA512 signature will be computed over the **exact raw body bytes** using the Paystack test secret (read server-side, never printed), matching Paystack's signing method. The actual HTTP status and response body will be recorded as evidence. **No test will be claimed as passed unless the actual HTTP response is observed.**

## 5. What WAS Validated (non-HTTP, for context only)

These are **not** webhook HTTP-boundary tests and are **not** claimed to validate the webhook:
- **Code inspection** of `handle-paystack-webhook/index.ts`: HMAC-SHA512 over raw body, constant-time `timingSafeEqual`, fail-closed 503 when secret absent, missing-signature 401, invalid-signature 401, dedup by `event_id`, idempotent state transitions, amount/currency validation. The logic is correct by inspection.
- **RPC-based success-path completion** (Phase 3E): store/level-unlock/advertising/tuition fulfilment via the `verify_*` RPCs (real Paystack responses). These validate the **verify path**, **not** the webhook HTTP path.

## 6. Remaining Risk (Unresolved)

- **The webhook (canonical async fulfilment path) is unverified at the HTTP boundary.** If deployed to live before the gateway issue is resolved, webhook-based fulfilment may not process, leaving payments dependent on the synchronous verify RPC.
- The webhook dedup relies on the `paystack_webhook_events.event_id` UNIQUE constraint (present on staging, **absent on live** — see production schema review). This must be applied to live for race-safe dedup.

## 7. Test Classification

- **Blocked (external dependency):** all 16 HTTP-boundary tests — blocked by the platform-level 404.
- **Code inspection:** webhook function logic reviewed — correct by inspection (not a substitute for HTTP tests).
- **NOT claimed:** no webhook HTTP test passed. RPC tests are not substituted for webhook HTTP tests.

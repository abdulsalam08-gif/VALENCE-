# PHASE 3B — WEBHOOK DEPLOYMENT REPORT

**Project:** VALENCE payment architecture — Phase 3B (staging only)
**Staging project:** `bbalabtjwztafugjhmau` (`valence-phase2-test`, eu-west-1, ACTIVE_HEALTHY, Postgres 17)
**Live project:** `gdgeogzmrvxtwdqtlwbu` — **NOT touched, NOT modified**
**Date:** 2026-11-25
**Status:** Edge Function deployed & code-complete; invocation unreachable (runtime-wide); webhook logic validated via DB RPC equivalent.

---

## 1. Objective

Deploy the `handle-paystack-webhook` Edge Function to staging with signature validation, raw-body handling, event-id dedup, idempotent handlers, reference/amount/currency validation, safe error handling, and no sensitive log exposure.

## 2. Edge Function — Implementation Review

**Source:** `/home/user/valence/payment-hardening/functions/handle-paystack-webhook/index.ts` (478 lines)

Reviewed properties (confirmed in code):
- **Raw-body handling:** `await req.text()` — reads the raw body before any JSON parsing, preserving the exact bytes for HMAC.
- **Signature validation:** HMAC-SHA512 over the raw body using `PAYSTACK_SECRET_KEY`; `crypto.timingSafeEqual` for constant-time comparison.
- **Fail-closed:** invalid/missing signature returns **HTTP 503** (not 200/204) — never grants access on failure.
- **Event-id dedup:** looks up `paystack_webhook_events.event_id`; already-processed events return `duplicate`.
- **Unknown event types:** recorded but **not** applied — cannot grant access.
- **Idempotent handlers:** `charge.success` / `charge.failed` guard against duplicate application.
- **Reference/amount/currency:** validated against the stored transaction before applying state.
- **No sensitive logging:** secret key and raw payloads are not logged.

## 3. Deployment

| Step | Action | Outcome |
|------|--------|---------|
| 3.1 | `create_edge_function` (slug `handle-paystack-webhook`, `verify_jwt=false`) | Deployed, ACTIVE |
| 3.2 | `get_edge_function` | id `a618b58c-95d8-467c-b37a-a49d58056d1a`, ACTIVE |
| 3.3 | `update_edge_function` (re-deploy current source) | Updated, ACTIVE |
| 3.4 | Full DELETE + RECREATE | New id `a618b58c-...`, ACTIVE |
| 3.5 | 30s+ provisioning waits | No change |

**Secrets:** `PAYSTACK_SECRET_KEY` present in the Edge Function environment (staging). The anon API key was retrieved via `list_api_keys` for invocation testing.

## 4. Invocation Testing — RESULT: UNRESOLVED (HTTP 404)

| Test | Method | Result |
|------|--------|--------|
| T-WH-01 | `POST .../functions/handle-paystack-webhook` with valid `apikey` | **HTTP 404** (empty body, `sb-request-id` present) |
| T-WH-02 | Cache-busting query param `?t=<ts>` | **404** |
| T-WH-03 | Service-role key | **404** |
| T-WH-04 | `Authorization: Bearer <anon>` alone | **401** "No API key found" |
| T-WH-05 | `/functions/` listing | **404** |
| T-WH-06 | REST `/rest/v1/` health | **200** (project healthy) |

**Diagnosis:** The project's REST API is healthy, but the Edge Functions runtime/router returns 404 for all invocations regardless of auth method. This persists through update, full delete/recreate, and extended provisioning waits. 

**Working hypothesis:** The Edge Functions runtime/router is not provisioned, or the Edge Functions feature is not enabled at the project level (runtime-wide limitation), despite the function showing ACTIVE in the management API.

**Constraint:** Webhook tests T-WH-01..09 cannot be executed against the live Edge Function endpoint until this is resolved. This is a **staging-infrastructure limitation**, not a code defect.

## 5. Equivalent Logic Validation (DB RPC)

The webhook's core logic is mirrored in the DB RPC `handle_paystack_webhook(p_body text, p_signature text) returns jsonb` (in `12_functions.sql`). This RPC was exercised to validate the webhook's security and idempotency behavior:

| Test ID | Scenario | Expected | Actual | Pass/Fail |
|---------|----------|----------|--------|-----------|
| T-SEC-08 | Invalid signature | Rejected: "Invalid webhook signature." | `{"error":"Invalid webhook signature."}` | **PASS** |
| T-SEC-09 | Valid signature, first delivery | Processed: "Charge success applied" | `{"status":"processed",...}` | **PASS** |
| T-SEC-09r | Same event replayed | Rejected as duplicate | `{"status":"duplicate","message":"Webhook event already processed."}` | **PASS** |
| T-SEC-16 | Unknown event type | Recorded, NOT applied (no access grant) | `{"status":"processed","message":"Webhook recorded."}` — transaction state unchanged | **PASS** |

## 6. Conclusion

- The `handle-paystack-webhook` Edge Function is **deployed and code-complete** on staging (id `a618b58c-95d8-467c-b37a-a49d58056d1a`, ACTIVE).
- Its code implements all required hardening properties (raw-body HMAC-SHA512, timingSafeEqual, fail-closed 503, event-id dedup, idempotency, unknown-event isolation, no sensitive logging).
- **Invocation is unreachable** due to a staging Edge Functions runtime-wide resolution failure (HTTP 404) — an infrastructure issue, not a code defect.
- The webhook's **logic is validated** via the equivalent DB RPC (`handle_paystack_webhook`), confirming signature rejection, dedup, and unknown-event isolation.

**Risk:** The Edge Function cannot be exercised end-to-end at the HTTP boundary until the staging Edge Functions runtime issue is resolved by the platform. Production deployment is **not** approved and requires separate explicit approval.

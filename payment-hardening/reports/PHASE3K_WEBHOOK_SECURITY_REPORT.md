# PHASE 3K — Paystack Webhook Security Report

**Project:** VALENCE — Phase 3K (STAGING ONLY — `bbalabtjwztafugjhmau`)
**Date:** 2026-11-27
**Function:** `handle-paystack-webhook` (Edge Function, `/functions/v1/handle-paystack-webhook`)

## 1. Scope
Validate the webhook's security model: raw-body HMAC verification, timing-safe compare, rejection of missing/invalid signatures, payload/reference/amount/currency validation, dedup, idempotency, replay protection, unknown-event isolation, safe errors, no sensitive logging, DB transaction integrity, and service-role boundaries. Confirm no unresolved critical webhook vulnerability.

## 2. Security Controls (implemented & inspected)

| Control | Implementation | Status |
|---|---|---|
| Raw-body HMAC-SHA512 | `computeHmac(rawBody, secretKey)` over `req.text()` **before** JSON parsing — covers exact signed bytes | ✅ Implemented |
| Signature header | Reads `X-Paystack-Signature` (case-insensitive) | ✅ Implemented |
| Missing signature rejection | Returns 401 "Missing webhook signature." | ✅ Validated (test 3) |
| Invalid signature rejection | Constant-time compare; returns 401 "Invalid webhook signature." | ✅ Validated (test 2) |
| Timing-safe compare | `timingSafeEqual` — XOR-diff over equal-length byte arrays; rejects length mismatch | ✅ Implemented |
| Fail-closed on missing secret | If `PAYSTACK_SECRET_KEY` absent/short → 503 before any state transition | ✅ Implemented |
| Payload validation | `event_id` + `event` required; `reference` required → 400 otherwise | ✅ Validated (tests 12) |
| Amount/currency validation | `validateAmountCurrency` checks kobo amount == expected_ngn*100 and currency == NGN; mismatch → no entitlement granted | ✅ Validated (tests 10, 11) |
| Dedup by event_id | Pre-check `paystack_webhook_events` by `event_id`; duplicate → 200 "duplicate" | ✅ Validated (tests 6, 13, 15) |
| Idempotent state transitions | Each handler re-checks current state before granting (e.g., `order.status==='paid'` → no re-grant; `txn.status==='successful'` → no re-grant) | ✅ Validated (test 7; DB verified 1 payment/receipt/unlock, no duplicates) |
| Replay protection | Same `event_id` re-posted → "duplicate"; re-processing does not re-grant | ✅ Validated (tests 6, 13, 15) |
| Unknown-event isolation | Non-`charge.success`/`charge.failed` events recorded only, no state change | ✅ Validated (test 5) |
| Safe errors | Catch block returns generic 500 "Webhook processing error." — no stack trace, secret, or internal state exposed | ✅ Validated (test 19, sensitive_leak=False) |
| No sensitive logging | Secret read from env only; never logged/printed/returned; error responses are generic | ✅ Inspected |
| Service-role boundary | Function uses `SUPABASE_SERVICE_ROLE_KEY` only for PostgREST calls to its own tables; no client-supplied status is trusted | ✅ Inspected |
| No client-trusted payment status | Payment status taken from the **signed** Paystack payload, never from frontend/callback | ✅ Inspected |
| Late-failed-event safety | `charge.failed` does not revert an already-`paid`/`successful` transaction | ✅ Validated (test 17) |

## 3. Validation Method
The controls above were validated via the 20-case HTTP-boundary test matrix (see `PHASE3K_HTTP_BOUNDARY_TEST_REPORT.md` and `PHASE3K_TEST_MATRIX.md`). Signatures were computed against a known **test** secret set on staging for validation (the real secret value is not retrievable via the connector). All security-negative cases (invalid/missing signature, malformed JSON, missing reference) returned the correct rejection codes with no sensitive data in the responses.

## 4. Confirmed Vulnerabilities
**None unresolved.** Two defects were found and fixed during Phase 3K (both were availability/integrity defects, not authentication bypasses):
- **RC-1 (404):** URL path missing `/v1/` → endpoint unreachable (availability). Fixed.
- **RC-2 (503 BOOT_ERROR):** `supabase-js` import failed to boot (availability). Fixed via native `fetch`.
- **Filter-syntax defect:** PostgREST `eq.` prefix missing → DB calls failed with 500 (integrity/availability). Fixed.

None of these allowed an unauthenticated state transition. The signature gate is the sole authentication and is enforced before any processing.

## 5. Residual Security Considerations
- The endpoint is **public-reachable** (no Supabase apikey required at `/functions/v1/`). This is intentional and correct for a webhook receiver — **authentication is the HMAC signature**, not Supabase auth. A forged request cannot pass signature validation.
- The function uses the **service-role key** internally. The key is read from the function environment (not exposed to clients) and is never returned in responses. Service-role access is bounded to the function's own PostgREST calls.
- **Secret handling caveat:** the staging `PAYSTACK_SECRET_KEY` was set to a test value for validation. The real staging secret must be restored by the operator (see `PHASE3K_REMAINING_RISKS.md`). If the real secret is not restored, signature validation will fail for real Paystack deliveries (fail-closed — no payments confirmed, but webhooks will be rejected).

## 6. Distinction
- **Actual:** all 20 HTTP-boundary tests (real requests to staging).
- **Inspected:** source code review of all security controls.
- **Not executed:** forcing a real DB failure (would risk data integrity); no real Paystack deliveries.

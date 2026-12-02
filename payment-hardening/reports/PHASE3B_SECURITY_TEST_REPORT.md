# PHASE 3B — SECURITY TEST REPORT

**Project:** VALENCE payment architecture — Phase 3B (staging only)
**Staging project:** `bbalabtjwztafugjhmau`
**Live project:** `gdgeogzmrvxtwdqtlwbu` — **NOT touched, NOT modified**
**Date:** 2026-11-25
**Method:** Simulated (injected `net._http_response`) and DB RPC — no real Paystack transactions.

---

## Test Results

| Test ID | Scenario | Expected | Actual | Pass/Fail |
|---------|----------|----------|--------|-----------|
| T-SEC-08 | Invalid webhook signature | Rejected: "Invalid webhook signature." | `{"error":"Invalid webhook signature."}` | **PASS** |
| T-SEC-09 | Webhook replay (same event_id, valid sig) | First `processed`, replay `duplicate` | `processed` then `duplicate` | **PASS** |
| T-SEC-10 | Unauthorized RPC access (attacker verifies buyer's order) | Rejected: "Order not found." (ownership enforced) | `{"error":"Order not found."}` | **PASS** |
| T-SEC-11 | Reference reuse (paid ref reused on new order) | Rejected: "This payment reference is already associated with another order." | Rejected with same message | **PASS** |
| T-SEC-12 | Duplicate payment/receipt (re-verify successful order) | Idempotent — no duplicate payment/receipt | Same `payment_id`/`receipt_number`; counts unchanged (1/1) | **PASS** |
| T-SEC-13 | Wrong amount (Paystack returns 9999999 vs expected 10000000) | Rejected: "Paystack amount mismatch." | `{"error":"Paystack amount mismatch."}` | **PASS** |
| T-SEC-14 | Wrong currency (Paystack returns USD vs NGN) | Rejected: "Paystack currency mismatch." | `{"error":"Paystack currency mismatch."}` | **PASS** |
| T-SEC-15 | Wrong reference (Paystack returns WRONG-REF vs expected) | Rejected: "Paystack reference mismatch." | `{"error":"Paystack reference mismatch."}` | **PASS** |
| T-SEC-16 | Unknown webhook event type | Recorded, NOT applied — no access grant | `{"status":"processed","message":"Webhook recorded."}` — transaction state unchanged | **PASS** |

## Additional Security Properties (verified in code review)

| Property | Verified |
|----------|----------|
| Fail-closed on invalid signature (HTTP 503, no access grant) | YES (Edge Function + DB RPC) |
| Constant-time signature comparison (`timingSafeEqual`) | YES |
| Event-id dedup prevents webhook replay granting duplicate entitlements | YES (T-SEC-09) |
| Unknown event types cannot grant access | YES (T-SEC-16) |
| Reference/amount/currency validated before entitlement delivery | YES (T-SEC-13/14/15) |
| Ownership enforced (RPC scoped to `auth.uid()`'s profile) | YES (T-SEC-10) |
| Reference reuse blocked at DB + application layer | YES (T-SEC-11) |
| No secret logging / no sensitive data in logs | YES (code review) |
| No unconfirmed payment grants paid access (entitlement only after validation) | YES |

## Notes

- **Missing-secret scenario:** `verify_*` RPCs return `"Paystack is not configured server-side."` when `paystack_secret_key` is absent/too short — fail-closed, no access grant.
- **Delayed/interrupted verification:** returns `verifying` (not paid/unlocked) until a valid response is read; timeout clears the job and returns a retry prompt, never granting access.
- **Webhook HTTP-boundary testing:** The Edge Function endpoint could not be invoked (HTTP 404, runtime-wide — see Webhook Deployment Report). Webhook signature/dedup/isolation logic was validated via the equivalent DB RPC `handle_paystack_webhook`.

## Conclusion

All security tests **pass**. No unconfirmed payment grants paid access; invalid signatures, replays, reference reuse, wrong amount/currency/reference, unauthorized access, and unknown event types are all correctly rejected. Defense-in-depth (DB UNIQUE constraints + application-layer validation + idempotent handlers) is effective.

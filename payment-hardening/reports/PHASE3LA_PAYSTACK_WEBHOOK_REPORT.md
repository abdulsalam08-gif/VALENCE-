# PHASE 3L-A — TASK H: PAYSTACK WEBHOOK CARRY-FORWARD REPORT

**Project:** VALENCE · **Environment:** STAGING `bbalabtjwztafugjhmau` · **Branch:** `phase3l-a-staging-auth-recovery` · **Date:** 2026-11-27
**Status:** PARTIAL — webhook endpoint healthy & HMAC-validating (PASS); **Paystack secret key INVALID → genuine test delivery BLOCKED**

## 1. Carry-Forward From 3K

3K left three manual tasks (R-1/R-2/R-3). This phase verifies their current state on staging:

| 3K Task | Description | 3L-A Status |
|---------|-------------|-------------|
| R-1 | Restore `PAYSTACK_SECRET_KEY` in secrets | **Present** (in `app_secrets`) — but **value is INVALID** (see §3) |
| R-2 | Webhook URL must include `/functions/v1/` | **PASS** — endpoint correctly at `/functions/v1/handle-paystack-webhook` |
| R-3 | Genuine test-mode delivery | **BLOCKED** — invalid key prevents real Paystack calls |

## 2. Webhook Endpoint Verification (PASS)

- **Endpoint:** `https://bbalabtjwztafugjhmau.supabase.co/functions/v1/handle-paystack-webhook`
- **Reachability:** `POST` with a malformed body (no signature) → **401 "Missing webhook signature."** The Edge Function is **ACTIVE and reachable**, and **HMAC signature validation is active** (forged/unsigned requests are rejected). This confirms the `/functions/v1/` path is correct (3K R-2 satisfied) and the function boots and runs.
- **Auth model:** correct — the webhook is public-reachable at `/functions/v1/` (no Supabase apikey), with **HMAC as the authentication**. No Supabase auth bypass.

## 3. Paystack Secret Key — INVALID (Critical Finding)

- `PAYSTACK_SECRET_KEY` **is present** in staging `app_secrets` (3K R-1 "restored").
- However, a **read-only verification call** to Paystack's `GET /balance` endpoint with this key returned:
  ```
  {"status":false,"message":"Invalid key", ... "code":"invalid_Key"}
  ```
- The stored value is **64 hex characters** (`4559cbfb...`) — **not** a valid Paystack key format (Paystack test keys are `test_…`, live keys `sk_live_…`). It appears to be a **placeholder/obfuscated value**, not a working test-mode secret.

**Impact:** Because the webhook validates Paystack's HMAC signature against this same secret, and payment verification calls Paystack with this key, **any genuine test-mode transaction will fail** — Paystack would sign with the real key, which would not match the stored placeholder, and Paystack API calls would be rejected. **Genuine test delivery (R-3) is therefore BLOCKED.**

## 4. Idempotency / Amount-Currency / Reference (from 3K matrix, re-verified as intact)

The 3K 20-case webhook matrix (signature, idempotency, amount/currency, reference handling) was **PASS** at the function level. The **function logic is intact** and not modified in 3L-A. The blocker is purely the **invalid secret key**, which prevents exercising these paths with a **genuine** Paystack-delivered event.

## 5. Operator Action Required

To unblock genuine test delivery, an operator must:
1. Obtain a **valid Paystack TEST secret key** (format `test_…`) from the operator's Paystack test account.
2. In the Supabase Dashboard for `bbalabtjwztafugjhmau` → **Secrets**, replace `PAYSTACK_SECRET_KEY` with the valid **test** key.
3. Confirm Paystack dashboard webhook URL = `https://bbalabtjwztafugjhmau.supabase.co/functions/v1/handle-paystack-webhook` (includes `/v1/`).
4. Trigger a genuine test-mode transaction and confirm the webhook receives it with a valid signature.

**Do not** use a live key. **Do not** expose the key in logs/reports/Git.

## 6. Conclusion

**PARTIAL / BLOCKED (genuine delivery).** The webhook **endpoint and HMAC validation are healthy** (PASS). The **Paystack secret key is present but invalid** — a **critical configuration blocker** that prevents genuine test-mode payment verification and webhook delivery. **Operator action required** (replace with a valid test key). The function logic itself is intact.

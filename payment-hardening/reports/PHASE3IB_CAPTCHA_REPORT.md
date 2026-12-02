# Phase 3I-B — Task 8: CAPTCHA Report

**Project:** Staging `bbalabtjwztafugjhmau` — STRICTLY staging.
**Branch:** `phase3i-b-auth-infrastructure-activation`
**Date:** 2026-11-18
**Status:** **Not enabled. Credentials unavailable. Implementation design documented; manual config steps provided (not claimed as implemented).**

## Objective
Implement server-side CAPTCHA validation for login/signup: secret server-side,
reject invalid/expired tokens, safe failure handling, no frontend-only, no
fake CAPTCHA. If credentials are unavailable, prepare the implementation and
document the manual config.

## Current state (re-confirmed via `get_auth_config`)
- CAPTCHA: **off**
- CAPTCHA secret: **none**

No CAPTCHA provider credentials are configured on the project.

## Tooling limitation
`update_auth_config` **cannot** enable CAPTCHA or set a CAPTCHA secret. CAPTCHA
on Supabase is configured via the Auth panel (provider + site key + secret) or
via the GoTrue config — not exposed through the available connector. **Manual
Supabase dashboard configuration is required.**

## Implementation design (prepared — not deployed)
When CAPTCHA is enabled, the correct pattern is **server-side validation**:

1. **Provider selection:** e.g., Turnstile (Cloudflare) or reCAPTCHA (Google).
2. **Secret server-side:** the provider **secret key** is stored in Supabase
   secrets (never in frontend / never in reports). The **site key** is public
   and used only by the frontend widget.
3. **Frontend:** render the CAPTCHA widget; obtain a **token**.
4. **Server-side validation (required):** the token is verified by the
   **backend/Edge** against the provider's verification endpoint **using the
   secret**. The client-supplied token is **never trusted** on its own.
5. **Reject invalid/expired:** if the provider returns invalid/expired/
   already-used, the login/signup is **rejected**.
6. **Safe failure handling:** if the verification endpoint is unreachable,
   fail **closed** (reject) for CAPTCHA-gated actions to avoid abuse, or
   fail-open only with explicit risk acceptance — prefer fail-closed for
   login to prevent credential stuffing.
7. **No frontend-only:** a frontend-only "CAPTCHA" that the client can bypass
   is **not** acceptable. Validation must be server-side.
8. **No fake CAPTCHA:** no self-rolled "type these characters" that the client
   validates itself.

## Manual config steps (document, do not claim implemented)
1. Obtain a CAPTCHA provider account and generate a **site key** + **secret**.
2. In Supabase: Auth → Authentication → CAPTCHA → enable, set provider, enter
   site key + secret (secret stored server-side).
3. Add the CAPTCHA widget to the login/signup forms (frontend, site key only).
4. Ensure GoTrue validates the token server-side before issuing a session.

## Interaction with rate limiting
CAPTCHA and the login rate-limit hook (3I-A) are **complementary** controls:
- Rate limiting (IP/account window) throttles high-volume attempts.
- CAPTCHA adds per-attempt proof-of-work, raising the cost of automated
  credential stuffing.
- Both are server-side; neither is frontend-only. If CAPTCHA is enabled, the
  rate-limit hook still applies as the coarse throttle.

## Status disclosure
CAPTCHA is **NOT implemented** and **NOT enabled**. This report documents the
design and the manual steps required. **No false claim of implementation is
made.**

## Security note
No CAPTCHA secrets, site keys, or tokens exposed. Any future secret must be
stored in Supabase secrets, never in frontend or reports.

# PHASE 3L-A — TASK B: AUTHENTICATION FUNCTIONAL TEST REPORT

**Project:** VALENCE · **Environment:** STAGING `bbalabtjwztafugjhmau` (`valence-phase2-test`) · **Branch:** `phase3l-a-staging-auth-recovery` · **Date:** 2026-11-27
**Status:** PASS (auth flows functional) — with documented rate-limit and stateless-JWT caveats

## 1. Test Precondition

TASK A confirmed SMTP is **not configured** on staging (all SMTP fields null, no SMTP secrets). Email verification therefore cannot complete automatically. To exercise authenticated flows, a working authenticated session was established **without weakening any control**:

- Created a user via **GoTrue `POST /auth/v1/signup`** (GoTrue generates the bcrypt hash internally — the correct path).
- Marked the user confirmed via SQL `UPDATE auth.users SET email_confirmed_at = now()` **only to simulate the email-verification outcome** that SMTP would otherwise deliver. **No RLS/auth logic was modified.**

> **CRITICAL INSIGHT (resolved):** SQL-inserted bcrypt hashes (even `$2a$12$`, length 60, locally verifiable) are **REJECTED** by GoTrue login (`invalid_credentials`). GoTrue signup-created users log in successfully. **Do not attempt SQL-inserted password login.** This is a GoTrue-internal hash-handling behavior, not a schema defect.

**Working test user:**
- `id`: `409d1b37-11af-4cb9-99cc-3ae41a74c5bb`
- `email`: `phase3la.gotrue.1795805720@gmail.com`
- Auth token saved to `/tmp/3la_token.txt` (session token, 1050 chars)

## 2. Auth Functional Test Matrix

| # | Test | Expected | Actual | Status |
|---|------|----------|--------|--------|
| A-01 | Fetch own profile with access token | 200 + profile | 200, profile returned | PASS |
| A-02 | Update own profile (display_name) | 204 | 204, updated | PASS |
| A-03 | Login with incorrect password | 400 invalid_credentials | 400 invalid_credentials | PASS |
| A-04 | Login with unknown email | 400, non-enumerable | 400 invalid_credentials (same error) | PASS |
| A-05 | Login unverified (email_confirmed_at NULL) | 400 email_not_confirmed | 400 email_not_confirmed | PASS |
| A-06 | Signup with invalid email format | 400 validation_failed | 400 validation_failed | PASS |
| A-07 | Duplicate-email signup | (finding) | Created a **2nd unconfirmed user** | FINDING |
| A-08 | Password recovery request | email sent | 429 over_email_send_rate_limit | BLOCKED-rate-limit |
| A-09 | Recovery request for unknown email | 200, non-enumerable | 200 `{}` (no user enumeration) | PASS |
| A-10 | Second recovery request | email sent | 429 over_email_send_rate_limit | BLOCKED-rate-limit |
| A-11 | Session persistence (re-use token) | 200 | 200, token valid | PASS |
| A-12 | Role-escalation: read `admin_role_assignments` via own token | blocked | RLS returns `[]` | PASS |
| A-13 | Role-escalation: read `user_roles` via own token | blocked | RLS returns `[]` | PASS |
| A-14 | Logout | 204 | 204 | PASS |

## 3. Findings

1. **Duplicate-email signup creates a second unconfirmed user (A-07).** Signing up again with an already-registered email (but not yet confirmed) creates a new auth user rather than rejecting. Because `mailer_allow_unverified_email_sign_ins=false`, the original still cannot log in until confirmed. This is GoTrue default behavior; a **MEDIUM** backlog item (consider a pre-signup duplicate check or rely on confirmation). Not a blocker.

2. **Password-recovery email rate-limited (A-08/A-10).** `rate_limit_email_sent: 2` combined with a shared egress IP returns `429 over_email_send_rate_limit`. This is **not a logic defect** — the recovery endpoint itself is non-enumerable (A-09 PASS). Real recovery emails cannot be confirmed to be delivered because SMTP is absent (TASK A blocker). **MEDIUM** — once SMTP is configured, re-test recovery delivery.

3. **Stateless JWT valid after logout (A-14).** The access_token is a stateless JWT (`jwt_exp: 900` = 15 min) and remains valid until expiry after logout. This is **standard GoTrue behavior**, not a defect. Documented for awareness.

## 4. Auth Config State (staging)

`mailer_autoconfirm: false`, `mailer_allow_unverified_email_sign_ins: false`, `password_min_length: 6`, CAPTCHA **off**, TOTP MFA **on**, refresh-token rotation **ON**, `jwt_exp: 900`, HIBP **off**.

## 5. Conclusion

**PASS.** All core authentication flows (registration, login, verification gate, profile, session, logout, non-enumerable errors, role-escalation blocking) function correctly with a real GoTrue session. Email delivery itself remains **BLOCKED** by the SMTP configuration gap (TASK A). Authentication is functional for authenticated testing purposes.

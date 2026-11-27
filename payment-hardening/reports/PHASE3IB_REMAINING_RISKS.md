# Phase 3I-B — Remaining Risks

**Project:** Staging `bbalabtjwztafugjhmau` — STRICTLY staging.
**Branch:** `phase3i-b-auth-infrastructure-activation`
**Date:** 2026-11-18

Open risks after Phase 3I-B, ranked by impact. None are introduced by 3I-B;
several are carried from 3I-A and remain unresolved due to platform/tooling
limits.

## RISK 1 — Login rate limiting NOT live (HIGH)
- **What:** The GoTrue `password_verification_attempt` hook is implemented and
  logic-validated (9/9 harness) but **cannot be hosted** on Vercel — team-level
  SSO/deployment protection returns 401 on the hook endpoint for both the main
  and isolated projects. The hook is **not activated** in Supabase
  (`hook_password_verification_attempt_enabled=false`).
- **Impact:** The brute-force / credential-stuffing throttle is **not
  enforcing on live sign-in attempts**. The 3I finding of **UNBOUNDED** login
  attempts remains open in practice.
- **Mitigation required:** Disable Vercel SSO/deployment protection for the
  hook (manual Vercel dashboard config) OR host the hook on a
  non-SSO-protected HTTPS endpoint, then activate the hook in Supabase. This is
  a **manual platform decision** — not silently changed.

## RISK 2 — Password policy below target (MEDIUM)
- **What:** `password_min_length=6` (target ≥8, prefer 12); HIBP breach
  detection **off**; current-password-on-change **off**.
- **Impact:** Weak passwords accepted; breached passwords not rejected; an
  attacker with a stolen session can change the password without the current
  secret.
- **Mitigation required:** Manual Supabase Auth panel config (not achievable via
  `update_auth_config` tool). Documented in `PHASE3IB_PASSWORD_CONFIG_REPORT.md`.

## RISK 3 — CAPTCHA not enabled (MEDIUM)
- **What:** CAPTCHA off; no provider credentials.
- **Impact:** No per-attempt proof-of-work to raise credential-stuffing cost
  beyond the (currently non-live) rate limiter.
- **Mitigation required:** Obtain provider credentials, enable via Supabase
  Auth panel with **server-side validation**. Design documented in
  `PHASE3IB_CAPTCHA_REPORT.md`.

## RISK 4 — Refresh-token rotation not explicitly enabled (LOW-MEDIUM)
- **What:** Refresh-token rotation + reuse detection not confirmed enabled.
- **Impact:** A stolen refresh token has a longer usable window.
- **Mitigation required:** Enable
  `security_refresh_token_rotation_enabled` + `security_refresh_token_reuse_interval`
  (tool-settable) as a config decision. Documented in
  `PHASE3IB_SESSION_SECURITY_REPORT.md`.

## RISK 5 — MFA enrollment UX / operational (LOW)
- **What:** MFA enforcement (migrations 22/23) now requires AAL=2 for **all**
  privileged roles. Existing admins who have not enrolled TOTP will be denied.
- **Impact:** Operational lockout if admins do not enrol; requires an
  enrollment/recovery runbook.
- **Mitigation:** Enrollment/recovery procedure documented in
  `PHASE3IB_MFA_ENROLLMENT_RECOVERY_REPORT.md`. Ensure admins enrol before
  enforcement takes effect in any wider rollout.

## Carried from earlier phases (context, not re-opened)
- **Edge Functions 404 (platform-level):** not usable; do not retry or weaken
  `verify_jwt`.
- **LIVE missing staging schema:** production blocker for deploying RPCs/Edge to
  live — must be resolved via schema-first migration before any live deploy.
- **Paystack `/transaction/simulate` unavailable:** genuine success requires the
  browser test card; do not retry the simulate endpoint.

## Resolution status
- **Closed by 3I-B:** MFA scope gap (RISK mitigation — all privileged roles now
  AAL-gated, validated 4/4).
- **Remain open:** RISK 1 (hook hosting — platform blocker), RISK 2/3 (manual
  Supabase config), RISK 4 (config decision), RISK 5 (operational).

**VALENCE is NOT declared production-ready.** These risks must be resolved
before launch.

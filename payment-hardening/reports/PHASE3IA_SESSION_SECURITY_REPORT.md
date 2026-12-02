# PHASE 3I-A — SESSION SECURITY REASSESSMENT

**VALENCE — Session, token & revocation risk review (no unnecessary changes)**
**Project:** staging `bbalabtjwztafugjhmau` (`valence-phase2-test`). **Date:** 2026-11-18

## 1. Reassessment Scope
Re-review: session persistence, JWT expiration, refresh-token rotation, reuse detection, logout, session revocation, multiple devices, sensitive-action reauthentication. **No architectural changes were made** — only verification and documentation of remaining risks.

## 2. Verified Session Controls (unchanged, sound)

| Control | State | Assessment |
|---|---|---|
| Access-token expiry (`jwt_exp`) | **900s (15 min)** | Good — short-lived, bounds token-theft exposure |
| Refresh-token rotation | **enabled** | Working (validated Phase 3I: rotation issues new tokens) |
| Refresh-token reuse interval | **10s** | Correct — allows concurrent-request safety, rejects reuse after the window |
| Reuse detection | **enforced** | Old refresh token rejected after window (`refresh_token_not_found`) |
| Logout | **revokes session** | Refresh token revoked; pre-logout refresh rejected |
| Password-change revocation | **revokes refresh tokens** | Old refresh token invalidated on password change |
| Stateless access JWT | valid until expiry | Inherent Supabase behavior; bounded by 15-min expiry (documented, acceptable) |

These controls were re-confirmed from the live auth config and Phase 3I live tests. **No changes made — the architecture is sound and should not be altered unnecessarily.**

## 3. Remaining Session Risks (manual config — not exposed via tooling)

| Risk | Current | Required action | Severity |
|---|---|---|---|
| No inactivity timeout | `sessions_inactivity_timeout=0` | Set an inactivity timeout (e.g., 60–120 min) via Supabase Auth settings | Medium |
| Multiple concurrent sessions allowed | `sessions_single_per_user=false` | Consider single-session (or timebox) for privileged accounts | Medium |
| No session timebox | `sessions_timebox=0` | Consider a timebox for privileged accounts | Low |
| No sensitive-action reauthentication | `security_update_password_require_reauthentication=false` | Enable + adopt Supabase reauthentication for sensitive actions | Medium |

None of these are exposed via the `update_auth_config` tool, so they remain **manual Supabase configuration**. They are configuration-level, not architectural, and do not require code changes.

## 4. Multiple Devices
Multiple devices/sessions are permitted per user (no single-session enforcement). This is acceptable for general users; for privileged accounts, a single-session or timebox policy is recommended (manual config). Refresh-token rotation ensures a stolen refresh token cannot be reused indefinitely across devices.

## 5. Sensitive-Action Reauthentication
Not currently implemented app-wide. Recommendation: use Supabase's reauthentication flow for sensitive operations (role changes, payment confirmation, MFA management) once `security_update_password_require_reauthentication` is enabled. The MFA AAL gate (Phase 3I-A) already ensures privileged actions require an MFA-verified (AAL=2) session, which is a strong form of step-up for admin actions.

## 6. Conclusion
The session/token architecture is sound and was left unchanged. Remaining session risks are configuration-level (inactivity timeout, single-session, timebox, reauthentication) and documented for manual application. No weakening of existing controls occurred.

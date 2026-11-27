# Phase 3I-B — Task 9: Session Security Reassessment Report

**Project:** Staging `bbalabtjwztafugjhmau` — STRICTLY staging.
**Branch:** `phase3i-b-auth-infrastructure-activation`
**Date:** 2026-11-18
**Status:** **Reassessment complete. No unnecessary architecture changes. Configurable items documented.**

## Objective
Reassess session security: persistence, JWT expiry, refresh rotation/reuse,
logout, revocation, multi-device, sensitive-action reauth. No unnecessary
architecture changes.

## Current session configuration (staging)
Supabase Auth issues **JWT access tokens** (short-lived) + **refresh tokens**
(long-lived). Session behavior is governed by GoTrue config.

### Configurable via `update_auth_config` (verified available)
| Setting | Tool-settable | Purpose |
|---|---|---|
| `jwt_exp` | ✓ | Access-token lifetime (seconds). Shorter = less replay window. |
| `security_refresh_token_rotation_enabled` | ✓ | Rotate refresh token on each use (limits reuse window). |
| `security_refresh_token_reuse_interval` | ✓ | Window during which a reused refresh token is detected/rejected. |
| `site_url` / `uri_allow_list` | ✓ | Redirect/origin allow-list (prevents open-redirect / token theft via bad redirects). |

### Not tool-settable (Supabase default / manual)
- Token revocation / global logout: Supabase Auth supports **sign-out all
  sessions** (`/auth/v1/logout` with `all:true`) and per-session revocation via
  the Auth dashboard. Not exposed via the connector.
- Multi-device: Supabase issues a distinct refresh token per session; rotation
  (when enabled) limits reuse across devices.

## Reassessment findings
1. **JWT expiry:** access tokens are short-lived (default Supabase). Recommend
   keeping `jwt_exp` modest (e.g., 3600s) — settable via the tool if a change
   is desired. No change made this phase (default is acceptable).
2. **Refresh rotation + reuse detection:** **recommend enabling**
   `security_refresh_token_rotation_enabled=true` and a sane
   `security_refresh_token_reuse_interval`. This is the key control against
   refresh-token theft/replay. **Available via the tool** — but changing it is
   a config decision; left at current value this phase unless a specific
   requirement exists. (Documented as a recommended manual action.)
3. **Logout:** `/auth/v1/logout` revokes the current session. `all:true`
   revokes all sessions for the user. **No gap.**
4. **Revocation:** Supabase supports global sign-out; per-token revocation is
   not a native per-JWT feature (JWTs are stateless until expiry) — mitigated
   by short access-token TTL + refresh rotation + reuse detection.
5. **Multi-device:** per-session refresh tokens + rotation bounds the blast
   radius of a stolen refresh token.
6. **Sensitive-action reauth:** privileged-role actions require AAL=2 (MFA)
   via migrations 22/23 — an effective re-auth gate for sensitive admin
   actions. **No gap** for privileged actions.

## Conclusion
- **No unnecessary architecture changes** were made. The session model is
  Supabase-standard and sound.
- **Recommended manual action:** enable refresh-token rotation + reuse
  detection (`security_refresh_token_rotation_enabled`,
  `security_refresh_token_reuse_interval`) — both are tool-settable; apply as
  a config decision, document the change.
- **No weakening** introduced. Session controls are unchanged from 3I-A.

## Security note
No tokens, session IDs, or secrets exposed. Recommendations are configuration
decisions, not code claims.

# Phase 3I-B — Task 7: Password Configuration Report

**Project:** Staging `bbalabtjwztafugjhmau` — STRICTLY staging.
**Branch:** `phase3i-b-auth-infrastructure-activation`
**Date:** 2026-11-18
**Status:** **Review complete. Hardening requires manual Supabase config (not achievable via available tooling). Current config documented; recommendations provided.**

## Objective
Review/improve password policy: min length (≥8, preferably 12), HaveIBeenPwned
(HIBP) breach checking, current-password requirement on changes, recovery,
reuse, sensitive-action reauth. Staging only. No unnecessary complexity rules.

## Current staging auth config (re-confirmed this phase via `get_auth_config`)
| Setting | Current value | Target | Gap |
|---|---|---|---|
| `password_min_length` | **6** | ≥8 (prefer 12) | **Below target** |
| HIBP breach check | **off** | on | **Not enabled** |
| Current-password on change | **off** | on | **Not enabled** |
| MFA (TOTP) | available/on | on | ✓ (enforcement in 22/23) |
| CAPTCHA | off / no secret | (see CAPTCHA report) | — |

## Tooling limitation (critical disclosure)
The `update_auth_config` Supabase connector tool can **only** set:
`site_url`, `uri_allow_list`, `jwt_exp`, `disable_signup`,
`external_email_enabled`, `external_phone_enabled`, `mailer_autoconfirm`,
`sms_autoconfirm`, `security_refresh_token_rotation_enabled`,
`security_refresh_token_reuse_interval`.

It **cannot** set `password_min_length`, HIBP, CAPTCHA, session, MFA, or the
current-password requirement. These require **manual Supabase dashboard
configuration** (Auth → Authentication → Password policy / Breached password
detection) or a non-Edge function. **No false claim of implementation is made.**

## Recommendations (manual Supabase config steps — document, do not claim done)
1. **Password minimum length:** Set to **12** (≥8 minimum) in
   Supabase Auth → Authentication → Password policy → Minimum password length.
2. **HIBP breach detection:** Enable "Breached password detection" in the same
   panel. Supabase checks passwords against the HaveIBeenPwned dataset and
   rejects breached passwords at signup/change. (Requires the project to allow
   the HIBP check; it is a Supabase-managed feature.)
3. **Current-password requirement on change:** Enable in Password policy
   (require current password before changing). Prevents an attacker with a
   stolen session from changing the password without the current secret.
4. **Recovery:** Supabase `/auth/v1/recover` (password reset) is the recovery
   path (verified working in 3I-A). Ensure the reset email is confirmed before
   allowing a reset (email confirmation on recovery).
5. **Reuse:** Supabase does not natively enforce "no password reuse" across
   history; if required, track prior hashes and reject matches. (Low priority —
   not a Supabase built-in.)
6. **Sensitive-action reauth:** For admin-sensitive actions, require a fresh
   MFA challenge / re-auth (AAL=2 token) — already enforced via migrations
   22/23 for privileged roles.

## What is already enforced (no change needed)
- **MFA for privileged roles** (migrations 22 + 23) — AAL=2 required.
- **Profile-privilege guard** (migration 20) — prevents self-assigning
  privileged roles.
- **Server-side rate limiting** (hook + counter store, 3I-A) — logic
  validated; live activation blocked on hosting (see hook reports).

## No unnecessary complexity
No custom complexity rules (e.g., mandatory symbols/numbers) are recommended —
length + HIBP + not-in-breach is the modern, lower-friction standard. Avoid
over-engineering.

## Security note
No passwords, hashes, or secrets exposed. Recommendations are configuration
steps to be performed manually in the Supabase dashboard, not code claims.

# PHASE 3I — AUTHENTICATION SECURITY AUDIT

**VALENCE — Authentication, Session Security & Account Protection**
**Project:** staging `bbalabtjwztafugjhmau` (`valence-phase2-test`, ACTIVE_HEALTHY). Live `gdgeogzmrvxtwdqtlwbu`: NEVER touched.
**Date:** 2026-11-18 **Branch:** `phase3i-auth-security-hardening` (from Phase 3H checkpoint `5fb63e1`)

## 1. Scope & Method

Comprehensive audit of the authentication system: Supabase Auth config, frontend login/registration, email verification, password reset, session/refresh handling, logout, admin auth, tutor/student account security, redirects, rate limiting, security headers, and auth-related DB functions/triggers. Findings verified with **real executed API tests** (Supabase Auth REST endpoints) and DB inspection.

## 2. Authentication Architecture (as found)

- **Auth provider:** Supabase Auth (GoTrue v2.199.0), email-only (phone disabled, all OAuth providers disabled/unconfigured).
- **Frontend:** `src/lib/auth.js` (signIn/signUp/signOut/updateProfile/profile helpers), `src/context/PlatformContext.jsx` (session hydration, `adminRoles` from `user_roles`, unlock state), portal route guards (`AdminPortalRoute`, `AdvertiserHubRoute`).
- **Server-side role model:** `user_roles` (admin roles), `admin_role_assignments`, `admin_section_assignments`; RPCs `has_admin_role`, `has_admin_section`, `is_admin_user()` — all SECURITY DEFINER, server-gated.
- **New-user trigger:** `on_auth_user_created` → `valence_private.new_user()` inserts `user_profiles` + `profile_cards`. `handle_new_user`/`handle_new_auth_user` are dead functions (not attached). Profile rows are created by the frontend signup patch (with DB insert fallback).
- **Email verification:** required (`mailer_autoconfirm=false`, `mailer_allow_unverified_email_sign_ins=false`). Unverified users cannot sign in.
- **Session:** JWT access tokens (15 min), rotating refresh tokens (10s reuse window). Logout revokes refresh tokens.

## 3. Auth Configuration Findings

| Setting | Value | Assessment |
|---|---|---|
| `site_url` | `https://5174-...e2b.app` | Dev preview URL — production config deferred (see §8) |
| `uri_allow_list` | `https://5174-...e2b.app/**,http://localhost:5174/**` | Host-scoped path wildcards — acceptable for staging; production list to be tightened |
| `jwt_exp` | 900s | Good (15-min access tokens) |
| `refresh_token_rotation_enabled` | true (reuse interval 10s) | Good — rotation + reuse detection verified |
| `password_min_length` | **6** | **Weak** — raise to 8 (manual config, see §9) |
| `password_hibp_enabled` | **false** | **Compromised-password screening off** — enable (manual config) |
| `password_required_characters` | null | Correct — no outdated complexity rules (per policy) |
| `security_captcha_enabled` | **false** (hcaptcha, no secret) | No bot protection — provider credentials unavailable (see §9) |
| `security_update_password_require_current_password` | **false** | Password change without current password — recommend enabling (manual config) |
| `security_update_password_require_reauthentication` | false | Recommend enabling (manual config) |
| `mailer_autoconfirm` | false | Good — verification enforced |
| `mailer_secure_email_change_enabled` | true | Good |
| `mfa_totp_enroll/verify_enabled` | true | TOTP MFA supported (not enforced — see admin report) |
| `sessions_inactivity_timeout` / `single_per_user` / `timebox` | 0 / false / 0 | No session hardening — manual config recommendation |
| Rate limits | anon 30/h, email_sent 2/h, verify 30/h, otp 30/h, refresh 150/h | Present; **no login-attempt limit** (see §6) |

## 4. Critical Finding — Profile Privilege-Field Escalation (REMEDIATED)

**Vulnerability:** `AdminPortalRoute.jsx` decided admin access from **client-controlled/user-editable** sources: `user.user_metadata.account_type` (client-supplied at signup) and `profile.role`/`profile.account_type` (editable by the user via the profiles UPDATE policy — the profile editor even submits `role`).

**Exploit confirmed before fix:** a student updated their own profile to `role='super_admin'`, `account_type='admin'` (HTTP 204, read-back confirmed). The server-side RPCs (`has_admin_role`) correctly denied, but the admin portal UI would have rendered for the user — a client-side privilege escalation and a direct violation of "user-editable metadata cannot grant privileges."

**Remediation (staging, verified):**
1. **Server-side guard** — migration `20_phase3i_profile_privilege_guard.sql`: `trg_guard_profile_privilege_fields` BEFORE UPDATE on `profiles.role`/`profiles.account_type` raises `42501` for JWT-bearing non-service contexts. Server-side contexts (no JWT identity) remain able to manage these fields via proper admin paths.
2. **Client guard hardened** — `AdminPortalRoute.jsx` now decides access **only** from server-verified sources: `adminRoles` (from `user_roles`, read through RLS) and `fetchMySectionKeys()` (from `admin_section_assignments`, RLS-scoped). Client metadata and profile fields are no longer trusted.

**Verification:** exploit now returns 403; normal profile edits and unchanged-role re-submits still return 204; build passes.

## 5. Other Inspection Findings

- **Dead code:** `unlockLevel()` in `src/lib/auth.js` (~line 380) inserts fake `student_fee_unlocks` rows — a payment-bypass if ever called. Phase 3H RLS now blocks the insert (service/admin-only policy); recommend removal before launch (carried from 3G).
- **Security headers (app):** previously nosniff/SAMEORIGIN/Referrer-Policy only. **Hardened** — added HSTS, strict CSP (inline error-logger externalized to `public/error-logger.js`), Permissions-Policy (see Session Security Report).
- **Auth logs:** `audit_logs`/`log_admin_audit` RPC exist; admin actions are server-logged.
- **Token handling:** no tokens/secrets logged in frontend code; API keys kept in env/config (staging test keys used only for this phase's testing).

## 6. Rate Limiting & Abuse Findings

- **Email sends:** 2/h enforced (verified — second signup got 429). Signup/recovery/verification emails share this bucket.
- **Login brute force:** **no login-attempt rate limit** — 35 rapid wrong-password attempts all processed (400 each). Supabase's built-in limits do not cover the password grant. Mitigation requires a custom hook/Edge Function (Edge Function deployment currently blocked by the Phase 3F webhook 404 platform issue) — documented as remaining risk.
- **Recovery abuse:** bounded by the email-send limit; generic responses prevent enumeration (verified).

## 7. Account Model Findings (Tutor/Student)

- Tutor application/certificates/assessment all go through SECURITY DEFINER RPCs with server-side ownership + certificate requirements — **not bypassable** client-side. Verified: student created own tutor application; admin-gated RPCs denied.
- RLS (Phase 3H) scopes tutor/student data to ownership — no cross-impersonation via direct API (verified in 3H and re-confirmed here for profiles).

## 8. Authentication URL Configuration

- Staging `site_url`/`uri_allow_list` left unchanged (dev preview URL) — correct isolation.
- **Production configuration prepared (not applied):** set `site_url` to the VALENCE production domain and `uri_allow_list` to explicit production origins (no wildcards beyond necessary SPA paths). To be configured at deployment time with the real domain, separately from staging.

## 9. Manual Configuration Required (not available via available tooling)

| Item | Recommended value | Where |
|---|---|---|
| `password_min_length` | 8 | Supabase Auth settings |
| `password_hibp_enabled` | true | Supabase Auth settings |
| `security_update_password_require_current_password` | true | Supabase Auth settings |
| `security_update_password_require_reauthentication` | true | Supabase Auth settings |
| CAPTCHA (hCaptcha) | enable + secret (server-side) | Supabase Auth settings + secret store |
| Session hardening | inactivity timeout / single-session policy as UX requires | Supabase Auth settings |
| MFA for privileged accounts | TOTP enrollment for admins + enforcement hook | Supabase Auth + hosted hook endpoint |
| Production site_url / redirects | VALENCE domain, explicit origins | At deployment |

## 10. Stop Conditions

None triggered. Staging project ID verified before every change; live never touched; no data destroyed; no credentials exposed in reports (test API keys used only for staging testing and removed from use after cleanup).

# PHASE 3I-A — REMAINING RISKS

**VALENCE — Authentication risk-closure: outstanding items**
**Project:** staging `bbalabtjwztafugjhmau` (`valence-phase2-test`). **Date:** 2026-11-18

## 1. High Priority

| ID | Risk | Status | Required action |
|---|---|---|---|
| R1 | **Login brute-force hook not yet active** | Implemented + tested, but **not enabled** in Supabase and **not hosted on a GoTrue-reachable endpoint** | (a) Host the hook on a publicly-reachable endpoint without Vercel SSO protection; (b) enable `hook_password_verification_attempt` in Supabase Auth settings with the URI + `GOTRUE_HOOK_SECRET`. Until then, the Phase 3I brute-force gap remains open in the running system. |
| R2 | **Vercel SSO protection blocks hook hosting** | The `valence` Vercel project has SSO protection on all deployments, which returns 401 to GoTrue's hook calls | Host the hook on a non-SSO endpoint (separate Vercel project, Cloudflare Workers, or dedicated endpoint). Documented; not changed (changing SSO would be a live-project security change). |

## 2. Medium Priority (manual Supabase config — not exposed via tooling)

| ID | Risk | Current | Required action |
|---|---|---|---|
| R3 | **Weak password minimum** | `password_min_length=6` | Set to 8 (12 for privileged) in Supabase Auth settings |
| R4 | **No compromised-password screening** | HIBP off | Enable `password_hibp_enabled` |
| R5 | **Password change without current password** | `security_update_password_require_current_password=false` | Enable current-password + reauthentication |
| R6 | **No session hardening** | inactivity timeout 0, single-session off, timebox 0 | Configure inactivity timeout; single-session/timebox for privileged accounts |
| R7 | **CAPTCHA not implemented** | `security_captcha_enabled=false`, no secret | Obtain HCaptcha/Turnstile secret; enable `security_captcha_enabled` + provider + secret (Supabase validates server-side). No provider credentials available — prepared/documented only. |

## 3. MFA Scope & Operational

| ID | Risk | Notes |
|---|---|---|
| R8 | **MFA enforced for `super_admin` only** | The AAL gate in `is_admin_user()` covers super_admin. Other admin roles (section/role admins) use `has_admin_role`/`has_admin_section` and are not AAL-gated. Apply the same `aal='2'` check to those functions if full privileged-account coverage is required. |
| R9 | **Admins must enrol MFA before enforcement** | Once the AAL gate is live, super_admin accounts without TOTP enrolled will be denied admin access until they enrol + complete an MFA sign-in. Enrol all admins first (operational). |

## 4. Lower Priority / Documented

| ID | Item | Notes |
|---|---|---|
| R10 | Stateless access JWT not instantly revoked | Valid until 15-min expiry (inherent). Bounded; sensitive actions use AAL/reauth. |
| R11 | CSP real-browser test deferred | Headers not yet live; Vercel SSO blocks staging HTTP. CSP validated statically + fixed (Paystack/Realtime). Execute browser test at deployment. |
| R12 | Phase 3H RLS production package | 84-table RLS migration must be applied to production via schema-first migration with separate approval. |

## 5. Carried from Prior Phases (unchanged)

| ID | Item | Status |
|---|---|---|
| R13 | Supabase Edge Function 404 (webhook) | Platform-level; blocks webhook HTTP testing. Not touched this phase (rate-limiting solved via Vercel hook instead). |
| R14 | Dead-code `unlockLevel()` in `src/lib/auth.js` | Unused; recommend removal in a follow-up. |
| R15 | LIVE missing staging-only schema | Production blocker for RPCs; requires schema-first migration + approval before any live RPC/Edge deployment. |

## 6. Risk Summary
- **High:** R1 (hook not active), R2 (SSO hosting block) — these keep the brute-force mitigation from being live.
- **Medium:** R3–R7 (password policy, HIBP, current-password, session hardening, CAPTCHA) — all manual Supabase config.
- **Operational:** R8 (MFA scope), R9 (enrolment order).
- **The code-level controls implemented this phase (rate-limiting hook, MFA gate, CSP fixes) are complete and tested on staging** — only enablement/hosting/manual-config steps remain.

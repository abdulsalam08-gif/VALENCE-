# PHASE 3I — REMAINING RISKS

**VALENCE — Authentication security: unresolved risks & required manual actions**
**Project:** staging `bbalabtjwztafugjhmau` (`valence-phase2-test`). **Date:** 2026-11-18

## 1. Configuration-Level Risks (require manual Supabase Auth config — not available via connector tooling)

| ID | Risk | Current state | Required action | Severity |
|---|---|---|---|---|
| R1 | **Weak password minimum** | `password_min_length=6` | Set to **8** in Supabase Auth Settings | Medium |
| R2 | **No compromised-password screening** | HIBP off | Enable `password_hibp_enabled` | Medium |
| R3 | **Password change without current password** | `security_update_password_require_current_password=false` | Enable current-password + reauthentication requirement | Medium |
| R4 | **No session hardening** | inactivity timeout 0, single-session off, timebox 0 | Configure inactivity timeout; single-session/timebox for privileged accounts | Medium |
| R5 | **MFA not enforced for admins** | TOTP enroll/verify enabled; no enforcement | Enroll all admins in TOTP; deploy hosted MFA-verification hook to enforce AAL2 | High |
| R6 | **CAPTCHA not implemented** | off, no secret | Obtain provider API key; set secret server-side; validate server-side on signup/recovery | Medium |
| R7 | **Session persistence in localStorage** | Supabase JS default | Acceptable; mitigated by strict CSP (XSS risk reduction). Review if XSS vectors emerge | Low |

## 2. Known Gaps from Live Testing

| ID | Gap | Evidence | Severity |
|---|---|---|---|
| R8 | **Login brute-force unbounded** | 35 rapid wrong-password attempts all processed — no login attempt rate limit. Mitigation requires a custom `hooks_auth` credential-validation endpoint or Edge Function. **BLOCKED**: Edge Function deployment is currently returning 404 platform-wide (see Phase 3F webhook 404). Do not weaken verify_jwt as a workaround | High |
| R9 | **Access tokens not instantly revoked on logout/password-change** | Stateless JWT valid until 15-min expiry — inherent Supabase behavior. Bounded by short expiry; sensitive actions should use reauthentication | Low |

## 3. Deployment / Production Items (deferred, deliberately not done in staging)

| ID | Item | Notes |
|---|---|---|
| R10 | Production `site_url` + `redirect_uris` | Update to production origin at deployment; keep staging separate (not misconfigured now) |
| R11 | Phase 3H RLS production package | The 84-table RLS migration (`19_phase3h_rls_policies.sql`) must be applied to production via schema-first migration with separate approval — zero `ENABLE ROW LEVEL SECURITY` statements are in any committed migration historically |
| R12 | MFA-verification hook deployment | Required before enforcing AAL2 (R5) |

## 4. Prior-Phase Items Still Open (carried forward)

| ID | Item | Status |
|---|---|---|
| R13 | Dead-code `unlockLevel()` in `src/lib/auth.js` | Unused; no change made this phase (out of scope for 3I). Recommend removal in a follow-up |
| R14 | Phase 3F Edge Function webhook 404 | Platform-level (Edge deployment 404). Blocks webhook HTTP testing and R8 brute-force mitigation. Not touched this phase |

## 5. Risk Summary

- **High:** R5 (admin MFA unenforced), R8 (login brute-force unbounded).
- **Medium:** R1–R4, R6 (password policy, HIBP, current-password, session hardening, CAPTCHA).
- **Low:** R7, R9.
- **All items are configuration/deployment actions** — none require re-architecture, and none were left as partially-implemented or falsely claimed. The code-level vulnerability found in this phase (client-side admin guard) is **fully remediated** in staging and ready to ship.

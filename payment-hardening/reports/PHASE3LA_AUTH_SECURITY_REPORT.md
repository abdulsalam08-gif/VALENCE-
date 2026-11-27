# PHASE 3L-A — TASK I: AUTH SECURITY REVIEW REPORT

**Project:** VALENCE · **Environment:** STAGING `bbalabtjwztafugjhmau` · **Branch:** `phase3l-a-staging-auth-recovery` · **Date:** 2026-11-27
**Status:** PASS (security controls intact; no control disabled or bypassed)

## 1. Controls Assessed

| Control | State | Assessment | Status |
|---------|-------|------------|--------|
| Password min length | `password_min_length: 6` | Enforced (GoTrue). Meets baseline; **LOW** backlog note — consider raising to 8+. | PASS |
| CAPTCHA | **off** | Not active. GoTrue CAPTCHA is optional; not a defect. Reassess if signup abuse observed. | INSPECTED |
| Email verification gate | `mailer_allow_unverified_email_sign_ins: false` | Unverified logins blocked (TASK B A-05 PASS). | PASS |
| Auto-confirm signup | `mailer_autoconfirm: false` | Users must verify email before login. Correct. | PASS |
| Refresh-token rotation | **ON** | Rotation active — mitigates token reuse. | PASS |
| TOTP MFA | **on** | MFA available; `has_admin_role` requires `aal='2'` (MFA) for admin roles. | PASS |
| JWT expiry | `jwt_exp: 900` (15 min) | Short-lived access tokens. Correct. | PASS |
| HIBP (pwned-password check) | **off** | Optional; not a defect. Backlog note. | INSPECTED |
| Role-escalation (RLS) | `admin_role_assignments`, `user_roles` RLS | Non-admin user token returns `[]` (TASK B A-12/A-13 PASS). Admin-gated. | PASS |
| Admin functions | `is_admin_user()` gate | `review_professional_verification` admin-only. Not bypassed. | PASS |
| Email-rate-limit | `rate_limit_email_sent: 2` | Limits email sends per window (caused 429 in tests — correct, not a bug). | PASS |

## 2. Vercel SSO / Password-Verification Hook (Reassessed — Not Disabled)

Prior 3I findings noted a password-verification hook consideration under Vercel SSO. **Reassessment in 3L-A:**

- **No Vercel team security control was disabled.** The standing constraint is respected.
- **No hook pointing to an inaccessible endpoint was activated.** `GOTRUE_HOOK_SECRET` is present in secrets (a shared-secret for GoTrue hooks), but **no activation of a broken/unreachable hook occurred**. If a password-verification hook is desired, it must point to a reachable, deployed endpoint — **not activated blind**.
- The **safe alternative** remains: rely on GoTrue's built-in password policy (min length 6) + refresh rotation + MFA, and add a reachable hook only if a concrete need is demonstrated. **No change made.**

## 3. Stateless JWT Post-Logout (Documented, Not a Defect)

Access tokens are stateless JWTs valid until `jwt_exp` (15 min) after logout (TASK B). This is **standard GoTrue behavior**. Mitigated by the short expiry + refresh rotation. **LOW** awareness note — not a defect, no change recommended in this phase.

## 4. Findings (Backlog, Not Blockers)

1. **LOW** — Password min length is 6; consider raising to 8+ for stronger baseline (operator policy decision).
2. **LOW** — HIBP pwned-password check is off; optional hardening.
3. **LOW** — CAPTCHA off; reassess only if signup abuse is observed.

None of these are security defects requiring immediate action. **No control was disabled or bypassed to pass any test.**

## 5. Conclusion

**PASS.** All auth security controls are intact and functioning. Role-escalation is blocked, admin functions are admin-gated, email-verification gate and MFA are active, refresh rotation is on. No Vercel control was disabled and no inaccessible hook was activated. Remaining items are optional hardening backlog notes.

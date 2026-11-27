# PHASE 3I-A — ADMIN MFA REPORT

**VALENCE — Mandatory MFA for privileged administrator accounts**
**Project:** staging `bbalabtjwztafugjhmau` (`valence-phase2-test`). **Date:** 2026-11-18

## 1. Supabase MFA Capabilities (as found)

| Capability | Status |
|---|---|
| TOTP enroll | **enabled** (`mfa_totp_enroll_enabled=true`) |
| TOTP verify | **enabled** (`mfa_totp_verify_enabled=true`) |
| Phone (SMS) MFA | disabled |
| WebAuthn / Passkey | disabled (`passkey_enabled=false`) |
| `mfa_allow_low_aal` | **false** (won't silently downgrade to AAL1) |
| `mfa_max_enrolled_factors` | 10 |
| MFA verification hook | **disabled** (`hook_mfa_verification_attempt_enabled=false`) |
| Native "MFA required for admin role" toggle | **does not exist** in Supabase |

**Conclusion:** TOTP MFA is fully available; there is no native admin-role MFA toggle, so enforcement must be implemented server-side at the authorization boundary.

## 2. Implementation — Server-side AAL2 Enforcement
**Migration:** `payment-hardening/migrations/22_phase3ia_admin_mfa_enforcement.sql`

`public.is_admin_user()` — the single gate used by every admin RPC and every admin-gated RLS policy — now requires the JWT `aal` claim to be **`'2'`** (multi-factor) **in addition to** holding the `super_admin` role:

```sql
SELECT auth.jwt()->>'aal' = '2'
  AND EXISTS (SELECT 1 FROM public.user_roles ur
              WHERE ur.user_id = auth.uid() AND ur.role = 'super_admin');
```

**Impact:** every admin RPC and RLS policy gating on `is_admin_user()` now requires an AAL=2 (MFA-verified) session. An admin whose session is AAL=1 (MFA not completed) is **denied** privileged access until they enrol TOTP and complete an MFA-verified sign-in. `service_role` bypasses RLS and is unaffected. This **adds** a requirement — it does not weaken any existing control.

**Scope:** this enforces MFA for the `super_admin` account (the account that can assign/revoke roles and access all admin data). Other admin roles (section/role admins) are gated by `has_admin_role`/`has_admin_section`; they can be gated with the same `aal='2'` pattern if full coverage is required (documented in Remaining Risks).

## 3. Testing (executed, simulated JWT claims)

A temporary super_admin test identity was created and exercised, then fully removed.

| Test | Simulated claims | Result |
|---|---|---|
| `is_admin_user()` AAL=1 + super_admin | aal=1 | **false** (denied) ✓ |
| `is_admin_user()` AAL=2 + super_admin | aal=2 | **true** (allowed) ✓ |
| `is_admin_user()` AAL=2 + non-admin | aal=2, no role | **false** ✓ |
| `fetch_admin_audit_logs()` AAL=1 | aal=1, super_admin | **denied** `{"error":"Admins only"}` ✓ |
| `fetch_admin_audit_logs()` AAL=2 | aal=2, super_admin | **allowed** (returns rows) ✓ |
| `admin_update_user_role()` AAL=1 | aal=1, super_admin | **denied** `"Unauthorized: super_admin privileges required"` ✓ |

**Server-side enforcement verified.** Access to privileged functionality **without satisfying MFA (AAL=1) is denied**, even for a valid super_admin. The admin portal cannot bypass this — the gate is in the server-side function used by all admin RPCs/RLS, not the client UI.

## 4. MFA Recovery & Lost-Device Procedures (review)
- **Recovery codes:** Supabase generates one-time TOTP recovery codes at enrolment (stored per factor). A user who loses their device can sign in with a recovery code (single-use).
- **Re-enrolment:** a lost device is recovered by unenrolling the lost factor and enrolling a new one. Supabase requires the authenticated user (with reauthentication for sensitive MFA changes) to do this; the `mailer_subjects_mfa_factor_unenrolled_notification` / `..._enrolled_notification` emails alert the user.
- **Unauthorized disable:** MFA factor management is per-user via the Supabase Auth API and requires the user's authenticated session (+ reauth for sensitive changes). There is **no admin RPC in this app that can remove/disable another user's MFA**, and no privileged RPC exposes MFA management — so an unauthorized user cannot remove or disable MFA. The AAL gate in `is_admin_user()` further ensures a non-MFA session cannot perform privileged actions.
- **Admin support reset:** if a super_admin loses all factors/recovery codes, support must reset via Supabase (re-enrolment requires the account owner or a Super Admin API reset). Documented as an operational procedure.

## 5. Operational Note
All super_admin accounts **must enrol TOTP MFA before the AAL gate takes effect in production**; otherwise they will be denied admin access until they enrol and complete an MFA-verified sign-in. Enrolment is done per-account via the Supabase Auth API (`mfa.enrollFactor`).

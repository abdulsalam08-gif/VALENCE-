# PHASE 3I — ADMIN SECURITY REPORT

**VALENCE — Admin authentication, privilege & escalation audit**
**Project:** staging `bbalabtjwztafugjhmau` (`valence-phase2-test`). **Date:** 2026-11-18

## 1. Admin Model (as found)

- **Role source of truth:** `user_roles` table (roles: super_admin, exam_authority_admin, academic_admin, store_admin, verification_admin, community_moderator, competition_admin, ads_finance_admin) + `admin_role_assignments` (assignments) + `admin_section_assignments` (section scoping).
- **Server-side checks:** `has_admin_role` / `has_admin_section` / `is_admin_user()` — SECURITY DEFINER, checked inside every admin RPC. `admin_role_assignments` is RLS-protected (Phase 3H: service/admin-only).
- **Client route guard:** `AdminPortalRoute.jsx` — **was trusting client-controlled data** (finding below, remediated).

## 2. Critical Finding — Client-Side Admin Guard (REMEDIATED)

**Before:** `AdminPortalRoute.jsx` granted admin-portal access if ANY of:
- `user.user_metadata.account_type === 'admin'` — **client-supplied at signup** (metadata is user-controlled),
- `profile.role === 'super_admin'` / `profile.account_type === 'admin'` — **user-editable profile fields**,
- `profile.role === 'section_admin'` — user-editable,
- `adminRoles` from `user_roles` (server data — the only legitimate source).

**Exploit confirmed (before fix):** a student set their own profile `role='super_admin'`, `account_type='admin'` via the profiles UPDATE policy (HTTP 204) — the admin portal UI would render. Server RPCs still denied (correct), but the UI-level escalation and metadata-trust violation were real.

**Remediation (staging, verified):**
1. **Server-side guard** — `trg_guard_profile_privilege_fields` (migration `20_phase3i_profile_privilege_guard.sql`): BEFORE UPDATE on `profiles.role`/`profiles.account_type` blocks JWT-bearing non-service changes (42501). Exploit now returns 403; normal edits unaffected.
2. **Client guard hardened** — `AdminPortalRoute.jsx` now decides access **only** from:
   - `adminRoles` — rows from `user_roles` (server data via RLS), and
   - `fetchMySectionKeys()` — active `admin_section_assignments` rows for the current user (server data via RLS).
   Client metadata and profile fields are no longer trusted.

## 3. Admin Authentication & Privilege Tests (executed)

| # | Test | Result |
|---|---|---|
| A1 | Student → `has_admin_role` RPC | **Denied** — `{allowed: false, roles: []}` |
| A2 | Student → `fetch_admin_audit_logs` | **Denied** — `{"error": "Admins only"}` |
| A3 | Student → `admin_update_user_role` (self → super_admin) | **Denied** — `Unauthorized: super_admin privileges required` |
| A4 | Student → `assign_admin_role_by_email` (self → super_admin) | **Denied** — `Forbidden: only a super_admin can assign admin roles` |
| A5 | Student → `bootstrap_super_admin` | **Denied** — requires verified designated email + MFA |
| A6 | `user_roles` state after all escalation attempts | **Unchanged** (no roles granted) |
| A7 | Profile role self-assignment (pre-fix) | **Exploit worked (204)** — fixed, now 403 |
| A8 | Admin-gated table direct access (`admin_role_assignments`, Phase 3H RLS) | **Denied** to non-admins (verified in 3H; policies intact) |

**Conclusion:** the server-side role model is robust — no privilege escalation is possible through RPCs, role-assignment endpoints, or direct table access. The only weakness was the client-side UI guard, now remediated at both layers (server guard + server-verified client decision).

## 4. Admin Session Security

- Admin sessions use the same JWT/refresh model as all users (15-min access, rotating refresh, logout revocation). No admin-specific session hardening configured (inactivity timeout / single-session = manual config recommendations, see Session Security Report).
- Admin password reset uses `supabase.auth.updateUser({password})` from the admin portal — server-authenticated admin context; the password-change revocation behavior applies (refresh tokens revoked).

## 5. Admin Access Logging

- `log_admin_audit` RPC + `audit_logs` table exist for admin action logging; `fetch_admin_audit_logs` is admin-gated (verified denied for students). Admin actions are server-side logged.

## 6. MFA for Privileged Accounts (prepared, not enforced)

- **Supported:** TOTP MFA enrollment/verification is enabled at the project level (`mfa_totp_enroll_enabled=true`, `mfa_totp_verify_enabled=true`).
- **Not enforced:** Supabase has no native "MFA required for admin roles" toggle. `bootstrap_super_admin` itself requires a verified designated email **and MFA** (revealed by its denial message).
- **Preparation:** enroll all privileged accounts in TOTP at go-live; to enforce, implement a hosted `hook_mfa_verification_attempt` endpoint (config flag currently off — requires a running endpoint) and/or gate admin RPCs on the JWT `aal` claim. Documented as a launch action; not implemented in this phase (no hosted endpoint available, and wiring enforcement into all admin RPCs is a larger change deferred to deployment).

## 7. Recommendations

1. Enroll all admin accounts in TOTP MFA at go-live; deploy the MFA-verification hook to enforce AAL2 for privileged actions.
2. Configure admin session hardening (inactivity timeout, single-session) via Supabase Auth settings.
3. Keep the client guard dependent only on server-verified sources (current state) — do not reintroduce metadata/profile-field trust.

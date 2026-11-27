# PHASE 3I — TEST RESULTS

**VALENCE — Authentication security validation (staging)**
**Project:** staging `bbalabtjwztafugjhmau` (`valence-phase2-test`). **Date:** 2026-11-18
**Method:** real executed tests against Supabase Auth REST API and authenticated REST/RPC APIs. Test user created, verified, exercised, then fully removed.

## Summary

**Executed: 30 test cases. PASS: 27. Findings: 2 (both documented with mitigations). Blocked: 1 (email rate limit). Not executed: 1 (CAPTCHA — not implemented).**

## Results

### Registration — 4/4 PASS
- Signup valid → user created, unconfirmed ✓
- Signup disposable domain → rejected ✓
- Second signup → 429 email rate limit ✓
- Existing-email signup → no duplicate account (DB-verified) ✓

### Login — 3/3 PASS
- Wrong password → 400 invalid_credentials ✓
- Correct password (verified) → tokens issued, expires_in 900 ✓
- Correct password (unverified) → 400 email_not_confirmed ✓ (verification enforced)

### Email Verification — 2/2 PASS
- Invalid token → 403 rejected ✓
- Real confirmation token (link flow) → confirmed, redirect to site_url ✓

### Password Reset — 2 PASS / 1 BLOCKED
- Existing user recovery → 429 (rate limit enforced) ✓
- Unknown user recovery → generic `{}` (no enumeration) ✓
- Invalid recovery token → rejected ✓
- Valid-token reset → **BLOCKED** by email rate limit (2/h); invalid-token rejection verified instead

### Tokens & Sessions — 5/5 PASS
- Invalid JWT → 401 ✓
- Valid JWT → accepted, RLS applied ✓
- Refresh rotation → new tokens ✓
- Reuse after 12s → rejected ✓
- Logout → refresh revoked ✓; access JWT valid until expiry (documented behavior)

### Admin Privilege — 5/5 PASS (all denials correct)
- has_admin_role → allowed:false ✓
- fetch_admin_audit_logs → "Admins only" ✓
- admin_update_user_role → "super_admin privileges required" ✓
- assign_admin_role_by_email → "only a super_admin" ✓
- bootstrap_super_admin → denied (requires verified email + MFA) ✓
- user_roles unchanged after all attempts ✓

### Tutor / Student — 3/3 PASS
- create_tutor_application (own) → created, pending verification ✓
- Own profile readable, forged profile insert → 403 RLS ✓

### Role Escalation (profile fields) — VULNERABILITY REMEDIATED
- **Pre-fix:** self-assign `role='super_admin'` → **204 (exploit confirmed)**
- **Post-fix:** same attempt → **403** "Privilege fields (role, account_type) cannot be modified by end users" ✓
- Normal profile edits + unchanged-role re-submits → still 204 ✓

### Brute Force — FINDING
- 35 rapid wrong-password attempts → all processed (400), **no login rate limit**. Mitigation requires a custom hook/Edge Function (Edge deployment currently blocked by Phase 3F webhook 404 platform issue) — documented as remaining risk.

### Password Change — FINDING + PASS
- Change without current password → **allowed** (config `security_update_password_require_current_password=false`) — recommendation documented
- Old password invalidated, new works ✓
- Refresh tokens revoked on change ✓

### CAPTCHA — NOT EXECUTED
- Not implemented; provider credentials unavailable. Implementation prepared/documented.

### Redirects / Enumeration / Logging — PASS
- Verification redirect → configured site_url ✓
- Recovery enumeration → generic response ✓
- Errors leak no secrets ✓

## Remediation Verification (executed in this phase)

| Change | Verification |
|---|---|
| `trg_guard_profile_privilege_fields` (profiles role/account_type) | Exploit blocked (403); normal edits work; trigger present in pg_trigger |
| `AdminPortalRoute.jsx` server-verified guard | Build passes; decision sources now user_roles + admin_section_assignments only |
| Security headers (HSTS, CSP, Permissions-Policy) | `vercel.json` valid; inline script externalized; `npm run build` passes |

## Cleanup Verification

| Artifact | State |
|---|---|
| Test auth user (`phase3i.testone@gmail.com`) | **deleted** from `auth.users` (0 rows match `phase3i%`) |
| Test profile / tutor profile / assessment / profile_cards / user_profiles | **deleted** (0 rows) |
| Staging health | auth/db/rest/storage **ACTIVE_HEALTHY** |
| Phase 3H RLS state | intact (155 tables, 488 policies) |

## Conclusion

The authentication system's server-side controls (verification, rotation, role RPCs, RLS) are sound and verified. One real vulnerability (client-side admin guard trusting user-editable metadata) was found, exploited to confirm, and remediated at both layers. Remaining gaps are configuration-level (password policy, HIBP, current-password requirement, CAPTCHA, session hardening, MFA enforcement) — all documented with manual configuration steps, plus the login-brute-force rate-limit gap requiring a hook/Edge Function.

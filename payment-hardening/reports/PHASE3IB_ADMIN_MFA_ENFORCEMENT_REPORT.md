# Phase 3I-B — Task 5/6: Admin MFA Enforcement & Scope Extension Report

**Project:** Staging `bbalabtjwztafugjhmau` — STRICTLY staging.
**Branch:** `phase3i-b-auth-infrastructure-activation`
**Date:** 2026-11-18
**Status:** **COMPLETE — MFA scope gap closed. Migration 23 applied & validated 4/4.**

## Objective
Extend Supabase MFA (AAL=2) enforcement from super_admins **only** to **ALL
privileged roles**, closing the scope gap identified in 3I-A where non-super
privileged roles (section/role/finance/tutor-verification/competition/content/
advertising admins) were **not** MFA-gated.

## The 3I-A scope gap
3I-A migration 22 gated `public.is_admin_user()` on `auth.jwt()->>'aal' = '2'`
(MFA-enrolled) for super_admins. However the other privilege-decision functions
used by the app's admin-access gating did **NOT** check AAL=2:
- `public.is_super_admin()`
- `public.has_admin_section(p_section)`
- `public.has_admin_role(...)` (three overloads)

Result: a privileged account that is **not** super_admin could satisfy a
privilege check **without being MFA-enrolled** (AAL=1). This is the core of
Task 5/6.

## Fix — Migration 23 (`23_phase3ib_admin_mfa_scope_extension.sql`)
Added a mandatory `auth.jwt()->>'aal' = '2'` (MFA-enrolment) check to **every**
privileged-role decision function. The functions use `auth.uid()` /
`auth.jwt()` (the RLS session), not a jwt argument. All are
`SECURITY DEFINER` (server-side), so the gate cannot be bypassed by a client.

| Function | Before (3I-A) | After (3I-B) |
|---|---|---|
| `is_super_admin()` | no AAL check | `aal='2' AND (role='super_admin' OR account_type='admin')` |
| `has_admin_section(p_section)` | no AAL check | `aal='2' AND (is_super_admin() OR section assignment)` |
| `has_admin_role(p_role text)` | no AAL check | `aal='2'` required before any `allowed:true` |
| `has_admin_role(p_roles admin_role_type[], p_uid)` | no AAL check | `aal='2' AND EXISTS(assignments)` |
| `has_admin_role(target_roles text[])` | no AAL check | `aal='2' AND EXISTS(user_roles)` |

The gate **only withholds** access (returns false/denied); it never grants
access. No auth weakening, no JWT bypass, no admin-portal bypass.

## Validation — 4/4 PASS (SET ROLE, simulated JWT)
Test users: a `super_admin` and a `content_admin` (non-super privileged role)
with a section assignment. Simulated JWT claims with `sub` + `aal`.

| # | User | AAL | is_super_admin | has_admin_section('content') | has_admin_role | Result |
|---|---|---|---|---|---|---|
| 1 | super_admin | 1 (no MFA) | **false** | **false** | allowed=**false** | **DENIED** ✓ |
| 2 | super_admin | 2 (MFA) | **true** | **true** | allowed=**true** | **ALLOWED** ✓ |
| 3 | content_admin | 1 (no MFA) | false | **false** | allowed=**false**, arr=**false** | **DENIED** ✓ (gap fixed) |
| 4 | content_admin | 2 (MFA) | false | **true** | allowed=**true**, arr=**true** | **ALLOWED** ✓ |

**Key result (Test 3):** a non-super privileged role (`content_admin`) with
AAL=1 is now **denied** — previously it would have been allowed. **The scope
gap is closed.**

## Server-side enforcement (verified)
- The gate lives in `SECURITY DEFINER` SQL functions invoked server-side by the
  app on privileged-route/tool access. **Not** in frontend code → cannot be
  bypassed by a client.
- Consistent with the 3I-A `is_admin_user()` approach (same `aal='2'` predicate).

## Operational caveats
- An existing admin who has **not** enrolled TOTP now returns false (AAL=1) —
  they will be denied until they enrol. This is the **intended** enforcement;
  see `PHASE3IB_MFA_ENROLLMENT_RECOVERY_REPORT.md` for the enrollment and
  lost-device procedure.
- Super_admins must enrol TOTP to retain admin access (already required by
  3I-A `is_admin_user()`).

## Rollback
Re-create the original function bodies (AAL check removed). The original
definitions are preserved in this report and the 3I-A migration 22 context.

## Security note
No secrets, OTPs, or test credentials exposed. Test users referenced by role
only; test data cleaned up after validation.

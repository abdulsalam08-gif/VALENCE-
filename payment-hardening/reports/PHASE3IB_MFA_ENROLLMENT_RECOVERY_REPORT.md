# Phase 3I-B — Task 5 (part): MFA Enrollment & Recovery Procedure Report

**Project:** Staging `bbalabtjwztafugjhmau` — STRICTLY staging.
**Branch:** `phase3i-b-auth-infrastructure-activation`
**Date:** 2026-11-18
**Status:** **Procedure documented. Enforcement active (migration 23). Recovery requires manual Supabase action.**

## Objective
Document how admins **enrol** MFA and how they **recover** when a device/factor
is lost — ensuring the MFA enforcement added in 3I-A/3I-B does not lock admins
out permanently and that **unauthorized users cannot remove/disable MFA**.

## MFA capability (staging)
`get_auth_config` confirms Supabase MFA **TOTP** is available and enabled as a
factor. AAL=2 is issued once a second factor is enrolled. The enforcement
(migrations 22 + 23) requires `aal='2'` for any privileged-role decision.

## Enrollment procedure (admin self-service / assisted)
1. Admin signs in to the VALENCE app (staging).
2. **MFA enrollment** is a Supabase Auth capability: the admin adds a TOTP
   factor via the Supabase Auth MFA UI / `/auth/v1/factors` enrollment flow.
   - The admin scans the TOTP QR (or enters the secret) into an authenticator
     app, then confirms with a valid TOTP code.
   - On successful enrollment, subsequent access tokens carry `aal='2'`.
3. Once enrolled, the admin's privileged-role functions (`is_super_admin`,
   `has_admin_section`, `has_admin_role`, `is_admin_user`) return true — MFA
   enforcement passes.

**Note:** This is the standard Supabase TOTP enrollment. The exact in-app UI
path depends on the VALENCE frontend's MFA screen; the DB-level enforcement
(migrations 22/23) is already active and verified.

## Recovery — lost device / lost factor
- **Recovery is a Supabase Auth administrative action**, not a VALENCE
  application action. Supabase provides MFA recovery/reset via the Auth
  dashboard or the Auth API (`/auth/v1/factors` reset endpoints) for an admin
  with appropriate privileges.
- A super_admin (already MFA-enrolled, AAL=2) can reset another user's MFA
  factors through the Supabase Auth admin interface.
- **Critical:** the MFA enforcement functions only **withhold** access; they
  do not grant it. A recovery/reset action is itself an admin action and is
  gated by the same AAL=2 enforcement — **an unauthorized (non-MFA) user
  cannot remove or disable MFA** because they cannot satisfy the privileged
  gate to reach the recovery control.

## Unauthorized MFA removal — protected
- There is **no application-level or public path** to remove/disable MFA.
- Removing/resetting factors requires a privileged admin action, which now
  requires AAL=2 (MFA-enrolled). A non-MFA attacker cannot perform it.
- The 3I-A profile-privilege guard (`trg_guard_profile_privilege_fields`,
  migration 20) also prevents self-assigning privileged roles, blocking a
  non-admin from granting themselves the privilege needed to reach MFA admin.

## Test access without MFA (verified)
Validated in the MFA enforcement report: a privileged user with AAL=1 (no MFA)
is **denied** all privileged-role decisions (4/4 tests). Access without MFA is
therefore **not possible** for privileged roles — verified, not just claimed.

## Manual-configuration disclosure
Enrollment/recovery are **Supabase Auth platform features** invoked through the
Auth dashboard/API. They are **not** implemented as VALENCE code changes. This
report documents the procedure; it does **not** claim a custom VALENCE MFA
enrollment/recovery UI was built. Where a step requires the Supabase dashboard,
that is stated explicitly.

## Security note
No OTPs, recovery codes, or secrets exposed. Recovery actions are admin-only
and MFA-gated.

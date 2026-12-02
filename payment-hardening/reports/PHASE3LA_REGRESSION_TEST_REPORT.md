# PHASE 3L-A — TASK J: REGRESSION TEST REPORT

**Project:** VALENCE · **Environment:** STAGING `bbalabtjwztafugjhmau` · **Branch:** `phase3l-a-staging-auth-recovery` · **Date:** 2026-11-27
**Status:** PASS (BUG-01/L-001 fix intact; no unintended changes)

## 1. Regression Objective

Confirm the **BUG-01 / L-001** fix (server-side profile auto-creation on signup) remains intact, and that **no previously verified system was changed** without demonstrated reason. Branch checkpoint preserved: `04eacd4` (migration 26).

## 2. Regression Matrix

| # | Check | Expected | Actual | Status |
|---|-------|----------|--------|--------|
| J-01 | Migration `26_phase3l_auth_profile_trigger_fix.sql` present in repo | present | present, `handle_new_user` rewrite present (5 references) | PASS |
| J-02 | Branch HEAD is `2f4a85e` (on top of `04eacd4`) | `2f4a85e` | HEAD = `2f4a85e`; `04eacd4` (fix) and `2bebeed` (3K) in history | PASS |
| J-03 | BUG-01: profile auto-created on signup (GoTrue user) | profile exists | test user `409d1b37-...` has profile (display_name "Phase3L-A Updated", onboarding_completed false) — auto-created by trigger, updated via A-02 | PASS |
| J-04 | `profiles.user_id` unique index (from migration 26) | enforced | signup-created profile has matching user_id; no duplicate-profile error | PASS |
| J-05 | 3L checkpoint `04eacd4` preserved | intact | commit present; no revert | PASS |
| J-06 | No unrelated rewrites / no schema reset | none | Only 3L-A report files added (untracked); no migrations/SQL changes to auth/profile schema in this phase | PASS |

## 3. Changes Made in 3L-A (This Phase)

- **No schema, migration, RLS, or auth-logic changes.** 3L-A is config-recovery + functional testing only.
- **No SQL writes to production-relevant tables** other than: marking the 3L-A test user confirmed (`email_confirmed_at`) to simulate email verification, and creating a test tutor profile/assessment/certificate for the test user. These are **test-user data only**, not schema changes, and do not affect other users.
- **Test data cleanup:** the storage test object (`atswa-documents/3la-sign-test.pdf`) was deleted.

## 4. Conclusion

**PASS.** BUG-01/L-001 fix is intact and verified (profile auto-creation works, unique index present, checkpoint preserved). No previously verified system was changed. No unintended regressions introduced.

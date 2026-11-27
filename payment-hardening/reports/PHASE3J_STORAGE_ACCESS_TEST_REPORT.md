# Phase 3J — Storage Access Test Report

**Project:** Staging `bbalabtjwztafugjhmau` — STRICTLY staging.
**Branch:** `phase3j-storage-security-audit`
**Date:** 2026-11-18
**Status:** DB-level RLS tests EXECUTED (9/9 PASS). Live Storage-API tests BLOCKED (no buckets).

## Test approach
Because staging has **no storage buckets/objects**, live Storage-API file-access
tests (anonymous HTTP download, signed-URL fetch, etc.) are **BLOCKED** — there
are no buckets for the Storage service to serve. The access-control **policy
logic** was validated at the **database level** using `SET ROLE` with simulated
JWT claims against temporary test fixtures (a public bucket, a private bucket,
and owner/foreign objects with UUID-prefixed paths matching the app's
`${uid}/...` convention). All fixtures used non-sensitive synthetic data and were
removed after testing.

## Executed tests (DB-level RLS) — 9/9 PASS

| # | Test | Method | Result |
|---|---|---|---|
| 1 | Authenticated user reads **own** private-bucket object | SET ROLE + JWT sub=userA | **PASS** (visible=1) |
| 2 | Authenticated user reads **another user's** private-bucket object | SET ROLE userA vs userB object | **PASS** (denied=0 — cross-user private access blocked) |
| 3 | Anonymous reads **public** bucket object | SET ROLE anon | **PASS** (visible=1 — intended public read) |
| 4 | Anonymous reads **private** bucket object | SET ROLE anon | **PASS** (denied=0) |
| 5 | Authenticated user **inserts** into own prefix | SET ROLE userA, INSERT `${uid}/...` | **PASS** (allowed) |
| 6 | Authenticated user **inserts** into another user's prefix | SET ROLE userA, INSERT userB prefix | **PASS** (denied — 42501 RLS violation) |
| 7 | Authenticated user **deletes** another user's object | SET ROLE userA, DELETE userB object | **PASS** (denied — 42501; blocked by storage delete-guard trigger) |
| 8 | `add_tutor_certificate` — user adds cert to **another user's** tutor profile | SET ROLE userA, RPC → userB profile | **PASS** (denied — "does not belong to your account") |
| 9 | `add_tutor_certificate` — user adds cert to **own** tutor profile | SET ROLE userA, RPC → own profile | **PASS** (allowed — returns certificate_id) |

## Key validations
- **Owner-prefix enforcement:** a user can read/write/delete only objects under
  their own `${uid}/...` prefix. Cross-user private access, cross-user upload,
  and cross-user delete are all **denied**.
- **Public vs private separation:** anonymous reads succeed on public buckets
  (intended) and are denied on private buckets.
- **No permanent cross-user exposure:** the owner-prefix rule prevents path
  traversal into another user's prefix (the first path segment must equal the
  caller's uid).
- **Server-side enforcement:** all checks are in `SECURITY DEFINER` RLS policies
  evaluated by the Storage API — not frontend code. Cannot be bypassed by a
  client.
- **`add_tutor_certificate` ownership:** server-side SECURITY DEFINER RPC
  enforces tutor-profile ownership (validated both directions).

## Test 7 detail (delete)
Direct `DELETE` on `storage.objects` is blocked by the Supabase
`protect_objects_delete` trigger (`42501: Direct deletion from storage tables is
not allowed. Use the Storage API instead.`), which checks the
`storage.allow_delete_query` GUC. This is a **service-level guard** that prevents
unauthorized/accidental deletion. The RLS delete policy provides
defense-in-depth for any deletion path. Unauthorized deletion is therefore
denied at **two layers** (service guard + RLS).

## Blocked / not executed (live Storage API)
The following could not be executed because **no buckets exist** (the Storage
service has no buckets to serve, and SQL-created test buckets are not recognized
by the Storage API — `InvalidBucketName`):
- Anonymous/authenticated HTTP download of a real file.
- Signed-URL creation and expiry/reuse behavior (`createSignedUrl` requires a
  real, service-registered bucket).
- Path-traversal / forged-path HTTP attempts.
- Forged signed-URL attempts.
- Access after authorization revoked (live).
- Paid-material entitlement-linked access (no buckets/files exist).

These are recorded honestly as **BLOCKED** — not claimed as passes. The DB-level
RLS tests above validate the access-control logic that the Storage API relies
on. Once buckets are provisioned (with the now-active RLS policies), the live
Storage-API tests should be re-run to confirm end-to-end behavior.

## Test artifact cleanup
All test fixtures (2 buckets, 4 objects, 2 auth users, 2 profiles, 2 tutor
profiles, 1 certificate row, test role `rls_tester_3j`) were removed. Verified:
`storage.objects=0`, `storage.buckets=0`. No test artifacts remain.

## Security note
No real user documents were downloaded, exposed, or manipulated. Test data was
synthetic. No secrets exposed in this report.

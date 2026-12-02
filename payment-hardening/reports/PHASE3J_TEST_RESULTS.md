# Phase 3J — Test Results

**Project:** Staging `bbalabtjwztafugjhmau` — STRICTLY staging.
**Branch:** `phase3j-storage-security-audit`
**Date:** 2026-11-18

Reconciled from `PHASE3J_TEST_MATRIX.md`. Categories mutually exclusive.
**23 tests: 10 Executed PASS, 6 Inspected, 7 Blocked.** No double-counting.

## Executed — PASS (10)
1. Anonymous access to private files → **DENIED** ✓
2. Authenticated access to own private files → **ALLOWED** ✓
3. Student A accessing Student B's private files → **DENIED** ✓
4. Public bucket exposure → **ALLOWED (intentional)** ✓
5. Unauthorized upload to foreign prefix → **DENIED (42501)** ✓
6. Unauthorized overwrite (foreign) → **DENIED (policy)** ✓
7. Unauthorized deletion of another user's file → **DENIED (42501 guard)** ✓
8. Path traversal / forged path → **DENIED (owner-prefix)** ✓
9. add_tutor_certificate cross-user → **DENIED** ✓
10. add_tutor_certificate own → **ALLOWED** ✓

## Inspected (6)
- Storage policies vs DB RLS interaction → consistent (server-side enforcement).
- Edge Functions accessing storage → none access storage (only paystack webhook).
- Bucket public/private config → no buckets exist (N/A).
- File size/type restrictions → not configured (manual follow-up).
- Orphaned files / DB-to-storage references → none (storage.objects empty).
- Build integrity → `npm run build` PASSES.

## Blocked (7) — no buckets/files exist
- Anonymous live HTTP download
- Authenticated live HTTP download
- Signed URL creation
- Signed URL expiration/reuse
- Forged signed URL
- Access after authorization revoked (live)
- Paid-material entitlement access

**Reason:** staging has **0 storage buckets and 0 objects**. The Storage
service has no buckets to serve, and SQL-created test buckets are not recognized
by the Storage API (`InvalidBucketName`). These tests require provisioned
buckets and cannot be run. The access-control **logic** they would exercise is
validated at the DB level (tests 1–10 above), which the Storage API relies on.

## Verification of no artifacts
After testing, all synthetic fixtures were removed. Verified:
`storage.objects = 0`, `storage.buckets = 0`, test role dropped, test users/
profiles/tutor_profiles/certificate removed. **No test artifacts remain.**

## Integrity note
No blocked or inspected test is reported as an executed pass. The 7 blocked
live-Storage-API tests are explicitly flagged and are the primary follow-up
(require bucket provisioning).

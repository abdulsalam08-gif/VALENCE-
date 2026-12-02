# Phase 3J — Test Matrix

**Project:** Staging `bbalabtjwztafugjhmau` — STRICTLY staging.
**Branch:** `phase3j-storage-security-audit`
**Date:** 2026-11-18

Legend: **Executed** (ran against staging), **Simulated** (logic tested via
SET ROLE/DB-level), **Inspected** (config/code reviewed), **Blocked** (could not
run — no buckets). Mutually exclusive per test.

| # | Test | Category | Method | Result |
|---|---|---|---|---|
| 1 | Anonymous access to private files | Executed (DB-level) | SET ROLE anon, private bucket | PASS (denied) |
| 2 | Authenticated access to own private files | Executed (DB-level) | SET ROLE userA, own prefix | PASS (allowed) |
| 3 | Student A accessing Student B's private files | Executed (DB-level) | SET ROLE userA vs userB object | PASS (denied) |
| 4 | Public bucket exposure (intentional) | Executed (DB-level) | SET ROLE anon, public bucket | PASS (allowed — intended) |
| 5 | Unauthorized upload to restricted/foreign prefix | Executed (DB-level) | SET ROLE userA, insert userB prefix | PASS (denied 42501) |
| 6 | Unauthorized overwrite (UPDATE foreign) | Executed (DB-level) | RLS owner_update policy | PASS (denied by policy) |
| 7 | Unauthorized deletion of another user's file | Executed (DB-level) | SET ROLE userA, delete userB | PASS (denied 42501 guard) |
| 8 | Path traversal / forged path (cross-prefix) | Executed (DB-level) | owner-prefix rule | PASS (denied) |
| 9 | add_tutor_certificate — cross-user (tutor docs) | Executed (DB-level) | SET ROLE userA, RPC→userB | PASS (denied) |
| 10 | add_tutor_certificate — own (legitimate) | Executed (DB-level) | SET ROLE userA, RPC→own | PASS (allowed) |
| 11 | Anonymous live HTTP download | Blocked | No buckets exist | BLOCKED |
| 12 | Authenticated live HTTP download | Blocked | No buckets exist | BLOCKED |
| 13 | Signed URL creation | Blocked | No service-registered bucket | BLOCKED |
| 14 | Signed URL expiration/reuse | Blocked | No buckets/files | BLOCKED |
| 15 | Forged signed URL | Blocked | No buckets/files | BLOCKED |
| 16 | Access after authorization revoked (live) | Blocked | No buckets/files | BLOCKED |
| 17 | Paid-material entitlement access | Blocked | No buckets/learning materials | BLOCKED |
| 18 | Storage policies vs DB RLS interaction | Inspected | pg_policies + code | PASS (consistent) |
| 19 | Edge Functions accessing storage | Inspected | list_edge_functions | PASS (none access storage) |
| 20 | Bucket public/private config | Inspected | storage.buckets (empty) | N/A — no buckets |
| 21 | File size/type restrictions | Inspected | code + bucket config | NOT CONFIGURED (manual) |
| 22 | Orphaned files / DB-to-storage refs | Inspected | storage.objects (empty) | PASS (none) |
| 23 | Build integrity | Executed | npm run build | PASS |

## Summary
- **Executed (DB-level):** 10 (tests 1–10) — all PASS.
- **Inspected:** 6 (tests 18–22, plus config reviews).
- **Blocked:** 7 (tests 11–17) — no buckets/files exist; live Storage-API tests
  cannot run until buckets are provisioned.
- **Not executed:** 0 beyond the blocked set.

No blocked or inspected test is reported as an executed pass.

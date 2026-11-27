# Phase 3J — Storage Policy Audit Report

**Project:** Staging `bbalabtjwztafugjhmau` — STRICTLY staging.
**Branch:** `phase3j-storage-security-audit`
**Date:** 2026-11-18
**Status:** Policy audit complete. Found & remediated the missing storage RLS layer.

## Objective
Audit storage bucket policies, permissiveness, conflicts, upload/download/update/
delete permissions, ownership/authorization, signed URLs, and interaction with
DB RLS and privileged functions.

## Pre-remediation policy state (FINDING — HIGH)
`storage.objects` and `storage.buckets` both have **Row-Level Security ENABLED
with ZERO policies** (`relrowsecurity=true`, `policy_count=0`). This means:
- There was **no access-control layer** governing storage object access.
- With RLS on and no policies, access is default-deny — so once buckets are
  created, **neither public-bucket reads nor legitimate owner access would
  function**, and there is **no server-side ownership enforcement** for private
  buckets. Private-bucket files would be inaccessible to their owners (and,
  absent correct policies, the storage service could not authorize any user).

This is the core storage security gap: the access-control policies that should
govern every file read/write were entirely absent.

## Public vs private bucket intent (from code review)
| Bucket | Intended access | Code basis | Risk if misconfigured |
|---|---|---|---|
| `avatars` | **public** | `getPublicUrl()` | Low — avatars are intended public; predictable `${uid}/avatar.ext` path is acceptable for avatars |
| `community-media` | **public** | `getPublicUrl()` | Low — gallery is intended public; random suffix prevents guessing |
| `atswa-documents` | **private** | stored as `visibility='private'` | **High** — sensitive guidance docs must not be public |
| `tutor-certificates` | **private** | "private certificate bucket" comment | **High** — tutor credentials/documents must not be public |
| `message-attachments` | **private** | `createSignedUrl()` | **High** — private message attachments |

Per the task constraint, public buckets were **not** made private
indiscriminately — `avatars` and `community-media` legitimately require public
read access.

## Code-level findings
1. **`atswa-documents` retrieval gap (MEDIUM):** `fetchAtswaDocuments()` returns
   the stored object **path** (`fileName`) as the `url`, but **generates no
   signed URL**. The path alone grants no access (storage RLS governs actual
   access), but the document is non-viewable without a signed URL. Requires a
   private bucket + server-side signed-URL generation with ownership check.
2. **`message-attachments` signed URL (GOOD):** uses `createSignedUrl(path,
   3600)` (1-hr expiry). Path authorization relies on storage.objects RLS
   owner-prefix — the IDOR surface (a caller passing another user's path) is
   closed by the RLS policy (validated — see Access Test Report).
3. **`add_tutor_certificate` ownership (GOOD):** SECURITY DEFINER RPC validates
   `v_profile_id IS DISTINCT FROM auth.uid()'s profile` — server-side ownership
   enforcement (validated both ways).
4. **`add_tutor_certificate` document_url (LOW):** accepts any `document_url`
   (length ≥5) without verifying the path belongs to the caller's prefix. No
   access is granted (file access is governed by storage RLS); the metadata may
   reference a foreign path. Defense-in-depth: could validate prefix server-side.
5. **DB RLS on metadata tables (GOOD):** `profile_photos`, `tutor_certificates`,
   `competition_certificates` have own+admin SELECT/INSERT/UPDATE/DELETE
   policies. These govern the **metadata/URL records**; actual file access is
   governed by the storage.objects RLS layer (now added).

## Remediation applied (see Remediation Report)
Migration 24 installed **7 storage RLS policies** on `storage.objects` and
`storage.buckets` (additive, reversible):
- Public-bucket reads (anon + authenticated) for SELECT.
- Owner-prefix INSERT/SELECT/UPDATE/DELETE for authenticated (first path
  segment = `auth.uid()`), plus service_role full access.
- Bucket visibility: public buckets readable by anon/authenticated; private
  buckets visible only to service_role.

This gives server-side, database-enforced ownership/authorization for all
storage operations, consistent with the DB RLS model used across the app.

## Policy-vs-RLS interaction
- Storage object access is enforced **server-side** by the Supabase Storage API
  evaluating these RLS policies against the requesting user's role — NOT by
  frontend code. A client cannot bypass the owner-prefix rule.
- Privileged storage operations: admins/service_role. `service_role` has full
  access via the policies (required for the Storage service, signed URLs,
  metadata, lifecycle). Admin-level file operations would go through
  service-backed RPCs; the privileged-role MFA gate (Phase 3I-B, migrations
  22/23) applies to admin **functions**, complementing storage RLS.

## No conflicts / no weakening
- No existing policies were modified or deleted (there were none on storage).
- No buckets, files, or records were deleted during the audit.
- Auth, RLS on app tables, and privileged functions were not weakened.

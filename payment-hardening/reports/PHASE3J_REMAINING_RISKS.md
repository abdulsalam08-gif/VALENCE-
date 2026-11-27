# Phase 3J — Remaining Risks

**Project:** Staging `bbalabtjwztafugjhmau` — STRICTLY staging.
**Branch:** `phase3j-storage-security-audit`
**Date:** 2026-11-18

## RISK 1 — Storage entirely unprovisioned (HIGH — launch blocker)
- **What:** 0 buckets exist despite 5 code-referenced buckets
  (`avatars`, `community-media`, `atswa-documents`, `tutor-certificates`,
  `message-attachments`). All storage features (avatars, gallery, ATSWA docs,
  tutor certificates, message attachments) are **non-functional** on staging.
- **Impact:** No files are exposed (none exist), but the storage layer is not
  ready for launch. Any attempt to use storage features fails.
- **Mitigation required (manual):** Provision the 5 buckets via the Supabase
  dashboard/Storage API with correct public/private flags:
  - public: `avatars`, `community-media`
  - private: `atswa-documents`, `tutor-certificates`, `message-attachments`
  - Set `file_size_limit` / `allowed_mime_types` per bucket.
  - The RLS access-control layer (migration 24) is now in place to govern access
    once buckets exist.

## RISK 2 — Live Storage-API tests not executed (MEDIUM — verification gap)
- **What:** 7 live Storage-API tests (HTTP download, signed-URL creation/expiry,
  forged URL, revoked-access, paid-material access) are **BLOCKED** — no
  buckets/files exist.
- **Impact:** End-to-end storage behavior is not yet verified against the live
  Storage API. The policy logic is validated at the DB level (9/9), but live
  confirmation is pending.
- **Mitigation required:** After buckets are provisioned, re-run the live
  Storage-API tests (anon/authenticated download, signed-URL expiry/reuse,
  path-traversal, paid-entitlement access).

## RISK 3 — `atswa-documents` retrieval gap (MEDIUM)
- **What:** `fetchAtswaDocuments()` returns the object path but **no signed
  URL**; sensitive guidance docs are non-viewable and rely entirely on storage
  RLS for any future access.
- **Impact:** Functionally broken retrieval; if the bucket were ever public,
  docs would be exposed (currently mitigated by the private-bucket requirement
  + RLS).
- **Mitigation required:** Add server-side signed-URL generation with ownership
  check to ATSWA document retrieval (frontend/RPC change). Verify
  `tutor-certificates` retrieval similarly.

## RISK 4 — `add_tutor_certificate` document_url not prefix-validated (LOW)
- **What:** The RPC accepts any `document_url` (length ≥5) without verifying the
  path belongs to the caller's prefix.
- **Impact:** Metadata may reference a foreign path; no file access is granted
  (storage RLS governs actual access). Defense-in-depth gap.
- **Mitigation required (optional):** Validate the path's first segment equals
  `auth.uid()` inside the RPC.

## RISK 5 — File size/type restrictions not configured (LOW)
- **What:** No per-bucket `file_size_limit` / `allowed_mime_types`.
- **Impact:** No server-side upload size/type enforcement once buckets exist.
- **Mitigation required:** Configure per-bucket limits in the Supabase dashboard.

## Existing controls verified (not risks)
- `add_tutor_certificate` server-side ownership enforcement — VERIFIED.
- DB RLS on `profile_photos`, `tutor_certificates`, `competition_certificates`
  (own+admin) — VERIFIED.
- Storage delete-guard trigger (`protect_objects_delete`) — VERIFIED (blocks
  unauthorized/accidental deletion).
- No Edge Function accesses storage — VERIFIED.
- Storage RLS layer installed (migration 24) — VERIFIED (7 policies, 9/9 DB
  tests pass).

## Resolution status
- **Closed by 3J:** Missing storage access-control layer (RISK 2 mitigation —
  policies installed & validated).
- **Remain open (manual):** RISK 1 (provision buckets), RISK 2 (re-run live
  tests), RISK 3 (signed-URL retrieval), RISK 4 (prefix validation), RISK 5
  (size/type limits).

**VALENCE is NOT declared production-ready.** Storage must be provisioned and
live-verified before launch.

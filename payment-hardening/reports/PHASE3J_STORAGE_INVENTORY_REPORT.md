# Phase 3J — Storage Inventory Report

**Project:** Staging `bbalabtjwztafugjhmau` (`valence-phase2-test`) — STRICTLY staging.
**Branch:** `phase3j-storage-security-audit`
**Date:** 2026-11-18
**Status:** Inventory complete. **Storage service is enabled but UNCONFIGURED — zero buckets exist.**

## Environment verified
- Staging project `bbalabtjwztafugjhmau` = `valence-phase2-test`, ACTIVE_HEALTHY,
  eu-west-1, Postgres 17. ✓
- Branch `phase3j-storage-security-audit` created from checkpoint `ec35dff`
  (Phase 3I-B). Live `gdgeogzmrvxtwdqtlwbu` NEVER touched. ✓

## Storage service status
`get_project_health` → **storage: ACTIVE_HEALTHY**. The Storage service is
running, but no buckets have been provisioned.

## Bucket inventory
`storage.buckets` query returns **0 rows**. There are **no storage buckets** on
staging. `storage.objects` also returns **0 rows** (no files).

| Bucket | Referenced in code | Exists in staging | Intended access |
|---|---|---|---|
| `avatars` | `src/lib/auth.js` (uploadAvatar) | **NO** | public (avatars) |
| `community-media` | `src/lib/auth.js` (uploadGalleryPhoto) | **NO** | public (gallery) |
| `atswa-documents` | `src/lib/auth.js` (uploadAtswaDocument) | **NO** | **private** (sensitive guidance docs) |
| `tutor-certificates` | `src/lib/tutor.js` (uploadTutorCertificate) | **NO** | **private** (tutor credentials) |
| `message-attachments` | `src/lib/messaging.js` (ATTACH_BUCKET) | **NO** | **private** (message attachments) |

**All 5 code-referenced buckets DO NOT EXIST.** This is a confirmed
bucket-name/configuration mismatch: the application code assumes buckets that
were never created. (The Storage REST `GET /storage/v1/buckets` route is not
exposed; the `storage.buckets` table is the authoritative source and is empty.)

## Storage-related database tables & RPCs
- **storage schema** (Supabase internals): `buckets`, `objects`,
  `bucket_lifecycle_states`, `s3_multipart_uploads`, `migrations`, etc. All
  present; `buckets`/`objects` empty.
- **`public.add_tutor_certificate(...)`** — SECURITY DEFINER RPC that records a
  certificate `document_url` (a storage object path) in `tutor_certificates`.
  Includes a server-side ownership check (see Policy Audit).
- **DB tables storing storage file references (URL/path columns):** 117 columns
  across the schema. Sensitive file-bearing tables include:
  - `tutor_certificates.document_url` (tutor credentials — private)
  - `professional_credentials.document_url`, `professional_verifications.document_url`,
    `verification_requests.document_url` (verification docs — private)
  - `payment_receipts.receipt_url`, `receipts.receipt_url` (receipts — private)
  - `competition_certificates.certificate_url`, `cpd_webinar_registrations.certificate_url`
  - `assignment_submissions.file_url` (student submissions)
  - `message_attachments.file_url`, `announcement_attachments.file_url`
  - `learning_resources.resource_url` (learning materials — may be paid)
  - `opportunities.flyer_url`/`supporting_documents`, `opportunity_applications.document_urls`
  - `profile_photos.url`, `profiles.profile_photo_url` (avatars/gallery — public)
  - `promotional_banners.image_url`, `advertising_campaigns.banner_url`,
    `advertisers.logo_url` (public promotional assets)
  - `video_resources.youtube_url` (external, not storage)

## Frontend storage usage (upload/download mechanisms)
- `avatars`: `uploadAvatar()` → `${uid}/avatar.ext`, `upsert:true`, then
  `getPublicUrl()` (public URL).
- `community-media`: `uploadGalleryPhoto()` → `${uid}/<random>.ext`, then
  `getPublicUrl()` (public URL).
- `atswa-documents`: `uploadAtswaDocument()` → `${uid}/atswa-docs/<random>.ext`;
  stores the **object path** (`fileName`) as `url` in `profile_photos` with
  `visibility='private'`. **No signed URL generated on retrieval** (see Policy
  Audit — finding).
- `tutor-certificates`: `uploadTutorCertificate()` → `${uid}/certificates/${tutorProfileId}/<random>.ext`;
  path recorded via `add_tutor_certificate` RPC. Private.
- `message-attachments`: `uploadAttachment()` → `${uid}/${conversationId}/<random>.ext`
  (`upsert:false`); `getAttachmentSignedUrl()` → `createSignedUrl(path, 3600)`
  (1-hour signed URL). Private.

## Signed URL mechanisms
- Only `message-attachments` uses `createSignedUrl` (3600s expiry). Path
  authorization relies on storage.objects RLS (owner-prefix). `atswa-documents`
  and `tutor-certificates` do **not** generate signed URLs on retrieval.

## Edge Functions accessing storage
- Only Edge Function: `handle-paystack-webhook` (`verify_jwt=false`) — **does
  NOT access storage**. No Edge Function touches storage.

## Orphaned files / DB-to-storage references
- None to assess: `storage.objects` is empty (0 files), so there are no orphaned
  files or inconsistent references to enumerate. (DB tables hold URL/path
  references, but no storage objects back them.)

## File size / type restrictions
- No buckets exist, so no per-bucket `file_size_limit` / `allowed_mime_types`
  are configured. Code does not enforce client-side size/type limits beyond
  browser-native file inputs.

## Conclusion
Storage is **entirely unconfigured**: the service is up, but **no buckets, no
files, and no storage access-control policies** exist. The application's
storage features (avatars, gallery, ATSWA docs, tutor certificates, message
attachments) are **non-functional** on staging. No files are exposed (there are
no files), but the configuration gap is the primary finding — buckets must be
provisioned with correct public/private flags and the storage.objects RLS layer
must be active before any storage feature goes live.

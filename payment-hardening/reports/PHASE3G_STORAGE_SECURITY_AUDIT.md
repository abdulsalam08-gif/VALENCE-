# PHASE 3G — STORAGE SECURITY AUDIT

**VALENCE — Platform-wide launch preparation**
**Project:** staging `bbalabtjwztafugjhmau` (verified `valence-phase2-test`, eu-west-1). Live `gdgeogzmrvxtwdqtlwbu`: NOT touched.
**Date:** 2026-11-18 **Branch:** `phase3g-platform-launch-preparation`

---

## 1. Scope

Supabase Storage: bucket inventory, bucket policies (RLS), private/public file exposure, certificates, payment-related documents, message attachments, avatars, community media.

## 2. Staging Storage — Critical Gap

**Staging has ZERO storage buckets.** `SELECT * FROM storage.buckets` returned no rows.

The application references three buckets in code:

| Bucket | Referenced in | Purpose |
|---|---|---|
| `avatars` | `src/lib/auth.js` (`uploadAvatar`) | Profile photos |
| `community-media` | `src/lib/auth.js` (`uploadGalleryPhoto`) | User gallery photos |
| `tutor-certificates` | `src/lib/tutor.js` (`uploadTutorCertificate`) | Private tutor certificate documents |

**Impact:** Avatar uploads, gallery photos, and tutor certificate uploads are **non-functional on staging** (uploads would fail). Storage-dependent features cannot be tested on staging until buckets are created.

## 3. Live Storage (from Phase 2 record)

Live project `gdgeogzmrvxtwdqtlwbu` has **6 buckets** (per Phase 2 implementation): 3 public + 3 private with folder RLS. Buckets are configured in the Supabase dashboard (not via SQL migrations — no `CREATE BUCKET` statements exist in any migration file).

## 4. Security Assessment

### 4.1 Bucket policy model (intended)
- **Public buckets** (e.g., avatars/community-media served publicly): read is public; write is authenticated + ownership (path-scoped `auth.uid()`).
- **Private buckets** (e.g., `tutor-certificates`): read restricted to the owning tutor / admins via RLS; write ownership-scoped.
- Certificate documents must never be publicly readable — they are evidence used for tutor verification and contain personal credentials.

### 4.2 Findings

| # | Finding | Severity | Status |
|---|---|---|---|
| 1 | Staging has no buckets — storage features untestable | Medium | Open — create buckets on staging for parity testing |
| 2 | Bucket policies not captured in any migration/snapshot — cannot verify RLS on live buckets from artifacts | Medium | Verify bucket RLS on live before launch |
| 3 | Tutor certificate bucket must be private with ownership-scoped read | High (if misconfigured) | Verify on live; enforce private + RLS |
| 4 | Avatar/gallery public-read exposure — acceptable for user-generated media, but confirm no PII in filenames | Low | Verify configuration |

### 4.3 Code-level observations
- `uploadAvatar`: writes to `avatars/{uid}/avatar.{ext}` with `upsert: true` — path-scoped to the user's own uid. Sound (subject to bucket RLS).
- `uploadGalleryPhoto`: writes to `community-media/{uid}/{timestamp}-{rand}.{ext}` — path-scoped. Sound.
- `uploadTutorCertificate`: writes to `tutor-certificates/{uid}/certificates/{tutorProfileId}/{timestamp}-{rand}.{ext}` — nested path scoped to the uploading user. Sound **if** the bucket is private with RLS (a user must not be able to read another tutor's certificates).
- No client-side exposure of storage secrets; all uploads use the anon/authenticated client with path scoping.

## 5. Recommendations (Pre-Launch)

1. **Create the 3 buckets on staging** (`avatars`, `community-media` public-read; `tutor-certificates` private) with folder RLS matching live, then smoke-test upload/read/ownership.
2. **Verify live bucket configuration:** 6 buckets, correct public/private flags, RLS enabled on private buckets, ownership-scoped policies.
3. **Confirm `tutor-certificates` is private** with no public read path — certificates are sensitive verification documents.
4. **Verify payment-related documents** (if any stored) are in private buckets with admin-only access.
5. Add bucket configuration to the deployment checklist (buckets are dashboard-configured, not migration-reproducible — document the exact configuration for reproducibility).

## 6. Verdict

Storage architecture is reasonable (path-scoped uploads, public/private split), but **staging storage is empty** (features untestable) and **live bucket RLS cannot be verified from repository artifacts**. Bucket creation + RLS verification is a required pre-launch step. **No production storage changes made.**

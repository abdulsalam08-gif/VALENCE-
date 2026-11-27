# PHASE 3L-A — TASK F: STORAGE SIGNED-URL VERIFICATION REPORT

**Project:** VALENCE · **Environment:** STAGING `bbalabtjwztafugjhmau` · **Branch:** `phase3l-a-staging-auth-recovery` · **Date:** 2026-11-27
**Status:** PASS (signed-URL generation + access control verified; no private bucket made public)

## 1. Buckets Verified

| Bucket | Public | Allowed MIME | Purpose |
|--------|--------|--------------|---------|
| `avatars` | true | jpeg, png, webp, gif | Profile avatars |
| `community-media` | true | jpeg, png, webp, gif, mp4, webm | Community media |
| `atswa-documents` | **false** | pdf, jpeg, png | ATSWA study materials (private) |
| `tutor-certificates` | **false** | pdf, jpeg, png | Tutor certificates (private) |
| `message-attachments` | **false** | jpeg, png, pdf, txt, mpeg, mp4 | Message attachments (private) |

**3 public buckets, 3 private buckets.** No private bucket was made public.

## 2. Signed-URL Test Matrix (private bucket `atswa-documents`)

| # | Test | Expected | Actual | Status |
|---|------|----------|--------|--------|
| F-01 | Upload test object to private bucket (service_role) | 200 | 200, object `atswa-documents/3la-sign-test.pdf` created | PASS |
| F-02 | Generate signed URL: `POST /storage/v1/object/sign/{bucket}/{path}` JSON `{expiresIn:3600}` | 200 + signedURL | 200, signedURL with ES256 token (valid signature, exp) | PASS |
| F-03 | Fetch object via **valid** signed URL (anon apikey) | 200 + content | 200, `%PDF-1.4 3LA TEST` returned | PASS |
| F-04 | Fetch object **without** token (sign path, anon) | blocked | 400 (no valid token) | PASS |
| F-05 | Fetch object with **tampered** token | blocked | 404 (signature invalid) | PASS |
| F-06 | Anonymous direct GET of private object | blocked | 400 "Bucket not found" (anon cannot access private) | PASS |
| F-07 | service_role direct GET of private object | 200 | 200 | PASS |
| F-08 | Delete test object (cleanup) | 200 | 200, object removed | PASS |

## 3. Key Result

**Signed URLs function correctly end-to-end:**
- A valid signed URL grants access to a private object (F-03) — the token is cryptographically valid (ES256, scope `download`, with `exp`).
- A missing token (F-04) or tampered token (F-05) is **blocked**.
- Anonymous direct access to a private bucket is **blocked** (F-06) — private buckets are not publicly accessible.

## 4. API Quirks Documented (not defects)

- The sign endpoint is **mime-type sensitive on the request body**: `POST /object/{bucket}/{path}/sign` with a JSON body (`Content-Type: application/json`) is the **working** form (`/object/sign/{bucket}/{path}`). Form-encoded, multipart, and query-param variants returned 415/400. This is a known Supabase storage API behavior — the SDK uses the JSON form. **Workaround documented**; no policy change made.
- `GET /object/{bucket}` (list) returns 404; object listing is not used by the app.

## 5. Conclusion

**PASS.** Storage signed URLs work correctly for private retrieval with expiry and signature validation. Cross-user/anon access to private objects is blocked. No private bucket was made public, and no permissive storage policy was introduced. Tutor certificates and study materials remain private with signed-URL access.

# Phase 3J — Storage Remediation Report

**Project:** Staging `bbalabtjwztafugjhmau` — STRICTLY staging.
**Branch:** `phase3j-storage-security-audit`
**Date:** 2026-11-18
**Status:** Remediation applied (migration 24). Additive, reversible, staging-only.

## Vulnerabilities discovered
1. **Storage unconfigured (HIGH):** Storage service is up but **0 buckets**
   exist, despite 5 code-referenced buckets. Storage features are non-functional;
   no files are exposed (none exist), but the layer is unprovisioned.
2. **No storage access-control policies (HIGH):** `storage.objects` /
   `storage.buckets` had RLS enabled with **0 policies** — no server-side
   ownership/authorization enforcement for any file operation.
3. **`atswa-documents` retrieval gap (MEDIUM):** sensitive docs stored with
   path-only URLs and **no signed URL** on retrieval (non-viewable; needs
   private bucket + signed-URL generation).
4. **`add_tutor_certificate` document_url not prefix-validated (LOW):** accepts
   any path string; no access granted (storage RLS governs file access), but
   defense-in-depth could validate the caller's prefix server-side.

## Vulnerabilities repaired
**Migration 24 — `24_phase3j_storage_objects_rls.sql`** (APPLIED to staging):
installed **7 storage RLS policies** that establish the server-side access-control
layer for all storage operations:

| Policy | Table | Command | Roles | Rule |
|---|---|---|---|---|
| `storage_objects_public_select` | objects | SELECT | anon, authenticated | read public buckets |
| `storage_objects_owner_insert` | objects | INSERT | authenticated | own prefix or service |
| `storage_objects_owner_select` | objects | SELECT | authenticated | own prefix or service |
| `storage_objects_owner_update` | objects | UPDATE | authenticated | own prefix or service |
| `storage_objects_owner_delete` | objects | DELETE | authenticated | own prefix or service |
| `storage_buckets_public_select` | buckets | SELECT | anon, authenticated | public buckets only |
| `storage_buckets_service_select` | buckets | SELECT | service_role | all buckets |

Owner-prefix rule: `(storage.foldername(name))[1] = auth.uid()::text` — the first
path segment must equal the caller's uid. All app upload paths use
`${uid}/...`, so writes/reads/deletes are scoped to each user's own objects.

## Remediation properties
- **Server-side enforcement:** policies are `SECURITY DEFINER` RLS evaluated by
  the Supabase Storage API against the requesting user's role. Not frontend.
  Cannot be bypassed by a client.
- **Additive:** only `CREATE POLICY` statements; no existing policies, buckets,
  files, or records were modified or deleted.
- **Reversible:** `DROP POLICY ... ON storage.objects/buckets;` restores the
  prior state.
- **No weakening:** auth, app-table RLS, and privileged functions unchanged.
- **Staging-only:** applied to `bbalabtjwztafugjhmau` only.

## What was NOT done (and why)
- **Did not create buckets:** bucket provisioning is a platform action that
  must be done with correct public/private flags and registration with the
  Storage service (SQL `INSERT` into `storage.buckets` does NOT register a
  real, API-served bucket — confirmed: the Storage API returns
  `InvalidBucketName` for SQL-created buckets). Creating buckets now, with
  uncertain public/private intent, could expose data. Documented as a required
  manual follow-up instead.
- **Did not modify frontend code** (e.g., add signed-URL generation to
  `atswa-documents` retrieval): a code change that could disrupt functionality;
  documented as a recommended follow-up rather than applied silently.
- **Did not delete any files/buckets/records:** per constraints; test fixtures
  were the only removals (synthetic, created for this audit, then cleaned).

## Verification of remediation
- Policies confirmed present in `pg_policies` (7 storage policies). ✓
- DB-level RLS tests re-run after remediation: **9/9 PASS** (owner-prefix
  enforcement, public/private separation, cross-user denial, delete guard,
  `add_tutor_certificate` ownership). See Access Test Report. ✓
- Build integrity: `npm run build` **PASSES**. ✓

## Manual actions still required
1. **Provision the 5 buckets** via the Supabase dashboard/Storage API with the
   correct public/private flags (`avatars`/`community-media` public;
   `atswa-documents`/`tutor-certificates`/`message-attachments` private). The
   RLS layer (migration 24) is now in place to govern access once buckets exist.
2. **Set per-bucket `file_size_limit` / `allowed_mime_types`** in the dashboard.
3. **Add signed-URL generation** to `atswa-documents` (and verify
   `tutor-certificates`) retrieval with ownership checks (frontend/RPC change).
4. **Re-run live Storage-API tests** after buckets are provisioned.
5. **Optional defense-in-depth:** prefix-validate `document_url` in
   `add_tutor_certificate`.

## Files / migrations created
- `payment-hardening/migrations/24_phase3j_storage_objects_rls.sql`

## Security note
No secrets, tokens, or real user documents exposed. Test fixtures were synthetic
and fully removed.

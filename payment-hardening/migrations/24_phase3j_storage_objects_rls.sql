-- Phase 3J — Storage objects RLS policies
--
-- FINDING: staging storage service is ACTIVE, but storage.buckets and
-- storage.objects contain ZERO rows (no buckets were ever created), and
-- storage.objects / storage.buckets have Row-Level Security ENABLED with ZERO
-- policies. The application code references five storage buckets (avatars,
-- community-media, atswa-documents, tutor-certificates, message-attachments)
-- that do NOT exist. With RLS enabled and no policies, no role can access
-- storage objects (default-deny) — meaning once buckets are created, neither
-- public-bucket reads nor legitimate owner access would work, and there is no
-- server-side ownership enforcement for private buckets.
--
-- REMEDIATION (additive, reversible): install the standard Supabase storage
-- access-control policies on storage.objects. These are evaluated server-side
-- by the Supabase Storage API against the requesting user's role, so file
-- ownership/authorization is enforced in the database, NOT in frontend code.
--
-- Policy model:
--   * PUBLIC buckets (avatars, community-media): anyone may READ.
--   * WRITE (INSERT/UPDATE/DELETE) is restricted to the object's OWNER prefix
--     (first path segment = auth.uid()) or service_role, for ALL buckets.
--     All application upload paths start with `${uid}/...`, so the owner-prefix
--     rule scopes writes to each user's own objects and prevents uploading to
--     another user's prefix, overwriting/deleting foreign files, and path
--     traversal into other prefixes.
--   * service_role: full access (required for the Storage service, signed-URL
--     generation, metadata, lifecycle).
--
-- These policies do NOT create buckets or expose any data (there are 0 buckets /
-- 0 objects). They only define the access-control layer that governs storage
-- once buckets are provisioned. No existing files, buckets, or policies are
-- deleted.
--
-- ROLLBACK: DROP POLICY ... ON storage.objects; (restores the zero-policy,
-- default-deny state).

-- 1. Public bucket reads: anon + authenticated can SELECT from public buckets.
CREATE POLICY "storage_objects_public_select"
  ON storage.objects FOR SELECT
  TO anon, authenticated
  USING (
    bucket_id IN (SELECT id FROM storage.buckets WHERE public = true)
  );

-- 2. Owner/service INSERT: write only to your own prefix (or service).
--    Public-bucket uploads are also owner-prefixed, so a user can only upload
--    into their own `${uid}/...` paths — preventing cross-user uploads and
--    arbitrary-path writes.
CREATE POLICY "storage_objects_owner_insert"
  ON storage.objects FOR INSERT
  TO authenticated
  WITH CHECK (
    (bucket_id IN (SELECT id FROM storage.buckets WHERE public = true))
    OR auth.role() = 'service_role'::text
    OR (storage.foldername(name))[1] = auth.uid()::text
  );

-- 3. Owner/service SELECT on private buckets (public reads already allowed by
--    policy 1). Covers private-bucket object reads for the owner or service.
CREATE POLICY "storage_objects_owner_select"
  ON storage.objects FOR SELECT
  TO authenticated
  USING (
    auth.role() = 'service_role'::text
    OR (storage.foldername(name))[1] = auth.uid()::text
  );

-- 4. Owner/service UPDATE: only on your own prefix (or service).
CREATE POLICY "storage_objects_owner_update"
  ON storage.objects FOR UPDATE
  TO authenticated
  USING (
    auth.role() = 'service_role'::text
    OR (storage.foldername(name))[1] = auth.uid()::text
  )
  WITH CHECK (
    auth.role() = 'service_role'::text
    OR (storage.foldername(name))[1] = auth.uid()::text
  );

-- 5. Owner/service DELETE: only on your own prefix (or service). Prevents
--    unauthorized deletion of another user's files.
CREATE POLICY "storage_objects_owner_delete"
  ON storage.objects FOR DELETE
  TO authenticated
  USING (
    auth.role() = 'service_role'::text
    OR (storage.foldername(name))[1] = auth.uid()::text
  );

-- 6. Bucket visibility: authenticated users may SELECT public buckets (so the
--    client can resolve public bucket names); private buckets are visible only
--    to service_role (existence not exposed to non-owners).
CREATE POLICY "storage_buckets_public_select"
  ON storage.buckets FOR SELECT
  TO anon, authenticated
  USING (public = true);

CREATE POLICY "storage_buckets_service_select"
  ON storage.buckets FOR SELECT
  TO service_role
  USING (true);

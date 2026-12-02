# PHASE 3H — REMAINING RISKS

**VALENCE — RLS remediation residual risk register**
**Project:** staging `bbalabtjwztafugjhmau` (`valence-phase2-test`). **Date:** 2026-11-18

## 1. Remediation Not Yet Applied to Live (CRITICAL — pre-launch)

The 84-table RLS remediation (324 policies + RLS enablement) was executed and validated on **staging only**. Live `gdgeogzmrvxtwdqtlwbu` still has all tables RLS-disabled/exposed. **Production deployment requires a separate approved run** of `payment-hardening/migrations/19_phase3h_rls_policies.sql` (plus the Phase 3G `ENABLE ROW LEVEL SECURITY` statements) after the Phase 3F schema-first migration. Until applied, live data remains directly API-exposed.

## 2. Excessive Table Grants (MEDIUM — pre-launch hardening)

All remediated tables retain full DML grants (DELETE/INSERT/REFERENCES/SELECT/TRIGGER/TRUNCATE/UPDATE) to `anon` and `authenticated` — standard Supabase defaults. RLS now governs access, so exposure is controlled; but grants are broader than needed. A follow-up hardening pass should REVOKE `DELETE`/`INSERT`/`UPDATE`/`TRUNCATE`/`REFERENCES` from `anon`/`authenticated` on tables where only reads or service-only writes are required, leaving RLS to enforce row scope. This reduces the attack surface if any RLS policy is later found faulty. **Not executed in 3H** (grant changes are a separate, riskier class of change).

## 3. Frontend Direct-Read Compatibility (LOW–MEDIUM — verify after deploy)

Several frontend files read tables directly (`profile_photos`, `tutor_profiles`, `tutor_certificates`, `competitions`, `flashcard_decks`, `student_notes`, `study_plans`, `reading_progress`, `study_sessions_log`, `syllabus_progress`, `delivery_zones`, `examination_sessions`, `exemption_guidelines`, `tutor_assessments`). Policies were designed to permit the app's expected access. **Staging has almost no real data** (profiles/courses/faqs empty), so end-to-end UI behavior with real data was not exercised. A post-deploy smoke test with a real authenticated user and an admin is required.

## 4. Admin Identity Resolution (LOW)

Admin-scoped policies rely on `is_admin_user()`, which reads the profile's `role` column. Roles are managed via RPCs/`admin_role_assignments`; a compromised admin account remains trusted. No change to the admin model was made — this is an accepted design, but the `is_admin_user()` helper must remain SECURITY DEFINER and its underlying table access controlled (it is).

## 5. Ownership-Model Assumptions (LOW)

Policies assume ownership columns are accurate and maintained (e.g., `profile_id`, `tutor_profile_id`, `created_by_profile_id`). If any application path writes these columns with a user-controlled value without server-side validation, ownership spoofing could occur via RPC (RPCs bypass RLS). **Recommendation:** audit RPC write paths for ownership columns; ensure they derive owner from `auth.uid()` server-side, never from client input.

## 6. Service-Role Surface (LOW)

`call_signals` is now service-role-only with no authenticated policy — correct, but any client-visible signaling flow must reach it through a service-role RPC. Verify the WebRTC signaling path (if implemented) still functions via RPC, not direct table access.

## 7. Un-tested Paths (MEDIUM — recommend before production)

Testing covered representative tables per category (student_notes, profiles, programmes, delivery_zones, advertising_payments, admin_role_assignments). Individual tables within categories were not each exercised with live data. **Recommendation:** before production deployment, run the same SET ROLE test matrix against production-equivalent fixtures for each Category B/C table, and perform a UI smoke test (student, tutor, admin) against the deployed environment.

## 8. Known Open Issues Carried Forward (not introduced by 3H)

- Webhook Edge Function 404 (platform-level; blocking webhook HTTP tests) — open from 3F.
- Live schema missing staging-only migrations (Phase 3F blocker) — must be applied before any deployment.
- Auth hardening (password min 6, HIBP off, no captcha, site_url = dev URL) — open from 3G.
- CSP/HSTS not set (vercel.json) — open from 3G.
- Staging has 0 storage buckets (avatars, community-media, tutor-certificates required by code) — open from 3G.
- Dead-code `unlockLevel()` in `src/lib/auth.js` (client-side unlock bypass) — open from 3G.

## 9. Stop Conditions — Not Triggered

- Wrong project ID: **not triggered** (staging ID verified before every modification; live never touched).
- Production-affecting change: **not triggered** (staging-only).
- Data-loss risk / unsafe test / unexpected staging change: **not triggered** (test fixtures cleaned; staging state verified).
- Data-exposure risk from remediation: **not triggered** (policies are least-privilege; no blanket policies on sensitive tables).

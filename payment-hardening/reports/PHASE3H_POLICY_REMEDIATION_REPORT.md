# PHASE 3H — POLICY REMEDIATION REPORT

**VALENCE — RLS policy remediation for 84 tables (staging-validated)**
**Project:** staging `bbalabtjwztafugjhmau` (`valence-phase2-test`). Live `gdgeogzmrvxtwdqtlwbu`: NEVER touched.
**Date:** 2026-11-18 **Branch:** `phase3h-rls-remediation` **Migration file:** `payment-hardening/migrations/19_phase3h_rls_policies.sql`

---

## 1. Problem

Phase 3G found **82 tables with RLS disabled and 0 policies**. Because every table grants full DML (SELECT/INSERT/UPDATE/DELETE/TRUNCATE/REFERENCES/TRIGGER) to `anon` and `authenticated` (standard Supabase), RLS was the **only** access control — so every table was fully exposed through the API to any key holder. During remediation, two further gaps (`class_schedules`, `classrooms`) were also found with RLS disabled and 0 policies, bringing the total remediated to **84 tables**.

## 2. Method

1. Full inventory: 155 tables; identified 82 gap tables; column structures and ownership columns retrieved for all.
2. Frontend usage mapping (`src/lib/*.js`, `src/pages/*.jsx`): identified which tables are read directly by the frontend vs. accessed via RPCs.
3. Table-by-table classification into three access models (see `PHASE3H_RLS_TABLE_INVENTORY.md`).
4. Applied least-privilege policies (no blanket `USING(true)` on sensitive tables), then `ENABLE ROW LEVEL SECURITY` on every remediated table.
5. Verified: zero tables with RLS disabled or 0 policies; **155/155 tables RLS-enabled; 488 total policies** (was 73 enabled / 164 policies before Phase 3H).

## 3. Policy Models

**Category A — Public read (28 tables):** catalog/reference/published content. SELECT to authenticated (draft/unpublished rows filtered where applicable, e.g. `competitions.status <> 'draft'`, `faqs.is_published`, `cpd_webinars.status='published'`, `promotional_banners.is_active`); INSERT/UPDATE/DELETE restricted to admin (`is_admin_user()`) or service_role.

**Category B — Ownership-scoped (34 tables):** personal data tied to a `profile_id`/`user_id`. Ownership resolved server-side via `profiles WHERE user_id = auth.uid()`. Full CRUD own + admin; read-only own for enrolments/attendance/certificates (writes admin/service only, as these are system-recorded).

**Category C — Admin/service only (22 tables):** financial, audit, internal, privileged. **No authenticated policies** — SELECT/INSERT/UPDATE/DELETE gated on `auth.role()='service_role' OR is_admin_user()`. `call_signals` is service-role only (no authenticated access at all).

Notable protections:
- **`admin_role_assignments`** — service/admin only; users cannot self-assign roles (privilege-escalation surface closed).
- **`advertising_*`** — payments/audit/clicks/impressions/placements/reports and advertiser verifications: service/admin only.
- **`competition_question_banks`/`competition_options`/`competition_marks`/`competition_rewards`/`competition_markers`** — answer keys, marking internals, and financial rewards: service/admin only.
- **`conversations`/`study_group_messages`** — visible only to participants (via membership/participant checks); creation via service/admin (through RPCs).
- **`receipts`** — owner or admin/service.
- **`tutor_certificates`** — visible only to the owning tutor/admin (verified certificates are not public).

## 4. Effects (before → after)

| Metric | Before Phase 3H | After Phase 3H |
|---|---|---|
| Tables with RLS disabled | 84 (82 + class_schedules + classrooms) | **0** |
| RLS-enabled tables | 73 | **155 (all)** |
| Total RLS policies | 164 | **488** |
| Direct API exposure | 84 tables fully open | all 155 tables access-controlled |

- **Frontend behavior preserved:** public-read tables return the same data via direct reads; own-scoped personal tables (flashcard_decks, student_notes, study_plans, profile_photos, etc.) read/write own rows; admin portal reads remain functional (admin-scoped policies).
- **RPCs/Edge Functions unaffected:** all RPCs are SECURITY DEFINER and bypass RLS, so write paths via RPCs are unchanged.
- **No functionality removed; no data deleted; no destructive changes.**

## 5. Execution Notes

- All work on staging `bbalabtjwztafugjhmau` (verified project ID before every modification).
- Corrections applied during execution: `PERMISTIVE` typo; `is_public` column absent on `study_groups`; `verification_status` absent on `institution_representatives`; `advertising_payments` columns `campaign_id`/`amount_ngn`; `admin_role_assignments` columns `user_id`/`role` (enum `admin_role_type`).
- `content_reports` initially did not retain the RLS flag after the enable batch; re-enabled and verified.
- Enforcement proven via non-owner `SET ROLE` tests (see `PHASE3H_TEST_RESULTS.md`); all test artifacts removed; test role dropped.
- **The migration file has NOT been applied to live.** Production deployment requires separate approval and the Phase 3F schema-first migration sequence.

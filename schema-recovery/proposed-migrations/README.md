# VALENCE Canonical Migration Package

**Generated:** 2026-11-18  
**Source of truth:** Live Supabase `valence-platform` (`gdgeogzmrvxtwdqtlwbu`)  
**Purpose:** Rebuild the complete live schema from scratch on a clean database, in dependency order.

## Migration Order

Apply migrations in numeric order (`00` → `15`). Each file depends on all lower-numbered files.

| # | File | Contents |
|---|------|----------|
| 00 | `00_extensions_enums.sql` | 5 extensions (citext, pgcrypto, pg_net, pg_stat_statements, uuid-ossp) + 14 enum types |
| 01 | `01_core_identity_tables.sql` | 7 tables: profiles, user_roles, admin_section_assignments, app_secrets, platform_settings, audit_logs, profile_photos |
| 02 | `02_academic_exam_tables.sql` | 18 tables: institutions, programmes, examinations, courses, exemptions, assignments |
| 03 | `03_community_messaging_tables.sql` | 30 tables: messaging, announcements, discussions, forums, study groups, reports |
| 04 | `04_competitions_tables.sql` | 26 tables: competitions, teams, registrations, attempts, results, rewards, leaderboards |
| 05 | `05_advertising_tables.sql` | 11 tables: advertisers, campaigns, packages, payments, analytics |
| 06 | `06_payments_store_tables.sql` | 12 tables: payments, orders, products, receipts, tuition, level unlocks |
| 07 | `07_study_tools_tables.sql` | 13 tables: study plans, notes, flashcards, AI tutor, resources |
| 08 | `08_tutor_professional_tables.sql` | 13 tables: tutor profiles, assessments, professional hub, mentorship, events |
| 09 | `09_live_class_webrtc_tables.sql` | 7 tables: live classes, WebRTC calls, classrooms |
| 10 | `10_opportunities_cpd_tables.sql` | 4 tables: opportunities, applications, CPD webinars |
| 11 | `11_platform_cms_tables.sql` | 4 tables: delivery zones, FAQs, promotions, verifications |
| 12 | `12_functions.sql` | 100 app function DDLs (SECURITY DEFINER RPCs, trigger functions), split into `func_chunk_00`–`04` for apply batching |
| 13 | `13_triggers.sql` | 81 trigger definitions (non-internal triggers = 86 on scratch) |
| 14 | `14_policies.sql` | 148 RLS policies (scratch `pg_policies` = 156 incl. 8 pre-existing) |
| 15 | `15_constraints_indexes.cleaned.sql` | **Recommended apply file.** Duplicates removed, absent-table PKs dropped, partial-unique fixed. 134 PKs, 30 UNIQUEs, 94 FKs, 83 indexes |
| 15 | `15_constraints_indexes.sql` | Original snapshot (preserved untouched for audit). Contains duplicates + absent-table PKs — use the `.cleaned.sql` for application |

**Validated totals (scratch `bbalabtjwztafugjhmau`):** 145 canonical tables (+2 dependency tables), 100 app functions (`pg_proc` = 150), 81 trigger definitions (non-internal = 86), 148 applied policies (`pg_policies` = 156), 5 extensions, 14 enum types. The cleaned constraints file was re-validated on a fresh temp schema (134 PK + 30 UNIQUE + 94 FK + 83 indexes, all applied cleanly). See `reports/VALIDATION_REPORT.md` and `reports/FINAL_MIGRATION_REVIEW.md`.

## Dependency Notes

1. **Extensions (00)** must be applied first — `pg_net` is required by payment RPCs (`handle_paystack_webhook`, `verify_advertising_payment`, etc.) and `citext`/`uuid-ossp` are used by multiple tables.
2. **Core identity (01)** must be applied before all other table domains — `profiles` is referenced by virtually every other table via FK.
3. **Academic/exam (02)** before community/competitions — `institutions` and `programmes` are referenced by competition tables.
4. **Community (03)** before competitions — `content_reports` and `moderation_reports` are standalone but reference `profiles`.
5. **Competitions (04)** before advertising/payments — competition functions reference `platform_settings`.
6. **Functions (12)** must be applied after all tables (11) — functions reference table columns.
7. **Triggers (13)** after functions (12) — trigger definitions reference trigger functions.
8. **Policies (14)** after all tables — policies reference table columns and roles.
9. **Constraints/Indexes (15)** last — FK constraints and indexes require all referenced tables and data to exist.

## Validation

The canonical migrations are validated on the scratch environment `valence-phase2-test` (`bbalabtjwztafugjhmau`) before being applied to the live database. Phase 1B validated the full schema (tables, functions, triggers, policies, constraints, indexes). Phase 1C re-validated the cleaned constraints file on a fresh temp schema and completed a full dependency audit — see `reports/FINAL_MIGRATION_REVIEW.md`.

## Known Gaps

- **Use `15_constraints_indexes.cleaned.sql` for application.** The original `15_constraints_indexes.sql` is preserved untouched for audit but contains: the duplicate `call_sessions_conversation_id_fkey` FK, the definition-duplicate `idx_user_roles_user_id` (= `idx_user_roles_user`), and PK constraints for 6 absent tables (discussions, exam_sessions, exemption_requests, order_fulfilment_logs, practice_quizzes, practice_quiz_questions). The cleaned file resolves all of these and fixes the partial unique to `CREATE UNIQUE INDEX ... WHERE`.
- `12_functions.sql` defines `has_admin_role` 3× (harmless under `CREATE OR REPLACE FUNCTION` — last definition wins; redundant but not an error).
- `03_constraints_and_indexes.sql` (legacy snapshot reference) may contain representative FK/index coverage; `15_constraints_indexes.cleaned.sql` is the authoritative, fully-validated set.
- `14_policies.sql` is the validated 148-policy set (scratch total 156 incl. 8 pre-existing).
- Storage buckets are configured via Supabase Storage UI, not SQL migrations. Code references 4 buckets: `avatars`, `community-media`, `message-attachments`, `tutor-certificates`. Three documented buckets (`certificates-public`, `learning-vault`, `verification-docs`) are not referenced in code — confirm they are still needed in the Storage UI.
- `atswa-documents` bucket referenced in `src/lib/auth.js:437` does NOT exist live — runtime gap, not a migration issue.
- Enum drift note: enum *types* are defined in `00_extensions_enums.sql`, but on live **no columns** use them — all drifted columns are `text`. This is reflected in `02_tables.sql` and all `0*_tables.sql` migration files.
- Edge Functions (3: `store-checkout`, `store-verify-payment`, `manage-section-admin`) are Deno functions deployed via Supabase, not SQL migrations. They reference only recovered tables (profiles, products, product_prices, delivery_zones, orders, order_items, payments, receipts, admin_section_assignments, audit_logs) — no dependencies on excluded tables.

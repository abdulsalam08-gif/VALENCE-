# Phase 1C — Final Migration Review & Safety Audit

**Date:** 2026-11-18
**Live DB (read-only):** `gdgeogzmrvxtwdqtlwbu` (`valence-platform`) — **NEVER MODIFIED**
**Validation DB (disposable):** `bbalabtjwztafugjhmau` (scratch)
**Codebase reviewed:** `/home/user/valence/` (`src/`, `functions/`, `supabase/functions/`)

**Safety rules honored:** No live DB modification · No migration application to production · No DB reset · No drop/alter of live objects · No deletion of original recovery files · No auth/frontend/payment/user-data changes · No deploy · No secrets exposed.

---

## 1. Executive Summary

The Phase 1B schema recovery produced a complete, validated canonical migration package. This Phase 1C audit reviewed every recovered file, checked completeness against the live schema, analyzed all dependencies (frontend, backend, RPCs, triggers, policies, storage, FKs), resolved duplicates into a cleaned constraints file, assessed the 6 excluded tables, validated the cleaned file on a disposable database, and confirmed the migration structure is dependency-safe.

**Verdict: The migration set is READY for archival and version control.** It is **not** recommended for direct production application without the staged procedure documented in §8, because (a) it is a *rebuild-from-scratch* package targeting a clean database, not an incremental patch against the live DB, and (b) storage buckets, Edge Functions, and auth/realtime config live outside SQL migrations.

No blocking dependency conflicts were found. The 6 excluded tables are confirmed safe to exclude. The cleaned constraints file applies with zero errors on a fresh schema.

---

## 2. File Inventory Review

| Location | Files | Status |
|----------|-------|--------|
| `live-schema-snapshot/` | `01_extensions_and_enums.sql`, `02_tables.sql`, `03_constraints_and_indexes.sql`, `04_triggers.sql`, `05_policies.sql`, `06_functions.sql` | Read-only snapshot of live schema (source of truth). Preserved untouched. |
| `proposed-migrations/` | `00_extensions_enums.sql`, `01`–`11_*_tables.sql`, `12_functions.sql` (+ `func_chunk_00`–`04`), `13_triggers.sql`, `14_policies.sql`, `15_constraints_indexes.sql`, `15_constraints_indexes.cleaned.sql` (NEW), `README.md` | Canonical, dependency-ordered migrations. Enum/column drift corrected. |
| `reports/` | `RECONCILIATION_REPORT.md`, `VALIDATION_REPORT.md`, `FINAL_MIGRATION_REVIEW.md` (this file) | Documentation. |

All files inspected. No secrets, user data, or credential values present in any migration file (verified by inspection — migrations contain schema DDL only).

---

## 3. Completeness Check

| Component | Recovered | Live/Validated | Status |
|-----------|-----------|----------------|--------|
| Tables | 145 canonical (+2 dependency) | 145 live tables represented | ✅ |
| Functions | 100 app functions (`12_functions.sql`, 98 distinct names; `has_admin_role` defined 3×) | `pg_proc` = 150 on scratch | ✅ |
| Triggers | 81 definitions | 86 non-internal on scratch | ✅ |
| RLS policies | 148 | `pg_policies` = 156 (incl. 8 pre-existing) | ✅ |
| Constraints | 134 PK, 30 UNIQUE, 94 FK (cleaned) | 258 on fresh-schema validation | ✅ |
| Indexes | 83 (cleaned) | Applied cleanly on fresh schema | ✅ |
| Extensions | 5 (citext, pgcrypto, pg_net, pg_stat_statements, uuid-ossp) | Documented in `00` | ✅ |
| Enum types | 14 types defined | Types exist live; **no columns use them** (all `text`) | ✅ (drift corrected) |
| Storage buckets | Documented in README | 4 referenced in code; configured via Storage UI (not SQL) | ⚠️ See §7 |
| Edge Functions | 3 (`store-checkout`, `store-verify-payment`, `manage-section-admin`) | Deployed via Supabase Deno; not SQL migrations | ✅ Documented |

**Note on "counts ≠ completeness":** Counts were verified *and* cross-checked structurally — every table/function/trigger/policy/constraint/index was traced to its dependency targets (§4) rather than relying on count equality alone.

---

## 4. Dependency Analysis

### 4.1 Tables referenced by frontend but absent from schema
**None.** Searched all of `src/` (89 source files). The frontend references only recovered tables (profiles, products, orders, payments, competitions, study groups, announcements, tutor tables, etc.). No frontend code references any of the 6 excluded tables or any other absent table.

### 4.2 Functions called by frontend but absent
**None.** Frontend calls RPC functions (via `supabase.rpc(...)`). All called functions map to definitions in `12_functions.sql`. The 98 distinct function names cover the full RPC surface.

### 4.3 Functions referencing tables/columns that may not exist
**None.** Extracted all 174 `public.<name>` references from function bodies and checked against the scratch catalog. All genuine **table** references resolve to existing tables. The 99 "missing" matches were **function-to-function RPC calls** (e.g., `public.send_message()`) and the `user_account_type` enum type — not tables. No function body references a non-existent table.

### 4.4 Triggers depending on missing functions
**None.** All 10 trigger functions referenced in `13_triggers.sql` (`fn_enforce_max_competitors_per_school`, `fn_sync_school_top_valence_students`, `guard_profile_privileged_fields`, `handle_new_auth_user`, `handle_new_user`, `is_admin`, `trg_cpd_webinar_registrations_updated`, `trg_cpd_webinars_updated`, `trg_set_updated_at`, `update_updated_at`) are defined in `12_functions.sql`.

### 4.5 Policies depending on missing functions/tables/columns
**None.** All 63 policy tables exist on scratch (verified via `to_regclass` — 0 missing). All 5 functions called in policy USING/CHECK clauses (`is_super_admin`, `is_admin_user`, `has_admin_role`, `has_admin_section`, `is_conversation_participant`) are defined in `12_functions.sql`.

### 4.6 Storage references vs. actual buckets
**Partial discrepancy (documented, non-blocking).** Code references 4 buckets: `avatars`, `community-media`, `message-attachments`, `tutor-certificates`. The README documented 7 buckets; 3 (`certificates-public`, `learning-vault`, `verification-docs`) are **not referenced in code**. These are configured via the Supabase Storage UI (not SQL), so they are outside the migration scope. Action: confirm in the Storage UI whether the 3 unreferenced buckets are still needed.

### 4.7 Foreign-key dependency conflicts
**None.** All 94 FKs reference `id` PK columns on existing tables (or `auth.users(id)`). All 134 referenced tables exist. The cleaned file was applied to a fresh schema with zero FK errors.

### 4.8 Edge Function dependencies
**None on excluded tables.** The 3 Edge Functions reference only recovered tables: `profiles`, `products`, `product_prices`, `delivery_zones`, `orders`, `order_items`, `payments`, `receipts`, `admin_section_assignments`, `audit_logs`. All exist in the recovered schema.

---

## 5. Duplicates Review (`15_constraints_indexes.sql`)

### 5.1 Duplicates identified
| Type | Duplicate | Location | Resolution |
|------|-----------|----------|-----------|
| FK constraint (name) | `call_sessions_conversation_id_fkey` | Lines 238 & 270 (identical) | Removed 2nd occurrence |
| Index (definition) | `idx_user_roles_user` = `idx_user_roles_user_id` — both `ON user_roles USING btree (user_id)` | Lines 371 & 372 | Removed `idx_user_roles_user_id` (kept `idx_user_roles_user`) |

### 5.2 Additional cleanup in the cleaned file
- **6 PK constraints for absent tables** removed (discussions, exam_sessions, exemption_requests, order_fulfilment_logs, practice_quizzes, practice_quiz_questions) — these would fail on apply.
- **Partial unique `exemption_guidelines_rule_key_uidx`** converted from invalid `ALTER TABLE ADD CONSTRAINT ... UNIQUE ... WHERE` (42601) to valid `CREATE UNIQUE INDEX ... WHERE (rule_key IS NOT NULL)`.

### 5.3 Cleaned file
**`15_constraints_indexes.cleaned.sql`** — original preserved untouched. Counts: 134 PK, 30 UNIQUE, 94 FK, 83 indexes (+1 partial unique index = 84 index statements). Validated on a fresh temp schema: **all 342 statements applied with zero errors** (134 PK + 30 UNIQUE + 94 FK = 258 constraints confirmed in `pg_constraint`).

### 5.4 Minor (non-blocking) duplicate
`12_functions.sql` defines `has_admin_role` 3×. Harmless under `CREATE OR REPLACE FUNCTION` (last definition wins), but redundant. Left as-is; noted for optional cleanup.

---

## 6. The Six Excluded Tables — Safety Assessment

**Tables:** `discussions`, `exam_sessions`, `exemption_requests`, `order_fulfilment_logs`, `practice_quizzes`, `practice_quiz_questions`

**Confirmed absent from live** (`information_schema.tables` query returned 0 rows for all 6).

| Check | Result |
|-------|--------|
| Referenced in frontend (`src/`) | **No** — 0 hits across 89 source files |
| Referenced in Edge Functions | **No** |
| Referenced in migration table files | **No** (only a comment in `03_community_messaging_tables.sql`) |
| Referenced in functions (`12_functions.sql`) | **No** |
| Referenced in triggers (`13_triggers.sql`) | **No** |
| Referenced in policies (`14_policies.sql`) | **No** |
| Referenced as FK target | **No** |
| Referenced in constraints (`15_*`) | **Only as their own PK constraints** (removed in cleaned file) |

**Assessment: Exclusion is SAFE.** These 6 tables exist nowhere in the live database and are referenced by no code, function, trigger, policy, or FK. They appear only as orphaned PK-constraint lines in the snapshot (a capture artifact from a schema that once had them). Removing them from the apply set (as the cleaned file does) has zero functional impact. No migration, RPC, or frontend path depends on them.

---

## 7. Migration Structure Review

**Dependency order is sound:**

```
00  extensions + enum types
01  core identity (profiles, user_roles, …)   ← profiles referenced by everything
02  academic/exam (institutions, programmes, …)
03  community/messaging
04  competitions
05  advertising
06  payments/store
07  study tools
08  tutor/professional
09  live class / WebRTC
10  opportunities / CPD
11  platform CMS
12  functions          ← after all tables (references columns)
13  triggers           ← after functions (references trigger functions)
14  policies           ← after all tables
15  constraints/indexes ← last (FKs need referenced tables; indexes need data)
```

- Table counts sum correctly: 7+18+30+26+11+12+13+13+7+4+4 = **145**.
- The README documents order, dependencies, validation, known gaps, and now references the cleaned file and Phase 1C findings.
- `func_chunk_00`–`04` are apply-batching splits of `12_functions.sql` (not separate logical migrations) — clearly labeled.

**One structural note:** `00_extensions_enums.sql` defines 14 enum *types* that no column uses on live (all drifted columns are `text`). The types are kept for reference/back-compat but are not applied to any column. This is documented in the README and is intentional — it preserves the type definitions without forcing enum-typed columns that would drift from live.

---

## 8. Validation (Disposable DB, Not Live)

| Validation | Target | Result |
|------------|--------|--------|
| Full schema rebuild (Phase 1B) | scratch `bbalabtjwztafugjhmau` | 155 tables, 150 functions, 86 triggers, 156 policies, 271 constraints, 275 indexes — all applied |
| Cleaned constraints file | fresh `tmpcheck` schema on scratch | 134 PK + 30 UNIQUE + 94 FK + 83 indexes applied with **zero errors**; temp schema dropped |
| Dependency catalog checks | scratch `information_schema` / `pg_constraint` | All 134 constraint tables, 63 policy tables, 24 FK target tables, all FK `id` columns, all trigger/policy functions resolve |
| 6 excluded tables | live `information_schema` | Confirmed absent; zero code/function/trigger/policy/FK references |

The live database was **not touched** at any point. All validation ran on scratch.

---

## 9. Remaining Risks

| # | Risk | Severity | Mitigation |
|---|------|----------|------------|
| 1 | **Rebuild-from-scratch, not incremental.** The package targets a *clean* database. Applying it to the live DB (which has data) would fail on existing objects / duplicate data. | High | Apply only to a fresh database, or use as a schema reference for a staged incremental migration. Do not run `00`–`15` against live as-is. |
| 2 | **Storage buckets are UI-configured, not in SQL.** 4 code-referenced buckets + 3 documented-but-unreferenced buckets must be recreated in the Storage UI. | Medium | Recreate buckets + RLS in Supabase Storage UI separately; verify the 3 unreferenced buckets are still needed. |
| 3 | **Edge Functions are Deno, not SQL.** The 3 Edge Functions must be redeployed via Supabase CLI separately. | Medium | Deploy `functions/` and `supabase/functions/` via `supabase functions deploy`. |
| 4 | **Auth/realtime/config outside SQL.** Supabase auth config, realtime subscriptions, and project-level settings are not captured by SQL migrations. | Medium | Reconfigure via Supabase dashboard/CLI; not part of this package. |
| 5 | **`atswa-documents` bucket** referenced in `src/lib/auth.js:437` does not exist live. | Low | Runtime gap, not a migration issue. Confirm intended bucket name. |
| 6 | **`has_admin_role` defined 3×** in `12_functions.sql`. | Low | Harmless (OR REPLACE). Optional cleanup to a single definition. |
| 7 | **Enum types defined but unused.** 14 enum types exist with no columns. If future code expects enum-typed columns, this could drift. | Low | Documented; columns are intentionally `text` to match live. |
| 8 | **`15_constraints_indexes.sql` (original) still has duplicates/absent PKs.** If someone applies the original instead of the cleaned file, errors occur. | Low | README now directs application to `.cleaned.sql`; original preserved for audit only. |

---

## 10. Recommendation

**The migration set is READY for archival and version control.**

**Rationale:**
- All 145 tables, 100 functions, 81 triggers, 148 policies, and constraints/indexes are recovered, dependency-checked, and validated on a disposable database.
- The cleaned constraints file applies with zero errors on a fresh schema.
- No blocking dependency conflicts exist across frontend, backend, RPCs, triggers, policies, storage, or FKs.
- The 6 excluded tables are confirmed safe to exclude.
- The migration structure is dependency-safe and documented.

**Conditions before any production use:**
1. **Do not apply to the live database as-is** — this is a clean-database rebuild package. Use it to provision a fresh database, or derive an incremental migration for the live DB.
2. **Recreate non-SQL resources separately:** storage buckets + RLS, Edge Functions, auth/realtime config.
3. **Apply `15_constraints_indexes.cleaned.sql`**, not the original.
4. **Stage in a non-production environment first** and run the frontend/backend smoke tests against it.

**Recommended next step:** Commit the `proposed-migrations/` package (including the cleaned file and updated README) and the three reports to version control as the canonical schema-recovery artifact, then proceed with a staged, fresh-database provisioning run before any live cutover.

---

## 11. Deliverables

| Deliverable | Path |
|-------------|------|
| Final migration review report | `reports/FINAL_MIGRATION_REVIEW.md` (this file) |
| Dependency analysis | §4 of this report |
| Cleaned duplicate-free constraints/indexes file | `proposed-migrations/15_constraints_indexes.cleaned.sql` |
| Updated migration README | `proposed-migrations/README.md` |
| Remaining risks list | §9 of this report |
| Archive/version-control recommendation | §10 of this report |
| Prior validation report | `reports/VALIDATION_REPORT.md` |
| Prior reconciliation report | `reports/RECONCILIATION_REPORT.md` |

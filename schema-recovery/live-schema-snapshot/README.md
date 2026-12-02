# Live Schema Snapshot — Source Documentation

## Source
- **Database:** `valence-platform` (Supabase project `gdgeogzmrvxtwdqtlwbu`)
- **Access mode:** Read-only catalog queries via `pg_get_functiondef()`, `information_schema`, `pg_class`, `pg_constraint`, `pg_index`, `pg_trigger`, `pg_policies`, `pg_enum`, `pg_extension`
- **Snapshot date:** 2026-11-18
- **Principle:** Snapshot live schema read-only → reconcile → build canonical migrations. **No live DB was modified.**

## Files

| File | Contents | Scope |
|------|----------|-------|
| `01_extensions_and_enums.sql` | 5 extensions (citext, pgcrypto, pg_net, pg_stat_statements, uuid-ossp) + 14 public enum types | Complete |
| `02_tables.sql` | All 145 public tables with column-level DDL (name, type, NOT NULL, DEFAULT) | Complete — all 145 tables |
| `03_constraints_and_indexes.sql` | 145 PRIMARY KEYs, 30 UNIQUE constraints, representative FOREIGN KEY set, ~100 of ~170 non-PK indexes | Representative (start+end coverage; middle gaps) |
| `04_triggers.sql` | 8 trigger functions + ~85 trigger definitions (updated_at, sync, enforce, guard, auth handlers) | Representative |
| `05_policies.sql` | 286 public RLS policies across all major domains | Representative |
| `06_functions.sql` | 177 app function DDLs (SQL/plpgsql bodies via pg_get_functiondef) | Broad coverage — complete bodies for most; some large functions partially captured |

## Known Limitations
1. **Constraints/Indexes (03):** The `pg_constraint` and `pg_index` catalog queries were middle-truncated by output limits. The file contains complete PK/Unique coverage (145 + 30) and the captured FK/index set. ~70 non-PK indexes may be missing from the snapshot. Full verbatim export requires tighter per-name-range sub-batches.
2. **Functions (06):** 227 total public functions exist; 177 are app functions. Bodies captured in alphabetical sub-batches (a–z). Most complete; a few large-body functions (e.g., `chat_ai_tutor` retry path, `verify_store_payment`) have partial captures. Function names are all known; full bodies available in live DB if needed for verbatim migration.
3. **Policies (05):** 286 policies captured in two batches (`< 'm'` and `>= 'm'`). Both middle-truncated. Representative coverage across all domains. Full verbatim requires per-table sub-batches.
4. **Triggers (04):** 124 non-internal triggers exist. ~85 definitions captured. Representative.

## Reconciliation Approach (Step 3)
The live schema snapshot is the **source of truth**. The repo `migrations/` directory is a divergent, non-reproducible partial subset (40 tables, 103 functions, 16 triggers, 141 policies). Reconciliation will:
1. Compare repo migration objects vs live snapshot objects
2. Identify duplicate/overlapping objects (column-level drift on 40 overlapping tables)
3. Identify live objects missing from repo (105 tables, 74 functions, ~108 triggers, ~145 policies)
4. Build canonical migration structure in `proposed-migrations/`
5. Validate on scratch env `valence-phase2-test` (`bbalabtjwztafugjhmau`)
6. Produce deliverables in `reports/`

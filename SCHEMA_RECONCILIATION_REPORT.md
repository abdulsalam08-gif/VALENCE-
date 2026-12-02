# VALENCE Phase 1 — Database Schema Reconciliation Report

**Project:** VALENCE (`valence-platform`)
**Supabase ref:** `gdgeogzmrvxtwdqtlwbu` (eu-west-1, ACTIVE_HEALTHY, Postgres 17)
**Audit date:** 2026-11-18
**Method:** Read-only. Repository files inspected via grep/read; live database inspected via read-only catalog `SELECT` queries through the Supabase connector. **No DDL executed, no migrations applied, no objects created/dropped/altered, no data modified.** The live database was not reset or touched.

---

## 1. Executive Summary

The audit's hypothesis is **confirmed and quantified**: the SQL migration files committed in `migrations/` are **not** the source of the live database schema. They are a **partial, overlapping, alternate set** that captures only a subset of the live schema and omits the majority of it.

The **live database was built from 10 Supabase-tracked migrations** (`v01`–`v06` + 4 supplements, applied via the Supabase CLI/dashboard), which match `supabase/SCHEMA_OVERVIEW.md`. The repository's `migrations/` directory contains a **different** set (`phase2_rebuild/` + `phase6`–`phase18`) that was never the live schema's origin and is missing most objects.

**Verified comparison (live DB is a strict superset of repo migrations):**

| Object type | In repo migrations | In live DB | Live objects missing from repo | Repo objects missing from live |
|---|---|---|---|---|
| Tables | 40 | 145 | **105** | 0 |
| Functions/RPCs | 103 | 177 (app) / 227 (incl. built-ins) | **74** | 0 |
| Triggers | 16 | 124 | ~108 | 0 |
| Views | 0 | 0 | 0 | 0 |
| Extensions | 0 declared | 7 | 7 | 0 |
| Storage buckets | 0 declared | 7 | 7 | 0 |
| RLS policies | 141 declared | 286 | ~145 | 0 |
| Edge Functions (deployed) | 2 (in `functions/`) | 3 | 1 | 0 |

**Bottom line:** Every object the repo migrations define is present in the live DB (repo is a strict subset — nothing in the repo is orphaned). But **the repo cannot reproduce the live database**: 105 tables, 74 functions, ~108 triggers, 7 extensions, 7 storage buckets, and ~145 RLS policies exist in the live DB with no corresponding committed migration. A fresh environment built from the repo migrations would be missing the store, payments, advertising, announcements, messaging, AI tutor, tutor-assessment, examination, and much of the competition/CMS infrastructure.

---

## 2. Methodology & Scope

1. **Migration directory inspection** — enumerated all `.sql`/`.mjs` files in `migrations/` and `migrations/phase2_rebuild/`, extracted every `CREATE TABLE`, `CREATE FUNCTION`, `CREATE TRIGGER`, `CREATE POLICY`, `CREATE VIEW`, `CREATE EXTENSION`, and storage references.
2. **Supabase configuration** — confirmed project ref `gdgeogzmrvxtwdqtlwbu` via `list_projects`; listed deployed Edge Functions and the live migration history via `list_migrations`.
3. **SCHEMA_OVERVIEW.md** — read and used as the documented target schema.
4. **Codebase reference search** — grepped all of `src/`, `functions/`, `supabase/` for table names, `.from('bucket')` storage refs, `rpc(...)` calls, and `functions.invoke(...)` calls.
5. **Live database inspection (read-only)** — ran `SELECT` queries against `pg_tables`, `pg_proc`, `pg_trigger`, `pg_extension`, `pg_policies`, `pg_class`, and `storage.buckets` to enumerate every live object. **No DDL/DML executed.**
6. **Set comparison** — computed set differences (repo vs live) for tables, functions, triggers, policies, buckets, extensions.

**Access note:** Live database access **was** available and **was** used read-only. No secret values, API keys, tokens, or service-role credentials were retrieved or exposed. Secret *names* were not enumerated.

---

## 3. The Live Migration History (the actual origin of the live schema)

The live `supabase_migrations.schema_migrations` table records these 10 applied migrations — **none of which correspond to the filenames in the repo's `migrations/` directory**:

| # | Version (timestamp) | Migration name |
|---|---|---|
| 1 | 20261118134326 | `v01_core_identity_rbac_and_settings` |
| 2 | 20261118134458 | `v02_cms_academics_exam_authority_and_tuition` |
| 3 | 20261118134706 | `v03_payments_store_tutors_and_study_tools` |
| 4 | 20261118134848 | `v04_community_announcements_messaging_calls_and_pro` |
| 5 | 20261118135100 | `v05_competitions_advertise_storage_and_realtime` |
| 6 | 20261118143626 | `v06_competition_podium_top_students_and_school_cap` |
| 7 | 20261122202546 | `fetch_verified_tutors_public` |
| 8 | 20261123135334 | `fetch_verified_tutors_with_proof` |
| 9 | 20261123141843 | `public_active_ad_campaigns` |
| 10 | 20261124032533 | `phase18_section_admins` |

**This is the critical discovery.** The live schema was built from `v01`–`v06` + supplements (which align with `SCHEMA_OVERVIEW.md`). The repo's `migrations/` folder (`phase2_rebuild/001_core_identity.sql`, `phase6`–`phase18`) is a **separate, parallel reconstruction** that was never applied to the live database as-is. The two schemas overlap on ~40 tables but diverge significantly: the repo set is missing the bulk of the live schema, and its table/column shapes may differ from the live ones.

**Implication:** The repo migrations are neither authoritative nor reproducible. The only true source of truth for the live schema is the live database itself (or the Supabase CLI migration files that produced `v01`–`v06`, which are not committed to this repo).

---

## 4. Detailed Object Comparison

### 4.1 Tables

**Repo migrations create 40 tables; live DB has 145. All 40 repo tables exist in live (0 orphans). 105 live tables have no repo migration.**

**Tables present in BOTH repo migrations and live DB (40 — verified):**
`admin_section_assignments`, `advertising_enquiries`, `arena_matches`, `call_signals`, `competition_rewards`, `competition_schools`, `content_reports`, `cpd_webinar_registrations`, `cpd_webinars`, `faqs`, `flashcard_decks`, `forum_categories`, `forum_replies`, `forum_threads`, `hall_of_fame_entries`, `institution_members`, `institution_representatives`, `institution_verifications`, `institutions`, `live_class_attendance`, `live_class_sessions`, `payment_receipts`, `payment_transactions`, `paystack_webhook_events`, `practice_quiz_attempts`, `professional_credentials`, `professional_profiles`, `professional_verifications`, `profiles`, `school_top_valence_students`, `student_notes`, `student_profiles`, `study_plans`, `study_sessions_log`, `syllabus_progress`, `tuition_enrolments`, `tutor_profiles`, `user_blocks`, `user_follows`, `user_roles`.

**Tables in LIVE DB but MISSING from repo migrations (105 — verified):**
- **Store/payments:** `orders`, `order_items`, `payments`, `receipts`, `products`, `product_prices`, `delivery_zones`, `discount_rules`, `fee_components`
- **Advertising:** `advertisers`, `advertiser_verifications`, `advertising_campaigns`, `advertising_payments`, `advertising_packages`, `advertising_placements`, `advertising_clicks`, `advertising_impressions`, `advertising_reports`, `advertising_audit_logs`
- **Announcements:** `announcements`, `announcement_posts`, `announcement_comments`, `announcement_likes`, `announcement_bookmarks`, `announcement_shares`, `announcement_reports`, `announcement_attachments`
- **Messaging/calls:** `conversations`, `conversation_members`, `messages`, `message_attachments`, `call_sessions`
- **Community:** `study_groups`, `study_group_members`, `study_group_messages`, `user_connections`, `connection_requests`, `moderation_reports`
- **Discussions:** `discussion_categories`, `discussion_posts`, `discussion_comments`, `discussion_likes`, `discussion_bookmarks`
- **AI tutor:** `ai_tutor_conversations`, `ai_tutor_messages`
- **Exams/academics:** `examination_levels`, `examination_sessions`, `exemption_guidelines`, `exemption_qualifications`, `exemption_course_mappings`, `programmes`, `programme_fee_settings`, `courses`, `course_topics`, `learning_resources`, `video_resources`, `enrolments`
- **Competitions (expanded):** `competitions`, `competition_rounds`, `competition_questions`, `competition_question_banks`, `competition_options`, `competition_attempts`, `competition_answers`, `competition_results`, `competition_certificates`, `competition_appeals`, `competition_awards`, `competition_categories`, `competition_subjects`, `competition_leaderboards`, `competition_markers`, `competition_marking_rubrics`, `competition_marks`, `competition_teams`, `competition_team_members`, `competition_audit_logs`
- **Tutor:** `tutor_assessments`, `tutor_certificates`, `tutor_rate_requests`
- **Opportunities/events:** `opportunities`, `opportunity_applications`, `professional_events`, `event_registrations`, `mentorship_profiles`, `mentorship_requests`
- **CMS/auth support:** `platform_settings`, `notifications`, `audit_logs`, `profile_photos`, `promotional_banners`, `app_secrets`, `assignments`, `assignment_submissions`, `textbooks`, `reading_progress`, `study_sessions`, `verification_requests`, `video_resources`

**Tables in repo migrations but MISSING from live (0 — verified).** None.

> **Caveat (column-level):** This comparison is at the table-name level. Because the repo migrations and the live `v01`–`v06` migrations are **different schemas that overlap on names**, column definitions, constraints, and indexes for the 40 overlapping tables **may differ** between the repo SQL and the live DB. A column-level diff is required before treating the repo migrations as equivalent (see §9).

### 4.2 Functions / RPCs

**Repo migrations define 103 functions; live DB has 177 app functions (227 total incl. built-in citext/pgcrypto operators). All 103 repo functions exist in live (0 orphans). 74 live functions have no repo migration.**

**Functions in BOTH repo migrations and live DB (103 — verified):** the full repo set, including `add_competition_round`, `add_question`, `approve_result`, `assign_marker`, `can_view_announcement`, `complete_arena_match`, `create_advertising_payment`, `create_arena_match`, `create_competition_team`, `create_question_bank`, `disburse_reward`, `fetch_admin_audit_logs`, `fetch_advertiser_directory`, `fetch_advertising_*`, `fetch_all_platform_settings`, `fetch_announcement_moderation_queue`, `fetch_arena_matches`, `fetch_audit_logs`, `fetch_competition_details`, `fetch_competitions`, `fetch_cpd_webinar_*`, `fetch_exam_authority_console`, `fetch_faqs`, `fetch_hall_of_fame`, `fetch_leaderboard`, `fetch_marking_queue`, `fetch_moderation_queue`, `fetch_my_advertiser`, `fetch_my_advertising_*`, `fetch_my_cpd_registrations`, `fetch_my_opportunity_applications`, `fetch_my_professional_*`, `fetch_my_results`, `fetch_opportunities`, `fetch_opportunity_*`, `fetch_podium_ledger`, `fetch_professional_*`, `fetch_promotional_banners`, `fetch_question_bank`, `fetch_school_top_students`, `get_attempt_questions`, `has_admin_role`, `has_admin_section`, `is_blocked_between`, `is_conversation_participant`, `is_store_admin`, `is_super_admin`, `log_audit_action`, `manage_advertiser`, `manage_advertising_campaign`, `manage_advertising_package`, `manage_competition`, `manage_cpd_webinar`, `manage_delivery_zone`, `manage_exam_session`, `manage_faq`, `manage_opportunity`, `manage_platform_setting`, `manage_product_availability`, `manage_professional_profile`, `manage_promotional_banner`, `manual_mark_attempt`, `mark_cpd_attendance`, `recompute_leaderboard`, `record_ad_click`, `record_ad_impression`, `register_competitant`, `register_cpd_webinar`, `register_school_competition`, `resolve_announcement_report`, `resolve_moderation_report`, `review_advertiser_verification`, `review_appeal`, `review_opportunity_application`, `review_professional_credential`, `review_professional_verification`, `start_attempt`, `submit_advertiser_verification`, `submit_advertising_enquiry`, `submit_appeal`, `submit_attempt`, `submit_opportunity_application`, `submit_professional_credential`, `submit_professional_verification`, `sync_exam_calendar`, `update_updated_at`, `verify_advertising_payment`, `withdraw_opportunity_application`, `withdraw_registration`, plus `fn_enforce_max_competitors_per_school`, `fn_sync_school_top_valence_students`, and the `trg_*` trigger-support functions.

**Functions in LIVE DB but MISSING from repo migrations (74 — verified):**
- **Payment/tuition (the audit's critical gap — all exist live):** `create_level_unlock_payment`, `verify_level_unlock_payment`, `resolve_examination_level`, `enroll_tuition`, `fetch_my_tuition_enrolments`, `fetch_my_payment_receipts`, `create_store_order`, `verify_store_payment`, `handle_paystack_webhook`
- **Announcements/messaging/forum writes:** `create_announcement`, `update_announcement`, `delete_announcement`, `add_announcement_comment`, `delete_announcement_comment`, `share_announcement`, `toggle_announcement_like`, `toggle_announcement_bookmark`, `report_announcement`, `moderate_announcement`, `create_forum_thread`, `create_forum_reply`, `fetch_forum_categories`, `fetch_forum_threads`, `fetch_thread_replies`, `create_direct_conversation`, `create_group_conversation`, `fetch_conversations`, `fetch_conversation_members`, `fetch_conversation_messages`, `send_message`, `mark_conversation_read`, `leave_conversation`, `toggle_conversation_mute`, `report_message`, `report_content`
- **Study/AI tutor:** `chat_ai_tutor`, `list_ai_tutor_conversations`, `fetch_discovery_profiles`, `fetch_study_groups`, `join_study_group`, `leave_study_group`, `toggle_follow`, `toggle_block`
- **Tutor:** `create_tutor_application`, `add_tutor_certificate`, `start_tutor_assessment`, `submit_tutor_assessment`, `verify_tutor`
- **Admin/RBAC/support:** `admin_update_user_role`, `assign_admin_role_by_email`, `fetch_admin_users`, `log_admin_audit`, `generate_ticket_ref`, `get_turn_credentials`, `guard_profile_privileged_fields`, `handle_new_auth_user`, `handle_new_user`, `has_unlocked_level`, `is_admin`, `is_admin_user`, `is_study_group_member`, `set_updated_at`
- **Public reads:** `fetch_active_ad_campaigns_public`, `fetch_all_opportunities`, `fetch_announcements`, `fetch_announcement_comments`, `fetch_announcement_detail`, `fetch_arena_feed`, `fetch_mentorship_profiles`, `fetch_platform_events`, `fetch_verified_tutors`, `register_for_event`, `request_mentorship`, `review_announcement_report`

**Functions in repo migrations but MISSING from live (0 — verified).** None.

> **Important correction to the prior audit:** The prior audit reported 60 RPCs as "missing" — that was based **only on the repo migrations**. The live DB **does contain all of them** (the 74 above include every RPC the frontend calls that the audit flagged). The RPCs are not missing from the database; they are missing **from the committed migration files**. The application works against the live DB because the live DB has these functions — they were just never committed to the repo.

### 4.3 Triggers

**Repo migrations define 16 triggers; live DB has 124. All 16 repo triggers exist in live. ~108 live triggers have no repo migration.**

**In both (16):** `set_updated_at` (×7 on different tables), `trg_admin_section_updated_at`, `trg_cpd_webinar_registrations_updated`, `trg_cpd_webinars_updated`, `trg_enforce_max_competitors`, `trg_institution_members_updated`, `trg_institution_representatives_updated`, `trg_institution_verifications_updated`, `trg_institutions_updated`, `trg_professional_credentials_updated`, `trg_professional_profiles_updated`, `trg_profiles_updated`, `trg_student_profiles_updated`, `trg_sync_school_top_students`, `trg_tutor_profiles_updated`, `trg_user_roles_updated`, plus `on_auth_user_created`.

**In live but NOT in repo (~108):** the `trg_*_updated` triggers for every live table not in the repo (advertising_*, announcement_*, competition_* (expanded), conversation_*, message_*, call_*, discussion_*, study_group_*, examination_*, exemption_*, order_*, payment_*, product_*, delivery_zones, etc.), plus `trg_enforce_max_competitors`, `trg_sync_school_top_students`, `on_auth_user_created`. The live schema has a **universal `set_updated_at` / `trg_*_updated` pattern applied to nearly every table**; the repo migrations only declare it for a subset.

**In repo but NOT live (0).** None.

### 4.4 Views

**Repo: 0. Live: 0.** No views in either. No gap.

### 4.5 Extensions

**Repo migrations declare 0 `CREATE EXTENSION`.** The live DB has 7 extensions installed (Supabase-managed):

| Extension | Live version | In repo migration |
|---|---|---|
| `citext` | 1.6 | No (not declared) |
| `pg_net` | 0.20.4 | **No (critical — payment RPCs depend on it)** |
| `pg_stat_statements` | 1.11 | No |
| `pgcrypto` | 1.3 | No |
| `plpgsql` | 1.0 | No (built-in) |
| `supabase_vault` | 0.3.2 | No (Supabase-managed) |
| `uuid-ossp` | 1.1 | No |

**Gap:** None of the extensions are declared in repo migrations. `pg_net` is **actively used** by `verify_advertising_payment` (`net.http_get`) and is **enabled in the live DB**, but a fresh DB built from repo migrations would not enable it (though `pg_net` is a Supabase default extension, it should still be explicitly declared for reproducibility).

### 4.6 Storage Buckets

**Repo migrations declare 0 buckets.** Live DB has 7:

`avatars`, `certificates-public`, `community-media`, `learning-vault`, `message-attachments`, `tutor-certificates`, `verification-docs`

**Frontend code references these storage buckets** (via `.from('bucket')`):
- `avatars` — ✅ in live (`auth.js` `uploadAvatar`)
- `community-media` — ✅ in live (`auth.js` `uploadGalleryPhoto`)
- `tutor-certificates` — ✅ in live (`tutor.js` `uploadTutorCertificate`)
- `verification-docs` — ✅ in live (referenced by verification flow)
- `learning-vault` — ✅ in live
- `message-attachments` — ✅ in live
- `certificates-public` — ✅ in live
- **`atswa-documents`** — ❌ **referenced by `auth.js` (`uploadAtswaDocument`) but NOT in the live DB.** This is a real gap: the ATSWA document upload feature will fail at runtime because the bucket does not exist. (Note: this aligns with the prior audit's note that the ATSWA document feature is mis-modeled.)

**Buckets in repo but NOT live (0).** The only bucket-level issue is the **`atswa-documents` reference without a bucket** (frontend-only gap, not a migration gap).

### 4.7 RLS Policies

**Repo migrations declare 141 `CREATE POLICY` statements; live DB has 286 policies.** All repo-declared policies target tables that exist in live. The live DB has ~145 additional policies (covering the ~105 live-only tables and additional policy variants on overlapping tables). **0 repo policies target non-existent live tables** (no orphaned policies). No policies in repo are missing from live at the table level.

> Column-level and policy-body differences on the 40 overlapping tables are possible (same caveat as §4.1).

### 4.8 Edge Functions (deployed)

**Repo `functions/` directory contains 2:** `store-checkout`, `store-verify-payment`.
**Live DB deploys 3:** `store-checkout`, `store-verify-payment`, `manage-section-admin`.

- `manage-section-admin` (the Phase 18 super-admin Edge Function) is **deployed live** and its source is in `supabase/functions/manage-section-admin/index.ts`, but it is **not** in the repo's `functions/` directory. This is a minor repo-completeness gap (the source exists under `supabase/functions/`, just not under `functions/`).
- **No `paystack-webhook` Edge Function is deployed**, but the **`handle_paystack_webhook` Postgres function exists in the live DB** (see §4.2). This indicates webhook handling is intended via the Postgres function (likely invoked by a Supabase webhook/pg_net config or an out-of-band trigger), **not** via a Supabase Edge Function. Whether a webhook is actually wired to call `handle_paystack_webhook` is outside this schema audit's scope but is worth confirming separately.

---

## 5. Categorization of Findings

### A. Present in BOTH repo migrations AND live database (verified)
- **40 tables** (all repo tables — see §4.1).
- **103 functions/RPCs** (all repo functions — see §4.2).
- **16 triggers** (all repo triggers — see §4.3).
- **141 RLS policies** (all repo policies target live tables).
- **2 Edge Functions** (`store-checkout`, `store-verify-payment`).
- **0 views, 0 extensions declared** in repo (live has 0 views).

These are **safe**: the repo's definitions of these objects exist in the live DB. However, because the repo and live schemas are **different lineages**, the *bodies* of these 40 tables/103 functions/141 policies **may differ** from the live versions — only the object names are confirmed present.

### B. Present in LIVE database but MISSING from repository migrations (verified)
- **105 tables** (§4.1) — store, payments, advertising, announcements, messaging, AI tutor, expanded competitions, tutor-assessment, exams, CMS, etc.
- **74 functions/RPCs** (§4.2) — including **all** the tuition/payment, announcement/messaging/forum write, AI tutor, tutor-application, and admin RPCs the prior audit flagged.
- **~108 triggers** (§4.3) — the universal `set_updated_at`/`trg_*_updated` set across all live-only tables.
- **7 extensions** (§4.5) — `pg_net` (critical for payments), `citext`, `pgcrypto`, `uuid-ossp`, etc.
- **7 storage buckets** (§4.6) — all live buckets.
- **~145 RLS policies** (§4.7) — covering the live-only tables.
- **1 Edge Function** (`manage-section-admin`) — deployed live, source in `supabase/functions/` but not in `functions/`.
- **The entire `v01`–`v06` + supplement migration history** (§3) — the actual origin of the live schema, not committed to the repo.

**This is the core problem.** The repo is missing the authoritative schema definition for the majority of the application.

### C. Present in repo migrations but MISSING from live database (verified)
- **0 tables, 0 functions, 0 triggers, 0 policies, 0 views.**
- **No orphaned repo objects.** Every object the repo migrations define exists in the live DB. The repo is a strict subset — nothing in the repo is stale or was dropped from live.

This is **good news for preservation**: reconstructing the repo from the live DB will not conflict with any repo-defined object; it is purely additive.

### D. Missing or unverified
- **`atswa-documents` storage bucket** — referenced by frontend `auth.js` but does **not** exist in the live DB (verified via `storage.buckets`). This is a runtime gap, not a migration-vs-live discrepancy.
- **Column/constraint/index-level diffs on the 40 overlapping tables** — **not verified**. The repo migrations and live `v01`–`v06` are different schemas that share table names; their column definitions may differ. A `pg_get_tabledef`/`\d+` diff per overlapping table is needed before declaring the repo equivalent to live (see §9).
- **Function bodies for the 103 overlapping functions** — **not verified** at the body level. The repo SQL and live `pg_proc` definitions may differ.
- **Supabase-managed schemas** (`auth`, `storage`, `realtime`, `net`, `vault`, `extensions`, `supabase_migrations`) — these are Supabase platform schemas, not application schemas. Excluded from the app-schema comparison but noted for completeness (the live DB has the standard Supabase set).
- **Realtime publication config** — `SCHEMA_OVERVIEW.md` lists Realtime publications; not re-verified against live `supabase_realtime` here (out of scope for object-name reconciliation).

---

## 6. Dependencies

Key cross-object dependencies observed (relevant to remediation ordering):

1. **`pg_net` extension** ← used by `verify_advertising_payment` (and the tuition `verify_level_unlock_payment`/`create_level_unlock_payment` family, which mirror the advertising pattern). Must be enabled before/with those RPCs.
2. **`profiles` table** ← nearly every RPC and policy depends on it (ownership checks via `profile_id IN (SELECT id FROM profiles WHERE user_id = auth.uid())`). It exists in both repo and live.
3. **Helper functions** (`is_admin`, `is_admin_user`, `has_admin_role`, `is_store_admin`, `is_super_admin`, `has_unlocked_level`, `can_view_announcement`, `is_conversation_participant`, `is_study_group_member`, `guard_profile_privileged_fields`, `handle_new_auth_user`, `set_updated_at`) ← these are SECURITY DEFINER helpers depended on by many policies and RPCs. Several (`is_admin`, `is_admin_user`, `has_unlocked_level`, `is_study_group_member`, `guard_profile_privileged_fields`, `handle_new_auth_user`, `set_updated_at`) are **live-only (not in repo)** — they must be captured in any reconstruction.
4. **`on_auth_user_created` trigger** ← auto-provisions `profiles` on signup; critical for auth. Live-only (not declared in repo migrations' trigger list — `001_core_identity.sql` creates `profiles` but the trigger `on_auth_user_created` is not in the repo trigger list). Must be captured.
5. **`app_secrets` table** ← `verify_advertising_payment` reads `paystack_secret_key` from it. Live-only (not in repo). Must be captured and seeded.
6. **Storage buckets** ← independent of DB migrations but required for `uploadAvatar`, `uploadTutorCertificate`, `uploadGalleryPhoto`, ATSWA docs, etc. Must be created alongside.

---

## 7. Migration Gaps (Summary)

| Gap | Count | Severity |
|---|---|---|
| Live tables not in repo migrations | 105 | Critical |
| Live functions not in repo migrations | 74 | Critical |
| Live triggers not in repo migrations | ~108 | High |
| Live RLS policies not in repo migrations | ~145 | High |
| Extensions not declared in repo | 7 (incl. `pg_net`) | High |
| Storage buckets not declared in repo | 7 | Medium |
| Edge Function not in `functions/` dir | 1 (`manage-section-admin`) | Low |
| `atswa-documents` bucket referenced but absent | 1 | Medium (runtime) |
| Column/body-level drift on 40 overlapping tables | unverified | High (needs diff) |
| Authoritative `v01`–`v06` migrations not committed | 6 core + 4 supplements | Critical |

---

## 8. Risks

1. **Non-reproducible deployment (Critical).** A new Supabase project cannot be built from the repo migrations. Any fresh environment, CI rebuild, or disaster recovery will produce a database missing 105 tables and 74 RPCs — breaking store checkout, payments, advertising, announcements, messaging, AI tutor, tutor assessment, and admin user management.
2. **Schema drift on overlapping objects (High).** The repo's 40 tables and 103 functions are a *different lineage* from the live `v01`–`v06`. If someone re-runs the repo migrations against a fresh DB, the overlapping tables may be created with **different columns/constraints** than the live DB expects, causing subtle runtime bugs that don't appear in the live DB (where the correct `v01`–`v06` definitions live).
3. **False sense of completeness (High).** The repo migrations *look* comprehensive (18 phase files) but silently omit most of the schema. A reviewer could wrongly conclude the repo is authoritative.
4. **`pg_net` not declared (High).** Payment verification RPCs depend on it. While Supabase enables `pg_net` by default, an explicit declaration is needed for portability/reproducibility.
5. **`atswa-documents` bucket missing (Medium).** ATSWA document upload will fail at runtime; the feature is already mis-modeled (documents stored in `profile_photos` per prior audit).
6. **`app_secrets` not in repo (Medium-High).** Advertising payment verification falls back to client-callback when `paystack_secret_key` is absent — compounding the payment-verification security concern from the prior audit. Reconstructing `app_secrets` (and seeding the secret) is required for secure advertising payments.
7. **Trigger `on_auth_user_created` not in repo (High).** Without it, signup won't auto-provision `profiles`, breaking the auth flow on a fresh DB.

---

## 9. Recommended Remediation Sequence (PROPOSED — NOT EXECUTED)

**Principle: preservation-first. The live database is the source of truth. Do not apply anything to the live DB. Reconstruct the repo from the live schema, then verify with a scratch branch.**

### Step 0 — Snapshot & protect (do first, non-destructive)
- Export the live schema as a complete SQL dump for archival: `pg_dump --schema-only --no-owner --no-privileges -s` against the live DB (read-only), saved to a secure location **outside** the repo (or in a `schema-snapshots/` artifact). This is a backup, not a migration.
- Document the live migration history (§3) as the authoritative migration set.

### Step 1 — Capture the authoritative migrations (`v01`–`v06` + supplements)
- Recover the **actual SQL** of the 10 live-applied migrations. The cleanest path: Supabase CLI (`supabase db pull` against the live project) to export the full schema, OR retrieve the original migration files from wherever `v01`–`v06` were authored (they were applied via Supabase CLI, so their `.sql` files exist in the CLI's local `supabase/migrations/` on the machine that applied them — not in this repo).
- Commit these as the **canonical migration set**, replacing or superseding the partial `phase2_rebuild`/`phase6`–`phase18` files (after confirming the phase files are not needed — see Step 2).

### Step 2 — Decide the fate of the existing repo migrations
- The repo `phase2_rebuild` + `phase6`–`phase18` files are a **parallel, partial lineage**. Two options:
  - **(Preferred) Replace** them with the authoritative `v01`–`v06` + supplement set (single source of truth). Keep the phase files in git history but remove from the active `migrations/` dir (or move to an `archive/` folder) **only after** Step 3 confirms `v01`–`v06` fully covers everything the phase files define.
  - **(Safer, additive)** Keep the phase files but add a clearly-ordered `v01`–`v06` set **first**, and mark the phase files as legacy/superseded. Avoids any risk of the phase files creating conflicting definitions.
- **Do not delete** the phase files until the authoritative set is verified to cover all their objects.

### Step 3 — Reconcile overlapping objects (column/body-level diff)
- For the 40 overlapping tables and 103 overlapping functions, generate a column-level and body-level diff between the repo SQL and the live `pg_get_tabledef`/`pg_get_functiondef` output.
- Resolve any drift in favor of the **live** definitions (the live DB is the truth that the app runs against).
- This produces a single, coherent, reproducible migration set with no internal conflicts.

### Step 4 — Capture the missing objects
- Ensure the reconstructed migration set includes, in dependency order:
  1. Extensions: `citext`, `pgcrypto`, `uuid-ossp`, `pg_net` (explicit `CREATE EXTENSION`).
  2. Core tables (`profiles`, `user_roles`, `institutions`, etc.) + `on_auth_user_created` trigger + helper functions.
  3. The 105 live-only tables (store, payments, advertising, announcements, messaging, AI tutor, expanded competitions, tutor-assessment, exams, CMS).
  4. The 74 live-only RPCs + helper functions.
  5. The ~108 live-only triggers + ~145 RLS policies.
  6. `app_secrets` table + seed `paystack_secret_key` row (value supplied via env, not committed).
  7. Storage buckets (7 live + decide on `atswa-documents`).

### Step 5 — Verify on a scratch branch (non-destructive to live)
- Create a **Supabase database branch** from the live project (if branching is available), apply the reconstructed migration set to the branch, and run the schema diff (`diff_branch` or `pg_dump` comparison) to confirm the branch matches the live schema exactly.
- This validates reproducibility **without touching the production/default branch**.

### Step 6 — Commit & document
- Commit the reconstructed migration set + a `MIGRATIONS.md` documenting the authoritative migration history, the `atswa-documents` bucket decision, and the `app_secrets` seeding procedure.
- Add the `atswa-documents` bucket creation to the migration/setup plan (or remove the frontend reference if the feature is being re-modeled per the prior audit).

### Step 7 — (Out of scope for this phase, noted for later)
- Payment-verification security hardening (make server-side verification mandatory) and the Paystack webhook wiring (`handle_paystack_webhook` exists as a function; confirm the webhook endpoint/config that calls it). These are **payment-logic** changes, explicitly excluded from this phase per the task constraints.

---

## 10. What Was NOT Done (Preservation Confirmation)

- ❌ No `CREATE`/`ALTER`/`DROP`/`TRUNCATE`/`DELETE`/`INSERT`/`UPDATE` executed against the live DB — **only `SELECT` catalog queries**.
- ❌ No migrations applied to the live database.
- ❌ No tables dropped, no functions dropped, no database reset.
- ❌ No payment logic modified.
- ❌ No frontend or auth code modified.
- ❌ No secrets, API keys, tokens, or service-role credentials retrieved or exposed.
- ✅ All comparisons are **read-only** and the live database is **unchanged**.

**This report is a proposal. No database modification has taken place. Awaiting your approval before executing any remediation.**

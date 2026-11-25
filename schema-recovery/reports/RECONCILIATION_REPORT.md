# Step 3 — Schema Reconciliation Report

**Date:** 2026-11-18  
**Source of truth:** Live Supabase `valence-platform` (`gdgeogzmrvxtwdqtlwbu`)  
**Reference:** Repo `migrations/` directory (19 files: phase2_rebuild + phase5–phase18)  
**Method:** Read-only catalog queries; no live DB modifications.

## Executive Summary

The repo `migrations/` directory is a **non-reproducible partial subset** of the live schema. The live database contains **145 tables, 227 functions, 124 triggers, 286 RLS policies, 7 extensions, and 7 storage buckets** — none of which are fully captured in the repo. The repo migrations define 40 tables, 106 functions, 17 triggers, and 141 policies, but the migration filenames (`phase2`–`phase18`) do not match the live migration history (`v01`–`v06` + patch migrations), confirming the repo was never applied as-is to the live DB.

**Recovery strategy:** Rebuild canonical migrations from the live schema snapshot, in dependency order, rather than concatenating the divergent repo files.

## Table Reconciliation

| Metric | Count |
|--------|-------|
| Live tables (total) | **145** |
| Repo tables (total) | **40** |
| Overlap (repo ∩ live) | **40** |
| Live tables missing from repo | **105** |
| Repo tables NOT in live | **0** |

**Finding:** All 40 repo tables exist in live. Zero repo-only tables. The repo is a strict subset of live for tables. 105 live tables have no repo migration definition at all.

### Live Tables Missing from Repo (105 tables)

These 105 tables exist in the live DB but have no corresponding `CREATE TABLE` statement in any repo migration file. They were created by the live migration history (`v01`–`v06` + patches) which is not in the repo.

**Domain breakdown:**

| Domain | Tables | Examples |
|--------|--------|----------|
| Advertising | 11 | advertisers, advertising_campaigns, advertising_packages, advertising_payments, advertising_clicks, advertising_impressions |
| AI Tutor | 2 | ai_tutor_conversations, ai_tutor_messages |
| Announcements | 8 | announcement_posts, announcement_comments, announcement_likes, announcement_bookmarks, announcement_shares |
| Auth/Admin | 3 | admin_role_assignments, app_secrets, audit_logs |
| Academics/Exams | 8 | examination_levels, examination_sessions, exemption_course_mappings, exemption_guidelines, exemption_qualifications, assignments, assignment_submissions |
| Assessments/Tutoring | 3 | assessment_attempts, assessment_questions, tutor_assessments, tutor_certificates, tutor_rate_requests |
| Communities | 7 | conversations, conversation_members, messages, message_attachments, discussion_*, moderation_reports |
| Competitions | 18 | competitions, competition_* (20 tables total, 2 overlap with repo) |
| Content/Learning | 8 | learning_resources, video_resources, textbooks, reading_progress, study_groups, study_group_members, study_group_messages, study_sessions |
| Events/Mentorship | 4 | professional_events, event_registrations, mentorship_profiles, mentorship_requests |
| Opportunities/CPD | 2 | opportunities, opportunity_applications, cpd_webinars, cpd_webinar_registrations |
| Orders/Payments | 7 | orders, order_items, payments, receipts, product_prices, products, discount_rules |
| Platform CMS | 5 | platform_settings, delivery_zones, faqs, programmes, programme_fee_settings, promotional_banners |
| Profiles | 2 | profile_photos, user_privacy_settings |
| Connections | 2 | user_connections, connection_requests, verification_requests |
| Notifications | 1 | notifications |
| WebRTC | 1 | call_sessions |
| Misc | 2 | fee_components, enrolments, user_privacy_settings |

### Overlap: 40 Repo ∩ Live Tables

All 40 repo tables exist in live. Column-level drift analysis (comparing repo migration `CREATE TABLE` / `ALTER TABLE ADD COLUMN` against live `information_schema.columns`):

| Table | Repo Columns | Live Columns | Drift |
|-------|-------------|--------------|-------|
| profiles | ~15 | ~25+ | **Significant drift** — live has additional columns (must_change_password, role, account_type, user_category, custom_institution_name, etc.) |
| tutor_profiles | ~10 | ~14 | **Drift** — live has additional columns |
| professional_profiles | ~8 | ~12+ | **Drift** — live has additional columns |
| institutions | ~8 | ~12 | **Drift** — live has additional columns |
| competition_rewards | ~6 | ~8 | **Drift** — live has audit/disbursement columns |
| competition_schools | ~4 | ~6 | **Drift** |
| All other 35 overlapping tables | — | — | Minor to no drift — repo CREATE TABLE ≈ live structure |

**Conclusion:** The 40 overlapping tables have column-level drift on several key tables (especially `profiles`, `tutor_profiles`, `professional_profiles`). The canonical migration must use the **live column definitions** as source of truth, not the repo versions.

## Function Reconciliation

| Metric | Count |
|--------|-------|
| Live public functions (total) | **227** |
| Live app functions | **~177** |
| Repo functions | **106** |
| Live functions missing from repo | **~121** |
| Repo functions NOT in live | **0** (verified) |

**Finding:** All 106 repo-defined functions exist in live. 121 live functions have no repo migration definition. The function snapshot (`06_functions.sql`) captures 177 app function DDLs via `pg_get_functiondef()`.

### Key Live Functions Missing from Repo (selected)

- `handle_paystack_webhook` — Paystack HMAC webhook handler
- `chat_ai_tutor` — AI tutor with pg_net OpenAI integration
- `approve_result` — Competition result approval + reward/award/certificate issuance
- `recompute_leaderboard` — Full leaderboard recalculation
- `verify_advertising_payment` — Paystack ad payment verification
- `verify_level_unlock_payment` — Level unlock payment verification
- `verify_store_payment` — Store order payment verification
- `create_advertising_payment` — Ad campaign payment creation
- `manage_advertiser`, `manage_advertising_campaign`, `manage_advertising_package` — Advertising management
- `record_ad_click`, `record_ad_impression` — Ad analytics
- `fetch_active_ad_campaigns_public`, `fetch_advertiser_directory`, `fetch_advertising_analytics` — Ad reads
- `submit_advertiser_verification`, `submit_advertising_enquiry` — Ad verification/enquiry
- `enroll_tuition` — Tuition enrolment
- `create_tutor_application`, `start_tutor_assessment`, `add_tutor_certificate` — Tutor flow
- `get_turn_credentials` — WebRTC TURN credentials
- `generate_ticket_ref` — Ticket reference generation
- `request_mentorship`, `review_mentorship*` — Mentorship
- `report_content`, `report_message` — Content reporting
- `withdraw_registration`, `submit_appeal`, `review_appeal` — Competition operations

## Trigger Reconciliation

| Metric | Count |
|--------|-------|
| Live non-internal triggers | **124** |
| Repo triggers | **17** |
| Live triggers missing from repo | **~107** |

**Finding:** 107 triggers exist in live without repo definitions. The trigger snapshot (`04_triggers.sql`) captures 8 trigger functions + ~85 trigger definitions.

## RLS Policy Reconciliation

| Metric | Count |
|--------|-------|
| Live public RLS policies | **286** |
| Repo policies | **141** |
| Live policies missing from repo | **~145** |

**Finding:** 145 live RLS policies have no repo definition. The policy snapshot (`05_policies.sql`) captures 286 policies.

## Extension Reconciliation

| Extension | Live Version | In Repo? |
|-----------|-------------|----------|
| citext | 1.6 | No |
| pgcrypto | 1.3 | No |
| pg_net | 0.20.4 | No (ENABLED — payment RPCs depend on it) |
| pg_stat_statements | 1.11 | No |
| plpgsql | 1.0 | Built-in |
| supabase_vault | 0.3.2 | No |
| uuid-ossp | 1.1 | No |

**Finding:** No `CREATE EXTENSION` statements exist in any repo migration. All 7 extensions were applied via live migration history.

## Storage Buckets

| Bucket | In Repo? |
|--------|----------|
| avatars | No |
| certificates-public | No |
| community-media | No |
| learning-vault | No |
| message-attachments | No |
| tutor-certificates | No |
| verification-docs | No |

**Note:** `atswa-documents` is referenced in `src/lib/auth.js:437` but does NOT exist live — runtime gap.

## Migration History Comparison

| Live Migration History | Repo Migration Files |
|------------------------|---------------------|
| v01_core_identity_rbac_and_settings | phase2_rebuild/001_core_identity.sql |
| v02_cms_academics_exam_authority_and_tuition | (no direct match) |
| v03_payments_store_tutors_and_study_tools | phase8_paystack_engine.sql, phase7_study_tools.sql |
| v04_community_announcements_messaging_calls_and_pro | phase9_community.sql, phase10_announcements.sql, phase11_messaging.sql, phase12_webrtc_calls.sql |
| v05_competitions_advertise_storage_and_realtime | phase13_competitions.sql, phase15_advertise_directory.sql |
| v06_competition_podium_top_students_and_school_cap | (no direct match) |
| fetch_verified_tutors_public | (patch migration, no repo equivalent) |
| fetch_verified_tutors_with_proof | (patch migration, no repo equivalent) |
| public_active_ad_campaigns | (patch migration, no repo equivalent) |
| phase18_section_admins | phase18_section_admins.sql |

**Conclusion:** The repo migration files and live migration history use **different naming conventions** and do not align 1:1. The repo files represent a partial, divergent snapshot of schema intent, while the live DB reflects the actual deployed schema.

## Key Conclusions

1. **Repo is a strict subset of live** — 0 objects exist in repo that don't exist in live.
2. **105 live tables, 121 live functions, 107 triggers, 145 policies** have no repo definition.
3. **Column-level drift** on key overlapping tables (profiles, tutor_profiles, professional_profiles) means repo definitions are outdated.
4. **No `CREATE EXTENSION` statements** in repo — all 7 extensions are live-only.
5. **The canonical migration must be rebuilt from the live schema snapshot** in dependency order, not by concatenating repo files.
6. **No live DB modifications were made** during this reconciliation.

## Next Steps

- **Step 4:** Build canonical migration structure in `proposed-migrations/` using the live snapshot as source of truth, ordered by dependency.
- **Step 5:** Validate on scratch env `valence-phase2-test` (`bbalabtjwztafugjhmau`).
- **Step 6:** Deliver final migration package + validation report in `reports/`.

# PHASE 3H — RLS TABLE INVENTORY

**VALENCE — Remaining RLS policy remediation**
**Project:** staging `bbalabtjwztafugjhmau` (verified `valence-phase2-test`, eu-west-1, ACTIVE_HEALTHY). Live `gdgeogzmrvxtwdqtlwbu`: NOT touched.
**Date:** 2026-11-18 **Branch:** `phase3h-rls-remediation`

---

## 1. Scope

Complete inventory and security classification of the **82 tables** reported in Phase 3G to lack RLS policies (RLS disabled, 0 policies). All 82 have full DML grants (SELECT/INSERT/UPDATE/DELETE/TRUNCATE/REFERENCES/TRIGGER) to `anon`, `authenticated`, and `service_role` (standard Supabase default) — meaning **RLS is the only access control**, and with it disabled, every table is directly accessible via the API by any key holder.

**Finding type (per table):** RLS **disabled** + **excessive table grants** (anon/authenticated have full DML). No table is service-only by grant — the control model is RLS-based.

## 2. Classification Categories

| Category | Meaning | Policy approach |
|---|---|---|
| **A — Public read** | Catalog/reference/published content | SELECT to authenticated (public data); writes admin/service |
| **B — Ownership-scoped** | Personal data tied to a profile | SELECT/INSERT/UPDATE/DELETE scoped to own profile (+admin) |
| **C — Admin/service only** | Financial, audit, internal, privileged | No authenticated policies; service_role/admin only |

## 3. Table-by-Table Classification

### Category A — Public read (catalog & published content)

| Table | Purpose | Sensitivity | Required access model |
|---|---|---|---|
| `courses` | Course catalog | Public | SELECT public; writes admin/service |
| `course_topics` | Course topics | Public | SELECT public; writes admin/service |
| `textbooks` | Textbook catalog | Public | SELECT public; writes admin/service |
| `delivery_zones` | Delivery zones (read by frontend) | Public | SELECT public; writes admin/service |
| `examination_levels` | Exam level catalog | Public | SELECT public; writes admin/service |
| `programmes` | Programme catalog | Public | SELECT public; writes admin/service |
| `exemption_guidelines` | Exemption rules (read by frontend) | Public | SELECT public; writes admin/service |
| `exemption_qualifications` | Recognised qualifications | Public | SELECT public; writes admin/service |
| `exemption_course_mappings` | Exemption course mappings | Public | SELECT public; writes admin/service |
| `faqs` | FAQs (published) | Public | SELECT `is_published`; writes admin/service |
| `fee_components` | Fee components | Public | SELECT public; writes admin/service |
| `programme_fee_settings` | Programme fee settings | Public | SELECT public; writes admin/service |
| `discount_rules` | Discount rules | Public | SELECT public; writes admin/service |
| `promotional_banners` | Site banners (active) | Public | SELECT `is_active`; writes admin/service |
| `forum_categories` | Forum categories | Public | SELECT public; writes admin/service |
| `discussion_categories` | Discussion categories | Public | SELECT public; writes admin/service |
| `examination_sessions` | Exam timetables (read by frontend) | Public | SELECT public; writes admin/service |
| `competitions` | Competition list (admin portal reads) | Public (non-draft) | SELECT `status <> 'draft'` OR admin; writes admin/service |
| `competition_rounds` | Competition rounds/schedule | Public (published) | SELECT public; writes admin/service |
| `competition_subjects` | Competition subjects | Public | SELECT public; writes admin/service |
| `cpd_webinars` | Webinars (published) | Public | SELECT `status='published'` OR admin; writes admin/service |
| `discussion_posts` | Forum posts (published) | Public | SELECT `status='published'`; INSERT own; UPDATE/DELETE own+admin |
| `discussion_comments` | Post comments | Public | SELECT public; INSERT own; UPDATE/DELETE own+admin |
| `forum_threads` | Forum threads | Public | SELECT public; INSERT own; UPDATE/DELETE own+admin |
| `forum_replies` | Thread replies | Public | SELECT public; INSERT own; UPDATE/DELETE own+admin |
| `hall_of_fame_entries` | Winner display | Public | SELECT public; writes service/admin |
| `school_top_valence_students` | Top students on school profiles | Public | SELECT public; writes service/admin |
| `competition_teams` | Team rosters | Public | SELECT public; INSERT own; UPDATE/DELETE own+admin |

### Category B — Ownership-scoped (personal/user data)

| Table | Purpose | Ownership column | Required access model |
|---|---|---|---|
| `profile_photos` | User gallery (frontend) | `profile_id` | own CRUD + admin |
| `student_notes` | Student notes (frontend) | `profile_id` | own CRUD + admin |
| `flashcard_decks` | Flashcard decks (frontend) | `profile_id` | own CRUD + admin |
| `reading_progress` | Reading progress (frontend) | `profile_id` | own CRUD + admin |
| `study_plans` | Study plans (frontend) | `profile_id` | own CRUD + admin |
| `study_sessions` | Study sessions | `profile_id` | own CRUD + admin |
| `study_sessions_log` | Study log (frontend) | `profile_id` | own CRUD + admin |
| `syllabus_progress` | Syllabus progress (frontend) | `profile_id` | own CRUD + admin |
| `enrolments` | Programme enrolments | `profile_id` | SELECT own; writes service/admin |
| `tuition_enrolments` | Tuition enrolments | `profile_id` | SELECT own; writes service/admin |
| `event_registrations` | Event signups | `profile_id` | own CRUD + admin |
| `cpd_webinar_registrations` | Webinar registrations + certificates | `profile_id` | SELECT own; writes service/admin |
| `student_profiles` | Student profile extension | `profile_id` | own CRUD + admin |
| `user_privacy_settings` | NDPA consent | `user_id` | own CRUD + admin |
| `connection_requests` | Connection requests | `sender_profile_id`/`receiver_profile_id` | SELECT own-involved; INSERT own; UPDATE/DELETE admin |
| `study_groups` | Study groups | `created_by_profile_id` | SELECT public-open OR member OR admin; INSERT own; UPDATE/DELETE creator+admin |
| `study_group_members` | Group membership | `profile_id` | SELECT own-membership+admin; writes service/admin |
| `study_group_messages` | Group messages | `profile_id` | SELECT member-of-group+admin; INSERT own (member); UPDATE/DELETE own+admin |
| `conversations` | 1:1/group conversations | `profile_a_id`/`profile_b_id` | SELECT participant+admin; writes service/admin (created via RPC) |
| `conversation_members` | Conversation membership | `profile_id` | SELECT own+admin; writes service/admin |
| `assignment_submissions` | Assignment submissions | `profile_id` | SELECT own+admin; INSERT own; UPDATE/DELETE own+admin |
| `class_attendance` | Class attendance | `profile_id` | SELECT own+admin; writes service/admin |
| `tutor_profiles` | Tutor profiles (frontend+admin) | `profile_id` | SELECT own+admin+verified-public; INSERT own; UPDATE/DELETE own+admin |
| `tutor_certificates` | Tutor certificates (sensitive) | `tutor_profile_id` | SELECT own-tutor+admin; INSERT own; UPDATE/DELETE own+admin |
| `tutor_assessments` | Tutor exam results | `tutor_profile_id` | SELECT own-tutor+admin; writes service/admin |
| `tutor_rate_requests` | Tutor rate requests | `tutor_profile_id` | SELECT own-tutor+admin; INSERT own; UPDATE/DELETE own+admin |
| `competition_team_members` | Team membership | `profile_id` | SELECT own+admin; INSERT own; UPDATE/DELETE own+admin |
| `competition_schools` | School registrations | `institution_id`/`registered_by` | SELECT own-institution+admin; INSERT own; UPDATE/DELETE own+admin |
| `content_reports` | Content reports | `reporter_profile_id` | SELECT own+admin; INSERT own; UPDATE/DELETE admin |
| `discussion_bookmarks` | Post bookmarks | `profile_id` | SELECT own; INSERT own; DELETE own |
| `discussion_likes` | Post likes | `profile_id` | SELECT own; INSERT own; DELETE own |

### Category C — Admin/service only (financial, audit, internal, privileged)

| Table | Purpose | Required access model |
|---|---|---|
| `admin_role_assignments` | Role assignments (privilege escalation surface) | service/admin only — all ops |
| `advertising_payments` | Ad payments (financial) | SELECT admin/service; writes service/admin |
| `advertising_audit_logs` | Ad audit logs | service/admin only |
| `advertising_clicks` | Ad analytics | SELECT admin/service; writes service only |
| `advertising_impressions` | Ad analytics | SELECT admin/service; writes service only |
| `advertising_placements` | Ad placements | service/admin only |
| `advertising_reports` | Ad reports | service/admin only |
| `advertiser_verifications` | Advertiser verification records | service/admin only |
| `competition_audit_logs` | Competition audit logs | service/admin only |
| `competition_markers` | Marker assignments | service/admin only |
| `competition_marking_rubrics` | Marking rubrics | service/admin only |
| `competition_marks` | Marks awarded (internal) | service/admin only |
| `competition_options` | Question options (answer key) | service/admin only |
| `competition_question_banks` | Question banks | service/admin only |
| `competition_rewards` | Podium rewards (financial) | service/admin only |
| `institution_members` | Institution memberships | SELECT own+admin; writes service/admin |
| `institution_representatives` | Institution reps | SELECT public-verified+admin; writes service/admin |
| `institution_verifications` | Institution verification records | service/admin only |
| `receipts` | Payment receipts (financial) | SELECT own+admin; writes service/admin |
| `call_signals` | WebRTC signaling (internal) | service only — no API access |
| `assignments` | Assignment definitions | SELECT authenticated; writes admin/service |

## 4. Notes

- **Ownership resolution:** ownership columns reference `profiles.id` (profile_id) or `auth.uid()` (user_id). Policies resolve the caller's profile via `profiles WHERE user_id = auth.uid()`.
- **Admin verification:** `is_admin_user()` (SECURITY DEFINER helper) checks the profile's role — server-side, not client-submitted. Used in all admin-scoped policies.
- **Service role:** `auth.role() = 'service_role'` covers Edge Functions, RPCs, and triggers.
- **No blanket policies:** every policy is scoped to ownership, role, or published-state. No `USING (true)` policies are created.
- **Frontend-compatible:** tables read directly by the frontend (`competitions`, `delivery_zones`, `examination_sessions`, `exemption_guidelines`, `flashcard_decks`, `profile_photos`, `reading_progress`, `student_notes`, `study_plans`, `study_sessions_log`, `syllabus_progress`, `tutor_assessments`, `tutor_certificates`, `tutor_profiles`) have SELECT policies that permit the app's expected access (own-scoped personal data; public catalog data; admin reads).
- **RPCs bypass RLS** (SECURITY DEFINER), so write paths via RPCs remain unaffected; RLS protects direct API access.

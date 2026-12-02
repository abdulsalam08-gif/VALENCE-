# VALENCE — Full Project Audit & Pre-Launch Readiness Report

**Audit date:** 2026-11-18
**Scope:** Full codebase inspection (frontend, backend/DB, Edge Functions, auth, payments, deployment)
**Method:** Read-only inspection. No files modified. Build verified (`npm run build` → exit 0, 6.49s).

> **Headline finding:** The frontend is well-built and the build is green, but the **repository's migration files are materially incomplete** — they do not recreate the database the application expects. **60 of the 136 Supabase RPCs the frontend calls are not defined in any migration**, and **~16 core tables** referenced by the context layer and Edge Functions are **not created by any migration in the repo**. A fresh database built from these migrations will not support the app. Several payment flows also have a critical security weakness (client-callback-only verification when the Paystack secret key is unset). These must be resolved before launch.

---

## A. Project Architecture

**Stack:**
- **Frontend:** Vite 6 + React 18 + React Router 6 (SPA — *not* Next.js). Tailwind CSS 3, lucide-react icons, Supabase JS SDK v2.
- **Backend:** Supabase (Postgres + Auth + Storage + Realtime + Edge Functions). No standalone Node API server.
- **Payments:** Paystack (InlineJS v2 client SDK + server-side verification via Postgres RPCs `net.http_get`/`pg_net` and Vercel Edge Functions).
- **Deploy:** Vercel (framework `vite`, output `dist`, SPA rewrites, security headers).
- **Data layer:** 35 page components, ~30 lib helpers, a 1342-line `PlatformContext` that hydrates public/CMS data from Supabase with local-seed fallback.

**Architecture is sound** — a Supabase-backed SPA with SECURITY DEFINER RPCs for privileged writes and client-only orchestration is a legitimate, secure pattern. The `.env` contains only client-safe `VITE_*` vars (Supabase URL + anon key + Paystack *public* key); `.env.example` correctly documents that service-role/secret keys belong only in Edge Function secrets. No hardcoded secrets found in `src/`.

**Key architectural issue (also the root cause of most bugs below):** the migration files in `migrations/` are **not a complete, reproducible source of truth** for the live schema. `supabase/SCHEMA_OVERVIEW.md` describes a 100-table schema, but the repo migrations create only ~40 tables and ~106 RPCs. The remaining tables/RPCs either exist only in the live Supabase project (applied directly in the dashboard, not committed) or were never built. This breaks reproducibility and is the single highest-priority issue.

---

## B. Frontend Functionality

**Strengths:**
- 35 pages covering the full product surface (programmes, store, competitions, opportunities, community, messaging, portals, admin, tutor, student).
- Clean dark design system (`#0B0E11`/`#11161C` + `#16C784` emerald), consistent components (`v-card`, `v-btn`, `Badge`, `CountdownTimer`, etc.).
- `RequireAuth`/`RequireRole` guards, `ErrorBoundary`, toast system, lazy-loaded routes with skeleton fallback.
- `PlatformContext` gracefully falls back to local static seed data when Supabase is unreachable or tables are empty — so the UI renders in "demo mode" even when the backend is broken (this masks backend issues; see M).

**Issues:**
- **B1 (High) — The app silently degrades to mock data.** Because `refreshPublicData` falls back to local seeds (`PLATFORM_SETTINGS`, `STORE_PRODUCTS`, `EXAMINATION_SESSIONS`, `NIGERIAN_UNIVERSITIES`, etc.) on any error or empty result, the UI looks functional even when the DB is missing data or RPCs fail. This makes broken backend features hard to detect and risks shipping a non-functional backend behind a convincing UI. *Severity: High.* *Files:* `src/context/PlatformContext.jsx` (hydration logic).
- **B2 (Medium) — Missing RPCs cause runtime failures on write actions.** 60 RPCs the frontend calls are not defined in migrations (see M1). Any page that performs a write (create announcement, send message, start competition attempt, tutor application, AI tutor, etc.) will throw at runtime against a fresh DB. *Files:* all `src/lib/*.js` callers; see M1 for the full list.
- **B3 (Low) — Accessibility is thin.** Only 18 files use `aria-*` and 8 use `alt=`. Interactive cards, tabs, and filters lack consistent ARIA labels/roles. *Severity: Low-Medium.* *Files:* across `src/pages` and `src/components`.

---

## C. Backend Functionality

**Backend = Supabase (Postgres RPCs + Edge Functions).**

**Strengths:**
- SECURITY DEFINER RPC pattern for all privileged writes (`manage_*`, `verify_*`, competition/tutor flows). `SET search_path = public` is pinned consistently.
- Anti-escalation trigger `guard_profile_privileged_fields()` blocks non-admins from elevating `account_type`, `is_verified_*`, `is_suspended`.
- `manage-section-admin` Edge Function correctly verifies super-admin JWT server-side, returns generated passwords once, never logs them.
- Store checkout (`functions/store-checkout`) recomputes all prices/discounts server-side with the service role — clients cannot forge totals.

**Issues:**
- **C1 (Critical) — 60 RPCs missing from migrations.** The frontend calls 136 RPCs; only 106 are defined in the repo's migrations. **The 60 missing RPCs** span announcements, messaging, forum, study tools, AI tutor, tutor application/certificates, store orders/payments, tuition unlock, exam/level resolution, advertising public reads, mentorship, events, and admin user/role management. Any of these flows will fail against a database built from the repo migrations. *Severity: Critical.* *Files:* `migrations/` (missing definitions); callers in `src/lib/*.js`.
  - *Most impactful missing RPCs:* `create_store_order`, `verify_store_payment`, `create_level_unlock_payment`, `verify_level_unlock_payment`, `resolve_examination_level`, `enroll_tuition`, `fetch_my_tuition_enrolments`, `fetch_my_payment_receipts`, `chat_ai_tutor`, `create_tutor_application`, `add_tutor_certificate`, `verify_tutor`, `admin_update_user_role`, `fetch_admin_users`, and the entire announcement/messaging/forum write set.
- **C2 (High) — ~16 core tables not created by migrations.** Tables referenced by the context layer and Edge Functions but **not created in any repo migration**: `products`, `product_prices`, `delivery_zones`, `orders`, `order_items`, `payments`, `advertisers`, `advertising_payments`, `advertising_campaigns`, `app_secrets`, `student_fee_unlocks`, `examination_sessions`, `announcement_posts`, `professional_events`, `exemption_guidelines`, `opportunities`. (`receipts` and `institutions` are the only ones that appear.) The Edge Functions and `PlatformContext` will error on every query against a fresh DB. *Severity: High (blocks most features).* *Files:* `migrations/` (missing); `functions/store-checkout/index.ts`, `functions/store-verify-payment/index.ts`, `src/context/PlatformContext.jsx`.
- **C3 (High) — `pg_net` extension never enabled in migrations.** Payment verification RPCs use `net.http_get` / `net._http_response` (phase15 `verify_advertising_payment`), but no migration runs `CREATE EXTENSION pg_net`. If not enabled in the Supabase dashboard, those RPCs will error. *Severity: High.* *Files:* `migrations/phase15_advertise_directory.sql` (uses it), `migrations/` (no extension enable).

---

## D. Database and Persistence

**Strengths:**
- Per `SCHEMA_OVERVIEW.md`: 100 public tables, all with RLS enabled; 233 active RLS policies; 6 storage buckets (3 public, 3 private with RLS folder isolation); Realtime publications configured.
- Sensible enums, FK constraints, `ON DELETE CASCADE`, audit logging, and triggers (`on_auth_user_created`, `fn_sync_school_top_valence_students`, `fn_enforce_max_competitors_per_school`, `trg_set_updated_at`).

**Issues:**
- **D1 (Critical) — Migrations are not reproducible.** See C1/C2. The repo cannot rebuild the live database. This is a deployment-readiness blocker: a new environment, a fresh Supabase project, or a CI rebuild cannot be seeded from the committed SQL.
- **D2 (Medium) — Tutor class sessions use `localStorage`, not the DB.** The Tutor Portal (`TutorWorkspacePage.jsx`) persists classes to `localStorage['valence_tutor_sessions_v1']` with 3 demo sessions seeded. This is **simulated, not genuinely functional** — data is per-browser, not shared, not backed up, and not accessible to tutors/admins elsewhere. *Severity: Medium.* *Files:* `src/pages/TutorWorkspacePage.jsx`.
- **D3 (Medium) — ATSWA document/guidance features store docs in `profile_photos`.** `uploadAtswaDocument`/`fetchAtswaDocuments` reuse the `profile_photos` table with a `caption` prefix as a document record (the code comments acknowledge this is a temporary hack "Phase 4 will use a dedicated table"). `atswa_guidance_requests` is stored as a notification. These are **simulated/mis-modeled**, not properly persisted. *Severity: Medium.* *Files:* `src/lib/auth.js`.

---

## E. Authentication and Authorization

**Strengths:**
- Supabase Auth with email/password, auto-confirmed signup, `signInWithPassword`, friendly error mapping.
- Signup trigger auto-provisions `profiles` + `user_privacy_settings`; `signUp` patches the profile row (with insert fallback).
- `portalPathForAccountType` routes each account type to its portal; post-sign-in redirect uses the selected/resolved account type.
- `RequireAuth`/`RequireRole` guards; `admin_roles` from `admin_role_assignments`.
- Anti-escalation trigger prevents privilege self-elevation on `profiles`.

**Issues:**
- **E1 (Medium) — `signUp` relies on a 400ms sleep for the profile trigger.** The code waits `setTimeout(r, 400)` then updates `profiles`, falling back to insert. This is a race — the auth trigger may not have committed, causing a failed update + insert that can create a duplicate profile or surface errors. Should use the `on_auth_user_created` trigger + a retry/upsert instead. *Severity: Medium.* *Files:* `src/lib/auth.js`.
- **E2 (Medium) — `account_type` from auth metadata vs `profiles.account_type` can drift.** `RequireRole` checks both `adminRoles` and `user.user_metadata?.account_type`. If the trigger/patch path fails (E1), the authoritative `profiles.account_type` may not match the metadata, causing mis-routing. *Severity: Medium.* *Files:* `src/lib/auth.js`, `src/components/guards/RequireAuth.jsx`.
- **E3 (Low) — No MFA / password-strength enforcement.** No 2FA option; password rules are left to the browser/Supabase defaults. Acceptable for v1 but worth noting. *Severity: Low.*

---

## F. Payment Integration and Verification

**This is the highest-risk area.**

**Strengths:**
- Paystack public key only in client `.env`; secret key only read in Edge Functions via `Deno.env.get('PAYSTACK_SECRET_KEY')`. Correct separation.
- `store-checkout` Edge Function recomputes all pricing/discounts server-side; rejects unavailable products; validates quantities.
- `store-verify-payment` checks order ownership, amount match, and (when configured) verifies against Paystack API.
- `paystack.js` uses the correct InlineJS v2 API (`new PaystackPop().newTransaction`).

**Issues:**
- **F1 (Critical) — Payment verification falls back to trusting the client callback when the secret key is unset.** In `store-verify-payment`: if `PAYSTACK_SECRET_KEY` is not configured, the function sets `serverVerified = false` and **still marks the order `paid`, records the payment, and generates a receipt** based solely on the client success callback. In `verify_advertising_payment` (phase15) the same flaw: if `app_secrets.paystack_secret_key` is missing/short, it marks the payment `succeeded` on client callback only (`server_verified: false`). **In production without the secret key configured, a user can forge the success callback and obtain paid content for free.** *Severity: Critical.* *Files:* `functions/store-verify-payment/index.ts`, `migrations/phase15_advertise_directory.sql`.
  - *Recommended fix:* Make server-side Paystack verification **mandatory** in production — refuse to mark any payment `succeeded` unless `serverVerified === true` (or implement a signed webhook as the sole acceptance path). At minimum, gate the client-callback fallback behind an explicit, non-production-only flag.
- **F2 (High) — No Paystack webhook receiver.** There is **no `/api/paystack-webhook` (or Supabase Edge Function) endpoint** configured to receive Paystack's server-to-server payment notifications. Verification relies entirely on client-initiated polling after the success callback. Webhooks are the authoritative confirmation; without them, refunds, failed-but-callbacked transactions, and late confirmations are not handled. *Severity: High.* *Files:* none present (missing); `vercel.json` has no webhook route.
- **F3 (High) — Tuition/level-unlock payment RPCs are entirely missing.** `phase8_paystack_engine.sql` creates the `payment_transactions`, `paystack_webhook_events`, `payment_receipts`, `tuition_enrolments`, `live_class_sessions`, `live_class_attendance` tables but defines **zero** functions. The 6 RPCs `payments.js` depends on (`resolve_examination_level`, `create_level_unlock_payment`, `verify_level_unlock_payment`, `enroll_tuition`, `fetch_my_tuition_enrolments`, `fetch_my_payment_receipts`) do not exist in any migration. **The ₦3,000 tuition unlock, tuition enrolment, and live-class access are non-functional** against a fresh DB. *Severity: Critical.* *Files:* `migrations/phase8_paystack_engine.sql` (missing RPCs); `src/lib/payments.js` (callers).
- **F4 (Medium) — `app_secrets` table referenced but never created.** `verify_advertising_payment` queries `public.app_secrets` for `paystack_secret_key`, but no migration creates `app_secrets`. Advertising payments will always hit the "secret missing → client-callback" fallback (F1). *Severity: High (compounds F1).* *Files:* `migrations/phase15_advertise_directory.sql` (uses), `migrations/` (table missing).
- **F5 (Medium) — Amount is in NGN in the DB but kobo in Paystack.** The advertising RPC correctly compares `amount_ngn * 100` against Paystack's kobo amount; the store Edge Function compares `amount_ngn` directly. The inconsistency is correct per-API but must be preserved — easy to introduce a 100× bug if refactored carelessly. *Severity: Low-Medium (watch item).*

---

## G. Admin Functionality

**Strengths:**
- Comprehensive Admin Portal with per-section RBAC (10 sections), `adminRbac.js` helper wrapping all RPCs, section-admin Edge Function (super-admin verified, passwords returned once).
- Audit logging on admin actions (`log_audit_action`, `fetch_admin_audit_logs`, Edge Function audit inserts).
- `is_store_admin()` broadened to any admin role; `manage_product_availability` RPC bypasses the PostgREST cached-plan RLS problem.

**Issues:**
- **G1 (High) — `admin_update_user_role` and `fetch_admin_users` RPCs are missing from migrations.** The Users & Roles admin section cannot list users or assign roles against a fresh DB. *Severity: High.* *Files:* `migrations/` (missing); `src/lib/adminRbac.js` / admin components (callers).
- **G2 (Medium) — Section-admin Edge Function returns a generated password in the response.** This is necessary for one-time display, but the response must never be logged/cached; verify Vercel logs are redacted and the password is shown only once in the UI. *Severity: Medium (verification needed).* *Files:* `supabase/functions/manage-section-admin/index.ts`.

---

## H. Tutor Functionality

**Strengths:**
- Full tutor application, certificate upload (private storage), 20-question/45-min assessment, admin verification flow. `tutor.js` helpers are well-structured and ownership/requirement-enforced via RPCs.

**Issues:**
- **H1 (High) — `create_tutor_application`, `add_tutor_certificate`, `verify_tutor`, `start_tutor_assessment`, `submit_tutor_assessment` RPCs are missing from migrations** (only defined in live DB, not in repo). Tutor application/assessment will fail on a fresh DB. *Severity: High.* *Files:* `migrations/` (missing); `src/lib/tutor.js`.
- **H2 (Medium) — `tutor_certificates` table and `tutor-certificates` storage bucket not in migrations/schema.** `tutor.js` reads `tutor_certificates` and uploads to `tutor-certificates` bucket; neither the table nor the bucket is created by migrations. *Severity: Medium.* *Files:* `src/lib/tutor.js`; `migrations/` (missing).
- **H3 (Medium) — Tutor Portal classes are localStorage-only (simulated).** See D2. Not shared/persistent across devices or visible to admins. *Severity: Medium.* *Files:* `src/pages/TutorWorkspacePage.jsx`.

---

## I. Student Functionality

**Strengths:**
- Student portal, study tools (15 tools), community, messaging, announcements, competitions, opportunities, store checkout.

**Issues:**
- **I1 (High) — AI Accounting Tutor is non-functional.** `chat_ai_tutor` and `list_ai_tutor_conversations` RPCs are missing from migrations; the AI tutor also depends on an OpenAI API key configured only server-side. The "AI tutor" feature is **simulated/non-functional** against a fresh DB. *Severity: High.* *Files:* `migrations/` (missing); `src/lib/studyTools.js`.
- **I2 (High) — Announcement, messaging, and forum write RPCs are missing** (`create_announcement`, `create_forum_thread`, `create_forum_reply`, `send_message`, `create_direct_conversation`, `create_group_conversation`, `mark_conversation_read`, toggles, reports, etc.). Core student interaction features will fail on a fresh DB. *Severity: High.* *Files:* `migrations/` (missing); `src/lib/announcements.js`, `src/lib/messaging.js`, `src/lib/community.js`.
- **I3 (Medium) — Tuition enrolment / level unlock gated features non-functional.** See F3. *Severity: High (see F3).*

---

## J. Responsive Design and Accessibility

**Strengths:**
- Responsive layout throughout (Tailwind breakpoints, `v-container`, grid cols that collapse). `MobileBottomNav` for mobile, hamburger drawer (`xl:hidden`) on the Navbar, primary nav on `xl+`.
- `viewport-fit=cover`, theme-color, PWA manifest, apple-touch-icon configured.

**Issues:**
- **J1 (Medium) — Accessibility coverage is inconsistent.** Only 18 files use ARIA attributes and 8 use `alt` text. Many interactive cards/buttons/tabs lack `aria-label`, `role`, or keyboard-focus indicators. Form inputs mostly lack `aria-label`/associated labels. *Severity: Medium.* *Files:* across pages/components.
- **J2 (Low) — No focus-visible styling audit.** Tailwind default focus rings are used inconsistently; verify `focus-visible` rings on all interactive elements. *Severity: Low.*

---

## K. Security and Privacy

**Strengths:**
- No hardcoded secrets in frontend; client `.env` only has public keys.
- Service-role key used only in Edge Functions (`Deno.env`), never exposed.
- RLS on all tables; SECURITY DEFINER RPCs pinned to `public` schema; anti-escalation trigger.
- Security headers in `vercel.json`: `X-Content-Type-Options`, `X-Frame-Options`, `Referrer-Policy`.
- Private storage buckets with RLS folder isolation for verification docs, learning vault, message attachments.
- Answer keys (tutor exam, competition questions) restricted to admin/server via RPC/column policy.

**Issues:**
- **K1 (Critical) — Payment verification can be bypassed via client callback.** See F1. This is the most serious security vulnerability: free access to paid content by forging the success callback when the secret key is unset.
- **K2 (High) — No webhook signature verification anywhere.** There is no webhook receiver, so no signature check exists. When one is added, it must verify the Paystack HMAC signature before trusting any payload. *Severity: High.* *Files:* none (missing).
- **K3 (Medium) — Supabase anon key is a public client key.** This is correct usage, but the anon key grants all RLS-permitted access. Ensure RLS policies are genuinely restrictive on sensitive tables (e.g., `profiles`, `notifications`, private messages) — they appear to be, but should be re-verified against the live DB since the repo migrations are incomplete. *Severity: Medium (verify).*
- **K4 (Medium) — CORS is broadly enabled in `vite.config.js`** (`cors: true`, `allowedHosts: true`). Fine for dev, but in production the Vercel deploy serves static assets; the Supabase API enforces its own origins. Verify Supabase Auth/API allowlists are locked to the production domain. *Severity: Medium.* *Files:* `vite.config.js`, Supabase dashboard config.
- **K5 (Low) — `index.html` global error handler logs but doesn't redact.** Error messages/stacks go to `console.error` only (client-side); no sensitive data risk, but avoid logging tokens/PII in future. *Severity: Low.*

---

## L. Deployment Readiness

**Strengths:**
- `vercel.json` correctly configures Vite framework, `dist` output, SPA rewrites, and security headers.
- Build passes (`npm run build` → exit 0).
- Edge Functions use `Deno.env` for secrets (correct for Vercel/Supabase).

**Issues:**
- **L1 (Critical) — The repo cannot reproduce the database.** Migrations are incomplete (C1/C2/C3). Deploying the app to a new Supabase project will produce a broken backend. *Severity: Critical.*
- **L2 (High) — No deployment/env checklist.** The following must be configured in the target environment before launch:
  - `SUPABASE_URL`, `SUPABASE_SERVICE_ROLE_KEY` in Edge Function secrets.
  - `PAYSTACK_SECRET_KEY` in Edge Function secrets (and make verification mandatory — F1).
  - `pg_net` extension enabled in Supabase SQL editor.
  - `app_secrets` table + `paystack_secret_key` row seeded (F4).
  - Storage buckets created (`avatars`, `community-media`, `certificates-public`, `verification-docs`, `learning-vault`, `message-attachments`, `tutor-certificates`, `atswa-documents`).
  - Realtime publication config; Auth/API origin allowlists locked to the production domain (K4).
  - Paystack webhook URL configured to a webhook receiver (F2 — none exists yet).
  *Severity: High.*
- **L3 (Medium) — No CI/CD or migration runner.** Migrations are raw `.sql` files applied manually (dashboard or `psql`). No `supabase db push`/migration CLI config, no CI step to verify migrations apply cleanly. *Severity: Medium.*
- **L4 (Medium) — No automated tests.** No test framework is configured (`package.json` has no `test` script). The build verifies compilation only, not behavior. *Severity: Medium.*

---

## M. Bugs and Missing Features

**M1 (Critical) — 60 missing RPCs.** Full list (called by frontend, not defined in any repo migration):
`add_announcement_comment`, `add_tutor_certificate`, `admin_update_user_role`, `chat_ai_tutor`, `create_announcement`, `create_direct_conversation`, `create_forum_reply`, `create_forum_thread`, `create_group_conversation`, `create_level_unlock_payment`, `create_store_order`, `create_tutor_application`, `delete_announcement`, `delete_announcement_comment`, `enroll_tuition`, `fetch_active_ad_campaigns_public`, `fetch_admin_users`, `fetch_all_opportunities`, `fetch_announcement_comments`, `fetch_announcement_detail`, `fetch_announcements`, `fetch_conversation_members`, `fetch_conversation_messages`, `fetch_conversations`, `fetch_discovery_profiles`, `fetch_forum_categories`, `fetch_forum_threads`, `fetch_mentorship_profiles`, `fetch_my_payment_receipts`, `fetch_my_tuition_enrolments`, `fetch_platform_events`, `fetch_study_groups`, `fetch_thread_replies`, `fetch_verified_tutors`, `join_study_group`, `leave_conversation`, `leave_study_group`, `list_ai_tutor_conversations`, `log_admin_audit`, `manage-section-admin` (Edge Function — *exists* in `supabase/functions/`, not a migration), `mark_conversation_read`, `moderate_announcement`, `register_for_event`, `report_announcement`, `report_content`, `report_message`, `request_mentorship`, `resolve_examination_level`, `review_announcement_report`, `send_message`, `share_announcement`, `start_tutor_assessment`, `submit_tutor_assessment`, `toggle_announcement_bookmark`, `toggle_announcement_like`, `toggle_block`, `toggle_conversation_mute`, `toggle_follow`, `update_announcement`, `verify_level_unlock_payment`, `verify_store_payment`, `verify_tutor`.
*Severity: Critical.* *Files:* `migrations/` (missing definitions).

**M2 (High) — ~16 missing tables** (see C2): `products`, `product_prices`, `delivery_zones`, `orders`, `order_items`, `payments`, `advertisers`, `advertising_payments`, `advertising_campaigns`, `app_secrets`, `student_fee_unlocks`, `examination_sessions`, `announcement_posts`, `professional_events`, `exemption_guidelines`, `opportunities`.

**M3 (Medium) — `phase8_paystack_engine.sql` defines tables but no functions.** The tuition/payment RPC set (F3) is entirely absent.

**M4 (Medium) — Simulated features (not genuinely functional):**
- AI Accounting Tutor (`chat_ai_tutor` RPC + OpenAI key missing) — non-functional.
- Tutor Portal class scheduling (localStorage) — not shared/persistent.
- ATSWA document/guidance requests (stored as notifications/`profile_photos`) — mis-modeled.

**M5 (Low) — `signUp` 400ms race** (E1).

---

## Prioritized Implementation Plan

### Critical issues (block launch — fix first)
1. **Restore/re-commit the complete database schema.** Reconcile the repo migrations against the live Supabase schema: add all missing table definitions (M2) and all 60 missing RPC function definitions (M1). The single most efficient path is to export the live schema (`supabase db pull` or `\d+` dumps) and commit a complete, ordered, reproducible migration set. Without this, no fresh environment will work.
2. **Make payment verification mandatory server-side.** Remove the client-callback-only fallback in `store-verify-payment` and `verify_advertising_payment` (F1). Require `PAYSTACK_SECRET_KEY` and a successful Paystack API verification (or a verified webhook) before marking any payment `succeeded`. Gate any dev/demo fallback behind an explicit non-production flag.
3. **Implement a Paystack webhook receiver** (F2): a Supabase Edge Function at `/functions/paystack-webhook` (or Vercel `/api/webhooks/paystack`) that verifies the HMAC signature, dedupes via `paystack_webhook_events`, and marks transactions/orders/campaigns `succeeded` server-side. This becomes the authoritative confirmation path.

### High-priority issues
4. **Add the missing tuition/payment RPCs** (F3/M3): `resolve_examination_level`, `create_level_unlock_payment`, `verify_level_unlock_payment`, `enroll_tuition`, `fetch_my_tuition_enrolments`, `fetch_my_payment_receipts` in `phase8_paystack_engine.sql` (or a new migration), mirroring the advertising-payment verification pattern.
5. **Create `app_secrets` table + seed `paystack_secret_key`** (F4), and **enable `pg_net`** (C3) explicitly in a migration.
6. **Add missing admin RPCs** (G1): `admin_update_user_role`, `fetch_admin_users`, `log_admin_audit`.
7. **Add missing tutor RPCs + `tutor_certificates` table/bucket** (H1/H2): `create_tutor_application`, `add_tutor_certificate`, `verify_tutor`, `start_tutor_assessment`, `submit_tutor_assessment`.
8. **Add missing student interaction RPCs** (I2): announcements, messaging, forum write/toggle/report set.
9. **Reproduce missing tables for store/advertising** (M2): `products`, `product_prices`, `delivery_zones`, `orders`, `order_items`, `payments`, `advertisers`, `advertising_payments`, `advertising_campaigns`, `opportunities`, `examination_sessions`, `announcement_posts`, `professional_events`, `exemption_guidelines`.
10. **Deployment environment checklist** (L2): document and execute all secret/extension/bucket/webhook/origin configuration before launch.

### Medium-priority issues
11. **Fix the `signUp` profile-provisioning race** (E1) — use upsert + trigger-driven provisioning instead of the 400ms sleep.
12. **Make the local-seed fallback explicit and observable** (B1) — when the DB is unreachable or empty, surface a clear "offline/demo mode" indicator rather than silently showing mock data, to avoid shipping a broken backend behind a working UI.
13. **Back the Tutor Portal classes with a real table** (D2/H3) — create `tutor_classes` (or `live_class_sessions` reuse) and persist via RPC; keep localStorage only as an offline cache.
14. **Properly model ATSWA documents/guidance** (D3) — dedicated tables instead of `profile_photos`/notifications.
15. **Improve accessibility** (J1) — consistent `aria-label`/`role` on interactive cards, tabs, and form fields; ensure all images have `alt`.
16. **Add CI/CD + migration automation** (L3) — `supabase db push` or a migration runner in CI; verify migrations apply cleanly on every PR.

### Low-priority issues
17. **Add a test suite** (L4) — at minimum, payment-verification and RBAC tests; configure a `test` script.
18. **Consider MFA / password-strength policy** (E3).
19. **Focus-visible ring consistency** (J2).
20. **Lock Supabase Auth/API origin allowlists** to the production domain (K4); verify RLS on sensitive tables against the live DB (K3).

---

**Bottom line:** The frontend and architecture are in good shape and the build is green, but **the backend cannot be reproduced from the committed migrations, payment verification has a critical bypass path, and there is no webhook receiver.** Items 1–3 in the Critical list are launch blockers. I recommend starting with the schema reconciliation (item 1) since it resolves the majority of the missing-RPC and missing-table findings at once.

**No files have been modified during this audit.** Per your instructions, I am awaiting your approval before making any changes.

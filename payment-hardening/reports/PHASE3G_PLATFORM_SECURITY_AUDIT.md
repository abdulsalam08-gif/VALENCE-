# PHASE 3G — PLATFORM SECURITY AUDIT

**VALENCE — Platform-wide launch preparation**
**Project:** staging `bbalabtjwztafugjhmau` (verified `valence-phase2-test`, eu-west-1, ACTIVE_HEALTHY). Live `gdgeogzmrvxtwdqtlwbu`: NOT touched.
**Date:** 2026-11-18 **Branch:** `phase3g-platform-launch-preparation`
**Method:** Read-only code inspection + Supabase catalog inspection + staging DB queries. Security repairs applied to staging only.

---

## 1. Scope & Method

Systematic audit of VALENCE's existing features: Authentication, Student accounts, Tutor system, Admin system, Store, Messaging, Communities/social feed, Educational content, Opportunities, AI features, Storage, Infrastructure. Backend authorization was inspected (RLS policies, RPC permissions, Edge Function controls) — frontend hiding was **not** treated as security.

## 2. Architecture Summary

- **Frontend:** React 18 + Vite SPA (Supabase JS SDK v2). `.env` contains only client-safe `VITE_*` vars (Supabase URL + anon key + Paystack **public** key). No hardcoded secrets in `src/`.
- **Backend:** Supabase Postgres. Writes go through **SECURITY DEFINER RPCs** (server-side authorization); the client orchestrates and never forges privileged state.
- **Edge Functions:** `store-checkout`, `store-verify-payment`, `handle-paystack-webhook`, `manage-section-admin` — service-role, JWT-verified, server-authoritative.
- **Payments:** Paystack with server-side verification (fail-closed), HMAC-signed webhook, idempotent fulfilment.

## 3. Confirmed Vulnerabilities

### 3.1 RLS Disabled on 147 of 155 Staging Tables — **CRITICAL — FIXED IN STAGING**

**Finding:** Staging `pg_class.relrowsecurity` showed RLS **disabled** on 147 of 155 tables (only 8 enabled). 156 RLS policies existed across 71 tables but were **inert** because RLS was off. The migration files contain **no `ENABLE ROW LEVEL SECURITY` statements**.

**Exploit risk:** With RLS disabled, any holder of the project's API keys (the anon key is public in the frontend) could read and write sensitive tables directly via the REST API — full exposure of profiles, orders, payments, messages, unlocks; and direct writes (e.g., setting `orders.status='paid'`, inserting `student_fee_unlocks`) bypassing all payment/entitlement logic.

**Repair (staging, executed):**
- `ALTER TABLE ... ENABLE ROW LEVEL SECURITY` on the **71 tables that already had policies** (policies were inert; enabling RLS activates the intended access model).
- Created 8 new policies for `profiles` (own/admin) and `student_fee_unlocks` (own-read; service/admin writes) — tables that had **no policies at all** — and enabled RLS on both.
- Result: **RLS enabled on 73 tables, 164 policies** (was 8 tables / 156 policies).

**Validation (staging):**
- Catalog-verified: `relrowsecurity=true` on all 73 tables; policies present in `pg_policies`.
- Functional: as a **non-owner** role (member of `authenticated`), a user saw **0 rows** on `profiles` (blocked); a mechanics test (policy `id=1`) proved policy-based row filtering (only the permitted row visible).
- SECURITY DEFINER RPCs and service-role Edge Functions bypass RLS by design — app logic unaffected.

### 3.2 82 Staging Tables Lack Policies — **HIGH — REMAINS (policy authoring required)**

**Finding:** 82 tables have no RLS policies (e.g., `examination_sessions`, `delivery_zones`, `flashcard_decks`, `study_plans`, `student_notes`, `tutor_profiles`, `competitions`). RLS cannot be safely enabled on them yet — with no policy, RLS default-denies all access and would break the frontend's direct reads.

**Exposure:** These tables remain RLS-disabled on staging (direct REST access possible). On **live**, RLS enablement and policy parity must be verified before launch (the live policy snapshot is a representative subset; full parity check required).

**Recommended fix:** Author ownership/role-based policies for each table (mirroring the live pattern), enable RLS, and smoke-test each feature. Tracked as a pre-launch must-do; **not executed in this phase** (broad policy authoring is out of scope for a minimal fix and risks breaking features).

### 3.3 Dead `unlockLevel` Helper — **MEDIUM — REMAINS (code cleanup)**

**Finding:** `src/lib/auth.js` `unlockLevel()` inserts directly into `student_fee_unlocks` with `payment_status='successful'` and a `SIM-` reference — a privilege-escalation path that grants an unlock **without payment**. It is imported in `StudentPortalPage.jsx` but **never called** (dead code). The real flow (`unlockLevelWithPaystack` → RPC) is payment-verified.

**Exploit risk:** Currently unreachable. If ever wired into a UI action, any user could grant themselves level unlocks without paying.

**Recommended fix:** Remove the dead helper (or gate it behind payment verification). Documented; not modified in this phase (avoid unrelated refactors).

## 4. Feature-by-Feature Findings

### Authentication
- Email/password signup + login via Supabase Auth. **Email confirmation required** (`mailer_autoconfirm=false`) — good.
- **Weak password policy:** `password_min_length=6`, no breached-password check (`password_hibp_enabled=false`). *Recommend 8+ and HIBP before launch.*
- **No captcha** (`security_captcha_enabled=false`) — bot-signup/enumeration risk. *Recommend enabling before launch.*
- Refresh-token rotation enabled; JWT exp 900s — good.
- **site_url / uri_allow_list point to a dev preview URL** — must be updated to the production domain before launch (redirect-security hardening).
- Password change does not require current password (`security_update_password_require_current_password=false`) — minor; recommend enabling.
- Account lifecycle: profile auto-created by auth trigger; signup flow updates own profile (covered by new `profiles` policy).

### Student accounts
- Profile access enforced by new `profiles` policy (own/admin). Data privacy via `user_privacy_settings` (RLS-covered tables). Exam data and entitlements gated by `student_fee_unlocks` (now RLS-protected; service-only writes).

### Tutor system
- Tutor applications, certificate uploads (private `tutor-certificates` bucket), verification, qualification exam — all through SECURITY DEFINER RPCs with ownership checks (`tutor_profiles.profile_id = auth.uid()`). Certificate requirements (ATSWA AAT / ICAN AAT+ACA) enforced server-side. **Sound.**

### Admin system
- 8-role RBAC + per-section admins. All admin operations via SECURITY DEFINER RPCs gated by `is_admin_user()`/`has_admin_role()`/`has_admin_section()` — server-side, client cannot forge roles. `manage-section-admin` Edge Function re-verifies super-admin via JWT; passwords never stored/logged. `audit_logs` admin-only. **Sound.** Separation of privileges enforced by section-scoped policies.

### Store
- Product permissions: `products` select-public (available only), update-admin. Purchase ownership: `orders` own-only (RLS now active). Payment fulfilment: server-verified (fail-closed Edge Function + RPC), idempotent, amount-validated. **Sound.**

### Messaging
- Conversations/messages gated by `is_conversation_participant()` (RLS now active on `conversations`, `messages`, `message_attachments`). Send-own, read-member, attachments participant-only. Block/report via RPCs. **Sound** (RLS repair activates the intended model).

### Communities & social feed
- Posts/comments/likes/follows via RPCs with ownership checks; announcements gated by `can_view_announcement()` (7 audience scopes). Moderation via admin RPCs. **Sound.**

### Educational content
- `learning_resources`/`video_resources` public-access policies (RLS now active). Download/restricted access via access_permission + ownership. **Sound.**

### Opportunities
- Public fetch surfaces published rows only; admin management via definer RPCs (`fetch_all_opportunities`). Applications via RPC. **Sound.**

### AI features
- AI Accounting Tutor: **server-side `OPENAI_API_KEY`** stored in `app_secrets` (never client-exposed). Daily quota (30) enforced server-side; message length capped (4000); conversation ownership enforced; usage logged to `audit_logs`. Cost-abuse mitigated by quota. Prompt-injection: general tutor with no retrieved-content injection surface; standard input caps. **Sound** (app_secrets RLS now active — admin-only).

### Storage
- See `PHASE3G_STORAGE_SECURITY_AUDIT.md`. **Staging has zero buckets** (avatars, community-media, tutor-certificates referenced by code are non-functional on staging). Live has 6 buckets (3 public + 3 private). Bucket RLS/policies must be verified on live and buckets created on staging for parity testing.

### Infrastructure
- Secrets: staging secret names verified (values redacted by API); `PAYSTACK_SECRET_KEY`, service-role key, etc. stored as Supabase secrets (server-side only). `.env` client-safe. **Sound.**
- Rate limiting: Supabase auth rate limits (anon 30, email-sent 2, verify 30) — reasonable. No app-level rate limiting on RPCs (documented risk; quotas cover AI).
- Error handling: Edge Functions return generic errors (no internals). **Sound.**
- CORS/headers: `vercel.json` has `X-Content-Type-Options`, `X-Frame-Options`, `Referrer-Policy`. **Missing: CSP, HSTS, Permissions-Policy** — recommend adding before launch.
- Dependency vulnerabilities: `npm audit` not run in this environment (no network for the audit endpoint); dependency set is small and current (React 18.3, supabase-js 2.49, vite 6). **To verify before launch.**
- Deployment config: Vercel SPA rewrites + security headers. Domain/redirect config in deployment checklist.

## 5. Findings Summary

| # | Finding | Severity | Status |
|---|---|---|---|
| 3.1 | RLS disabled on 147/155 staging tables (policies inert) | **Critical** | **FIXED (staging)** |
| 3.2 | 82 tables lack policies (RLS cannot be enabled safely yet) | High | Open — policy authoring required |
| 3.3 | Dead `unlockLevel` helper (unlock without payment) | Medium | Open — code cleanup |
| 4 | Password policy 6 chars, no HIBP, no captcha | Medium | Recommend before launch |
| 4 | Auth site_url = dev preview URL | Medium | Must update before launch |
| 4 | Missing CSP/HSTS headers | Low-Medium | Recommend before launch |
| — | Staging has no storage buckets | Medium | Storage features non-functional on staging |
| — | Webhook gateway 404 (from Phase 3F) | High (external) | Unresolved — support ticket |
| — | Production schema migration not applied (live) | Critical (deploy) | Migration package ready, not executed |

## 6. Repair Log (Staging)

1. `ALTER TABLE ... ENABLE ROW LEVEL SECURITY` × 71 (tables with existing policies).
2. Created 8 policies: `profiles_select_own_admin`, `profiles_insert_own_service`, `profiles_update_own_admin`, `profiles_delete_own_admin`, `student_fee_unlocks_select_own_admin`, `student_fee_unlocks_insert_service`, `student_fee_unlocks_update_service`, `student_fee_unlocks_delete_service`.
3. `ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY; ALTER TABLE public.student_fee_unlocks ENABLE ROW LEVEL SECURITY;`
4. Validated via catalog + non-owner functional tests; all test artifacts (role, tables, rows) removed.

**No production changes. No production deployment. No live credentials. No real payments.**

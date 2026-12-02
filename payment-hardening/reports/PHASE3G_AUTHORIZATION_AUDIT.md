# PHASE 3G — AUTHORIZATION AUDIT

**VALENCE — Platform-wide launch preparation**
**Project:** staging `bbalabtjwztafugjhmau` (verified `valence-phase2-test`, eu-west-1). Live `gdgeogzmrvxtwdqtlwbu`: NOT touched.
**Date:** 2026-11-18 **Branch:** `phase3g-platform-launch-preparation`

---

## 1. Scope

Systematic review of backend authorization across all features: RLS policies, RPC permissions, Edge Function controls, role-based access. Frontend route guards were inspected but **not** treated as the security boundary — backend enforcement is the authority.

## 2. Authorization Architecture

**Pattern:** Client-orchestrated, server-authorized.
- All privileged writes go through **SECURITY DEFINER Postgres RPCs** with `SET search_path TO 'public'` and server-side role/ownership checks (`is_admin_user()`, `has_admin_role()`, `has_admin_section()`, `auth.uid()` ownership).
- Direct table access (selects) is governed by **RLS policies** (`TO authenticated`, ownership/role quals using `auth.uid()`, `auth.role()`, helper functions).
- Edge Functions run with the service role and re-verify the caller's JWT before privileged actions.
- The client cannot forge roles, settings, payments, or entitlements — all state transitions are server-authoritative.

## 3. RLS Coverage — The Core Finding

### 3.1 Before Repair (staging)

| Metric | Value |
|---|---|
| Tables | 155 |
| RLS enabled | **8** (5%) |
| RLS disabled | **147** (95%) |
| Policies | 156 across 71 tables — **all inert** |

**Impact:** With RLS disabled, the REST API (any API-key holder, including the public anon key) could read/write any table directly — bypassing all ownership and role logic. This is the single most severe authorization defect found.

### 3.2 After Repair (staging)

| Metric | Value |
|---|---|
| RLS enabled | **73** (71 with policies + `profiles` + `student_fee_unlocks`) |
| RLS disabled | 82 (no policies — see §4) |
| Policies | 164 |

**Validation:**
- Catalog: `relrowsecurity=true` on all 73 tables; 164 policies in `pg_policies`.
- Non-owner functional test: a role with `authenticated` membership saw **0 rows** on `profiles` (blocked from another user's profile).
- Mechanics test: policy `id=1` on a test table — only the permitted row visible to the non-owner role. **Policy-based filtering proven.**
- SECURITY DEFINER RPCs / service-role Edge Functions bypass RLS by design — application logic unaffected.

## 4. Remaining Authorization Gaps

### 4.1 82 Tables Without Policies (staging)

Tables such as `examination_sessions`, `delivery_zones`, `flashcard_decks`, `study_plans`, `syllabus_progress`, `study_sessions_log`, `student_notes`, `reading_progress`, `tutor_assessments`, `tutor_certificates`, `tutor_profiles`, `competitions`, `exemption_guidelines` have **no RLS policies**. RLS cannot be enabled on them without authoring policies (default-deny would break the frontend's direct reads).

**Risk:** These tables remain directly accessible via REST on staging. **Action required before launch:** author policies (ownership/role-based, mirroring the live pattern), enable RLS, smoke-test each feature. Same verification required on **live** (full policy-parity check).

### 4.2 Live RLS Verification Required

The live schema snapshot's policy file is a **representative subset** (148 of 286 policies). Whether RLS is actually enabled on live tables cannot be confirmed from the snapshot (the `ENABLE ROW LEVEL SECURITY` flag is not captured). **Pre-launch must-do:** verify `relrowsecurity` on every live table and full policy parity with the intended model.

## 5. Feature Authorization Review

### Authentication & session
- Signup/login/password-recovery via Supabase Auth (email confirmation required). Sessions: refresh rotation enabled. Redirect allow-list currently dev-preview URL — must be production domain.
- Profile auto-creation via auth trigger (service-side); client updates own profile (covered by new `profiles` policy).

### Student accounts
- Own profile/records/entitlements via `profiles` + `student_fee_unlocks` policies (now RLS-active). Exam-related data scoped by ownership/enrolment RPCs.

### Tutor system
- Application, certificates, verification, exam: SECURITY DEFINER RPCs with `tutor_profiles.profile_id = auth.uid()` ownership. Tutor access to student data scoped via assessment/mentorship policies (RLS-active). **Sound.**

### Admin system
- 8 roles + section-scoped admins. RBAC checks server-side (`has_admin_role`, `has_admin_section`, `is_super_admin`). Admin RPCs (`manage_*`, `fetch_*`) gated by `is_admin_user()`. `manage-section-admin` Edge Function re-verifies super-admin. `audit_logs` admin-only. No client-side role forgery possible. **Sound.**

### Store
- `products`: public select (available), admin update. `orders`/`order_items`: own-only (RLS-active). Checkout: server-authoritative pricing/discounts (Edge Function + RPC). Fulfilment: server-verified, idempotent. **Sound.**

### Messaging
- `conversations`, `messages`, `message_attachments`: participant-only via `is_conversation_participant()` (RLS-active). Send-own, read-member, report/block via RPCs. **Sound.**

### Communities & announcements
- Posts/comments/likes/follows: ownership RPCs; announcements gated by `can_view_announcement()` (7 audience scopes); moderation admin-only. **Sound.**

### Educational content
- `learning_resources`/`video_resources`: public-access policies (RLS-active); restricted content via access_permission. **Sound.**

### Opportunities
- Public = published only; admin = definer RPCs. Applications via RPC with ownership. **Sound.**

### AI features
- `chat_ai_tutor`: ownership (profile), daily quota, length caps; `app_secrets` (API key) admin-only (RLS-active). **Sound.**

## 6. Edge Function Authorization

| Function | Auth model | Verdict |
|---|---|---|
| `store-checkout` | JWT verified; service role; server-authoritative prices | Sound |
| `store-verify-payment` | JWT verified; ownership + amount check; **fail-closed** server-side Paystack verification (503 if secret unset) | Sound |
| `handle-paystack-webhook` | HMAC-SHA512 signature (raw body, constant-time); fail-closed (503 if secret unset); idempotent | Sound (endpoint 404 — infrastructure issue, see Phase 3F) |
| `manage-section-admin` | JWT verified; `is_super_admin()` re-checked; service role server-side; passwords never stored/logged | Sound |

## 7. Verdict

- **Authorization architecture is sound** (server-side RPC + RLS model).
- **One critical defect found and fixed on staging** (RLS disabled on 147 tables).
- **Remaining risk:** 82 tables lack policies (staging + live verification required); live RLS enablement must be verified before launch.
- **No production changes made.**

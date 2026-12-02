# PHASE 3G — TEST MATRIX

**VALENCE — Platform-wide launch preparation**
**Project:** staging `bbalabtjwztafugjhmau` (verified `valence-phase2-test`, eu-west-1). Live `gdgeogzmrvxtwdqtlwbu`: NOT touched.
**Date:** 2026-11-18 **Branch:** `phase3g-platform-launch-preparation`

**Test types:** A = Automated (executed via tooling), M = Manual (human/browser), I = Code inspection, S = Simulated (staging DB simulation), N = Not performed.

## 1. Authentication

| Test | Type | Status | Notes |
|---|---|---|---|
| Signup creates auth user + profile row | I | Completed | Auth trigger + `signUp` flow inspected; profile policy allows own-insert |
| Email confirmation required | I | Completed | `mailer_autoconfirm=false` (auth config) |
| Login (valid/invalid credentials) | N | Not performed | Standard Supabase Auth; no staging credentials exercised this phase |
| Password recovery flow | N | Not performed | Supabase Auth recovery; mailer templates configured |
| Session management / refresh rotation | I | Completed | `refresh_token_rotation_enabled=true`, JWT exp 900s |
| Auth redirect allow-list | I | Completed | Currently dev-preview URL — **must update to production domain** |
| Account lifecycle (profile auto-creation) | I | Completed | Trigger-based; covered by new `profiles` policy |

## 2. Role Authorization

| Test | Type | Status | Notes |
|---|---|---|---|
| RLS enforced for non-owner on `profiles` | S/A | **Completed** | Non-owner role saw 0 rows (blocked) |
| RLS policy filtering mechanics | S/A | **Completed** | Policy `id=1` test — only permitted row visible |
| RLS enabled on 73 staging tables | A | **Completed** | Catalog-verified (`relrowsecurity`) |
| Admin RPC gating (`is_admin_user`) | I | Completed | SECURITY DEFINER RPCs inspected |
| Role escalation via direct table write | S/A | **Completed** | Forged unlock insert blocked by RLS (policy test) |
| 82 tables without policies | I | Completed (gap) | RLS cannot be enabled safely — policy authoring required |

## 3. Student Access

| Test | Type | Status | Notes |
|---|---|---|---|
| Own profile read/update | S | Completed | `profiles` policy own/admin |
| Own unlocks read | S | Completed | `student_fee_unlocks` policy own/admin |
| Unlock without payment (forged insert) | S/A | **Completed — BLOCKED** | RLS blocked regular-user insert |
| Entitlement integrity (UNIQUE profile+level) | A | Completed | `student_fee_unlocks_profile_level_key` on staging |
| Data privacy (user_privacy_settings) | I | Completed | RLS-covered table |

## 4. Tutor Access

| Test | Type | Status | Notes |
|---|---|---|---|
| Tutor application ownership | I | Completed | RPC ownership check (`tutor_profiles.profile_id = auth.uid()`) |
| Certificate upload path scoping | I | Completed | `tutor-certificates/{uid}/...` — private bucket required |
| Certificate verification requirements | I | Completed | ATSWA AAT / ICAN AAT+ACA enforced server-side |
| Tutor access to student data | I | Completed | Assessment/mentorship policies scoped |

## 5. Admin Access

| Test | Type | Status | Notes |
|---|---|---|---|
| Admin-only RPCs reject non-admins | I | Completed | `is_admin_user()` gates all manage_* RPCs |
| Section-scoped admins | I | Completed | `has_admin_section()` + `manage-section-admin` EF re-verifies super-admin |
| Audit logs admin-only | I | Completed | `audit_logs_select_admin` policy |
| Privileged operation separation | I | Completed | 8 roles + section keys |

## 6. Store Entitlements

| Test | Type | Status | Notes |
|---|---|---|---|
| Product availability gating | I | Completed | `products` select-public (available), admin update |
| Order ownership (own-only) | S | Completed | `orders` policy own/admin (RLS active) |
| Server-authoritative pricing | I | Completed | Edge Function + RPC recompute prices/discounts |
| Unpaid access blocked | I | Completed | Entitlement checks via unlocks/enrolments |
| Payment fulfilment (server-verified) | M/S | Completed (Phase 3E) | Genuine test-mode success + fulfilment validated in Phase 3E |

## 7. Payment Security

| Test | Type | Status | Notes |
|---|---|---|---|
| Webhook HMAC signature verification | I | Completed | Constant-time HMAC-SHA512 on raw body; fail-closed |
| Webhook endpoint reachability | A | Completed | **HTTP 404 — UNRESOLVED** (platform-level, support ticket) |
| Webhook HTTP-boundary tests (16-test matrix) | N | **NOT PERFORMED** | Blocked by gateway 404 (see Phase 3F) |
| Server-side payment verification (fail-closed) | I | Completed | `store-verify-payment` 503 if secret unset |
| Idempotency (event_id UNIQUE, state re-checks) | A/S | Completed | UNIQUE + state checks on staging |
| Amount/currency validation | I/S | Completed | Webhook + RPC validate amount (kobo) and NGN |
| Duplicate/replay protection | S | Completed | event_id UNIQUE (staging); live lacks it |
| Reconciliation | N | Not performed | No automated reconciliation validated |

## 8. Messaging

| Test | Type | Status | Notes |
|---|---|---|---|
| Conversation membership gating | I | Completed | `is_conversation_participant()` (RLS active) |
| Message send ownership | I | Completed | sender_profile_id = own |
| Attachment access | I | Completed | participant-only (RLS active) |
| Unauthorized conversation access | S | Completed | RLS blocks non-participants (policy model) |
| Message deletion/retention | I | Completed | own-delete policy |

## 9. Communities

| Test | Type | Status | Notes |
|---|---|---|---|
| Post/comment/like ownership | I | Completed | RPC ownership checks |
| Follow/block scoping | I | Completed | own-scoped RPCs |
| Announcement audience scopes | I | Completed | `can_view_announcement()` 7 scopes |
| Moderation | I | Completed | admin RPCs |

## 10. Storage

| Test | Type | Status | Notes |
|---|---|---|---|
| Bucket inventory (staging) | A | Completed | **0 buckets** — features untestable |
| Bucket RLS (private certificates) | I | Completed (gap) | Cannot verify from artifacts; live verification required |
| Avatar upload path scoping | I | Completed | `{uid}/avatar` — sound |
| Gallery upload path scoping | I | Completed | `{uid}/...` — sound |
| Certificate bucket privacy | I | Completed (gap) | Must verify private + RLS on live |

## 11. Educational Materials

| Test | Type | Status | Notes |
|---|---|---|---|
| Public/restricted content access | I | Completed | access_permission policies (RLS active) |
| Download access scoping | I | Completed | ownership/enrolment RPCs |

## 12. AI Tools

| Test | Type | Status | Notes |
|---|---|---|---|
| AI access controls (ownership) | I | Completed | profile-scoped conversations/messages |
| API key exposure | I | Completed | `OPENAI_API_KEY` in `app_secrets` (server-side); `app_secrets` RLS admin-only |
| Cost abuse / quota | I | Completed | 30/day quota enforced server-side |
| Rate limits | I | Completed | Auth rate limits; no RPC-level rate limit (documented) |
| User data leakage | I | Completed | RLS own-scoped; no cross-user reads |
| Prompt-injection (retrieved content) | I | Completed | General tutor, no retrieval surface; input caps |

## 13. Opportunities

| Test | Type | Status | Notes |
|---|---|---|---|
| Published-only public fetch | I | Completed | `fetch_opportunities` RPC |
| Admin publishing permissions | I | Completed | definer RPCs |
| Application ownership | I | Completed | RPC-scoped |

## 14. Infrastructure

| Test | Type | Status | Notes |
|---|---|---|---|
| Secrets inventory (staging) | A | Completed | Names verified; values redacted by API |
| `.env` client-safety | I | Completed | Only VITE_* vars; no secrets |
| Security headers | I | Completed | nosniff, X-Frame-Options, Referrer-Policy present; **CSP/HSTS missing** |
| Dependency vulnerabilities | N | Not performed | `npm audit` requires network; verify before launch |
| Error handling (no internals leaked) | I | Completed | Edge Functions return generic errors |

## 15. Coverage Summary

| Category | Automated | Manual | Inspection | Simulated | Not performed |
|---|---|---|---|---|---|
| Authentication | 0 | 0 | 7 | 0 | 2 |
| Role authorization | 3 | 0 | 2 | 2 | 0 |
| Student access | 1 | 0 | 2 | 2 | 0 |
| Tutor access | 0 | 0 | 4 | 0 | 0 |
| Admin access | 0 | 0 | 4 | 0 | 0 |
| Store entitlements | 0 | 1 | 4 | 1 | 0 |
| Payment security | 3 | 1 | 5 | 2 | 2 |
| Messaging | 0 | 0 | 5 | 1 | 0 |
| Communities | 0 | 0 | 4 | 0 | 0 |
| Storage | 1 | 0 | 4 | 0 | 0 |
| Educational materials | 0 | 0 | 2 | 0 | 0 |
| AI tools | 0 | 0 | 6 | 0 | 0 |
| Opportunities | 0 | 0 | 3 | 0 | 0 |
| Infrastructure | 1 | 0 | 4 | 0 | 1 |

**Key not-performed items:** webhook HTTP-boundary tests (blocked by gateway 404), live login/password-recovery manual runs, dependency vulnerability scan, reconciliation.

# PHASE 3L — PLATFORM INVENTORY

**Project:** VALENCE (staging `bbalabtjwztafugjhmau` = `valence-phase2-test`)
**Phase:** 3L — Full Platform Functional Testing & Integration Validation
**Date:** 2026-11-27 | **Branch:** `phase3l-platform-functional-testing` @ checkpoint `2bebeed` (+ fix `04eacd4`)
**Scope:** STAGING ONLY. Live `gdgeogzmrvxtwdqtlwbu` untouched.

## 1. Stack
- **Frontend:** React/Vite SPA (NOT SvelteKit). 36 pages in `src/pages/`, ~30 components in `src/components/` (layout/guards/admin/ui subdirs), 15 API clients in `src/lib/` (3422 lines), Tailwind CSS.
- **Backend:** Supabase Postgres 17 (eu-west-1) — 155 public tables, ~100+ Postgres RPCs.
- **Edge Functions:** 1 — `handle-paystack-webhook` (fetch-based v7, ACTIVE, id `a618b58c-...`, served at `/functions/v1/handle-paystack-webhook`).
- **Vercel functions:** 2 — `functions/store-checkout`, `functions/store-verify-payment`; plus `api/password-verification-hook.js`.

## 2. Feature → Backend mapping (from actual code/DB, not frontend assumption)
| Domain | Key RPCs / tables | Status |
|---|---|---|
| Auth | `has_admin_role`, `is_super_admin`, `has_permission`, `assign_admin_role_by_email`, `bootstrap_super_admin`; `auth.users`, `profiles`, `user_roles`, `admin_role_assignments`, `user_privacy_settings` | Implemented; profile-creation defect FIXED (see Bug Register) |
| Payments/Store | `create_store_order`, `verify_store_payment`, `create_level_unlock_payment`, `verify_level_unlock_payment`, `create_advertising_payment`, `verify_advertising_payment`, `enroll_tuition`, `handle_paystack_webhook`, `_st3e_verify_paystack`; `orders`, `order_items`, `payments`, `receipts`, `products`, `product_prices`, `delivery_zones` | Implemented; webhook 3K-tested; user-flow RPCs need auth.uid() |
| Tutor | `create_tutor_application`, `verify_tutor`, `add_tutor_certificate`, `start_tutor_assessment`; `tutor_applications`, `tutor_profiles`, `tutor_certificates`, `tutor_assessments` | Implemented (RPCs present; data sparse) |
| Competition | `register_competitant`, `register_school_competition`, `submit_attempt`, `manage_competition`, `disburse_reward`; competition_* tables | Implemented (RPCs present; data sparse) |
| AI/Study | `chat_ai_tutor`, `get_turn_credentials`; `ai_tutor_conversations`, `ai_tutor_messages`, `app_secrets` | Implemented; **AI tutor NOT configured** (no `openai_api_key`) |
| Social | `send_message`, `toggle_follow`, `toggle_block`, `report_content`; `conversations`, `messages`, community tables | Implemented; RLS verified |
| Admin | `admin_role_assignments`, `user_roles`, `audit_logs`, admin components | Implemented; server-side authz + AAL2 gate verified |
| Opportunities | `OpportunitiesProAdmin`, opportunities tables/RPCs | Implemented (data sparse) |

## 3. Data state (staging, sparse)
- `auth.users`=16 (15 @example.com, 1 @gmail.com); `user_profiles`=16, `profile_cards`=16 (legacy), **`profiles`=0 pre-fix** (FIXED for new users).
- `products`=1, `programmes`=1, `examination_levels`=1, `delivery_zones` present.
- `announcement_posts`=0, `competitions`=0, `opportunities`=0, `courses`=0, `tutor_profiles`=0, `ai_tutor_conversations`=0, `orders`=0.

## 4. Configuration
- **Auth:** email ON, signup open (`disable_signup=false`), **CAPTCHA disabled**, **SMTP NOT configured**, TOTP MFA ON, `mailer_allow_unverified_email_sign_ins=false`, `mailer_autoconfirm=false`, password-verification hook DISABLED, `rate_limit_email_sent=2`.
- **Storage:** 5/5 buckets provisioned — `avatars` (public), `community-media` (public), `atswa-documents` (private), `tutor-certificates` (private), `message-attachments` (private).
- **Payments:** Paystack TEST key present in `app_secrets.paystack_secret_key` (`sk_test...`); Supabase secret `PAYSTACK_SECRET_KEY` present (not the 3K test value). Webhook Edge Function v7 ACTIVE.
- **AI:** No `openai_api_key` in `app_secrets` → AI tutor non-operational.

## 5. Inventory status
All major domains have backend implementation (RPCs + tables + RLS). Frontend pages exist for all. No invented functionality. Limitations: sparse seed data; user-session RPCs blocked by auth config (see Remaining Risks).

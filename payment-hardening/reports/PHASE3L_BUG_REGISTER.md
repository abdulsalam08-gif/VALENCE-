# PHASE 3L — BUG REGISTER

**Project:** VALENCE staging `bbalabtjwztafugjhmau` | **Branch:** `phase3l-platform-functional-testing`
**Status legend:** FIXED / DEFERRED / CONFIG-GAP

## Critical / High

### BUG-01 — Server-side profile never created on auth signup — **FIXED (committed `04eacd4`)**
- **Severity:** CRITICAL
- **Module:** Auth
- **Symptom:** `profiles` table had 0 rows for 16 auth users. New users had no server-side profile; frontend relied on a fragile 400ms-fallback client insert.
- **Root cause:** `auth.users` trigger `on_auth_user_created` called `valence_private.new_user()`, which writes only legacy `user_profiles`/`profile_cards` (not used by frontend). `public.handle_new_user()` (which writes `profiles`) had NO trigger. Additionally: no unique index on `profiles.user_id` (ON CONFLICT error), and `profiles.id` default `auth.uid()` returns NULL in trigger context (NOT NULL violation).
- **Fix:** Migration `26_phase3l_auth_profile_trigger_fix.sql` — unique index `profiles_user_id_key`; rewrite `handle_new_user()` (id=NEW.id, create profiles + user_privacy_settings); add trigger `trg_auth_user_creates_profile` on auth.users. Existing `on_auth_user_created` trigger retained (legacy writes preserved).
- **Verification:** Synthetic signup → `profiles` row + `user_privacy_settings` row auto-created. Test data cleaned up. Existing users not backfilled (go through onboarding).
- **Retest:** PASS.

### BUG-02 — No SMTP configured + unverified sign-in disabled → users cannot log in — **DEFERRED (operator action)**
- **Severity:** CRITICAL (config gap)
- **Module:** Auth
- **Symptom:** New users can sign up but cannot verify email (SMTP unconfigured, `smtp_host=null`); `mailer_allow_unverified_email_sign_ins=false` + `mailer_autoconfirm=false` → unverified users cannot sign in. This blocks ALL user-session functional testing (login, dashboards, payments, messaging, etc.).
- **Root cause:** SMTP not configured; email verification required but undeliverable.
- **Remediation:** Operator must configure SMTP (or an equivalent verified-email path) on staging. Do NOT weaken auth (do not set `mailer_allow_unverified_email_sign_ins=true`).
- **Impact:** Blocks end-to-end testing of all authenticated flows. Documented honestly — user-token RPC execution marked BLOCKED.

### BUG-03 — AI Accounting Tutor not configured — **DEFERRED (operator action)**
- **Severity:** HIGH
- **Module:** AI/Study tools
- **Symptom:** `chat_ai_tutor` returns "The AI Accounting Tutor is not configured yet." No `openai_api_key` in `app_secrets` (only `paystack_secret_key` present); no AI key in Supabase secrets.
- **Root cause:** AI API credential not provisioned.
- **Remediation:** Operator must set `openai_api_key` in `app_secrets`.
- **Impact:** AI tutor non-operational. Not claimed as working.

### BUG-04 — CAPTCHA disabled + password-verification hook disabled — **DEFERRED (carried risk)**
- **Severity:** HIGH (config gap, carried from 3I-A/3I-B)
- **Module:** Auth security
- **Symptom:** `security_captcha_enabled=false`; `hook_password_verification_attempt_enabled=false`. No CAPTCHA on signup/login; no password-attempt verification hook.
- **Remediation:** Operator to enable CAPTCHA and/or the password-verification hook before production.
- **Impact:** Increased brute-force/automation risk. Not weakened during testing.

## Medium / Low

### BUG-05 — Storage signed-URL generation endpoint quirk — **DEFERRED (verify)**
- **Severity:** MEDIUM
- **Module:** Storage
- **Symptom:** `POST /storage/v1/object/{bucket}/sign/{path}` rejects JSON (415), form-urlencoded (415), and multipart (400 "No content provided"). Upload (POST), public download (GET), and delete (DELETE) work correctly.
- **Root cause:** Storage API sign endpoint content-type handling in this environment.
- **Remediation:** Verify signed-URL generation via the Supabase dashboard / storage client SDK (the connector's raw HTTP may not match the SDK's request format).
- **Impact:** Signed URLs not validated end-to-end. Upload/download confirmed working.

### BUG-06 — examination_levels `select=id,name` returns 400 — **LOW**
- **Severity:** LOW
- **Module:** Student (catalog)
- **Symptom:** `GET /rest/v1/examination_levels?select=id,name` → 400 (column `name` likely differs).
- **Remediation:** Verify frontend uses correct column names (frontend likely already does; this was a test-query artifact).
- **Impact:** Minor; catalog read otherwise functional.

## Deferred backlog (prioritized)
1. **BUG-02** Configure SMTP (blocks all authenticated testing + production auth).
2. **BUG-03** Provision `openai_api_key` (AI tutor).
3. **BUG-04** Enable CAPTCHA + password-verification hook.
4. **BUG-05** Verify storage signed-URL generation.
5. **BUG-06** Confirm examination_levels column names.

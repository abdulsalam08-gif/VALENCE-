# PHASE 3L-A — OPERATOR ACTIONS REQUIRED

**Project:** VALENCE · **Environment:** STAGING `bbalabtjwztafugjhmau` · **Branch:** `phase3l-a-staging-auth-recovery` · **Date:** 2026-11-27

The following actions require **operator action** (external account access / credentials this session does not have and will not fabricate). Each is a **stop boundary** — documented exactly, not guessed.

## OA-1 — Configure SMTP (CRITICAL — unblocks email verification & login)

**Blocker:** TASK A. All SMTP fields null; no SMTP secrets; `update_auth_config` does not expose SMTP.

**Provider recommendation (no purchase made on user's behalf):** Resend (primary) or Amazon SES (alternative). Both support transactional email with good deliverability.

**Exact steps:**
1. In the Supabase Dashboard for `bbalabtjwztafugjhmau` → **Authentication → Providers → Email**:
   - Set **SMTP Host**, **SMTP Port** (typically 587 for submission), **SMTP User**, **SMTP Password**, **Sender Name**, **Admin Email**.
   - (Values depend on the chosen provider's SMTP credentials — **do not guess**.)
2. **DNS records** — copy the provider's verification values **exactly** into the domain's DNS:
   - **SPF** (TXT), **DKIM** (TXT), and **DMARC** (TXT) as provided by the provider. **Do not fabricate DNS values.**
3. Re-test: `POST /auth/v1/signup` → confirm email received → `POST /auth/v1/token` login succeeds.

**Do NOT:** fabricate credentials, assume external account access, or mark email delivery as tested without a real delivered email.

## OA-2 — Replace Paystack secret key (CRITICAL — unblocks test payments & webhook)

**Blocker:** TASK H. Stored `PAYSTACK_SECRET_KEY` is **invalid** (returns "Invalid key" from Paystack).

**Exact steps:**
1. Obtain a **valid Paystack TEST secret key** (`test_…`) from the operator's Paystack test account.
2. In the Supabase Dashboard for `bbalabtjwztafugjhmau` → **Secrets**, replace `PAYSTACK_SECRET_KEY` with the valid **test** key.
3. Confirm Paystack dashboard webhook URL = `https://bbalabtjwztafugjhmau.supabase.co/functions/v1/handle-paystack-webhook` (includes `/v1/`).
4. Trigger a genuine test-mode transaction; confirm webhook receives it with a valid HMAC signature and the order is confirmed.

**Do NOT:** use a live key; expose the key in logs/reports/Git.

## OA-3 — Configure AI tutor credential (HIGH)

**Blocker:** TASK G. No `openai_api_key` in `app_secrets`.

**Exact steps:**
1. Obtain an OpenAI (or compatible) API key from the operator's account.
2. In the Supabase Dashboard → **Secrets**, add `openai_api_key`.
3. Re-test `POST /rest/v1/rpc/chat_ai_tutor` with an authenticated user token; confirm a valid response and quota decrement.

**Do NOT:** expose the key to the browser, commit it, or log it.

## OA-4 — (Optional) Admin functional testing (requires legitimate staging admin account)

**Note:** TASK E was inspected (admin functions admin-gated) but not executed, as no legitimate staging admin account is available and creating one is prohibited.

**Exact steps (if desired):**
1. Provide a **legitimate** staging admin account (with MFA / `aal='2'` + `admin_role_assignments`).
2. Re-run admin workflows (verification review, role management) with that account.

**Do NOT:** create unauthorized admin users or bypass admin MFA.

## Summary

| Action | Severity | Unblocks | Effort |
|--------|----------|----------|--------|
| OA-1 SMTP | CRITICAL | Email verification + login | Medium (provider setup + DNS) |
| OA-2 Paystack key | CRITICAL | Test payments + webhook delivery | Low (key swap) |
| OA-3 AI credential | HIGH | AI tutor | Low (key add) |
| OA-4 Admin account | OPTIONAL | Admin functional tests | N/A |

**None of these actions were performed by the agent** — all are stop boundaries with exact steps. No credentials were fabricated.

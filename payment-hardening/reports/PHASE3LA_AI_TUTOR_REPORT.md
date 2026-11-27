# PHASE 3L-A — TASK G: AI TUTOR CONFIGURATION REPORT

**Project:** VALENCE · **Environment:** STAGING `bbalabtjwztafugjhmau` · **Branch:** `phase3l-a-staging-auth-recovery` · **Date:** 2026-11-27
**Status:** BLOCKED (no AI credential configured) — operator action required; not a logic defect

## 1. Configuration Investigation

- **`app_secrets`** (staging) contains **only** `paystack_secret_key`. There is **NO `openai_api_key`** (or equivalent AI provider key).
- **`chat_ai_tutor(p_message, p_conversation_id)`** is an `auth.uid()`-gated RPC (user must be authenticated), targets `gpt-4o-mini`, and enforces a daily quota via the `ai_tutor_daily_quota` table (default 30 messages/day).
- **Live functional test** (TASK C, with authenticated user token): `POST /rest/v1/rpc/chat_ai_tutor` returned `{"error": "The AI Accounting Tutor is not configured yet."}` (HTTP 200). This is the **correct, safe** failure — the function detects the missing credential and refuses rather than erroring or leaking.

## 2. Assessment

The AI tutor **code path is intact and correctly guarded**:
- Auth-gated (cannot be called anonymously).
- Quota-enforced.
- Fails safely with a clear "not configured" message when no AI credential is present.

The **blocker is purely configuration**: no AI provider credential exists in `app_secrets`. Per the standing constraint, **no AI credential was invented, exposed, committed, or obtained unauthorizedly.**

## 3. Operator Action Required

To enable the AI tutor on staging, an operator must set an AI provider credential in the project's secrets (Supabase Dashboard → Settings → Secrets / or `app_secrets`), e.g.:

- **`openai_api_key`** — the key expected by `chat_ai_tutor` (OpenAI `gpt-4o-mini`).

Exact steps:
1. Obtain an OpenAI (or compatible) API key from the operator's account.
2. In the Supabase Dashboard for `bbalabtjwztafugjhmau` → **Project Settings → Secrets**, add a secret named **`openai_api_key`** with the key value.
3. Re-run the chat test: `POST /rest/v1/rpc/chat_ai_tutor` with an authenticated user token and a message.
4. Confirm a valid AI response and that the daily quota decrements.

**Do not** expose the key to the browser, commit it, or log it.

## 4. Conclusion

**BLOCKED — configuration only.** The AI tutor is non-operational on staging because no AI credential is configured. The code is intact, auth-gated, quota-enforced, and fails safely. **Operator action required** (set `openai_api_key` in secrets). This is not a code defect and does not block the rest of 3L-A.

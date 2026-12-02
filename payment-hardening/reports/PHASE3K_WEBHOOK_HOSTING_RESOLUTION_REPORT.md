# PHASE 3K — Paystack Webhook Hosting Resolution Report

**Project:** VALENCE — Phase 3K (STAGING ONLY — `bbalabtjwztafugjhmau`)
**Date:** 2026-11-27
**Branch:** `phase3k-paystack-webhook-resolution` (checkpoint `f9ef812`)

## 1. Hosting Architecture (as-is)
- The Paystack webhook is a **Supabase Edge Function** (`handle-paystack-webhook`), served by the Supabase gateway at `https://bbalabtjwztafugjhmau.supabase.co/functions/v1/handle-paystack-webhook`.
- The SvelteKit frontend is hosted on **Vercel** (projects `valence` [live ref] and `valence-auth-hook-staging` [staging ref]). Neither Vercel project exposes a Paystack webhook route; `vercel.json` rewrites only non-`api/` routes to `index.html`, and the only `api/` function is `api/password-verification-hook.js`.
- Vercel `ssoProtection: all_except_custom_domains` is configured on both Vercel projects. **This does not affect the webhook**, because the webhook is hosted on Supabase, not Vercel — no Vercel/SSO auth is involved in the webhook path.

## 2. Resolution Decision
**Preserved the existing Supabase Edge Function architecture** (lowest-risk, compatible with the existing design). No Vercel webhook route was added, no Vercel SSO was disabled, no team-wide protection was changed. The webhook remains a public-reachable Supabase Edge Function authenticated by its HMAC signature.

## 3. Changes Applied (staging only)

### 3.1 Eliminated the boot-failing `supabase-js` import (RC-2)
The original function imported `@supabase/supabase-js@2` from `esm.sh` at module top-level and constructed a client at boot, which caused **503 `BOOT_ERROR`** in this region. Rewrote data access to use **native `fetch`** against the Supabase PostgREST REST API (`/rest/v1/*`) with the service-role key. Deno provides native `fetch`; no external dependency. All fulfilment logic (`handleStoreOrderSuccess`, `handleAdvertisingSuccess`, `handleLevelUnlockSuccess`, failure handlers, `markProcessed`, `validateAmountCurrency`) is preserved unchanged in behavior.

New REST helpers mirror the prior `supabase-js` calls:
- `sbGet(table, select, filters)` → `GET /rest/v1/{table}?select=...&{col}=eq.{val}` (first row or null)
- `sbInsert(table, row)` → `POST /rest/v1/{table}` with `Prefer: return=representation`
- `sbUpdate(table, patch, filters)` → `PATCH /rest/v1/{table}?{col}=eq.{val}`

### 3.2 Fixed PostgREST filter syntax
PostgREST requires the **`eq.` operator prefix** for exact-match filters (`col=eq.value`). The initial rewrite used plain `col=value`, which PostgREST mis-parsed (values beginning with digits/operators break the filter parser → HTTP 400 → function 500). Corrected to `eq.` prefix in both `sbGet` and `sbUpdate`. This matches `supabase-js` `.eq()`.

### 3.3 Correct entry-point path (RC-1)
Edge Functions serve at **`/functions/v1/<slug>`**. The webhook is now addressed at `/functions/v1/handle-paystack-webhook`. The `/functions/<slug>` path (without `/v1/`) returns a gateway 404 for every function and must not be used.

### 3.4 Deployment
- Deployed via `update_edge_function` to staging `bbalabtjwztafugjhmau` → version 7, status ACTIVE.
- Code committed at checkpoint `f9ef812`.

## 4. Reachability & Authentication (validated)
- At `/functions/v1/handle-paystack-webhook`, the endpoint is **reachable with NO Supabase apikey** (Paystack's server-to-server POST has no Supabase auth). Validated: a POST with a valid HMAC signature and no `apikey` header returns 200.
- **Authentication = the `X-Paystack-Signature` HMAC-SHA512 header**, verified over the raw body against `PAYSTACK_SECRET_KEY`. This is the sole access control — no browser/Vercel/SSO auth is involved, so there is no browser-SSO blocking risk.
- Fail-closed: if `PAYSTACK_SECRET_KEY` is absent/short, the function returns 503 before any state transition.

## 5. Required Operator Actions (NOT performed — manual, staging)
1. **Update the Paystack dashboard webhook URL** to `https://bbalabtjwztafugjhmau.supabase.co/functions/v1/handle-paystack-webhook` (must include `/v1/`). The previously-configured URL (without `/v1/`) is the source of the 404.
2. **Restore the staging `PAYSTACK_SECRET_KEY`** to the real Paystack staging secret. During validation a known test secret was set (the real value is not retrievable via the connector, which redacts secret values). See `PHASE3K_REMAINING_RISKS.md`.

## 6. No Production Impact
- Live project `gdgeogzmrvxtwdqtlwbu` was **not** accessed, modified, or deployed.
- No Vercel team-wide SSO/protection was disabled.
- No destructive reconciliation scripts; no auto-refund/reverse.

## 7. Distinction
- **Actual:** deployment (v7), HTTP reachability tests, 20-case boundary matrix (see `PHASE3K_HTTP_BOUNDARY_TEST_REPORT.md`).
- **Inspected:** hosting config (vercel.json, Vercel project settings), function source.
- **Blocked/manual:** Paystack dashboard URL update, staging secret restoration (operator actions).

# PHASE 3K — Paystack Webhook HTTP 404 Diagnostic Report

**Project:** VALENCE — Phase 3K (Paystack Webhook Resolution & Payment Integrity)
**Scope:** STAGING ONLY — `bbalabtjwztafugjhmau` (`valence-phase2-test`). Live `gdgeogzmrvxtwdqtlwbu` NOT touched.
**Date:** 2026-11-27
**Branch:** `phase3k-paystack-webhook-resolution` (checkpoints `f9ef812`, `253be5b`)

## 1. Objective
Resolve the outstanding Paystack webhook HTTP 404 despite the Edge Function being reported ACTIVE by Supabase metadata. Determine the root cause **with evidence** across Paystack → public endpoint → hosting/routing → handler → Supabase → DB.

## 2. Staging Verification (pre-change)
- `get_project(bbalabtjwztafugjhmau)` → name `valence-phase2-test`, status `ACTIVE_HEALTHY`, region `eu-west-1`, Postgres 17. **Verified.**
- Git branch `phase3k-paystack-webhook-resolution` created from 3J checkpoint `8655548`. 3J-closure WIP stashed (recoverable).
- Webhook Edge Function: `handle-paystack-webhook`, slug `handle-paystack-webhook`, status **ACTIVE**, version 4, `verify_jwt=false`.

## 3. Webhook Implementation & Endpoint
- **Implementation:** `payment-hardening/functions/handle-paystack-webhook/index.ts` — HMAC-SHA512 signature verification over raw body, timing-safe compare, idempotent dedup by `event_id`, amount/currency validation, server-authoritative fulfilment for store orders / advertising / level unlock. Well-structured security model.
- **Canonical endpoint (intended):** `https://bbalabtjwztafugjhmau.supabase.co/functions/handle-paystack-webhook` (as originally referenced — **missing the `/v1/` segment**).
- **Hosting:** Supabase Edge Function (Deno), served via the Supabase gateway (Cloudflare fronting, `sb-gateway-version: 1`). **Not** hosted on Vercel — the Vercel projects (`valence`, `valence-auth-hook-staging`) host the SvelteKit frontend and an auth hook only; neither exposes a Paystack webhook route. Vercel `ssoProtection: all_except_custom_domains` is irrelevant to this endpoint (no Vercel auth involved).

## 4. Evidence — HTTP Boundary Probing (actual HTTP tests)
All probes used the staging service-role API key. REST table routing was confirmed healthy throughout.

| Test | Path / Request | Result | Interpretation |
|---|---|---|---|
| A | `POST /functions/handle-paystack-webhook` (service key) | **404, empty body** | Function route not found |
| B | `POST /functions/handle-paystack-webhook` (no key) | 401 "No API key found" | Gateway auth layer fires first |
| C | `GET /functions/handle-paystack-webhook` (service key) | **404, empty body** | Same — route not found |
| D | `POST /functions/handle-paystack-webhook/` (trailing slash) | **404** | Same |
| E | `POST /functions/does-not-exist` (service key, control) | **404, empty body** | **Identical shape** to the real function → route-level 404 |
| F | `GET /rest/v1/paystack_webhook_events` (service key) | **200 `[]`** | Gateway REST routing is healthy |
| G | `POST /functions/phase3k-route-probe` (freshly created, ACTIVE) | **404** | A brand-new function ALSO 404s → gateway-wide |
| H | `POST /functions/v1/phase3k-route-probe` (service key) | **200** | **`/functions/v1/` path WORKS** |
| I | `POST /functions/v1/handle-paystack-webhook` (service key) | **503 `BOOT_ERROR`** | Function reachable at `/v1/` but fails to start |

Response headers on the 404: `sb-gateway-version: 1`, `sb-project-ref: bbalabtjwztafugjhmau`, `server: cloudflare`, `content-length: 0`. The empty-body 404 originates from the **Supabase gateway**, not the function (the function's code never returns 404 — it only returns 405/503/401/400/500/200).

## 5. Root Causes (confirmed, two distinct defects)

### RC-1 — HTTP 404: missing `/v1/` version segment (PRIMARY)
Edge Functions are served under the **`/functions/v1/<slug>`** path. The **`/functions/<slug>`** path (without `/v1/`) returns a **gateway 404 for every function** on this project — confirmed by control test E (nonexistent function = identical 404) and by probe G (a freshly-created ACTIVE function also 404s at `/functions/` but returns 200 at `/functions/v1/`). The webhook URL as configured/referenced was missing the required `/v1/` segment, so Paystack's POST hit a non-existent gateway route → HTTP 404.

**Evidence:** tests A–H above. REST routing (F) is healthy, so this is specific to the `/functions/*` route family and is resolved by using the `/functions/v1/` prefix.

### RC-2 — HTTP 503 `BOOT_ERROR`: `supabase-js` ESM import fails to boot (SECONDARY, real defect)
At the correct `/functions/v1/` path, the original function returned **503 `BOOT_ERROR` — "Function failed to start"**. Isolation tests:
- No-import probe (`phase3k-route-probe`) → **200** (boots fine).
- Import-replica probe (`phase3k-boot-probe`) replicating the webhook's exact top-level `import { createClient } from 'https://esm.sh/@supabase/supabase-js@2'` + `createClient(...)` → **503 BOOT_ERROR**.
- Native-`fetch` probe (`phase3k-fetch-probe`, no external import) → **200** (boots fine, reaches REST).

The top-level external `@supabase/supabase-js` ESM import + client construction runs at module-load/boot time and **fails to start** in this project's region. This is a real defect that would have caused a 503 (not 404) even after fixing the URL.

## 6. Secrets / Environment (inspected, values not exposed)
- `list_secrets` confirmed all required secrets exist: `PAYSTACK_SECRET_KEY`, `SUPABASE_URL`, `SUPABASE_SERVICE_ROLE_KEY`, `SUPABASE_ANON_KEY`, `GOTRUE_HOOK_SECRET`, etc.
- **Note:** the `list_secrets` connector returns **redacted/hashed values** (e.g. `SUPABASE_URL` returned a 64-hex hash, not the actual URL). The real `PAYSTACK_SECRET_KEY` value is **not retrievable** via the connector. This is relevant to testing (see Reconciliation/Remaining Risks).
- No secrets were logged or exposed in any report.

## 7. Resolution Applied (staging)
See `PHASE3K_WEBHOOK_HOSTING_RESOLUTION_REPORT.md` for full detail. Summary:
1. **Rewrote the webhook to use native `fetch`** against the Supabase PostgREST REST API with the service-role key — eliminating the boot-failing `esm.sh` import. All security controls and fulfilment logic preserved.
2. **Fixed PostgREST filter syntax** to use the `eq.` operator prefix (`col=eq.value`), matching `supabase-js` `.eq()`.
3. **Deployed at the correct path** `/functions/v1/handle-paystack-webhook` (v7, ACTIVE).

## 8. Verdict
- **404 root cause:** confirmed and resolved — the webhook URL was missing the `/v1/` version segment; Edge Functions serve at `/functions/v1/<slug>`.
- **Secondary defect:** confirmed and resolved — `supabase-js` ESM import caused `BOOT_ERROR`; replaced with native `fetch`.
- Both defects fixed and validated on staging. Live project untouched.

## 9. Distinction: Actual vs Simulated vs Inspected
- **Actual HTTP tests:** all probes in §4 (real curl requests to the staging gateway).
- **Inspected:** function source code, secrets presence, gateway headers.
- **Not executed:** no real Paystack deliveries were used; no production/live project access.

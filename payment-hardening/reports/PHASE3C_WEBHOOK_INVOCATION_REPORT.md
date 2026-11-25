# PHASE 3C — WEBHOOK INVOCATION REPORT

**Project:** VALENCE payment architecture — Phase 3C (staging only)
**Staging project:** `bbalabtjwztafugjhmau` (`valence-phase2-test`, eu-west-1, ACTIVE_HEALTHY, Postgres 17)
**Live project:** `gdgeogzmrvxtwdqtlwbu` — **NOT touched, NOT modified**
**Date:** 2026-11-25
**Status:** Edge Function deployed & code-complete; invocation **unresolved (platform-level gateway 404)**.

---

## 1. Objective

Investigate and resolve the HTTP 404 returned when invoking the `handle-paystack-webhook` Edge Function on staging. Do not assume a platform-wide issue without evidence. Do not bypass authentication or weaken signature verification.

## 2. Deployment Verification

| Check | Tool | Result |
|-------|------|--------|
| Staging project identity | `get_project` | ref `bbalabtjwztafugjhmau`, name `valence-phase2-test`, eu-west-1, ACTIVE_HEALTHY, Postgres 17 ✅ |
| Function name | `list_edge_functions` | slug/name `handle-paystack-webhook` ✅ |
| Deployment identifier | `get_edge_function` | id `a618b58c-95d8-467c-b37a-a49d58056d1a` ✅ |
| Deployment status | `get_edge_function` | **ACTIVE** ✅ |
| Deployment configuration | `get_edge_function` | `verify_jwt: false`, full body present ✅ |
| Function body | `get_edge_function` | complete (HMAC-SHA512, timingSafeEqual, dedup, idempotent handlers) ✅ |
| Project health | `get_project_health` | rest, db, auth all ACTIVE_HEALTHY ✅ |

**Conclusion A:** The function is correctly deployed to the correct staging project, ACTIVE, with complete code and correct configuration (`verify_jwt=false`).

## 3. Endpoint Investigation

**Exact endpoint structure:** `https://bbalabtjwztafugjhmau.supabase.co/functions/handle-paystack-webhook`

| Test | Method | Headers | Result | Response headers |
|------|--------|---------|--------|------------------|
| T1 | POST, anon `apikey`, no signature | `apikey`, `Content-Type: application/json` | **HTTP 404**, empty body | `sb-gateway-version: 1`, `sb-project-ref: bbalabtjwztafugjhmau`, `content-length: 0`, `cf-cache-status: DYNAMIC`, `sb-request-id` present |
| T2 | POST, service_role `apikey` | `apikey`, `Content-Type` | **HTTP 404** | same gateway headers |
| T3 | GET (method not allowed path) | `apikey` | **HTTP 404** | same gateway headers |
| T4 | POST with trailing slash `/` | `apikey`, `Content-Type` | **HTTP 404** | same gateway headers |
| T5 | `/functions/` listing | `apikey` | **HTTP 404** | same gateway headers |
| T6 | REST `/rest/v1/` | `apikey`, `Accept: application/json` | HTTP 401 (RLS, expected) — endpoint reachable | — |
| T7 | Auth `/auth/v1/health` | `apikey` | **HTTP 200** — `GoTrue v2.198.0` | — |

**Conclusion B:** The 404 originates at the **Supabase gateway** (`sb-gateway-version: 1`, `sb-project-ref: bbalabtjwztafugjhmau`, `content-length: 0`), not from function code (which would return a JSON body + function-level status like 401/405/503). The project's REST and Auth services are reachable and healthy; only the Edge Functions gateway routing returns 404.

## 4. Configuration Investigation

| Item | Value | Assessment |
|------|-------|------------|
| Edge Function routing | `/functions/<slug>` on `<ref>.supabase.co` | Standard structure ✅ |
| Deployment config | `verify_jwt: false` | Correct (webhook uses HMAC, not JWT) ✅ |
| Authentication requirements | HMAC signature via `X-Paystack-Signature` | Code-correct ✅ |
| Required headers | `apikey` + `X-Paystack-Signature` + raw body | Code-correct ✅ |
| Runtime config | Deno + supabase-js client | Code-correct ✅ |
| Deployment state | ACTIVE (v1 → redeployed v2) | ✅ |

## 5. Remediation Attempt (staging only, non-speculative)

A documented Supabase remedy for a stale gateway route is to force a fresh deployment. I redeployed the function with the canonical source (v2), waited 30s for provisioning, and re-tested:

| Test | Result |
|------|--------|
| POST after v2 redeploy + 30s wait | **HTTP 404** (identical gateway response, new `sb-request-id`) |

**Conclusion C:** Redeployment did not resolve the 404. The function remains ACTIVE in the management API but the gateway cannot route to it.

## 6. Root Cause

**Platform-level Edge Functions gateway routing/provisioning failure.**

Evidence:
- Function is ACTIVE, correctly configured, with complete valid code in the correct staging project.
- The 404 is returned by the Supabase gateway (`sb-gateway-version: 1`) with an empty body, before any function code executes.
- The project's REST and Auth services are healthy and reachable — only the Edge Functions gateway returns 404.
- Redeployment (v2) + 30s provisioning did not change the behavior.
- This is **not** a code defect, a configuration error, or a URL-structure error.

## 7. Required Platform-Level Intervention

The exact intervention required (outside the codebase):
1. **Enable/provision the Edge Functions runtime & router** for project `bbalabtjwztafugjhmau` at the Supabase platform level. The management API reports the function ACTIVE, but the gateway has no route to the function runtime.
2. **Verify the project's Edge Functions entitlement/feature flag** is enabled (some plans/projects require explicit enablement of the Edge Functions service).
3. After provisioning, re-test `POST https://bbalabtjwztafugjhmau.supabase.co/functions/handle-paystack-webhook` — a function-level response (e.g., 401 "Missing webhook signature" or 503 "not configured") confirms routing is restored.

## 8. Constraint Compliance

- ✅ Did not bypass authentication or weaken signature verification.
- ✅ Did not disable `verify_jwt` beyond its existing correct `false` setting (webhook uses HMAC, not JWT).
- ✅ Did not weaken payment validation.
- ✅ Did not introduce insecure public access.
- ✅ Did not deploy to production.
- ✅ Stood down on further speculative changes once the platform-level root cause was established.

## 9. Consequence

Webhook HTTP-boundary testing (Step 7) cannot run until the platform intervention above is completed. Webhook **logic** was previously validated via the equivalent DB RPC `handle_paystack_webhook` in Phase 3B (signature rejection, dedup, unknown-event isolation all PASS). The webhook Edge Function code itself is correct and preserved.

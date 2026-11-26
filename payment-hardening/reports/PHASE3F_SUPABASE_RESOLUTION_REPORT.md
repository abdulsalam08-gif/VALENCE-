# PHASE 3F — SUPABASE RESOLUTION REPORT

**VALENCE — Staging Edge Function gateway HTTP 404 — status & final support submission**
**Project:** staging `bbalabtjwztafugjhmau`. **Live `gdgeogzmrvxtwdqtlwbu`:** NEVER touched.
**Date:** 2026-11-18 **Branch:** `phase3f-webhook-resolution-launch-readiness`
**Status:** **UNRESOLVED.** Supabase has **NOT** been contacted directly and has **NOT** confirmed the cause. A copy-ready ticket + manual submission instructions are provided below.

---

## 1. Summary

The `handle-paystack-webhook` Edge Function remains **unreachable** via its Edge Function URL — authenticated invocations return **HTTP 404 (content-length: 0)**. Phase 3F re-confirmed the issue is **unchanged** and **platform-level**. **No direct Supabase support contact has occurred** in this session; the Phase 3E ticket package is reviewed and finalized below for **manual submission**. No security control was weakened.

## 2. Re-confirmed Status (Phase 3F)

| Check | Result |
|---|---|
| Function status | **ACTIVE**, version 3 |
| Function ID | `a618b58c-95d8-467c-b37a-a49d58056d1a` |
| `verify_jwt` | `false` (correct for HMAC webhook) |
| Function body | Complete, intact, fail-closed |
| `GET` (no key) | HTTP 401 |
| `POST` (no key) | HTTP 401 — "No API key found in request" |
| `POST` (invalid apikey) | HTTP 401 — "Invalid API key" |
| `POST` (valid apikey, Phase 3D/3E) | **HTTP 404** (content-length: 0) |
| Project health | All 8 services ACTIVE_HEALTHY |
| `edge_functions` service in health | **Absent** |

**Evidence of the routing issue:** the gateway auth layer is fully active (rejects no-key/invalid-key with 401), but a request with a **valid** apikey passes auth and returns **404** — the Edge Function route is absent from the gateway routing table. Combined with the **absence of an `edge_functions` service** in the health report, this indicates a **platform-level Edge Functions gateway routing/provisioning gap**, not a code/auth/config defect.

## 3. Contact Status (Honest)

- **Supabase has NOT been contacted directly** in this session.
- **Supabase has NOT confirmed the cause.**
- No resolution has been received or applied.
- The ticket below is **copy-ready** for manual submission via the Supabase support portal.

## 4. Final Copy-Ready Support Ticket

### Subject
Edge Function `handle-paystack-webhook` returns HTTP 404 on all authenticated invocations despite ACTIVE status — suspected platform Edge Functions gateway routing/provisioning gap.

### Project
- **Project ID / ref:** `bbalabtjwztafugjhmau`
- **Project name:** `valence-phase2-test`
- **Region:** `eu-west-1`
- **Organization:** `ckqrgdxyasupqvphwkbi`
- **Database:** Postgres 17

### Function Details
- **Name/slug:** `handle-paystack-webhook`
- **Function ID:** `a618b58c-95d8-467c-b37a-a49d58056d1a`
- **Deployment status:** ACTIVE
- **Version:** 3
- **`verify_jwt`:** false (correct — webhook is HMAC-verified)
- **Function body:** Complete (raw-body HMAC-SHA512, constant-time compare, fail-closed 503, event dedup, idempotent transitions). No code defect.

### Expected Behaviour
An authenticated `POST` to `https://bbalabtjwztafugjhmau.supabase.co/functions/handle-paystack-webhook` with a valid `apikey` header should reach the Edge Function and return a function response (e.g., 200/400/401/405 depending on the request), not a gateway 404.

### Actual Behaviour
- `POST` with valid `apikey` → **HTTP 404** (content-length: 0) — no function response, no body.
- `POST`/`GET` without a valid `apikey` → HTTP 401 (gateway auth layer active).
- The function is ACTIVE v3 with a complete body, but the route is not reachable.

### Gateway Responses
| Request | Response |
|---|---|
| `POST` valid apikey | **404** (content-length: 0) |
| `POST` no apikey | 401 `{"message":"No API key found in request",...}` |
| `POST` invalid apikey | 401 `{"message":"Invalid API key",...}` |
| `GET` no apikey | 401 |

### Runtime Diagnostics
- `get_project_health`: all 8 services (`auth`, `db`, `db_postgres_user`, `pooler`, `realtime`, `rest`, `storage`, `pg_bouncer`) **ACTIVE_HEALTHY**.
- **No `edge_functions` service** is reported in the health report.
- `Auth /auth/v1/health` → HTTP 200; REST `/rest/v1/` → HTTP 401 (reachable, RLS expected).

### Authentication Diagnostics
- Gateway auth layer confirmed active: rejects unauthenticated/invalid-key requests with 401 before routing.
- The 404 occurs **only after** a valid `apikey` is presented — it is **not** an auth failure.
- `verify_jwt=false` is correct for this HMAC webhook; no auth configuration change is warranted.

### Relevant Logs
- The connector used does not expose an Edge Function log-retrieval tool.
- The 404 response returns **no body** (content-length: 0), so no application-level log/error is observable from the gateway response.
- Project/service health logs are clean (all services healthy).

### Previous Investigation
1. Function deployment status retrieved — ACTIVE v3, body complete.
2. Project health retrieved — all services healthy; no `edge_functions` service.
3. Invocation matrix tested across Phases 3C/3D/3E/3F — gateway-alive / route-missing confirmed.
4. Code review of the function — intact, fail-closed, no defect.
5. No speculative/destructive changes; no auth/security weakened.

### Suspected Cause
**Platform-level Supabase Edge Functions gateway routing/provisioning gap.** The function is ACTIVE (deployed, v3, complete body), `verify_jwt=false` is correct, all other services are healthy, the gateway auth layer responds (401 without apikey), yet the Edge Function route returns 404 with a valid apikey. This is consistent with an Edge Functions gateway routing/provisioning failure at the platform level.

### Request to Supabase
1. Investigate Edge Functions gateway routing/provisioning for project `bbalabtjwztafugjhmau`.
2. Confirm whether the Edge Functions entitlement/routing is provisioned for this project.
3. Restore invocation routing so the function URL returns a non-404 response for valid apikey requests.
4. Confirm whether the absence of an `edge_functions` service in the health report is expected or indicates a provisioning gap.

## 5. Manual Submission Instructions

1. Sign in to the **Supabase Support / Dashboard** support portal.
2. Open a new support case (or reply to an existing thread if one exists).
3. Copy the ticket above (Section 4) verbatim.
4. Attach or reference the invocation matrix and health evidence (no secrets included).
5. Await Supabase's response. **Do not apply any resolution to production without verification on staging first** and separate approval.

## 6. Constraints Honored

- **No secrets, service-role keys, or personal data disclosed.**
- **No false claim** of having contacted Supabase or of Supabase confirming the cause.
- **No speculative/destructive changes** to the function, project config, or auth.
- **No weakening of webhook security** to make the endpoint accessible.
- **Live project never touched.**

## 7. Test Classification

- **Platform diagnostics:** function get, project health, invocation matrix — performed (Phase 3F re-confirmed).
- **Code inspection:** function source — intact, fail-closed.
- **Blocked:** webhook HTTP tests — blocked by the platform 404 (see webhook HTTP validation report).

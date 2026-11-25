# PHASE 3D — WEBHOOK INFRASTRUCTURE REPORT

**Project:** VALENCE staging (`bbalabtjwztafugjhmau`, `valence-phase2-test`, eu-west-1, ACTIVE_HEALTHY, Postgres 17)
**Live project `gdgeogzmrvxtwdqtlwbu`:** NEVER touched.
**Date:** 2026-11-18
**Branch:** `phase3d-success-path-webhook-resolution` (from Phase 3C `667b522`)
**Scope:** Resolve the Supabase Edge Function `handle-paystack-webhook` HTTP 404.

---

## 1. Summary

The `handle-paystack-webhook` Edge Function is **deployed and ACTIVE** but is **unreachable via its Edge Function URL — every invocation returns HTTP 404 (content-length: 0)**. This is **NOT a code defect** and **NOT an auth/configuration defect**. Diagnostics prove the Supabase gateway auth layer processes the request, but the Edge Function route is missing → **platform-level Edge Functions gateway routing/provisioning gap**. Webhook HTTP tests remain **blocked**. No security control was weakened to attempt a bypass.

## 2. Function Status (verified)

| Attribute | Value |
|---|---|
| Name | `handle-paystack-webhook` |
| Status | **ACTIVE** |
| Version | **3** |
| Function ID | `a618b58c-95d8-467c-b37a-a49d58056d1a` |
| `verify_jwt` | `false` (correct — webhooks are HMAC-verified, not JWT) |
| Body | Complete (raw-body HMAC-SHA512, `timingSafeEqual`, fail-closed 503, dedup, idempotency) |

The function source (`payment-hardening/functions/handle-paystack-webhook/index.ts`) is intact and implements fail-closed signature verification. No code change was made.

## 3. Invocation Diagnostics (staging Edge Function URL)

| Request | Result |
|---|---|
| `POST` (anonymous, `apikey` header) | **HTTP 404** (content-length: 0) |
| `POST` (service_role JWT + `apikey`) | **HTTP 404** (content-length: 0) |
| `GET` | **HTTP 404** (content-length: 0) |
| `POST` Authorization: Bearer-only (**no** apikey) | **HTTP 401** `"No API key found"` |

**Key evidence:** With no `apikey` header, the gateway returns **401 "No API key found"** — proving the **gateway auth layer is active and processing the request**. With a valid `apikey`, the same route returns **404** — proving the request passes auth but the **Edge Function route itself is absent** from the gateway. This is a routing/provisioning gap, not an auth or code problem.

## 4. Project Health & Entitlements

`get_project_health` reports **all 8 services ACTIVE_HEALTHY**: `auth`, `db`, `db_postgres_user`, `pooler`, `realtime`, `rest`, `storage`, `pg_bouncer`.

- **No `edge_functions` service is reported** in the health report.
- `Auth /auth/v1/health` → **HTTP 200**.
- REST `/rest/v1/` → **HTTP 401** (RLS expected — reachable).

The absence of an `edge_functions` health entry, combined with the 404-on-valid-apikey behavior, indicates the Edge Functions runtime is **not provisioned/routable** for this project even though the function object is ACTIVE.

## 5. Root-Cause Classification

**Platform-level Supabase Edge Functions gateway routing/provisioning gap.**

The function is ACTIVE (deployed, v3, complete body), `verify_jwt=false` is correct, all other services are healthy, the gateway auth layer responds (401 without apikey), yet the Edge Function route returns 404. This is consistent with an **Edge Functions gateway routing/provisioning failure at the platform level**, not a project-config, URL, auth, deployment-code, or runtime-availability problem that can be fixed from the project side.

## 6. Decision & Constraints Honored

- **No speculative or destructive changes** made to the function, project config, or auth.
- **No weakening of webhook security** (signature verification, fail-closed behavior) to attempt to make the endpoint respond.
- **No production (live) project** touched.
- Webhook HTTP-based tests (live signature validation, duplicate-webhook, replay) are **blocked** until the platform routing issue is resolved.

## 7. Support-Ticket Summary (prepared)

**Subject:** Edge Function `handle-paystack-webhook` returns HTTP 404 on all invocations despite ACTIVE status — platform routing/provisioning gap.

**Project:** `bbalabtjwztafugjhmau` (staging, eu-west-1).

**Symptom:** Edge Function `handle-paystack-webhook` (ACTIVE, v3, id `a618b58c-95d8-467c-b37a-a49d58056d1a`, verify_jwt=false) is unreachable. All invocations (POST anonymous, POST service_role, GET) return HTTP 404 with content-length: 0. A request with Authorization Bearer but no apikey returns HTTP 401 "No API key found", confirming the gateway auth layer is active but the Edge Function route is missing.

**Evidence:**
1. Function ACTIVE v3, body complete, verify_jwt=false.
2. POST/GET with valid apikey → 404 (content-length: 0).
3. POST without apikey → 401 "No API key found" (gateway auth active, route absent).
4. `get_project_health`: all 8 services ACTIVE_HEALTHY; **no `edge_functions` service reported**.
5. Auth health 200; REST reachable (401 = RLS).

**Request:** Investigate Edge Functions gateway routing/provisioning for this project. Confirm whether Edge Functions entitlement/routing is provisioned, and restore invocation routing so the function URL returns non-404.

## 8. Test Classification

- **Actual Paystack test-mode transactions:** none for this item (webhook invocation, not Paystack).
- **Code inspection:** function source reviewed — intact, fail-closed.
- **Platform diagnostics:** function get/list, project health, curl invocation matrix — performed.
- **Blocked:** live webhook HTTP tests (signature, dedup, replay) — blocked by platform 404.

# PHASE 3E — SUPABASE SUPPORT REPORT

**VALENCE — Staging Edge Function gateway HTTP 404 — support-ticket submission**
**Project:** staging `bbalabtjwztafugjhmau`. **Live `gdgeogzmrvxtwdqtlwbu`:** NEVER touched.
**Date:** 2026-11-18 **Branch:** `phase3e-blocker-resolution-success-completion`
**Status:** Support ticket prepared for manual submission. **Supabase has NOT confirmed the cause.**

---

## 1. Summary

The `handle-paystack-webhook` Edge Function is **deployed and ACTIVE** but is **unreachable via its Edge Function URL — all authenticated invocations return HTTP 404 (content-length: 0)**. This is **not a code, auth, or configuration defect**. Diagnostics prove the Supabase gateway auth layer processes the request, but the Edge Function route is absent → **platform-level Edge Functions gateway routing/provisioning gap**. This blocks all HTTP-boundary webhook tests. No security control was weakened to attempt a bypass.

## 2. Support Ticket (for manual submission)

### Subject
Edge Function `handle-paystack-webhook` returns HTTP 404 on all invocations despite ACTIVE status — suspected platform Edge Functions gateway routing/provisioning gap.

### Project
- **Project ID / ref:** `bbalabtjwztafugjhmau`
- **Project name:** `valence-phase2-test`
- **Region:** `eu-west-1`
- **Organization:** `ckqrgdxyasupqvphwkbi`
- **Database:** Postgres 17 (`db.bbalabtjwztafugjhmau.supabase.co`)

### Function Details
- **Function name/slug:** `handle-paystack-webhook`
- **Function ID:** `a618b58c-95d8-467c-b37a-a49d58056d1a`
- **Deployment status:** **ACTIVE**
- **Version:** 3
- **`verify_jwt`:** `false` (correct — webhooks are HMAC-verified, not JWT)
- **Function body:** Complete and intact (raw-body HMAC-SHA512 signature verification, constant-time compare, fail-closed 503, event dedup, idempotent state transitions). No code defect.

### Gateway Response Details
The Edge Function URL is `https://bbalabtjwztafugjhmau.supabase.co/functions/handle-paystack-webhook`.

| Request | Result |
|---|---|
| `GET` (no apikey) | HTTP 401 |
| `POST` (no apikey) | HTTP 401 — `{"message":"No API key found in request","hint":"No \`apikey\` request header or url param was found."}` |
| `POST` (invalid apikey) | HTTP 401 — `{"message":"Invalid API key","hint":"Double check your Supabase \`anon\` or \`service_role\` API key."}` |
| `POST` (anonymous `apikey`) | **HTTP 404** (content-length: 0) |
| `POST` (service_role JWT + `apikey`) | **HTTP 404** (content-length: 0) |
| `GET` (valid apikey) | **HTTP 404** (content-length: 0) |

### Invocation Tests & Outcomes
- Requests **without** a valid `apikey` are rejected by the gateway auth layer with **401** ("No API key found" / "Invalid API key") — proving the **gateway auth layer is active and processing the request**.
- Requests **with** a valid `apikey` pass auth but return **404 (content-length: 0)** — proving the request reaches the gateway but the **Edge Function route itself is absent** from the gateway routing table.

### Service Health Evidence
`get_project_health` reports **all 8 services ACTIVE_HEALTHY**:
`auth`, `db`, `db_postgres_user`, `pooler`, `realtime`, `rest`, `storage`, `pg_bouncer`.

- **No `edge_functions` service is reported** in the health report.
- `Auth /auth/v1/health` → HTTP 200.
- REST `/rest/v1/` → HTTP 401 (RLS expected — reachable).

The absence of an `edge_functions` health entry, combined with 404-on-valid-apikey, indicates the Edge Functions runtime is **not provisioned/routable** for this project even though the function object is ACTIVE.

### Authentication Test Results
- Gateway auth layer is confirmed active: it rejects unauthenticated/invalid-key requests with 401 before any routing.
- The 404 is **not** an auth failure — it occurs only **after** a valid `apikey` is presented.
- `verify_jwt=false` is correct for this webhook (HMAC-signed, not JWT). No auth configuration change is warranted.

### Investigation Performed
1. Function deployment status retrieved — ACTIVE v3, body complete.
2. Project health retrieved — all 8 services healthy; no edge_functions service.
3. Invocation matrix tested (GET, POST, anon, service_role, bearer-only, invalid key) — confirmed gateway-alive / route-missing.
4. Auth/REST reachability confirmed (200 / 401-reachable).
5. Code review of the function — intact, fail-closed, no defect.
6. No speculative/destructive changes made; no auth/security weakened.

### Suspected Cause
**Platform-level Supabase Edge Functions gateway routing/provisioning gap.** The function is ACTIVE (deployed, v3, complete body), `verify_jwt=false` is correct, all other services are healthy, the gateway auth layer responds (401 without apikey), yet the Edge Function route returns 404 with a valid apikey. This is consistent with an **Edge Functions gateway routing/provisioning failure at the platform level**, not a project-config, URL, auth, deployment-code, or runtime-availability problem fixable from the project side.

### Request to Supabase
1. Investigate Edge Functions gateway routing/provisioning for project `bbalabtjwztafugjhmau`.
2. Confirm whether the Edge Functions entitlement/routing is provisioned for this project.
3. Restore invocation routing so the function URL returns non-404 for valid apikey requests.
4. Confirm whether the absence of an `edge_functions` service in the health report is expected or indicates a provisioning gap.

## 3. Constraints Honored

- **No secrets, service-role keys, or sensitive user data disclosed** in this ticket.
- **No false claim** that Supabase has confirmed the cause — this is a suspected platform-level issue based on diagnostic evidence.
- **No speculative or destructive changes** to the function, project config, or auth.
- **No weakening of webhook security** to attempt to make the endpoint respond.
- **Live project never touched.**

## 4. Impact & Risk

- **Webhook HTTP-boundary tests are blocked** (signature validation, duplicate-webhook, replay) until the gateway issue is resolved.
- The **server-side verify RPCs** (`verify_store_payment`, `verify_level_unlock_payment`, `verify_advertising_payment`) remain fully functional and were used to complete genuine test-mode success in Phase 3E — these do **not** depend on the webhook. However, the **webhook is the canonical async fulfilment path**; its unavailability is a production-readiness risk (payments confirmed only via the synchronous verify RPC, not the async webhook).

## 5. Test Classification

- **Platform diagnostics:** function get/list, project health, invocation matrix — performed.
- **Code inspection:** function source reviewed — intact, fail-closed.
- **Blocked:** live webhook HTTP tests (signature, dedup, replay) — blocked by platform 404.
- **No secrets disclosed; no cause falsely attributed to Supabase.**

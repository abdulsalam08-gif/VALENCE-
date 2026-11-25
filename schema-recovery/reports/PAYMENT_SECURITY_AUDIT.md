# VALENCE — PAYMENT SECURITY AUDIT & HARDENING (PHASE 2)

**Date:** 2026-11-18
**Scope:** All payment-related flows — Paystack integration, payment verification, payment state management, payment RPCs, Edge Functions, webhooks, and entitlement delivery.
**Live DB:** `gdgeogzmrvxtwdqtlwbu` — **NEVER MODIFIED.** All fixes implemented in codebase/scratch only.
**Scratch DB:** `bbalabtjwztafugjhmau` — used for fix validation.

---

## 1. Payment Architecture Map

VALENCE processes payments through **five distinct flows**, each with a create-then-verify lifecycle. All payment state transitions to `paid`/`succeeded`/`active` happen **server-side** after a Paystack transaction-verify call (except the now-fixed bypass — see §4).

| # | Flow | Create step | Verify step | Entitlement granted on success |
|---|------|-------------|-------------|-------------------------------|
| 1 | **Store order (Edge Function)** | `store-checkout` Edge Function → `pending` order + order_items | `store-verify-payment` Edge Function → marks `paid`, creates `payments` + `receipts` | Order fulfillment |
| 2 | **Store order (RPC)** | `create_store_order` RPC → `pending` order | `verify_store_payment` RPC → marks `paid`, creates `payments` + `receipts` | Order fulfillment |
| 3 | **Level/tuition unlock** | `create_level_unlock_payment` RPC → `payment_transactions` row | `verify_level_unlock_payment` RPC → marks `successful`, inserts `student_fee_unlocks` + `payment_receipts`; `enroll_tuition` gated by `has_unlocked_level` | Tuition access + exam-level unlocking |
| 4 | **Advertising** | `create_advertising_payment` RPC → `advertising_payments` `pending` + sets campaign `total_amount_ngn` | `verify_advertising_payment` RPC → marks payment `succeeded`, campaign `active` | Ad campaign activation |
| 5 | **Webhook** | `handle_paystack_webhook` RPC (DB function only) | — | (never operationally configured — see §5) |

**Frontend clients:**
- `src/lib/paystack.js` — Paystack InlineJS v2 SDK loader; `openPaystackCheckout()`, `generatePaymentReference()`, `getPaystackPublicKey()` (public key only via `VITE_PAYSTACK_PUBLIC_KEY`). Success callback routes to server.
- `src/lib/payments.js` — tuition/level-unlock engine; calls `resolve_examination_level`, `create_level_unlock_payment`, `verify_level_unlock_payment`, `enroll_tuition`, `fetch_my_payment_receipts`.
- `src/lib/storeOrders.js` — store client; calls `create_store_order`, `verify_store_payment`; `confirmStorePayment()` retry loop.
- `src/lib/advertising.js` — ad campaign client; calls `create_advertising_payment`, `verify_advertising_payment`, `manage_advertising_campaign`, `bookAdCampaign()`.

**Key DB tables (migration `06_payments_store_tables.sql`):** `payments`, `receipts`, `payment_transactions`, `advertising_payments`, `paystack_webhook_events`, `orders`, `order_items`, `student_fee_unlocks`, `advertising_campaigns`.
**Secrets:** `app_secrets.paystack_secret_key` (DB, `app_secrets_service_role_only` policy); Edge Functions read `PAYSTACK_SECRET_KEY` env var.

**Caller routing note:** StorePage.jsx uses the **RPC path** (`confirmStorePayment` → `verify_store_payment`), NOT the `store-verify-payment` Edge Function. The Edge Function is a secondary/unused path but is still a valid attack surface.

---

## 2. Payment Vulnerability Findings

### CRITICAL — Paystack verification bypass when secret key is unavailable

**Summary:** Three of four payment-verification paths contained a **client-callback fallback** that, when the Paystack secret key was absent/invalid, marked a payment as paid/successful based solely on the **frontend's callback** — with **no independent server-side Paystack verification**. An attacker could trigger this path and obtain paid entitlements for free.

**Root cause:** The fallback design treated "no secret configured" as "accept the client's claim of payment" (`server_verified: false`, `verification_mode: 'client_callback'`). This is a classic fail-open vulnerability: the absence of a required verification capability degraded to trusting untrusted client input.

**Affected paths:**
1. **`verify_store_payment` RPC** (`12_functions.sql`) — fallback marked order `paid`, created `payments` + `receipts`.
2. **`verify_advertising_payment` RPC** (`12_functions.sql`) — fallback marked payment `succeeded`, campaign `active`.
3. **`store-verify-payment` Edge Function** (`functions/store-verify-payment/index.ts`) — when `PAYSTACK_SECRET_KEY` env absent, skipped Paystack API verify and marked order paid from client callback.
4. **`verify_level_unlock_payment` RPC** — **SAFE** (already fails closed). Not affected.

**Severity:** CRITICAL. Direct, unauthenticated path to free entitlement acquisition across store, advertising, and tuition/exam-unlock flows.

### HIGH — Paystack webhooks not operationally configured

**Summary:** A sound webhook handler RPC exists (`handle_paystack_webhook`, line 1428), but **no operational webhook endpoint** is configured. See §5.

### MEDIUM — Secret storage inconsistency between RPCs and Edge Functions

**Summary:** RPCs read the secret from `app_secrets.paystack_secret_key` (DB); the Edge Function reads `PAYSTACK_SECRET_KEY` env var. Two independent sources mean the bypass conditions differ across paths (e.g., DB secret set but env unset, or vice versa). This inconsistency materially worsened the bypass risk. See §9.

### LOW — No refund logic in any path

**Summary:** No refund/reversal logic found in any payment function or Edge Function. Not a vulnerability per se, but a functional gap relevant to payment safety.

---

## 3. Severity Classification

| Finding | Severity | Rationale |
|---------|----------|-----------|
| Paystack verification bypass (3 paths) | **CRITICAL** | Direct path to obtain paid entitlements without payment; exploitable by any authenticated user with minimal knowledge. |
| Webhooks not operationally configured | **HIGH** | Async payment confirmation is unavailable; all payment confirmation depends on client-initiated retry-loop verification, increasing reliance on the (now-fixed) verify paths and leaving a gap if the client never calls verify. |
| Secret storage inconsistency | **MEDIUM** | Operational fragility; inconsistent fail behavior across paths if secrets are configured in only one source. |
| No refund logic | **LOW** | Functional gap, not a security hole. |

---

## 4. Paystack Verification Analysis

### 4.1 Verification mechanism

All verify paths call Paystack's server-side transaction-verify API:
```
GET https://api.paystack.co/transaction/verify/{reference}
Authorization: Bearer <secret>
```
The response is validated for: `status == "success"/"completed"`, `reference` match, `amount` match (×100, Paystack uses kobo). Ownership is enforced by scoping the lookup to `auth.uid()` → profile.

### 4.2 Verification lifecycle (server-authoritative design)

1. Create step records a `pending` payment/order/transaction.
2. Client initiates Paystack checkout (public key only on frontend).
3. On success callback, client calls a verify function with `(id, reference, amount)`.
4. Verify function:
   - Confirms ownership (profile matches `auth.uid()`).
   - Checks amount/reference match.
   - **If already paid** → idempotent return.
   - **If secret configured** → issues async `pg_net` HTTP job to Paystack, returns `verifying`; a retry-loop polls `net._http_response` until completion, then validates and transitions state.
   - **If secret missing/invalid** → **(FIXED)** returns an error, refuses to transition.

### 4.3 The bypass (pre-fix)

Three paths had a fallback that, when the secret was unavailable, **skipped the Paystack API call entirely** and transitioned the payment to paid/succeeded directly from the client-supplied reference — with `server_verified: false`. This meant:
- No independent confirmation that Paystack recorded a successful charge.
- Any user could fabricate a callback with a matching reference and receive the entitlement.

### 4.4 Fixes implemented (codebase/scratch only — NOT applied to live)

**Fix 1 — `verify_store_payment` RPC** (`12_functions.sql`): Replaced the client-callback fallback block with a fail-closed `RETURN jsonb_build_object('error', 'Paystack is not configured server-side. Payment cannot be verified without the Paystack secret key.')` when `app_secrets.paystack_secret_key` is missing or `<10` chars. The `payments`/`receipts`/`orders` paid-transition from the fallback was removed entirely.

**Fix 2 — `verify_advertising_payment` RPC** (`12_functions.sql`): Replaced the fallback (which marked payment `succeeded` + campaign `active`) with the same fail-closed `RETURN error` when the secret is missing.

**Fix 3 — `store-verify-payment` Edge Function** (`functions/store-verify-payment/index.ts`): Added a fail-closed guard — if `PAYSTACK_SECRET_KEY` env is absent, return HTTP 503 `'Paystack server-side verification is not configured...'` **before** any payment-state transition. Paystack server-side verification is now mandatory.

**Fix 4 (none needed) — `verify_level_unlock_payment` RPC**: Already fails closed when the secret is missing. Unchanged.

**Design principle of all fixes:** "No secret configured" is now treated as **refuse**, not **accept client claim**.

### 4.5 Phase 1B completeness gap (closed)

Five payment-critical functions called by the frontend were **missing** from the Phase 1B recovered function set:
- `create_level_unlock_payment`
- `create_store_order`
- `fetch_my_payment_receipts`
- `fetch_my_tuition_enrolments`
- `resolve_examination_level`

All confirmed to exist on live DB. Definitions retrieved **read-only** and captured in the new supplement file `12b_payment_functions_supplement.sql`. `create_level_unlock_payment` and `create_store_order` were reviewed and confirmed **SAFE** (they only create `pending` rows — they never mark paid). The three fetch/resolve functions are read-only. This closes the audit's completeness gap: every function referenced by the payment flows is now captured.

---

## 5. Webhook Analysis

### 5.1 Webhook handler exists but is NOT operationally configured

A webhook handler RPC exists: `handle_paystack_webhook` (`12_functions.sql`, line 1428). **However, it is a database function — not an operational endpoint.**

**Findings:**
- **No Edge Function** in `valence/functions/` or `supabase/functions/` exposes webhook reception to Paystack.
- **No webhook URL is registered** in Paystack's dashboard to point at a Supabase/Deno endpoint.
- Therefore **`charge.success` (and all other Paystack events) will never arrive** through this handler. The webhook path is dead code in the current deployment.

### 5.2 Webhook handler implementation quality (theoretical)

The handler implementation is **sound**:
- Reads secret from `app_secrets`, computes `hmac(p_body, secret, 'sha512')` hex, compares to `p_signature`.
- Deduplicates via `paystack_webhook_events.event_id` (idempotency).
- Handles `charge.success`/`charge.failed`, updating `payment_transactions`.

### 5.3 Implication

Because webhooks are not operationally configured, **all payment confirmation currently depends on the client-initiated retry-loop** (`confirmStorePayment()` etc.). This is acceptable *only* because:
1. The verify functions are now fail-closed (Fixes 1–3), so the client must complete the loop to receive entitlements.
2. The client retry loop will poll `pg_net` for the verify-job result.

**However**, this creates a dependency on the client calling verify. If a client abandons the flow, the payment may remain `pending` indefinitely (no webhook-driven catch-up). Configuring the webhook endpoint is recommended (§9).

### 5.4 Duplicate / out-of-order webhook handling

The handler's `event_id` deduplication provides idempotency for repeated events. Out-of-order handling relies on state checks (`IF v_order.status = 'paid'` → idempotent return). The implementation is reasonable but is moot until an endpoint is configured.

---

## 6. Entitlement Security Analysis

Entitlements are granted **server-side only**, gated by payment state:

| Entitlement | Gate |
|-------------|------|
| Store order fulfillment | `orders.status = 'paid'` (set only after verified payment) |
| Tuition access + exam-level unlocking | `student_fee_unlocks.payment_status` set only by `verify_level_unlock_payment` after Paystack verification; `enroll_tuition` gated by `has_unlocked_level` (line 118) checking `student_fee_unlocks` |
| Ad campaign activation | `advertising_campaigns.status = 'active'` set only by `verify_advertising_payment` after Paystack verification |

**Attack surface analysis:**
- **Manipulating frontend requests:** The frontend can only *initiate* verify; it cannot set state directly. All state transitions are server-side in RPCs/Edge Functions. ✅
- **Manipulating DB payloads:** A user cannot write to `orders`, `payments`, `receipts`, `student_fee_unlocks`, or `advertising_payments` due to row-level-security policies (Phase 1C verified 63 policy tables). ✅
- **Manipulating transaction references:** The verify functions match the submitted reference against the stored `paystack_reference` AND validate it against Paystack's response. A forged reference fails the Paystack API match. ✅ (pre-fix, the fallback skipped this — now fixed.)
- **Manipulating RPC calls:** RPCs enforce ownership via `auth.uid()` → profile scoping. A user cannot verify another user's payment. ✅

**Conclusion:** With the fixes applied, entitlements cannot be obtained by manipulating frontend requests, DB payloads, references, or RPC calls. The pre-fix bypass was the single entitlement-scoping hole, now eliminated.

---

## 7. Proposed / Implemented Fixes

All fixes are **implemented in the codebase** (recovery migration files + Edge Function source). **NOT applied to the live database.** No live objects were modified.

### Fix 1 — `verify_store_payment` RPC (fail-closed)
- **File:** `valence/schema-recovery/proposed-migrations/12_functions.sql`
- **Vulnerability:** Client-callback fallback marked order `paid` without Paystack verification when secret missing.
- **Fix:** Removed fallback; added `RETURN jsonb_build_object('error', ...)` when `app_secrets.paystack_secret_key` missing/`<10`.
- **Functionality preserved:** Legitimate path (secret present) still issues `pg_net` verify job and transitions on success.

### Fix 2 — `verify_advertising_payment` RPC (fail-closed)
- **File:** `valence/schema-recovery/proposed-migrations/12_functions.sql`
- **Vulnerability:** Fallback marked payment `succeeded` + campaign `active` without verification.
- **Fix:** Same fail-closed `RETURN error` when secret missing.
- **Functionality preserved:** Legitimate path unchanged.

### Fix 3 — `store-verify-payment` Edge Function (fail-closed guard)
- **File:** `valence/functions/store-verify-payment/index.ts`
- **Vulnerability:** Skipped Paystack verify and marked order paid from client callback when `PAYSTACK_SECRET_KEY` env absent.
- **Fix:** Added guard returning HTTP 503 before any state transition when env secret absent.
- **Functionality preserved:** Legitimate path (env present) unchanged.

### Fix 4 — Phase 1B completeness supplement
- **File:** `valence/schema-recovery/proposed-migrations/12b_payment_functions_supplement.sql`
- **Purpose:** Captures 5 frontend-called payment functions missing from Phase 1B recovery (retrieved read-only from live). Ensures the migration package is complete and the audit covers all payment code.

### No other changes
No unrelated features, auth logic, frontend logic, or user data were modified. Live DB untouched.

---

## 8. Tests Performed and Results

All tests executed on **scratch DB `bbalabtjwztafugjhmau`** (isolated testing environment). Live DB untouched.

### Test 1 — Fix 1: `verify_store_payment` fail-closed (no secret)
- **Setup:** Test user/profile + pending order (5000 NGN). No `paystack_secret_key` in `app_secrets`.
- **Call:** `verify_store_payment(order_id, 'FAKE-REF-123', 5000)`.
- **Result:** ✅ Returned `{"error": "Paystack is not configured server-side. Payment cannot be verified without the Paystack secret key."}`. Order remained `pending`. No `payments` row. No `receipts` row.

### Test 2 — Fix 2: `verify_advertising_payment` fail-closed (no secret)
- **Setup:** Test advertiser + campaign + pending `advertising_payments` (10000 NGN). No secret.
- **Call:** `verify_advertising_payment(payment_id, 'FAKE-ADP-REF', 10000)`.
- **Result:** ✅ Returned the same fail-closed error. Payment remained `pending`. Campaign remained `pending_payment`. Not activated.

### Test 3 — `verify_level_unlock_payment` fail-closed (no secret)
- **Setup:** Test `payment_transactions` row (25000 NGN). No secret.
- **Call:** `verify_level_unlock_payment(txn_id, 'FAKE-TXN-REF', 25000)`.
- **Result:** ✅ Returned `{"error": "Paystack is not configured server-side."}`. Transaction remained `pending`. No `student_fee_unlocks` row. (Confirms the already-safe path remains safe.)

### Test 4 — Fix 1 positive path (secret present) — functional preservation
- **Setup:** Same order. Inserted fake secret `sk_test_fake_secret_value_12345` into `app_secrets`.
- **Call:** `verify_store_payment(order_id, 'FAKE-REF-456', 5000)`.
- **Result:** ✅ Returned `{"status": "verifying", "message": "Paystack verification in progress. Retrying...", "order_id": ...}`. Order remained `pending` (not prematurely paid). A `pg_net` verify job was issued. **Confirms the legitimate server-side verification flow is preserved and the client-callback shortcut is eliminated.**

### Test 5 — Edge Function fix (code review)
- **Method:** Code review of `functions/store-verify-payment/index.ts`.
- **Result:** ✅ Guard confirmed: HTTP 503 returned before any payment-state transition when `PAYSTACK_SECRET_KEY` absent. (Edge Functions require a runtime environment to execute end-to-end; the guard logic was verified by inspection. Full runtime invocation not possible in this DB-only scratch environment — see §9.)

### Tests not completable
- **End-to-end Edge Function runtime test** of `store-verify-payment` (requires a deployed Supabase Edge Function runtime with `PAYSTACK_SECRET_KEY` env; verified by code inspection only).
- **Real Paystack API verification** (prohibited — no real payments, no live secret retrieval). The `pg_net` job in Test 4 would return a 401 against Paystack with a fake secret; the job-completion/validation branch is exercised only when a real secret is configured, which is out of scope per safety rules.

---

## 9. Remaining Risks

1. **Secret storage inconsistency (MEDIUM).** RPCs read `app_secrets.paystack_secret_key` (DB); Edge Functions read `PAYSTACK_SECRET_KEY` env. **Recommendation:** Centralize on one source (env vars are the Supabase-recommended practice for secrets) and remove the DB secret, OR ensure both are always set together. This prevents divergent fail behavior across paths.

2. **Webhooks not operationally configured (HIGH).** The webhook handler RPC is sound but unreachable. **Recommendation:** Deploy a `handle-paystack-webhook` Edge Function endpoint, register the webhook URL in Paystack, and ensure signature verification uses the secret. This provides catch-up confirmation for payments where the client retry loop is interrupted.

3. **No refund/reversal logic (LOW).** No path handles refunds. **Recommendation:** Implement refund handling if refunds are a product requirement.

4. **Edge Function runtime untested end-to-end.** The `store-verify-payment` fix was verified by code inspection; a runtime test requires a deployed environment. **Recommendation:** After deployment, test the 503 path and the normal verify path in the Edge Function runtime.

5. **No real-Paystack integration test.** Per safety rules, no real payments were made. The `pg_net` verify-job completion branch is untested against the live Paystack API. **Recommendation:** Perform a controlled test-mode Paystack transaction against a staging deployment to validate the full verify-job → entitlement flow before accepting real payments.

---

## 10. Recommendation: Is VALENCE Safe to Accept Real Payments?

### Conditional YES — with required actions before going live.

**The critical vulnerability is fixed in the codebase.** With Fixes 1–3 applied, no payment path can be marked paid/successful/active without server-side Paystack verification. The single critical entitlement-scoping hole is eliminated, and all four verification paths now fail closed when the secret is unavailable.

**Before accepting real payments, the following MUST be completed:**

1. **Apply Fixes 1–3 to the live deployment** (after separate approval — per safety rules, not applied yet):
   - Update `verify_store_payment` and `verify_advertising_payment` RPCs in `12_functions.sql`.
   - Update the `store-verify-payment` Edge Function source.

2. **Centralize secret storage** — resolve the DB-vs-env inconsistency so both RPC and Edge Function paths use the same secret source. Ensure the secret is never exposed (it is already behind `app_secrets_service_role_only` / env-var scoping).

3. **Configure the Paystack webhook endpoint** — deploy `handle-paystack-webhook` as an Edge Function, register the URL in Paystack, and verify signature handling end-to-end in test mode.

4. **Perform a controlled test-mode validation** — run a real (test-key) Paystack transaction through the full flow on a staging deployment to confirm: checkout → verify-job → entitlement grant, and the fail-closed 503/error paths when the secret is absent.

5. **Verify the Edge Function runtime** — confirm the `store-verify-payment` 503 guard and normal path work in the deployed runtime.

**Verdict:** VALENCE is **not currently safe to accept real payments** as the live DB stands (the critical bypass is still present in the deployed RPCs/Edge Function). **The recovered migration package + Edge Function fix constitute a ready-to-deploy hardening set.** Once the fixes are applied to the live deployment (with the above pre-launch checks), VALENCE's payment flows are structurally sound: server-authoritative verification, ownership-scoped state transitions, RLS-protected entitlement tables, and fail-closed behavior. 

**Live DB was never modified during this audit.** All fixes live in:
- `valence/schema-recovery/proposed-migrations/12_functions.sql` (Fixes 1, 2)
- `valence/functions/store-verify-payment/index.ts` (Fix 3)
- `valence/schema-recovery/proposed-migrations/12b_payment_functions_supplement.sql` (completeness supplement)

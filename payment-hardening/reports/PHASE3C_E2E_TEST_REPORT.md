# PHASE 3C — E2E TEST REPORT

**Project:** VALENCE payment architecture — Phase 3C (staging only)
**Staging project:** `bbalabtjwztafugjhmau`
**Live project:** `gdgeogzmrvxtwdqtlwbu` — **NOT touched**
**Date:** 2026-11-25

## Test Mode Distinction

**Genuine Paystack test-mode transactions were executed** against the real Paystack test API (`https://api.paystack.co`, `domain: test`). No Paystack API response was injected, mocked, or simulated via `net._http_response` manipulation. All Paystack calls were real, made via `pg_net` with the verified test secret (referenced by name, never printed).

---

## 1. Store Flow — Real Test-Mode Transactions

### 1.1 Real Paystack API calls executed

| Step | Real Paystack call | Result | Evidence |
|------|--------------------|--------|----------|
| Initialize (txn 1) | `POST /transaction/initialize` (ref `ST3C-19E4B55F`, 500000 kobo) | HTTP 200, `"Authorization URL created"`, reference confirmed | Real Paystack response |
| Verify (txn 1) | `GET /transaction/verify/ST3C-19E4B55F` | HTTP 200, `"Verification successful"`, `domain:test`, status `abandoned`, amount 500000, currency NGN | Real Paystack response |
| Initialize (txn 2) | `POST /transaction/initialize` (ref `ST3C-28971735`) | HTTP 200, `"Authorization URL created"` | Real Paystack response |
| Simulate | `POST /transaction/simulate` | **HTTP 404** (endpoint unavailable on this API version) | Real Paystack response |
| Verify (txn 2) | `GET /transaction/verify/ST3C-28971735` | HTTP 200, status `abandoned` | Real Paystack response |

### 1.2 Store flow validation points (15-step list)

| # | Validation point | Method | Result | Pass/Fail |
|---|------------------|--------|--------|-----------|
| 1 | Order creation | Direct INSERT (see note) | Order `70000001` created, `pending`, total 5000 NGN | **PASS** |
| 2 | Payment reference generation | Real Paystack initialize | Real reference `ST3C-28971735` returned by Paystack | **PASS** |
| 3 | Checkout initiation | Real Paystack initialize | `authorization_url` created (`checkout.paystack.com/...`) | **PASS** |
| 4 | Paystack test-mode transaction | Real initialize | Transaction created, `domain: test` | **PASS** |
| 5 | Payment verification request | Real `GET /transaction/verify/...` | Real HTTP 200 verify call | **PASS** |
| 6 | Verification response | Real Paystack response | `"Verification successful"`, full transaction data | **PASS** |
| 7 | Reference validation | RPC validates `data.reference` vs `p_reference` | Reference `ST3C-28971735` matched | **PASS** |
| 8 | Amount validation | RPC validates `data.amount` (kobo) vs `total_ngn*100` | 500000 kobo = 5000 NGN × 100 ✅ | **PASS** |
| 9 | Currency validation | RPC validates `data.currency` = NGN | NGN ✅ | **PASS** |
| 10 | Order status update → paid | Requires transaction `success` | **BLOCKED** — see §2 | N/A (blocked) |
| 11 | Payment record creation | Requires success | **BLOCKED** — see §2 | N/A (blocked) |
| 12 | Receipt creation | Requires success | **BLOCKED** — see §2 | N/A (blocked) |
| 13 | Entitlement/fulfilment delivery | Requires success | **BLOCKED** — see §2 | N/A (blocked) |
| 14 | Duplicate verification protection | Idempotent RPC (already-paid path) | Validated in Phase 3B (simulated); success-path idempotency not reachable without a success txn | PARTIAL |
| 15 | Recovery from interrupted checkout | `verifying` state | Validated in Phase 3B (simulated); real `verifying` state observed (job issued) | PARTIAL |

**Note on order creation:** The `create_store_order` RPC could not be used because of a **pre-existing staging schema drift** — the RPC references `products.examination_level_id`, which does not exist on the staging `products` table (`ERROR: 42703: column "p.examination_level_id" does not exist`). This is outside Phase 3C's scope (no unrelated feature modification). The order was created via a direct `INSERT` into `orders` + `order_items`, which is a valid order-creation step for E2E.

## 2. Success-Path Blocker (external, not a code defect)

The store flow's success path (order → paid, payment, receipt) **cannot be completed server-side** in Paystack test mode:

- After `initialize`, a test transaction is created with status `pending`, then moves to `abandoned` if not completed.
- Completing a payment to `success` in test mode requires **browser-based test-card entry** through the `checkout.paystack.com` authorization URL.
- The server-side `/transaction/simulate` endpoint (the programmatic way to simulate a success outcome) returned **HTTP 404** consistently, even on a fresh pending transaction — it is **unavailable** on this Paystack API version.

**Per the task constraint ("Do not simulate the Paystack API response"; "Do not claim genuine E2E validation if the API response was injected or mocked"), a mocked success response was NOT injected.** The success-path finalization is therefore reported as **blocked by a Paystack test-mode external constraint**, not validated.

## 3. Real Failure-Path Validation (genuine test-mode)

Although the success path is blocked, the **failure/rejection paths were genuinely validated with real Paystack test-mode transactions**:

| Test ID | Scenario | Real Paystack response | RPC outcome | Pass/Fail |
|---------|----------|------------------------|-------------|-----------|
| T-ST-REAL-01 | Verify an **abandoned** real transaction (`ST3C-28971735`) | HTTP 200, `status:true`, `data.status:"abandoned"` | `{"error":"Paystack transaction not successful: abandoned"}`; order left `pending`, 0 payments, 0 receipts | **PASS** |
| T-ST-REAL-02 | Verify a **non-existent** reference (`ST3C-NOPE-9999`) | HTTP 400, `"Transaction reference not found."` (`transaction_not_found`) | `{"error":"Paystack verification failed: Transaction reference not found."}` | **PASS** |

**Security property confirmed:** No unconfirmed (abandoned/not-found) payment granted access — the order remained `pending` with no payment or receipt created.

## 4. Major Defect Found & Fixed (via real E2E)

**Defect:** `verify_store_payment` and `verify_level_unlock_payment` used `net.http_post` to call Paystack's **verify** endpoint, but Paystack's verify endpoint is **GET-only**. Real verification therefore returned **HTTP 404** (routing rejection of POST), so no real verification could ever succeed.

**Evidence:**
- Direct `net.http_get` to `GET /transaction/verify/<ref>` → **HTTP 200** (works).
- The RPC's `net.http_post` to the same endpoint → **HTTP 404** (fails).
- `verify_advertising_payment` already used `net.http_get` (correct) — confirming the inconsistency.

**Fix applied** (staging, `12_functions.sql`):
- `verify_store_payment`: `net.http_post(...)` → `net.http_get(url, '{}'::jsonb, headers, 30000)`.
- `verify_level_unlock_payment`: same fix.

**Re-test after fix:** The RPC's verify call now returns a real **HTTP 200** verify response (job 40), and the abandoned transaction is correctly rejected (T-ST-REAL-01). This defect was **invisible in Phase 3B's simulated tests** (which injected responses) and was exposed only by genuine test-mode E2E.

## 5. Other Flows (B/C/D)

- **Advertising, Level-unlock, Tuition flows:** Not re-tested against real Paystack test mode in Phase 3C. The `verify_advertising_payment` RPC already uses `http_get` (correct). `verify_level_unlock_payment` was fixed to `http_get` but its real success-path requires a completed test payment (same blocker as the store flow). Per the task, full integration testing is **not claimed** when only the store flow's real paths were exercised.

## 6. Conclusion

- **Genuine Paystack test-mode transactions were executed** (initialize, verify — all real, `domain: test`).
- Real failure/rejection paths **validated** (abandoned + not-found), confirming no unconfirmed payment grants access.
- A **real defect (POST vs GET on the verify endpoint)** was found via genuine E2E and **fixed** in `verify_store_payment` and `verify_level_unlock_payment`.
- The **success-path finalization is blocked** by Paystack test-mode requiring browser-based test-card completion (`/transaction/simulate` unavailable, HTTP 404). This was **not** faked with a mocked response.
- Flows B/C/D were **not** validated against real Paystack transactions in Phase 3C.

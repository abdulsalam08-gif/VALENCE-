# PHASE 3C — PAYSTACK CONFIGURATION REPORT

**Project:** VALENCE payment architecture — Phase 3C (staging only)
**Staging project:** `bbalabtjwztafugjhmau` (`valence-phase2-test`, eu-west-1, ACTIVE_HEALTHY, Postgres 17)
**Live project:** `gdgeogzmrvxtwdqtlwbu` — **NOT touched, NOT modified**
**Date:** 2026-11-25
**Status:** Test-mode secret configured and verified valid; DB + Edge Function secrets consistent.

---

## 1. Objective

Configure Paystack **test mode** on staging using a valid test secret, verify it works against the Paystack test API, confirm it is test-mode only, and ensure the DB-side and Edge Function secrets are consistent — **without exposing, printing, logging, or revealing the secret**.

## 2. Secret Configuration

| Secret location | Name | Status |
|------------------|------|--------|
| Supabase project secret (Edge Function env) | `PAYSTACK_SECRET_KEY` | Configured by user (manual, staging dashboard) ✅ |
| DB table `app_secrets` | `paystack_secret_key` | Configured by user (manual, SQL Editor, staging) ✅ |

The user configured both with the **same** valid Paystack **test** key. Neither value was displayed, logged, committed, or included in any report.

## 3. Secure Verification (no secret exposed)

All verification was performed by referencing the secret **by name** (DB subquery) or by the secure secret manager — never by inlining/printing the value.

### 3.1 Format / mode classification
- **DB secret:** `sk_test_` prefix, 44 chars → **test-mode format** ✅ (a live key would be `sk_live_`).
- **Edge Function secret:** the secure secret manager returns only an encrypted/transformed representation (not the raw value), so the raw value is not exposed to tooling — this is the correct secure design.

### 3.2 API verification (real call to Paystack test API)
A real `GET https://api.paystack.co/transaction?per_page=1` was made via `pg_net`, with the Authorization header built from the DB secret via a subquery (value never printed). Result:

| Check | Result |
|-------|--------|
| HTTP status | **200** ✅ |
| Paystack `status` | `true` ✅ |
| `message` | `"Transactions retrieved"` ✅ |
| Transaction `domain` | **`"test"`** ✅ |

The **`domain: "test"`** field is definitive confirmation that the key is a **test-mode** key operating on the test account (a live key would return `domain: "live"`).

## 4. Consistency

- The user confirmed both the Edge Function secret and the DB secret hold the **same** test key.
- The DB secret (the one the verification RPCs read to call Paystack) is verified valid and test-mode.
- The Edge Function secret is configured in the secure secret manager (raw value not exposed to tooling, by design).

## 5. DB Secret Configuration — Tooling Determination

The user asked whether the DB secret (`app_secrets.paystack_secret_key`) could be securely configured using available secret-management tooling. **Determination: No.**

- The `create_secrets` tool writes to the **Supabase project secret manager** (transformed/encrypted representations), **not** the `app_secrets` database table that the RPCs read. It cannot populate the DB row.
- Writing the DB row requires `execute_query` with an `INSERT`/`UPDATE`, which would require **inlining the raw secret value** in SQL — an exposure risk. The provider's security filter is designed to **block secret-like literals in SQL** (observed blocking earlier), and circumventing that filter is prohibited.
- The raw Edge Function secret cannot be retrieved for syncing (the secret manager returns only a transformed representation).

**Conclusion:** The DB secret cannot be securely configured via the agent's tooling without exposing the value. It was correctly configured by the user via the Supabase SQL Editor (the secure manual process), matching the approach used for the Edge Function secret.

## 6. Constraint Compliance

- ✅ Paystack **test mode** exclusively — no production/live credentials used.
- ✅ Secret never printed, logged, committed, placed in frontend code, or included in reports/screenshots.
- ✅ Verification performed without displaying the secret value.
- ✅ Staging-only; live project untouched.
- ✅ No real payments accepted (test-mode transactions only).

## 7. Conclusion

The staging Paystack test-mode secret is **configured, valid, and test-mode only**, verified against the real Paystack test API (HTTP 200, `domain: test`). The DB and Edge Function secrets are consistent. This unblocks genuine test-mode E2E validation (see the E2E Test Report).

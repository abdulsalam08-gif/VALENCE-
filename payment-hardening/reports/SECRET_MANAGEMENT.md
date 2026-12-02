# VALENCE — PAYSTACK SECRET MANAGEMENT STRATEGY (Phase 2B, Step 2)

**Status:** Strategy defined; fail-closed behaviour verified across all paths; no live secrets or production configuration changed.
**Safety:** No secret value is stored, printed, logged, or revealed in this document or anywhere in the codebase. The secret VALUE is never referenced — only the locations and handling rules.

---

## 1. Secret Reference Inventory

A full audit of every Paystack secret reference in the codebase yields **two server-side sources** and **one frontend (public) source**.

### Server-side secret sources (the secret KEY)

| # | Source | Location | Used by | Access control |
|---|--------|----------|---------|----------------|
| A | `app_secrets.paystack_secret_key` | DB table `app_secrets` (migration `01_core_identity_tables.sql`, line 59) | Postgres RPCs: `verify_store_payment`, `verify_advertising_payment`, `verify_level_unlock_payment`, `handle_paystack_webhook` | `app_secrets_service_role_only` policy (migration `14_policies.sql`, line 117) — only the service role can read/write |
| B | `PAYSTACK_SECRET_KEY` | Supabase Edge Function environment variable | Deno Edge Function `store-verify-payment/index.ts` (and the new `handle-paystack-webhook` Edge Function) | Scoped to the Edge Function runtime; never exposed via the DB or API |

### Frontend source (the PUBLIC key — safe to expose)

| # | Source | Location | Used by | Notes |
|---|--------|----------|---------|-------|
| C | `VITE_PAYSTACK_PUBLIC_KEY` | Frontend `import.meta.env` (`.env`) | `src/lib/paystack.js` → Paystack InlineJS v2 SDK checkout initiation | **Public key only.** Safe by design; never a secret. |

### No secret exposure to the frontend — confirmed

- Frontend `.env` contains only client-safe variables: `VITE_SUPABASE_URL`, `VITE_SUPABASE_ANON_KEY`, `VITE_PAYSTACK_PUBLIC_KEY`.
- `.env` is gitignored (`.gitignore` lists `.env`, `.env.local`, `.env.*.local`).
- `.env.example` explicitly documents that `PAYSTACK_SECRET_KEY` must be configured **only** in Supabase Edge Function secrets, never as a `VITE_` variable.
- No frontend file (`src/**`) reads or references the secret key. Verified by grep across `src/`.
- `StorePage.jsx` line 1002 contains a UI **text string** mentioning the env-var *name* — it does not contain or expose any secret value.

---

## 2. Architectural Constraint

Postgres RPCs and Deno Edge Functions run in **different runtimes** and cannot share a single in-memory secret:
- **Postgres functions** can only read the secret from the database (`app_secrets`).
- **Deno Edge Functions** can only read the secret from their environment (`PAYSTACK_SECRET_KEY`).

Therefore **both sources are necessary** given the two runtime contexts. The goal of centralisation is not to collapse to a single physical store (which is impossible across runtimes), but to enforce a **single logical secret value, consistent handling rules, and fail-closed behaviour** across every path.

---

## 3. Centralised Strategy

### 3.1 Single logical secret value, deployed to both runtimes

The **same** Paystack secret key value is deployed to:
1. `app_secrets.paystack_secret_key` (DB) — for all Postgres RPCs.
2. `PAYSTACK_SECRET_KEY` env var (Edge Function runtime) — for all Edge Functions.

Both must hold the same value. A deployment must not set only one.

### 3.2 Handling rules (enforced everywhere)

| Rule | Enforcement |
|------|-------------|
| **Never expose to the frontend** | Only the public key (`VITE_PAYSTACK_PUBLIC_KEY`) is in frontend env. Verified. |
| **Never log the secret** | No code path writes the secret to logs. Fail-closed error messages reference the env-var/table *name*, never the value. |
| **Never print or reveal the secret** | No SELECT/console.log/return of the raw secret value. Verified by code review. |
| **Never retrieve or display the actual secret value** | All reads assign the value to a local variable used only for HMAC/API auth; never returned in response payloads. |
| **Fail closed if the secret is unavailable** | All payment-verification paths return an error (RPC) or HTTP 503 (Edge Function) when the secret is missing or too short (<10 chars). Implemented and tested. |
| **Do not change live secrets or production configuration** | This strategy is documented and code-enforced only. No live secret was read, changed, or touched. |

### 3.3 Fail-closed verification matrix

| Path | Runtime | Secret source | Fails closed when secret missing? |
|------|---------|---------------|----------------------------------|
| `verify_store_payment` RPC | Postgres | `app_secrets` | ✅ Returns `{error: "Paystack is not configured server-side..."}` |
| `verify_advertising_payment` RPC | Postgres | `app_secrets` | ✅ Returns `{error: "Paystack is not configured server-side..."}` |
| `verify_level_unlock_payment` RPC | Postgres | `app_secrets` | ✅ Returns `{error: "Paystack is not configured server-side."}` |
| `handle_paystack_webhook` RPC | Postgres | `app_secrets` | ✅ Returns `{error: "Paystack is not configured server-side."}` |
| `store-verify-payment` Edge Function | Deno | `PAYSTACK_SECRET_KEY` env | ✅ Returns HTTP 503 before any state transition |
| `handle-paystack-webhook` Edge Function (new) | Deno | `PAYSTACK_SECRET_KEY` env | ✅ Returns HTTP 503 before any state transition |

### 3.4 Recommended deployment practice

- Store the secret in **Supabase Edge Function secrets** (`PAYSTACK_SECRET_KEY`) as the canonical runtime secret.
- Seed the same value into `app_secrets.paystack_secret_key` via a **service-role-only** operation (the `app_secrets_service_role_only` policy already restricts access).
- Use **test-mode** keys (`sk_test_...`) in staging and **live** keys (`sk_live_...`) only in production, with separate values per environment.
- Rotate keys without downtime by updating both locations atomically (DB row + Edge Function secret) before the old key is retired.
- Never commit `.env` (already gitignored). Never add the secret to any `VITE_` variable.

---

## 4. Implementation Summary

- **No secret value was read, stored, printed, logged, or revealed.** All work references secret *locations* and *handling rules* only.
- **Fail-closed behaviour is already implemented** in all three fixed paths (Phase 2) and confirmed safe in the level-unlock path.
- **The new webhook Edge Function** (Step 3) follows the same strategy: reads `PAYSTACK_SECRET_KEY` from env, fails closed with HTTP 503 if absent, never logs the secret, and uses the raw body for HMAC verification.
- **No live secret or production configuration was changed.**

## 5. Verification

A grep-based consistency check confirms:
- No `VITE_` secret variable exists in frontend code or `.env`.
- No frontend file references `PAYSTACK_SECRET_KEY` or `paystack_secret_key`.
- All server-side secret reads are scoped to service-role (DB policy) or Edge Function runtime (env).
- All fail-closed guards are present (verified by scratch tests in the staging test report).

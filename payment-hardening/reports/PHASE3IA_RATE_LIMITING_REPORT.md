# PHASE 3I-A — LOGIN RATE LIMITING REPORT

**VALENCE — Authentication brute-force & credential-stuffing mitigation**
**Project:** staging `bbalabtjwztafugjhmau` (`valence-phase2-test`). **Date:** 2026-11-18

## 1. Problem (from Phase 3I)
Phase 3I confirmed **no login attempt rate limit**: 35 rapid wrong-password attempts were all processed. Mitigation was blocked by the Phase 3F Supabase Edge Function 404 issue. This phase implements a robust, server-side solution.

## 2. Investigation — Infrastructure Options

| Option | Verdict |
|---|---|
| Supabase Edge Function (in-architecture) | **BLOCKED** — re-tested this phase: the `handle-paystack-webhook` Edge Function returns **404** at runtime even with a valid `apikey` header. Platform-level Edge runtime issue persists. Not usable. |
| GoTrue `password_verification_attempt` auth hook | **SELECTED** — the canonical, in-architecture mechanism. GoTrue calls this hook server-side on **every** password sign-in, before the password is verified. It is the only way to rate-limit the `/auth/v1/token` endpoint itself (covers direct API brute-force, not just the app UI). |
| Host the hook on Vercel | The hook needs a publicly-reachable HTTPS endpoint. Supabase Edge Functions are broken, so the hook is implemented as a **Vercel serverless Function** (`api/password-verification-hook.js`) — properly server-side, securely configured (HMAC-signed), and compatible with the existing auth architecture (it is the documented GoTrue hook contract, not a new auth system). |

## 3. Implementation

### 3.1 Counter store (staging DB) — `payment-hardening/migrations/21_phase3ia_login_rate_limit_store.sql`
- `valence_private.auth_login_attempts` — sliding-window attempt log (scope, key, outcome, timestamp).
- **RLS enabled** with a service-role-only policy (`p_login_attempts_service_only`) — end users cannot read/tamper with the counter.
- Two **SECURITY DEFINER RPCs** in `public` (exposed via `/rest/v1/rpc/`), **EXECUTE restricted to `service_role` only** (Supabase auto-grants to `anon`/`authenticated`; explicitly revoked):
  - `public.rl_count_attempts(scope, key, since)` → count in window.
  - `public.rl_record_attempt(scope, key, outcome)` → log an attempt.
- Verified: service key can call (record 204, count returns rows); anon key is **denied (401)**.

### 3.2 Hook — `api/password-verification-hook.js` (Vercel Function)
- Verifies the GoTrue HMAC signature (`x-gotrue-signature` = HMAC-SHA256 of the raw body, **timing-safe** comparison) **before** touching any counter; bad/missing signature → 401.
- Enforces **two independent signals** over a sliding window (default 15 min):
  - **Per-IP** (`RL_IP_MAX`, default 40) — mitigates distributed brute-force / credential-stuffing from one source.
  - **Per-account** (`RL_ACCOUNT_MAX`, default 8) — mitigates targeted brute-force against one account.
  - Either tripping → **429** block.
- **No permanent lockout**: window-based; blocks decay after the window elapses.
- Records every attempt (`allowed`/`blocked`) for **monitoring** (the counter table is the audit log).
- DB errors **fail open** (return 200) to avoid locking out legitimate users during a counter-store outage.
- Never trusts client-side counters; never weakens Supabase auth or JWT validation.

### 3.3 Hook secret
- Generated and stored **server-side** in Supabase secrets (`GOTRUE_HOOK_SECRET`). Never exposed in reports or git.

## 4. Testing

**Local harness** (`payment-hardening/tests/phase3ia_hook_test.mjs`) — wraps the handler and sends the exact GoTrue hook contract against the **real staging counter store**. **9/9 PASS:**

| Test | Result |
|---|---|
| Valid signature, under limit → 200 allow | PASS |
| Missing signature → 401 | PASS |
| Wrong-secret signature → 401 | PASS |
| GET → 405 | PASS |
| Account limit trips → 429 (credential stuffing) | PASS |
| Account counter recorded (≥ ACCOUNT_MAX) | PASS |
| IP limit trips → 429 (brute-force) | PASS |
| IP counter recorded (≥ IP_MAX) | PASS |
| Fresh IP/account still allowed (no permanent lockout) | PASS |

**Live deployment test:** the hook was deployed to Vercel as a **non-production (`staging`)** deployment and reached `READY`. Direct HTTP invocation is **blocked by the project's Vercel SSO protection** (401) — which would also block GoTrue's hook calls. Test deployments and test env vars were **cleaned up**; the hook secret remains in Supabase secrets. See Remaining Risks for the hosting requirement.

## 5. Enablement (manual — not performed)
The hook is implemented and tested, but **not yet wired into Supabase** because hook configuration is not exposed via the available tooling. To activate:
1. Deploy the hook to a **publicly-reachable endpoint without Vercel SSO protection** (see §6).
2. In Supabase Auth Settings → Hooks: enable **`password_verification_attempt`**, set the URI to the hook URL, and add the `GOTRUE_HOOK_SECRET` value as the hook secret.
3. Set the `RL_*` tunables as desired (env on the function).

## 6. Remaining Considerations
- **Hosting**: the hook must be reachable by GoTrue without SSO. Options: a separate non-SSO Vercel deployment, Cloudflare Workers, or a dedicated endpoint. The current `valence` Vercel project has SSO protection on all deployments, which blocks GoTrue hook calls.
- **Coverage**: once enabled, the hook rate-limits **all** sign-in attempts (app UI + direct `/auth/v1/token` API), closing the Phase 3I brute-force gap.

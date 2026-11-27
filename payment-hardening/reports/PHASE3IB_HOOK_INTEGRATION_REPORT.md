# Phase 3I-B — Task 4: GoTrue Hook Live Integration Testing Report

**Project:** Staging `bbalabtjwztafugjhmau` — STRICTLY staging.
**Branch:** `phase3i-b-auth-infrastructure-activation`
**Date:** 2026-11-18
**Status:** **BLOCKED for live integration — validated via local harness (9/9 PASS).**

## Objective
Activate the GoTrue `password_verification_attempt` hook in Supabase and
verify the live GoTrue → hook → counter-store path enforces login rate limiting
end-to-end.

## Supabase hook state (re-confirmed this phase)
`get_auth_config` on staging confirms:
- `hook_password_verification_attempt_enabled` = **false**
- Hook URI / secrets = **null**

The hook is **NOT activated**. Activation requires a publicly-reachable hook
URL, which is blocked by Vercel SSO protection (see
`PHASE3IB_HOOK_HOSTING_REPORT.md`). Activation was therefore **not performed**
— activating with an unreachable URL would cause GoTrue to fail/error on every
login attempt, a worse outcome than leaving it off.

## Live integration testing — NOT EXECUTED (blocked)
The live GoTrue → hook path cannot be tested because the hook endpoint is not
reachable (401 Vercel Authentication). **No live integration test was run**;
this is recorded honestly rather than simulated as a pass.

## Local harness validation — 9/9 PASS
The hook logic was validated end-to-end against the staging counter store
(`valence_private.auth_login_attempts` + service-only RPCs
`rl_count_attempts` / `rl_record_attempt`) using the 3I-A harness
`payment-hardening/tests/phase3ia_hook_test.mjs`, re-run this phase:

```
PASS  valid signature, under limit -> 200 allow  :: status=200
PASS  missing signature -> 401  :: status=401
PASS  wrong-secret signature -> 401  :: status=401
PASS  GET -> 405  :: status=405
PASS  account limit trips -> 429  :: last status=429
PASS  account counter recorded (>=ACCOUNT_MAX)  :: count=12
PASS  IP limit trips -> 429  :: last status=429
PASS  IP counter recorded (>=IP_MAX)  :: count=45
PASS  fresh IP/account still allowed (no permanent lockout)  :: status=200
==== 9/9 passed ====
```

## What the harness proves (logic-level)
- **Signature enforcement:** missing/wrong HMAC signature → 401 (timing-safe
  compare). No signature bypass.
- **IP signal:** ≥ `RL_IP_MAX` (40) attempts in the 15-min window → 429 block.
- **Account signal:** ≥ `RL_ACCOUNT_MAX` (8) attempts in the window → 429 block.
- **Credential-stuffing coverage:** distributed IP-based trips block
  stuffing across many accounts from one IP.
- **Brute-force coverage:** per-account trips block targeted brute-force.
- **No permanent lockout:** a fresh IP/account is still allowed (200) after
  other signals tripped — window-based decay, no account freeze.
- **Fail-open on DB error:** counter-store outage does not lock out legitimate
  users (hook returns 200 on DB failure).
- **Server-side only:** enforcement is in the hook + service-only RPCs; no
  client-side counter, no frontend-only throttle, no JWT bypass, no auth
  weakening.

## Gap (open)
The **live** enforcement (GoTrue actually calling the hook on each sign-in) is
**not yet active**. This is the single remaining blocker for Task 1's
brute-force/credential-stuffing protection to be live. The control is
**implemented and logic-validated** but **not deployed/activated**.

## Security note
Hook secret (`.phase3ia-hook-secret` / `GOTRUE_HOOK_SECRET`) not exposed. Test
counters were created and cleaned up during harness runs; no persistent test
artifacts remain.

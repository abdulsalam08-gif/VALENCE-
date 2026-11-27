# Phase 3I-B — Test Results

**Project:** Staging `bbalabtjwztafugjhmau` — STRICTLY staging.
**Branch:** `phase3i-b-auth-infrastructure-activation`
**Date:** 2026-11-18

Reconciled from the `PHASE3IB_TEST_MATRIX.md`. Categories are mutually
exclusive. **33 tests total: 20 PASS, 11 documented/inspected-no-change, 1
BLOCKED.** No test is double-counted.

## PASS (20)
1. Hook — valid HMAC signature → 200 allow
2. Hook — missing signature → 401
3. Hook — wrong-secret signature → 401
4. Hook — non-POST (GET) → 405
5. Hook — IP window trips → 429
6. Hook — account window trips → 429
7. Hook — fresh IP/account not locked out → 200 (no permanent lockout)
8. Hook — brute-force (account signal) throttle
9. Hook — credential-stuffing (IP signal) throttle
10. MFA — super_admin AAL=1 denied
11. MFA — super_admin AAL=2 allowed
12. MFA — non-super privileged AAL=1 denied (**scope gap closed**)
13. MFA — non-super privileged AAL=2 allowed
14. MFA — privileged access without MFA denied (4/4)
15. Session — sensitive-action reauth (AAL=2 gate, migrations 22/23)
16. Admin privilege repair — guard active (3I-A, re-confirmed)
17. Direct API/RPC authorization — service-only RPCs enforced
18. Password recovery — /auth/v1/recover works
19. CSP — Paystack script-src/frame-src (build passes)
20. CSP — Realtime wss connect-src (build passes)

## Documented / Inspected — no change this phase (11)
- MFA recovery / lost-device procedure (Supabase manual action)
- Unauthorized MFA removal blocked (enforcement design)
- Password min length = 6 (manual config needed → target 12)
- HIBP breach detection = off (manual config needed)
- Current-password on change = off (manual config needed)
- CAPTCHA — not enabled, credentials unavailable (design documented)
- CAPTCHA — reject invalid/expired (design)
- Session — JWT expiry (reviewed, configurable)
- Session — refresh rotation/reuse (reviewed, recommend enable)
- Session — logout/revocation (reviewed, no gap)
- CSP portals render / security headers (3I-A browser pass, unchanged)

## BLOCKED (1)
- **Hook live integration (GoTrue → hook → counter store):** Vercel
  team-level SSO/deployment protection returns 401 on the hook endpoint for
  **both** the main project and the isolated `valence-auth-hook-staging`
  project. The hook cannot be made publicly reachable on Vercel via available
  tooling. The hook **logic** is validated (9/9 harness), but **live activation
  is not possible** under the current Vercel configuration. See
  `PHASE3IB_HOOK_HOSTING_REPORT.md` and `PHASE3IB_HOOK_INTEGRATION_REPORT.md`.

## Not executed (carried context)
- Live browser pass across all portals was executed in **3I-A** (CSP unchanged
  in 3I-B, so results stand — not re-run to avoid redundant work; recorded as
  inspected/carried, not as a fresh 3I-B live test).

## Integrity note
No blocked or simulated test is reported as a live pass. The single blocked
item (hook live integration) is explicitly flagged and is the primary open
risk of Phase 3I-B.

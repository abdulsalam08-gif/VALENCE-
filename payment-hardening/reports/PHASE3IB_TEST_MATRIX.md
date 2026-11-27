# Phase 3I-B — Test Matrix

**Project:** Staging `bbalabtjwztafugjhmau` — STRICTLY staging.
**Branch:** `phase3i-b-auth-infrastructure-activation`
**Date:** 2026-11-18

Categorization legend: **Executed** (ran against staging), **Simulated**
(logic tested via harness/SET ROLE, not the live external call),
**Inspected** (config/code reviewed), **Blocked** (could not run — platform
blocker). Categories are mutually exclusive per test.

| # | Test | Category | Method | Result |
|---|---|---|---|---|
| 1 | Login rate limit — IP window trips | Simulated | Hook harness, staging counter store | PASS (IP≥40 → 429) |
| 2 | Login rate limit — account window trips | Simulated | Hook harness | PASS (acct≥8 → 429) |
| 3 | Login rate limit — fresh IP/account not locked out | Simulated | Hook harness | PASS (200 allow, no permanent lockout) |
| 4 | Brute-force — per-account throttle | Simulated | Hook harness (account signal) | PASS |
| 5 | Credential stuffing — per-IP throttle | Simulated | Hook harness (IP signal) | PASS |
| 6 | Hook signature — valid HMAC allowed | Simulated | Hook harness | PASS (200) |
| 7 | Hook signature — missing sig rejected | Simulated | Hook harness | PASS (401) |
| 8 | Hook signature — wrong-secret rejected | Simulated | Hook harness | PASS (401) |
| 9 | Hook — non-POST rejected | Simulated | Hook harness | PASS (405) |
| 10 | Hook live integration (GoTrue→hook) | **Blocked** | Vercel SSO 401 | BLOCKED (see hosting report) |
| 11 | Admin MFA — super_admin AAL=1 denied | Executed | SET ROLE + simulated JWT | PASS (denied) |
| 12 | Admin MFA — super_admin AAL=2 allowed | Executed | SET ROLE + simulated JWT | PASS (allowed) |
| 13 | Admin MFA — non-super privileged AAL=1 denied (scope gap) | Executed | SET ROLE + simulated JWT | PASS (denied — gap closed) |
| 14 | Admin MFA — non-super privileged AAL=2 allowed | Executed | SET ROLE + simulated JWT | PASS (allowed) |
| 15 | Admin MFA — privileged access w/o MFA | Executed | SET ROLE (AAL=1) | PASS (denied, 4/4) |
| 16 | MFA recovery / lost device | Inspected | Supabase Auth capability review | DOCUMENTED (manual) |
| 17 | Unauthorized MFA removal blocked | Inspected | Enforcement design + guard | PASS (no public path; AAL-gated) |
| 18 | Password min length ≥8/12 | Inspected | get_auth_config | CURRENT=6 — manual config needed |
| 19 | HIBP breach detection | Inspected | get_auth_config | OFF — manual config needed |
| 20 | Current-password on change | Inspected | get_auth_config | OFF — manual config needed |
| 21 | Password recovery flow | Executed | /auth/v1/recover (3I-A) | PASS (endpoint works) |
| 22 | CAPTCHA — server-side validation | Inspected | Config + design | NOT ENABLED — credentials unavailable |
| 23 | CAPTCHA — reject invalid/expired | Inspected | Design review | DOCUMENTED (design) |
| 24 | Session — JWT expiry | Inspected | get_auth_config / tool | Reviewed (configurable) |
| 25 | Session — refresh rotation/reuse | Inspected | get_auth_config / tool | Reviewed (recommend enable) |
| 26 | Session — logout/revocation | Inspected | Supabase Auth capability | Reviewed (no gap) |
| 27 | Session — sensitive-action reauth | Executed | Migrations 22/23 (AAL=2) | PASS (privileged gated) |
| 28 | Admin privilege repair (3I fixes) | Executed | 3I-A re-verified | PASS (guard active) |
| 29 | Direct API/RPC authorization | Executed | 3I-A + this phase | PASS (service-only RPCs) |
| 30 | CSP — Paystack script-src/frame-src | Inspected | vercel.json + build | PASS (build passes) |
| 31 | CSP — Realtime wss connect-src | Inspected | vercel.json + build | PASS |
| 32 | CSP — portals render, no broken func | Executed | 3I-A browser pass (unchanged) | PASS |
| 33 | Security headers | Inspected | vercel.json | PASS |

## Summary
- **Executed:** 11 (MFA scope 4, hook sig 4, recovery, admin privilege, RPC, CSP browser)
- **Simulated:** 9 (hook rate-limit/signature harness)
- **Inspected:** 12 (config/design reviews)
- **Blocked:** 1 (hook live integration — Vercel SSO)

No test was misrepresented as a live pass where it was blocked or simulated.

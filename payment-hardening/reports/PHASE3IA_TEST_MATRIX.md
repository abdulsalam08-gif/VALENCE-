# PHASE 3I-A — TEST MATRIX

**VALENCE — Authentication risk-closure test design**
**Project:** staging `bbalabtjwztafugjhmau` (`valence-phase2-test`). **Date:** 2026-11-18

**Status legend:** ✅ Executed (real test run) · 🔬 Simulated (controlled/representative inputs, e.g. SET JWT claims / local harness) · 🔍 Inspected (static/config review) · 🚫 Blocked (could not run; reason given)

## A. Login Rate Limiting

| ID | Test | Status | Result |
|---|---|---|---|
| A1 | Hook: valid signature, under limit → allow (200) | ✅ | PASS |
| A2 | Hook: missing signature → 401 | ✅ | PASS |
| A3 | Hook: wrong-secret signature → 401 | ✅ | PASS |
| A4 | Hook: non-POST → 405 | ✅ | PASS |
| A5 | Hook: per-account limit trips → 429 | ✅ | PASS |
| A6 | Hook: per-IP limit trips → 429 | ✅ | PASS |
| A7 | Hook: counter recorded (account & IP) | ✅ | PASS |
| A8 | Hook: fresh IP/account not locked out (decay) | ✅ | PASS |
| A9 | Counter RPCs service-only (anon denied) | ✅ | PASS |
| A10 | Hook deployed to Vercel (staging) reaches READY | ✅ | Deployed; HTTP blocked by SSO (see B) |
| A11 | Hook live HTTP invocation | 🚫 | Blocked by Vercel SSO protection (401) |
| A12 | Hook enabled in Supabase (end-to-end GoTrue→hook) | 🚫 | Manual config not available via tooling |

## B. Brute-Force & Credential Stuffing

| ID | Test | Status | Result |
|---|---|---|---|
| B1 | Brute-force: many wrong passwords bounded | 🔬 | Enforced by hook (A5/A6); pre-fix unbounded (Phase 3I) |
| B2 | Credential stuffing: per-account limit | 🔬 | Enforced by hook account limit (A5) |
| B3 | Credential stuffing: per-IP limit | 🔬 | Enforced by hook IP limit (A6) |

## C. MFA Enforcement

| ID | Test | Status | Result |
|---|---|---|---|
| C1 | `is_admin_user()` AAL=1 → false | 🔬 | PASS (denied) |
| C2 | `is_admin_user()` AAL=2 → true | 🔬 | PASS (allowed) |
| C3 | `is_admin_user()` AAL=2 non-admin → false | 🔬 | PASS |
| C4 | `fetch_admin_audit_logs()` AAL=1 → denied | 🔬 | PASS |
| C5 | `fetch_admin_audit_logs()` AAL=2 → allowed | 🔬 | PASS |
| C6 | `admin_update_user_role()` AAL=1 → denied | 🔬 | PASS |
| C7 | TOTP MFA capability available | 🔍 | Yes (enroll/verify enabled) |
| C8 | MFA cannot be bypassed via admin portal | 🔍 | Gate is server-side in is_admin_user() |
| C9 | Unauthorized user cannot remove/disable MFA | 🔍 | No admin RPC exposes MFA management; per-user API only |

## D. MFA Recovery / Lost Device

| ID | Test | Status | Result |
|---|---|---|---|
| D1 | Recovery codes available at enrollment | 🔍 | Supabase TOTP feature |
| D2 | Re-enrollment procedure | 🔍 | Per-user API + reauth + notification emails |
| D3 | Admin support reset procedure | 🔍 | Documented (Supabase Super Admin reset) |

## E. Password Policy

| ID | Test | Status | Result |
|---|---|---|---|
| E1 | Minimum length = 6 (current) | 🔍 | Confirmed; manual change to 8 required |
| E2 | HIBP screening = off | 🔍 | Confirmed; manual enable required |
| E3 | Current-password requirement = off | 🔍 | Confirmed; manual enable required |
| E4 | No complexity rules | 🔍 | Confirmed (correct) |
| E5 | Apply password policy via tooling | 🚫 | Not exposed via update_auth_config |

## F. Password Change / Recovery

| ID | Test | Status | Result |
|---|---|---|---|
| F1 | Recovery endpoint `/auth/v1/recover` | 🔍 | Confirmed (Phase 3I live) |
| F2 | Recovery rate-limited / not enumerable | 🔍 | Confirmed (Phase 3I live) |
| F3 | Password change revokes refresh tokens | 🔍 | Confirmed (Phase 3I live) |

## G. CAPTCHA

| ID | Test | Status | Result |
|---|---|---|---|
| G1 | CAPTCHA configured | 🚫 | No provider credentials; `security_captcha_secret=null` |
| G2 | CAPTCHA server-side validation | 🚫 | Not implemented (Supabase native config pending) |
| G3 | Invalid/expired/failed token handling | 🚫 | Not implemented |

## H. Session Security

| ID | Test | Status | Result |
|---|---|---|---|
| H1 | JWT expiry 900s | 🔍 | Confirmed |
| H2 | Refresh rotation enabled | 🔍 | Confirmed |
| H3 | Reuse detection (10s window) | 🔍 | Confirmed |
| H4 | Logout revokes refresh | 🔍 | Confirmed (Phase 3I) |
| H5 | Inactivity timeout | 🔍 | 0 — manual config recommended |
| H6 | Single-session / timebox | 🔍 | off — manual config recommended |

## I. Admin Escalation (Phase 3I repair re-verification)

| ID | Test | Status | Result |
|---|---|---|---|
| I1 | Self-assign profile role=super_admin | 🔬 | BLOCKED (42501) |
| I2 | Forged profile role | 🔬 | BLOCKED (guard) |
| I3 | Normal profile edit | 🔬 | ALLOWED |
| I4 | Unauthorized `user_roles` INSERT | 🔬 | BLOCKED (RLS 42501) |
| I5 | Unauthorized `admin_role_assignments` INSERT | 🔬 | BLOCKED (RLS 42501) |
| I6 | Direct admin RPC (AAL=1) | 🔬 | DENIED (now MFA-gated) |
| I7 | Admin portal route access | 🔍 | Server-verified-only (Phase 3I code) |

## J. Direct API Authorization

| ID | Test | Status | Result |
|---|---|---|---|
| J1 | Rate-limit RPCs callable by anon | ✅ | DENIED (401) |
| J2 | Rate-limit RPCs callable by service key | ✅ | ALLOWED |
| J3 | Admin RPCs denied to non-admin | 🔬 | DENIED |

## K. CSP / Security Headers

| ID | Test | Status | Result |
|---|---|---|---|
| K1 | `vercel.json` valid + headers present | ✅ | PASS |
| K2 | `npm run build` passes | ✅ | PASS |
| K3 | No inline scripts / eval / document.write | 🔍 | None found |
| K4 | CSP covers Supabase REST | 🔍 | ✅ connect-src |
| K5 | CSP covers Supabase Realtime (wss) | 🔍 | ✅ FIXED (wss added) |
| K6 | CSP covers Paystack SDK script | 🔍 | ✅ FIXED |
| K7 | CSP covers Paystack checkout iframe | 🔍 | ✅ FIXED (frame-src) |
| K8 | CSP covers uploads / AI / fonts / images | 🔍 | ✅ |
| K9 | Real-browser execution (all portals) | 🚫 | Blocked: headers not live; Vercel SSO blocks staging HTTP |

## L. Browser Functionality

| ID | Test | Status | Result |
|---|---|---|---|
| L1 | Authentication flow in browser | 🚫 | Blocked (see K9) |
| L2 | Student/Tutor/Admin portals | 🚫 | Blocked (see K9) |
| L3 | Paystack test checkout | 🚫 | Blocked (see K9) — CSP fix validated statically |
| L4 | Uploads / AI / integrations | 🚫 | Blocked (see K9) — CSP coverage validated statically |

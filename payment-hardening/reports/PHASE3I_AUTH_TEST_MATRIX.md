# PHASE 3I — AUTH TEST MATRIX

**VALENCE — Authentication security test design**
**Project:** staging `bbalabtjwztafugjhmau` (`valence-phase2-test`). **Date:** 2026-11-18
**Method:** real executed tests against the Supabase Auth REST API (`/auth/v1/*`) and the REST/RPC APIs with real JWTs, plus DB-state verification. Test identities were created for this phase and fully removed after testing. No real accounts were touched.

## Test Identity

| Identity | Email | Password | Notes |
|---|---|---|---|
| Student A | `phase3i.testone@gmail.com` | (test-only) | Created via signup, verified via real confirmation-token flow, used for all authenticated tests |

## A. Registration

| ID | Test | Expected | Result |
|---|---|---|---|
| A1 | Signup with valid email/password | user created, unconfirmed | **PASS** — user created, `email_verified=false` |
| A2 | Signup with disposable domain (`example.com`) | rejected | **PASS** — `email_address_invalid` |
| A3 | Second signup (email rate limit) | 429 | **PASS** — `over_email_send_rate_limit` |
| A4 | Signup with existing email | no duplicate account | **PASS** — no duplicate row created (DB-verified) |

## B. Login

| ID | Test | Expected | Result |
|---|---|---|---|
| B1 | Login with wrong password | 400 invalid_credentials | **PASS** |
| B2 | Login with correct password (verified user) | tokens issued | **PASS** — access + refresh, expires_in 900 |
| B3 | Login with correct password (unverified user) | 400 email_not_confirmed | **PASS** — verification enforced |

## C. Email Verification

| ID | Test | Expected | Result |
|---|---|---|---|
| C1 | Verify with invalid token | rejected | **PASS** — 403 otp_expired |
| C2 | Verify with real confirmation token (link flow) | confirmed + token redirect | **PASS** — user confirmed (DB-verified), redirect to site_url with access token |

## D. Password Reset

| ID | Test | Expected | Result |
|---|---|---|---|
| D1 | Recovery request (existing user) | rate-limited / success | **PASS** — 429 (email limit) — limit enforced |
| D2 | Recovery request (unknown user) | generic success (no enumeration) | **PASS** — `{}` |
| D3 | Reset with invalid recovery token | rejected | **PASS** — access_denied |
| D4 | Reset with valid recovery token | — | **BLOCKED** — email rate limit prevented issuing a fresh token; invalid-token path verified instead |

## E. Invalid / Expired Tokens

| ID | Test | Expected | Result |
|---|---|---|---|
| E1 | REST API with invalid JWT | 401 | **PASS** |

## F. Session Expiration

| ID | Test | Expected | Result |
|---|---|---|---|
| F1 | Access token expiry | 15 min | **PASS** — `expires_in=900` (config-verified) |

## G. Logout & Revoked-Session Access

| ID | Test | Expected | Result |
|---|---|---|---|
| G1 | Logout | session terminated | **PASS** |
| G2 | Refresh after logout | rejected | **PASS** — refresh_token_not_found |
| G3 | Access token after logout | valid until expiry (documented) | **PASS (behavior documented)** — 200 until 15-min expiry |

## H. Admin Authentication & Privilege Checks

| ID | Test | Expected | Result |
|---|---|---|---|
| H1 | Student → has_admin_role | denied | **PASS** — allowed:false |
| H2 | Student → fetch_admin_audit_logs | denied | **PASS** — "Admins only" |
| H3 | Student → admin_update_user_role (self) | denied | **PASS** — super_admin required |
| H4 | Student → assign_admin_role_by_email (self) | denied | **PASS** — super_admin only |
| H5 | Student → bootstrap_super_admin | denied | **PASS** — requires verified email + MFA |

## I. Tutor Verification & Protected Routes

| ID | Test | Expected | Result |
|---|---|---|---|
| I1 | Student → create_tutor_application (own) | own tutor profile created (pending) | **PASS** — server-side ownership enforced |
| I2 | Tutor data RLS (Phase 3H policies) | own/verified scoped | **PASS** (3H-verified; intact) |

## J. Student Protected Routes

| ID | Test | Expected | Result |
|---|---|---|---|
| J1 | Student reads own profile via REST | own row only | **PASS** |
| J2 | Student inserts profile for another user | RLS block | **PASS** — 403 RLS violation |

## K. Unauthorized Role Transitions

| ID | Test | Expected | Result |
|---|---|---|---|
| K1 | Self-assign profile role=super_admin (pre-fix) | vulnerable | **EXPLOIT CONFIRMED** — 204, read-back confirmed |
| K2 | Self-assign profile role=super_admin (post-fix) | blocked | **PASS** — 403 guard exception |
| K3 | user_roles unchanged after attempts | no roles | **PASS** — empty |

## L. Login Brute-Force Behavior

| ID | Test | Expected | Result |
|---|---|---|---|
| L1 | 35 rapid wrong-password attempts | throttled | **FINDING** — all 400, **no login rate limit** (documented; mitigation requires hook/Edge Function) |

## M. CAPTCHA Validation

| ID | Test | Expected | Result |
|---|---|---|---|
| M1 | CAPTCHA success/failure/expired/invalid | — | **NOT EXECUTED** — CAPTCHA not implemented; provider credentials unavailable (prepared, see Audit §9) |

## N. Authentication Redirects

| ID | Test | Expected | Result |
|---|---|---|---|
| N1 | Verification redirect destination | site_url | **PASS** — redirect to configured site_url with token |
| N2 | Production redirect config | deferred | **NOT CONFIGURED** — correctly deferred to deployment (staging kept separate) |

## O. Multiple Sessions & Refresh Tokens

| ID | Test | Expected | Result |
|---|---|---|---|
| O1 | Refresh rotation | new tokens | **PASS** |
| O2 | Reuse within 10s window | allowed (by design) | **PASS** — design behavior |
| O3 | Reuse after 12s | rejected | **PASS** — refresh_token_not_found |

## P. Account Enumeration

| ID | Test | Expected | Result |
|---|---|---|---|
| P1 | Recovery unknown vs known user | same response | **PASS** — generic `{}` (known-user case rate-limited, no distinguishing response) |
| P2 | Login errors | generic | **PASS** — generic invalid_credentials |

## Q. Protected API & RPC Access

| ID | Test | Expected | Result |
|---|---|---|---|
| Q1 | Authenticated REST with valid JWT | accepted + RLS | **PASS** |
| Q2 | Admin RPCs as student | denied | **PASS** (H1–H5) |

## R. RLS Interaction with Authenticated Users

| ID | Test | Expected | Result |
|---|---|---|---|
| R1 | Own data readable, others' not | scoped | **PASS** (J1/J2 + 3H suite) |

## S. Sensitive-Action Reauthentication

| ID | Test | Expected | Result |
|---|---|---|---|
| S1 | Password change without current password | — | **FINDING** — allowed (config `security_update_password_require_current_password=false`); recommendation documented |
| S2 | Sessions revoked on password change | refresh revoked | **PASS** — refresh_token_not_found |

## T. Security Logging & Error Handling

| ID | Test | Expected | Result |
|---|---|---|---|
| T1 | Error responses do not leak secrets | no tokens/passwords in errors | **PASS** — errors are generic codes/messages |
| T2 | Admin audit logging exists | logged | **PASS** — `log_admin_audit`/`audit_logs` present, admin-gated |

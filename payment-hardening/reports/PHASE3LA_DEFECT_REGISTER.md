# PHASE 3L-A — DEFECT REGISTER

**Project:** VALENCE · **Environment:** STAGING `bbalabtjwztafugjhmau` · **Branch:** `phase3l-a-staging-auth-recovery` · **Date:** 2026-11-27

Consolidated defects/findings from all 3L-A tasks. **Statuses:** OPEN / BACKLOG / RESOLVED. Severity: CRITICAL / HIGH / MEDIUM / LOW.

## CRITICAL

| ID | Task | Defect / Finding | Status | Notes |
|----|------|------------------|--------|-------|
| D-C1 | A (SMTP) | **SMTP not configured** — all SMTP fields null; no SMTP secrets; `update_auth_config` does not expose SMTP. Email verification cannot complete; users cannot verify/log in via email. | **OPEN — OPERATOR** | Operator must set SMTP in Supabase Dashboard → Authentication → Email provider (Resend/SES rec). See operator actions. |
| D-C2 | H (Webhook) | **Paystack secret key INVALID** — stored `PAYSTACK_SECRET_KEY` returns "Invalid key" from Paystack API. Genuine test-mode payment verification & webhook delivery blocked. | **OPEN — OPERATOR** | Replace with a valid Paystack **test** key (`test_…`). |

## HIGH

| ID | Task | Defect / Finding | Status | Notes |
|----|------|------------------|--------|-------|
| D-H1 | G (AI tutor) | **No AI credential** — `app_secrets` has no `openai_api_key`. AI tutor non-operational (fails safely with "not configured"). | **OPEN — OPERATOR** | Set `openai_api_key` in secrets. Not a code defect. |

## MEDIUM

| ID | Task | Defect / Finding | Status | Notes |
|----|------|------------------|--------|-------|
| D-M1 | B (Auth) | **Duplicate-email signup** creates a 2nd unconfirmed user (GoTrue default). | BACKLOG | Consider pre-signup duplicate check or rely on confirmation gate. |
| D-M2 | B (Auth) | **Password-recovery email rate-limited** (`rate_limit_email_sent: 2`) — recovery emails cannot be confirmed delivered (also blocked by SMTP). | BACKLOG | Re-test recovery delivery after SMTP configured. |
| D-M3 | H (Webhook) | Genuine test delivery (3K R-3) blocked by invalid key — cannot verify idempotency/amount/currency/reference with a real event. | **OPEN — OPERATOR** (tied to D-C2) | Resolve D-C2 to unblock. |

## LOW

| ID | Task | Defect / Finding | Status | Notes |
|----|------|------------------|--------|-------|
| D-L1 | I (Security) | Password min length = 6; consider 8+. | BACKLOG | Operator policy decision. |
| D-L2 | I (Security) | HIBP pwned-password check off. | BACKLOG | Optional hardening. |
| D-L3 | I (Security) | CAPTCHA off. | BACKLOG | Reassess if signup abuse observed. |
| D-L4 | I (Security) | Stateless JWT valid post-logout until expiry (15 min). | BACKLOG (awareness) | Standard GoTrue behavior; mitigated by short expiry + rotation. |
| D-L5 | D (Tutor) | ICAN-needs-AAT+ACA enforced at admin review gate, not in-app. | BACKLOG | Admin gate is authoritative; acceptable. |
| D-L6 | F (Storage) | Sign endpoint is mime-type-sensitive on request body (SDK uses JSON form). | BACKLOG (awareness) | Documented; no policy change. |

## RESOLVED

| ID | Task | Item | Resolution |
|----|------|------|------------|
| R-1 | B (Auth) | SQL-inserted bcrypt hashes rejected by GoTrue login | RESOLVED — use GoTrue signup (generates valid hash) then SQL-confirm. Working test user established. |
| R-2 | J (Regression) | BUG-01/L-001 profile auto-creation | RESOLVED (migration 26, `04eacd4`) — verified intact in 3L-A. |

## Summary

- **CRITICAL (2):** both OPEN, operator-only (SMTP, Paystack key).
- **HIGH (1):** OPEN, operator-only (AI credential).
- **MEDIUM (3):** 1 BACKLOG, 2 tied to operator actions.
- **LOW (6):** all BACKLOG/awareness.
- **RESOLVED (2).**

**No code/schema defects were fixed in 3L-A** — all OPEN items are configuration/credential gaps requiring operator action, consistent with the config-recovery scope.

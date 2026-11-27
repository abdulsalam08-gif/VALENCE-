# PHASE 3L — REMAINING RISKS

**Project:** VALENCE staging `bbalabtjwztafugjhmau` | **Branch:** `phase3l-platform-functional-testing`

## 1. Auth / account risks
- **R-A1 (CRITICAL): SMTP not configured.** Users cannot verify email. With `mailer_allow_unverified_email_sign_ins=false`, new users cannot log in. Blocks all authenticated functionality and production readiness. **Operator action required.**
- **R-A2 (HIGH): CAPTCHA disabled.** No bot protection on signup/login. **Operator action.**
- **R-A3 (HIGH): Password-verification hook disabled.** `hook_password_verification_attempt_enabled=false`. **Operator action.**
- **R-A4 (MEDIUM): Tight email rate limit** (`rate_limit_email_sent=2`) — may cause user friction / support load; also blocked rapid test-user creation.
- **R-A5:** Existing 15 users have `profiles=0` (pre-fix). They will get profiles on next onboarding/profile update via frontend, but admin should consider backfilling if needed. Not destructive to leave.

## 2. Payment / commerce risks (carried 3K)
- **R-P1:** Webhook fails-closed on real deliveries until Paystack dashboard URL updated to `/v1/` (R-2 operator action).
- **R-P2:** Real staging `PAYSTACK_SECRET_KEY` — confirm restored (3K test value `3k000...` was used for testing; current value differs — confirm it is the real staging secret, not a test value). **Operator action (R-1).**
- **R-P3:** Genuine Paystack test-mode delivery to staging not yet confirmed end-to-end. **Operator action (R-3).** Do not claim webhook delivery validated until a real test-mode delivery reaches staging.
- **R-P4:** User-initiated payment verification (`verify_*` RPCs) requires a verified user login (blocked by R-A1). Logic inspected and sound, but end-to-end not executed.

## 3. AI / study tools
- **R-AI1 (HIGH): AI tutor not configured** — no `openai_api_key`. Non-operational until operator provisions the key.

## 4. Storage (carried 3J, track-only)
- **R-S1:** 5 buckets provisioned and validated (upload/download/delete). Signed-URL generation has an endpoint quirk — verify via SDK/dashboard.
- **R-S2:** ATSWA document retrieval & tutor-certificate retrieval not end-to-end tested (would need authenticated user + actual files). Tracked, not expanded into an audit.
- **R-S3:** Private buckets correctly block anonymous access (verified).

## 5. Testing coverage limitations
- **R-T1:** All user-session RPC flows (dashboard, store, messaging, tutor, admin actions, AI chat) could not be executed end-to-end due to the login block (R-A1). Logic inspected and RLS verified, but actual user-path execution is BLOCKED.
- **R-T2:** Responsiveness verified at code level only (no browser execution).
- **R-T3:** Sparse seed data (0 competitions/opportunities/courses/tutor_profiles) limits content-flow testing.

## 6. Carry-forward constraints (still in force)
- Live `gdgeogzmrvxtwdqtlwbu` MUST NOT be touched. No production deployment. VALENCE not declared production-ready.
- 3J storage closure remains partial (WIP stashed); 3J not declared complete.
- 3K manual tasks R-1/R-2/R-3 remain operator actions.
- Do not weaken RLS/auth; do not expose secrets; no real payments; no prize disbursement.

## Prioritized operator actions
1. Configure SMTP (R-A1) — unblocks auth + all authenticated testing.
2. Restore/confirm real staging `PAYSTACK_SECRET_KEY` (R-P2/R-1).
3. Update Paystack webhook URL to `/v1/` (R-P1/R-2).
4. Confirm genuine Paystack test delivery (R-P3/R-3).
5. Provision `openai_api_key` (R-AI1).
6. Enable CAPTCHA + password-verification hook (R-A2/R-A3).
7. Verify storage signed-URL generation (R-S1).

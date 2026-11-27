# PHASE 3K — Remaining Risks & Outstanding Items

**Project:** VALENCE — Phase 3K (STAGING ONLY — `bbalabtjwztafugjhmau`)
**Date:** 2026-11-27

## 1. Critical / Must-Address Before Real Staging Payments

### R-1 — Staging `PAYSTACK_SECRET_KEY` set to a test value (MANUAL ACTION REQUIRED)
- **What happened:** To validate the valid-signature path, a known **test** secret was set on the staging project's `PAYSTACK_SECRET_KEY` via `create_secrets`. The real staging secret value is **not retrievable** via the Supabase connector (`list_secrets` returns redacted/hashed values — confirmed: `SUPABASE_URL` returned a 64-hex hash, not the actual URL).
- **Impact:** Until the real staging Paystack secret is restored, real Paystack webhook deliveries will fail signature validation (the function fails **closed** — 503/401, no payments confirmed). This is fail-safe (no incorrect payments) but means the webhook will not process real events.
- **Required action:** An operator with access to the Paystack dashboard / Supabase dashboard must reset the staging `PAYSTACK_SECRET_KEY` to the real Paystack staging secret key. **This cannot be completed automatically by this agent.**

### R-2 — Paystack webhook URL must be updated to include `/v1/` (MANUAL ACTION REQUIRED)
- **What happened:** The 404 root cause was the webhook URL missing the `/v1/` version segment. The correct URL is `https://bbalabtjwztafugjhmau.supabase.co/functions/v1/handle-paystack-webhook`.
- **Impact:** If the Paystack dashboard is still configured with the old URL (without `/v1/`), Paystack's deliveries will continue to 404.
- **Required action:** Update the Paystack dashboard webhook URL to the `/functions/v1/...` path above. **Manual.**

## 2. Deployment / Scope Risks

### R-3 — Webhook deployed to STAGING only; NOT deployed to production
- The fix is deployed and validated on staging `bbalabtjwztafugjhmau` only. The live project `gdgeogzmrvxtwdqtlwbu` was **not** touched (per constraints).
- **Required action:** Apply the same fix to production via a separate, approved deployment after the staging secret/URL actions (R-1, R-2) are confirmed. **Do not deploy without approval.**

### R-4 — `supabase-js` ESM import boot issue may recur for other Edge Functions
- The original `BOOT_ERROR` was caused by the top-level `esm.sh` `@supabase/supabase-js` import in this project's region. The webhook was rewritten to native `fetch` to avoid it. **Any future Edge Function that imports `supabase-js` from `esm.sh` may hit the same boot failure.** Prefer native `fetch` or a bundled import for new Edge Functions in this project.

## 3. Test Coverage Gaps

### R-5 — DB-failure test case (case 18) inspected, not executed
- Forcing a real DB failure risks data integrity. The code path (try/catch → generic 500, no details) was inspected. The safe-error behavior was otherwise validated (case 19 confirmed no sensitive data leak). **Residual:** the 500-on-DB-failure path is verified by code inspection only, not a forced failure.

### R-6 — No real Paystack deliveries tested
- All tests used synthetic signed events. Real Paystack event shapes/delivery behavior were not tested end-to-end. **Residual:** minor risk of payload-shape differences; the function validates required fields (`event_id`, `event`, `reference`, `amount`, `currency`, `status`) and fails safe on missing fields.

## 4. Phase 3J Storage Closure Items — TRACK ONLY (not resolved in 3K)
Per Phase 3K constraints, these 3J closure items are **carried into the outstanding-risk register** and must NOT be claimed resolved. 3K did not expand into a storage audit.

### R-7 — Staging storage buckets provisioning (3J closure)
- 3J closure provisioned 5 buckets (avatars, community-media, atswa-documents, tutor-certificates, message-attachments) and applied migration 25, but the **3J closure reports were not written** (3J closure was stopped at Task 4). Status: provisioning done, reports outstanding. **Track only.**

### R-8 — Storage API tests unverified (3J closure)
- 3J closure API tests (Task 4) were not executed. **Track only.**

### R-9 — ATSWA document retrieval unverified (3J closure)
- `fetchAtswaDocuments()` was repaired (1-hr signed URLs) but not API-tested in 3J closure. **Track only.**

### R-10 — Tutor-certificate retrieval unverified (3J closure)
- `fetchTutorCertificates()` was repaired (1-hr signed URLs) but not API-tested in 3J closure. **Track only.**

## 5. General

### R-11 — Live project untouched (by design)
- All Phase 3K work was on staging. The live `gdgeogzmrvxtwdqtlwbu` is unchanged. The same 404/BOOT_ERROR defects likely exist in production and must be addressed via a separate approved deployment.

### R-12 — No production-readiness declaration
- Per constraints, VALENCE is **not** declared production-ready. The webhook resolution is complete on **staging** pending the manual actions in R-1 and R-2.

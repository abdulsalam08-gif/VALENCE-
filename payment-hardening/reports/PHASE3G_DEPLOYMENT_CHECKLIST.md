# PHASE 3G — DEPLOYMENT CHECKLIST

**VALENCE — Platform-wide launch preparation**
**Scope:** Production deployment preparation. **NOT EXECUTED.** Requires separate explicit approval.
**Live project:** `gdgeogzmrvxtwdqtlwbu`. **Staging:** `bbalabtjwztafugjhmau`.

---

## 1. Pre-Deployment Checklist

- [ ] Explicit production deployment approval obtained (this document is preparation only).
- [ ] Current Git branch reviewed; deployment commit identified and tagged.
- [ ] Live project identity verified (`gdgeogzmrvxtwdqtlwbu`) before any change.
- [ ] Full database backup taken (and restore-tested) before migrations.
- [ ] Live schema snapshot re-taken; diff against expected post-migration schema.
- [ ] Confirm 0 duplicate `paystack_reference` values on orders/payments/payment_transactions.
- [ ] Confirm 0 duplicate (profile_id, examination_level_id) in student_fee_unlocks.
- [ ] Confirm no duplicate event_id in paystack_webhook_events.
- [ ] RLS enablement verified on **all** live tables (relrowsecurity check) — close the 82-table policy gap first.
- [ ] Policy parity verified: staging 164 policies ↔ live intended model.
- [ ] Storage buckets verified on live (6 buckets; private buckets RLS-enabled; tutor-certificates private).
- [ ] Support ticket for webhook gateway 404 resolved (or mitigation documented).
- [ ] Rollback plan reviewed and approved; rollback owner assigned.
- [ ] Monitoring/alerting confirmed active (error reporting, payment failures, webhook events).
- [ ] Team on standby during deployment window.

## 2. Migration Sequence (schema-first)

Execute in this order on **live** (each step verified before the next):

1. `ALTER TABLE public.products ADD COLUMN IF NOT EXISTS examination_level_id uuid REFERENCES examination_levels(id);`
2. `ALTER TABLE public.orders ADD COLUMN IF NOT EXISTS paystack_verify_job bigint;`
3. `CREATE INDEX IF NOT EXISTS idx_orders_paystack_verify_job ON public.orders (paystack_verify_job);`
4. Migration 16: `paystack_webhook_events.event_id` UNIQUE + 3 lookup indexes.
5. Migration 18: 4 UNIQUE indexes (orders/payments/payment_transactions paystack_reference; student_fee_unlocks profile+level).
6. **Verify** each step (constraint/index/column presence) before proceeding.

## 3. RPC Deployment

- [ ] Deploy `12_functions.sql` RPCs (SECURITY DEFINER): `verify_store_payment`, `verify_level_unlock_payment`, `verify_advertising_payment`, etc.
- [ ] Deploy `12b_payment_functions_supplement.sql` RPCs: `create_store_order`, `create_level_unlock_payment`, `fetch_my_tuition_enrolments`, `resolve_examination_level`.
- [ ] Verify RPCs exist and are callable (SECURITY DEFINER, search_path set).

## 4. Edge Function Deployment

- [ ] Deploy `store-checkout` (JWT-verified, service role, server-authoritative pricing).
- [ ] Deploy `store-verify-payment` (JWT-verified, ownership + amount check, fail-closed verification).
- [ ] Deploy `handle-paystack-webhook` (HMAC-SHA512, fail-closed).
- [ ] Configure secrets: `SUPABASE_URL`, `SUPABASE_SERVICE_ROLE_KEY`, `PAYSTACK_SECRET_KEY` (**live** key — never the test key).
- [ ] Verify each function responds correctly (health/auth checks).
- [ ] Confirm webhook endpoint is reachable (resolves the Phase 3F gateway 404 before go-live).

## 5. Secret & Payment Configuration

- [ ] `PAYSTACK_SECRET_KEY` = **live** Paystack secret (verify prefix/environment — never `sk_test_`).
- [ ] `PAYSTACK_PUBLIC_KEY` (client) = live public key.
- [ ] Paystack webhook URL configured in Paystack dashboard → points to the live webhook endpoint.
- [ ] Supabase secrets verified (service role, URL, JWKS).
- [ ] `app_secrets.openai_api_key` (AI tutor) verified present on live.
- [ ] No test credentials anywhere in production config.

## 6. Environment Variables (Frontend / Vercel)

- [ ] `VITE_SUPABASE_URL`, `VITE_SUPABASE_ANON_KEY` = live values.
- [ ] `VITE_PAYSTACK_PUBLIC_KEY` = live public key.
- [ ] No service-role/secret keys in client env.
- [ ] Vercel env vars synced; build re-run and verified.

## 7. Domain & Redirect Configuration

- [ ] Production domain pointed at Vercel.
- [ ] Supabase `site_url` and `uri_allow_list` updated to the **production domain** (currently dev-preview URL).
- [ ] Auth redirects (email confirmation, password reset) verified against production domain.
- [ ] Paystack checkout domain allow-list (if applicable) verified.
- [ ] SPA rewrites + security headers confirmed (add CSP/HSTS if approved).

## 8. Storage Configuration

- [ ] 6 buckets present on live with correct public/private flags.
- [ ] Private buckets (tutor-certificates) RLS-enabled with ownership-scoped policies.
- [ ] Public buckets (avatars, community-media) read-public / write-own.
- [ ] Bucket configuration documented for reproducibility (buckets are dashboard-configured, not migration-reproducible).

## 9. Monitoring & Error Reporting

- [ ] Error reporting (Vercel/Supabase logs) active and routed to the team.
- [ ] Payment failure alerts (failed verifications, webhook errors).
- [ ] Webhook event monitoring (events received/processed/failed).
- [ ] AI tutor usage/quota monitoring.
- [ ] Rate-limit/abuse monitoring (signup spikes, API abuse).
- [ ] Database connection/health monitoring.

## 10. Smoke Test Plan (test mode first, then live mode)

**Test mode (staging or live with test key — never real payments):**
- [ ] Signup + email confirmation + login.
- [ ] Store checkout: create order, Paystack test-card success, verify → order paid + receipt.
- [ ] Level unlock: create transaction, Paystack success, verify → unlocked + receipt.
- [ ] Advertising: create campaign payment, success, verify → campaign active.
- [ ] Tuition enrolment after unlock.
- [ ] Webhook: simulated charge.success event → correct fulfilment; duplicate event → no double-grant.
- [ ] Admin portal: login as each role; verify section scoping.
- [ ] Messaging: conversation + message between two users; non-participant blocked.
- [ ] AI tutor: message → response; quota enforcement.

**Live mode (after test mode passes, minimal real transactions):**
- [ ] One real low-value store purchase (authorized).
- [ ] Webhook event delivery confirmed end-to-end.
- [ ] Reconciliation: Paystack dashboard ↔ local payments/receipts match.

## 11. Support Procedures

- [ ] Support channel for payment issues (refunds, failed verifications, duplicate charges).
- [ ] Escalation path to Supabase (webhook gateway) and Paystack.
- [ ] Runbook: common payment failure scenarios (verification timeout, webhook miss, duplicate event).
- [ ] Access to audit logs for investigation.

## 12. Incident-Response Checklist

- [ ] Detect: alert fires (payment failure, webhook error, anomaly).
- [ ] Triage: identify scope (which flow, which users, which time window).
- [ ] Contain: if payment corruption suspected — stop webhook processing (pause function) if safe; do NOT manually flip payment states.
- [ ] Investigate: audit logs, Paystack dashboard, webhook event log.
- [ ] Remediate: apply documented fix; re-run smoke tests.
- [ ] Reconcile: verify Paystack ↔ local state after resolution.
- [ ] Post-incident: root-cause, update runbook, review monitoring.

## 13. Post-Deployment Checks

- [ ] All smoke tests pass (test mode + authorized live mode).
- [ ] Webhook events flowing and processed.
- [ ] Reconciliation report clean.
- [ ] Monitoring dashboards healthy.
- [ ] No errors in error-reporting feed.
- [ ] Backup verified post-deployment.
- [ ] Deployment sign-off recorded.

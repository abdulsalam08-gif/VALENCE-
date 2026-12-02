# VALENCE — PAYMENT HARDENING DEPLOYMENT CHECKLIST (Phase 2B)

**⚠️ DO NOT apply to production without separate explicit approval.**
**These steps are for the staging/hardening package only until approved.**

---

## Pre-Deployment Gate

- [ ] Obtain explicit approval to deploy payment hardening to production.
- [ ] Confirm a staging environment is available and tested (staging test report passed).
- [ ] Confirm a Paystack **test-mode** key is available for staging validation.

## 1. Apply Payment Verification Fixes (RPCs)

Apply to the database (from `schema-recovery/proposed-migrations/12_functions.sql`):

- [ ] `verify_store_payment` — fail-closed replacement (removes client-callback fallback).
- [ ] `verify_advertising_payment` — fail-closed replacement.
- [ ] (`verify_level_unlock_payment` — already safe; no change needed.)

## 2. Apply Edge Function Fix

- [ ] Update `functions/store-verify-payment/index.ts` — fail-closed HTTP 503 guard when `PAYSTACK_SECRET_KEY` absent.
- [ ] Deploy the updated Edge Function.

## 3. Deploy Webhook Edge Function

- [ ] Create `handle-paystack-webhook` Edge Function from `payment-hardening/functions/handle-paystack-webhook/index.ts`.
- [ ] Set `PAYSTACK_SECRET_KEY` env var for the Edge Function.
- [ ] Apply migration `payment-hardening/migrations/16_webhook_hardening.sql` (unique constraint on `paystack_webhook_events.event_id` + reference indexes).

## 4. Centralise Secret Management

- [ ] Ensure the **same** Paystack secret is set in BOTH:
  - [ ] `app_secrets.paystack_secret_key` (DB, service-role seed).
  - [ ] `PAYSTACK_SECRET_KEY` env var (all Edge Functions).
- [ ] Confirm the secret is **not** in any frontend `VITE_` variable.
- [ ] Confirm `.env` remains gitignored.

## 5. Register Webhook in Paystack

- [ ] In the Paystack dashboard, add the webhook URL: `https://<project>.supabase.co/functions/handle-paystack-webhook`.
- [ ] Enable events: `charge.success`, `charge.failed`.
- [ ] (Staging: use test-mode webhook first.)

## 6. Staging Validation (before production)

- [ ] Run a **test-mode** transaction through each flow (store, advertising, level unlock).
- [ ] Confirm fail-closed behavior: remove secret → verify returns error / HTTP 503.
- [ ] Confirm webhook grants entitlements server-authoritatively.
- [ ] Confirm duplicate webhook events do not grant duplicate access.
- [ ] Confirm `enroll_tuition` is blocked without a verified unlock.

## 7. Production Cutover

- [ ] Switch `PAYSTACK_SECRET_KEY` and `app_secrets.paystack_secret_key` to the **live** key.
- [ ] Switch Paystack webhook to the production URL (if using separate staging/prod webhook endpoints).
- [ ] Monitor webhook delivery and `paystack_webhook_events` for processing errors.
- [ ] Verify first real payment end-to-end (store, advertising, level unlock).

## 8. Post-Deployment

- [ ] Monitor for fail-closed errors (indicates secret misconfiguration).
- [ ] Review `paystack_webhook_events` for unprocessed events.
- [ ] Set up alerting on webhook signature failures and processing errors.
- [ ] Document the secret rotation procedure (update both DB and env atomically).

## Safety Reminders

- ❌ Never modify the live DB without approval.
- ❌ Never deploy to production without approval.
- ❌ Never make real payments during testing (use test mode).
- ❌ Never expose secrets (frontend, logs, error messages).
- ❌ Never reset/delete live data.
- ❌ Never change unrelated features.

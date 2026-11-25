# PHASE 3A — STORE PAYMENT LIFECYCLE IMPLEMENTATION REPORT

**Date:** 2026-11-18
**Environment:** Staging `bbalabtjwztafugjhmau`
**Branch:** `phase3a-store-payment-repair`

---

## 1. CODEBASE CHANGES

### 1.1 `schema-recovery/proposed-migrations/12_functions.sql`

**Change:** Rewrote `verify_store_payment` (line ~1330) with complete completion logic and added currency validation (Phase 3A).

The function now implements the full async verification completion path:

1. **Identity & ownership check:** Resolves `auth.uid()` → `profiles.id`, verifies the order belongs to the caller.
2. **Already-paid idempotency:** If the order is already paid with the matching reference, returns the existing payment/receipt without reprocessing.
3. **Already-paid guard:** If the order is paid with a different reference, returns an error.
4. **Amount cross-check:** Rejects mismatched client-reported amount.
5. **Fail-closed secret check:** Returns error if `app_secrets.paystack_secret_key` is missing or too short.
6. **Async job completion path** (when `paystack_verify_job IS NOT NULL`):
   - Reads `net._http_response` for the stored job ID
   - If response not yet written → returns `{status: 'verifying'}` (retry)
   - If timed out or error → clears the job, returns timeout error
   - If HTTP status ≠ 200 → returns error with Paystack message
   - Validates `status: true`, `data.status IN ('success','completed')`
   - **Validates currency = NGN** (Phase 3A addition)
   - Validates reference matches
   - Validates amount matches (kobo = `total_ngn * 100`)
   - Marks order `paid`, sets `paid_at`, clears `paystack_verify_job`
   - Creates payment record (idempotent: checks for existing payment by `paystack_reference`)
   - Creates receipt record (idempotent: checks for existing receipt by `order_id`)
   - Returns `{status: 'paid', server_verified: true, ...}`
7. **New job issuance path** (when no job in flight):
   - Issues `net.http_post()` to `https://api.paystack.co/transaction/verify/{reference}`
   - Stores `paystack_reference` and `paystack_verify_job` on the order
   - Returns `{status: 'verifying'}`

### 1.2 `payment-hardening/migrations/17_store_order_completion.sql`

**Change:** Added `orders.paystack_verify_job bigint` column + `idx_orders_paystack_verify_job` index.

```sql
ALTER TABLE public.orders ADD COLUMN IF NOT EXISTS paystack_verify_job bigint;
CREATE INDEX IF NOT EXISTS idx_orders_paystack_verify_job
  ON public.orders (paystack_verify_job);
```

### 1.3 `payment-hardening/functions/handle-paystack-webhook/index.ts`

**Change (Phase 3, retained):** Fixed `handleLevelUnlockSuccess` to read `payload.level_id` (fallback `examination_level_id`), and resolve `programme_id` from `examination_levels` when absent.

---

## 2. STAGING DEPLOYMENT

All changes were deployed exclusively to staging `bbalabtjwztafugjhmau`:

| Action | Result |
|--------|--------|
| Migration 17 applied | ✅ `orders.paystack_verify_job` column + index confirmed present |
| `verify_store_payment` rewritten | ✅ Deployed via `CREATE OR REPLACE FUNCTION` |
| Currency validation added | ✅ Applied to staging function (Phase 3A) |
| `handle_paystack_webhook` RPC (DB) | ✅ Present, HMAC-SHA512 validated, UNIQUE(event_id) dedup |
| Webhook Edge Function | ⚠️ NOT deployed (no Edge Functions deployed on staging yet; deploy pending) |
| Edge Function env secret `PAYSTACK_SECRET_KEY` | ✅ Configured (test-mode placeholder) |
| DB `app_secrets.paystack_secret_key` | ✅ Configured (test-mode placeholder, length verified) |

**Staging function verification (post-deploy):**

| Marker | Value |
|--------|-------|
| `reads_job_result` (`net._http_response`) | ✅ true |
| `tracks_job` (`paystack_verify_job`) | ✅ true |
| `marks_paid` (`status = 'paid'`) | ✅ true |
| `fail_closed` (secret check) | ✅ true |
| `creates_payment` | ✅ true |
| `creates_receipt` | ✅ true |

---

## 3. SECURITY DESIGN

### 3.1 Server-Authoritative Confirmation

Payment confirmation is **entirely server-authoritative**. The frontend `confirmStorePayment` can only call the `verify_store_payment` RPC; it cannot set order status directly. The order is marked paid only when:
- The pg_net job response exists in `net._http_response`
- HTTP status is 200
- Paystack reports `status: true`
- Transaction status is `success` or `completed`
- Reference matches
- Amount matches (in kobo)
- Currency matches (NGN)
- The order belongs to the authenticated user

### 3.2 No Trust of Frontend or pg_net Submission

- `pg_net` job submission (`net.http_post` return) is NOT treated as proof of payment.
- `status: 'verifying'` is NOT proof of payment.
- Only the validated `net._http_response` content triggers the paid transition.

### 3.3 Fail-Closed Behavior

- Missing/short secret → error, zero state change
- HTTP non-200 → error, order not marked paid
- Timeout → job cleared, error returned, retry possible
- Missing response → `{status: 'verifying'}`, retry loop continues

### 3.4 Duplicate Prevention

- **Payment idempotency:** Checks for existing payment by `paystack_reference` before insert.
- **Receipt idempotency:** Checks for existing receipt by `order_id` before insert.
- **Already-paid guard:** Prevents reprocessing of paid orders.
- **Webhook dedup:** UNIQUE constraint on `paystack_webhook_events.event_id` prevents duplicate webhook processing.

---

## 4. ASYNC VERIFICATION RECOVERY

| Scenario | Handling |
|----------|----------|
| Pending (response not yet written) | Returns `{status: 'verifying'}`; frontend retries |
| Successful | Completes: marks paid, creates payment + receipt |
| Failed (Paystack reports failure) | Returns error; order remains pending; job preserved for retry |
| HTTP error (non-200) | Returns error with Paystack message; order remains pending |
| Timeout | Clears job (`paystack_verify_job = NULL`); returns timeout error; retry issues new job |
| Missing response row | Returns `{status: 'verifying'}`; retry loop continues |
| Malformed response | Returns error via coalesced JSON parsing; no state change |

**No indefinite stuck-in-verification:** The timeout path clears the job and returns an error, allowing the frontend to retry with a fresh job.

---

## 5. WEBHOOK INTEGRATION

The DB `handle_paystack_webhook` RPC:
- Validates HMAC-SHA512 signature (constant-time comparison via `extensions.hmac`)
- Deduplicates via UNIQUE(event_id) constraint
- Processes `charge.success` and `charge.failed` events
- Updates `payment_transactions` status (NOT orders directly — the async RPC and webhook are complementary, not conflicting)

**No conflict with async mechanism:** The webhook updates `payment_transactions` (a separate table from `orders`/`payments`). The async `verify_store_payment` RPC handles order status, payment, and receipt creation. Both paths are idempotent and do not independently grant duplicate entitlements for store orders.

**Edge Function webhook (not yet deployed):** The TypeScript Edge Function in `payment-hardening/functions/handle-paystack-webhook/index.ts` provides full entitlement delivery (store access, tuition unlock, ad activation) with raw-body HMAC validation and idempotent processing. It is the recommended webhook endpoint but has not been deployed to staging yet.

---

## 6. FILES CHANGED SUMMARY

| File | Change | Phase |
|------|--------|-------|
| `schema-recovery/proposed-migrations/12_functions.sql` | Rewrote `verify_store_payment` with completion logic + currency validation | 3 / 3A |
| `payment-hardening/migrations/17_store_order_completion.sql` | Added `orders.paystack_verify_job` column + index | 3 |
| `payment-hardening/functions/handle-paystack-webhook/index.ts` | Fixed level-unlock payload keys | 3 |

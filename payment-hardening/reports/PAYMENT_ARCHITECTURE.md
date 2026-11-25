# VALENCE — UPDATED PAYMENT ARCHITECTURE (Phase 2B)

**Date:** 2026-11-18
**Status:** Reflects the Phase 2B hardening package (fixes + webhook Edge Function), **not yet deployed to live.**

---

## 1. Payment Flows (updated)

### Flow A — Store order (RPC path, primary)
```
Frontend (storeOrders.js)
  → create_store_order RPC            [creates 'pending' order + order_items]
  → Paystack InlineJS checkout (public key)
  → verify_store_payment RPC          [server-authoritative; FAIL-CLOSED if no secret]
       → pg_net job → Paystack verify API → validate → mark 'paid' + payments + receipts
  (or) handle-paystack-webhook Edge Function [charge.success → mark 'paid' + payments + receipts]
```

### Flow B — Store order (Edge Function path, secondary)
```
Frontend
  → store-checkout Edge Function      [creates 'pending' order + order_items; server-authoritative prices]
  → Paystack InlineJS checkout
  → store-verify-payment Edge Function [FAIL-CLOSED HTTP 503 if no secret]
       → Paystack verify API → mark 'paid' + payments + receipts
```

### Flow C — Level/tuition unlock
```
Frontend (payments.js)
  → resolve_examination_level RPC     [read-only]
  → create_level_unlock_payment RPC   [creates 'pending' payment_transactions row]
  → Paystack InlineJS checkout
  → verify_level_unlock_payment RPC   [FAIL-CLOSED if no secret]
       → pg_net job → Paystack verify → validate → mark 'successful' + student_fee_unlocks + payment_receipts
  → enroll_tuition RPC                [gated by has_unlocked_level]
  (or) handle-paystack-webhook Edge Function [charge.success → mark 'successful' + unlock + receipt]
```

### Flow D — Advertising
```
Frontend (advertising.js)
  → create_advertising_payment RPC    [creates 'pending' advertising_payments + sets campaign total]
  → Paystack InlineJS checkout
  → verify_advertising_payment RPC    [FAIL-CLOSED if no secret]
       → pg_net job → Paystack verify → validate → mark 'succeeded' + campaign 'active'
  (or) handle-paystack-webhook Edge Function [charge.success → mark 'succeeded' + campaign 'active']
```

### Flow E — Webhook (NEW, operational endpoint)
```
Paystack → POST /functions/handle-paystack-webhook  [X-Paystack-Signature header]
  → HMAC-SHA512 verify (raw body + PAYSTACK_SECRET_KEY)
  → dedup by event_id (DB unique constraint)
  → dispatch to store/advertising/level-unlock handler
  → server-authoritative entitlement grant (idempotent)
```

## 2. Secret Management (updated)

| Secret | Source | Used by |
|--------|--------|---------|
| Paystack secret KEY | `app_secrets.paystack_secret_key` (DB, service-role-only) **AND** `PAYSTACK_SECRET_KEY` env (Edge Functions) | RPC verify functions + Edge Functions + webhook signature |
| Paystack public key | `VITE_PAYSTACK_PUBLIC_KEY` (frontend) | InlineJS SDK checkout initiation |

Both server-side sources must hold the same value. Fail-closed everywhere if absent.

## 3. Payment State Transition Map

**Every path that can set paid/successful/active (all server-authoritative):**

| Target state | Set by | Guard |
|--------------|--------|-------|
| `orders.status = 'paid'` | `verify_store_payment` RPC, `store-verify-payment` EF, `handle-paystack-webhook` EF | Requires secret + Paystack verification (or signed webhook) |
| `advertising_payments.status = 'succeeded'` + campaign `active` | `verify_advertising_payment` RPC, `handle-paystack-webhook` EF | Requires secret + Paystack verification |
| `payment_transactions.status = 'successful'` + `student_fee_unlocks` | `verify_level_unlock_payment` RPC, `handle-paystack-webhook` EF | Requires secret + Paystack verification |
| `payments` + `receipts` (store) | `verify_store_payment` RPC, `store-verify-payment` EF, `handle-paystack-webhook` EF | Requires verified payment |

**No path grants an entitlement from unverified client input.** All transitions require either a Paystack verify-job completion or a signature-verified webhook.

## 4. Key Tables

`orders`, `order_items`, `payments`, `receipts`, `payment_transactions`, `payment_receipts`, `advertising_payments`, `advertising_campaigns`, `student_fee_unlocks`, `tuition_enrolments`, `paystack_webhook_events`, `app_secrets`.

## 5. Frontend Clients

- `src/lib/paystack.js` — InlineJS v2 SDK loader (public key only).
- `src/lib/storeOrders.js` — store client (RPC path).
- `src/lib/payments.js` — tuition/level-unlock client.
- `src/lib/advertising.js` — ad campaign client.

## 6. Edge Functions

| Function | Path | Role |
|----------|------|------|
| `store-checkout` | `functions/store-checkout/` | Creates pending order (server-authoritative prices) |
| `store-verify-payment` | `functions/store-verify-payment/` | Verifies + marks paid (FAIL-CLOSED) |
| `handle-paystack-webhook` | `payment-hardening/functions/handle-paystack-webhook/` | Webhook receiver (NEW, signature-verified, idempotent) |

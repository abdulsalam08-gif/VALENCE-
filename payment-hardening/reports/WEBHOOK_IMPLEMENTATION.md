# VALENCE — PAYSTACK WEBHOOK IMPLEMENTATION REPORT (Phase 2B, Step 3)

**Date:** 2026-11-18
**Status:** Edge Function implemented in codebase; **NOT deployed to production.**
**Safety:** No production deployment, no live secret, no real payments.

---

## 1. Summary

A dedicated Paystack webhook Edge Function has been implemented at:
`valence/payment-hardening/functions/handle-paystack-webhook/index.ts`

This closes the **HIGH-severity gap** identified in the Phase 2 audit: the DB RPC `handle_paystack_webhook` existed but was **not operationally configured** as an endpoint, so Paystack events never arrived. The new Edge Function is a complete, signature-verified, idempotent webhook receiver that grants entitlements server-authoritatively for **all three payment flows** (store orders, advertising, level/tuition unlocks).

## 2. Security Properties

| Requirement | Implementation |
|-------------|----------------|
| **Verify Paystack signature securely** | HMAC-SHA512 of the raw request body using `PAYSTACK_SECRET_KEY`, computed via the Web Crypto API (`crypto.subtle`). Signature read from `X-Paystack-Signature` header. |
| **Use raw request body for signature validation** | `await req.text()` captures the exact bytes Paystack signed. JSON is parsed **only after** signature validation passes. The HMAC covers the raw byte string, not a re-serialized version. |
| **Validate event structure** | Checks `event_id` and `event` are present; rejects malformed payloads (400). |
| **Match transaction references** | Each handler looks up the payment record by `paystack_reference`/`reference` and validates it against the signed payload. |
| **Validate amount and currency** | `validateAmountCurrency()` checks Paystack's amount (kobo × 100 = NGN) matches the expected amount, and currency is `NGN`. Mismatch → event ignored (no grant). |
| **Event deduplication** | `paystack_webhook_events.event_id` checked before processing; a DB-level **unique constraint** (added by migration `16_webhook_hardening.sql`) enforces single-insertion even under concurrent delivery. |
| **Idempotent processing** | Each handler re-checks the current payment state before transitioning (e.g., `IF status = 'paid'` → no re-grant). Safe to re-run. |
| **Handle successful and failed events** | `charge.success` grants entitlements; `charge.failed` marks the corresponding transaction `failed`. Other events are recorded. |
| **Prevent duplicate entitlement grants** | Idempotent state checks before every grant (payment, receipt, unlock, campaign activation). |
| **Avoid trusting client-provided payment status** | Status is taken from the **signed** Paystack payload, not from any client input. The webhook is server-to-server; the signature is the only trust anchor. |
| **Avoid exposing internal error details** | Catch-all returns generic `{"error": "Webhook processing error."}` (500). No stack traces, no secret material, no internal state in responses. |
| **Fail closed if secret unavailable** | If `PAYSTACK_SECRET_KEY` is absent/short, returns HTTP 503 **before** any state transition. |

## 3. Entitlement Coverage

### `charge.success` triggers server-authoritative transitions:

| Flow | Transition | Idempotency guard |
|------|-----------|-------------------|
| **Store order** | `orders.status = 'paid'`, create `payments` + `receipts` | Skips if order already `paid`; skips payment/receipt if they already exist. |
| **Advertising** | `advertising_payments.status = 'succeeded'`, `advertising_campaigns.status = 'active'` | Skips if payment already `succeeded`. |
| **Level/tuition unlock** | `payment_transactions.status = 'successful'`, create `student_fee_unlocks` + `payment_receipts` | Skips if transaction already `successful`; skips unlock/receipt if they already exist. |

### `charge.failed`:
- Marks the corresponding store order `payment_failed`, advertising payment `failed`, or transaction `failed` — **but never reverts an already-paid/succeeded record** (guarded against late/out-of-order failed events).

## 4. Handler Dispatch Logic

The function tries handlers in order, first match wins:
1. `handleStoreOrderSuccess` — looks up `orders` by `paystack_reference`.
2. `handleAdvertisingSuccess` — looks up `advertising_payments` by `paystack_reference`.
3. `handleLevelUnlockSuccess` — looks up `payment_transactions` by `reference`.

A reference that matches no record is silently ignored (returns no result), and the event is still marked processed (recorded for audit). This prevents unhandled references from causing errors or retries.

## 5. Critical Finding: DB RPC is Incomplete

The existing DB RPC `handle_paystack_webhook` (in `12_functions.sql`) only updates `payment_transactions.status`. It does **NOT** grant `student_fee_unlocks`, create `payment_receipts`, or handle store orders / advertising. **The Edge Function is therefore required for full entitlement delivery** — the RPC alone is insufficient. This was confirmed in staging testing (staging test report §3, Test 1): the RPC marked the transaction `successful` but the unlock/receipt counts remained 0 until the Edge Function's grant logic was applied.

## 6. Supporting Migration

`valence/payment-hardening/migrations/16_webhook_hardening.sql`:
- Adds `UNIQUE (event_id)` constraint on `paystack_webhook_events` — DB-level dedup guarantee.
- Adds reference indexes on `payment_transactions`, `orders`, `advertising_payments` — speeds up webhook lookups (the hot path).

## 7. Deployment Notes (NOT deployed)

To deploy (with separate approval):
1. Create the Edge Function `handle-paystack-webhook` in the Supabase project.
2. Set the `PAYSTACK_SECRET_KEY` environment variable (test key in staging, live key in production).
3. Apply migration `16_webhook_hardening.sql` to add the unique constraint + indexes.
4. Register the webhook URL (`https://<project>.supabase.co/functions/handle-paystack-webhook`) in the Paystack dashboard.
5. Enable the relevant events: `charge.success`, `charge.failed`.
6. Test in staging with a test-mode transaction before enabling in production.

## 8. Files

- `valence/payment-hardening/functions/handle-paystack-webhook/index.ts` — the Edge Function.
- `valence/payment-hardening/migrations/16_webhook_hardening.sql` — dedup constraint + indexes.

# PHASE 3K — HTTP-Boundary Test Results (Detailed)

**Project:** VALENCE — Phase 3K (STAGING ONLY — `bbalabtjwztafugjhmau`)
**Endpoint:** `https://bbalabtjwztafugjhmau.supabase.co/functions/v1/handle-paystack-webhook`
**Harness:** `payment-hardening/3k_http_test_matrix.py`
**Note:** Response bodies are the actual gateway/function responses. The test secret value is intentionally omitted.

## Per-Case Results

| # | Case | HTTP | Latency | Response (actual, truncated) | Verdict |
|---|---|---|---|---|---|
| 1 | Valid sig + store-order success | 200 | 4.97s | `{"status":"processed","event_id":"3k-evt-store-1","event_type":"charge.success","message":"Store order payment confirmed and order marked paid.","order_id":"555…"}` | ✅ |
| 2 | Invalid signature | 401 | 0.06s | `{"error":"Invalid webhook signature."}` | ✅ |
| 3 | Missing signature | 401 | 0.06s | `{"error":"Missing webhook signature."}` | ✅ |
| 4 | Malformed JSON (valid sig) | 400 | 0.07s | `{"error":"Invalid webhook payload."}` | ✅ |
| 5 | Unknown event type | 200 | 1.28s | `{"status":"processed","event_id":"3k-evt-unknown","event_type":"charge.refunded","message":"Webhook recorded."}` | ✅ |
| 6 | Duplicate event_id | 200 | 0.54s | `{"status":"duplicate","event_id":"3k-evt-store-1","message":"Webhook event already processed."}` | ✅ |
| 7 | Duplicate txn ref (already paid) | 200 | 2.22s | `{"status":"processed","event_id":"3k-evt-store-dupref","event_type":"charge.success","message":"Store order already paid; entitlement not re-granted."}` | ✅ |
| 8 | Valid advertising success | 200 | 2.59s | `{"status":"processed","event_id":"3k-evt-ads-1","event_type":"charge.success","message":"Advertising payment verified and campaign activated.","campaign_id":"33…"}` | ✅ |
| 9 | Valid level-unlock success | 200 | 3.85s | `{"status":"processed","event_id":"3k-evt-level-1","event_type":"charge.success","message":"Level unlock payment verified and entitlement granted.","transaction_id":"66…"}` | ✅ |
| 10 | Invalid amount | 200 | 2.12s | `{"status":"processed","event_id":"3k-evt-badamt","event_type":"charge.success"}` (no entitlement) | ✅ |
| 11 | Invalid currency | 200 | 2.04s | `{"status":"processed","event_id":"3k-evt-badcur","event_type":"charge.success"}` (no entitlement) | ✅ |
| 12 | Missing reference | 400 | 0.07s | `{"error":"Webhook event missing transaction reference."}` | ✅ |
| 13 | Replay processed event | 200 | 0.54s | `{"status":"duplicate","event_id":"3k-evt-level-1","message":"Webhook event already processed."}` | ✅ |
| 14 | No matching transaction | 200 | 2.20s | `{"status":"processed","event_id":"3k-evt-nomatch","event_type":"charge.success"}` (no entitlement) | ✅ |
| 15 | Retry after success | 200 | 0.24s | `{"status":"duplicate","event_id":"3k-evt-ads-1","message":"Webhook event already processed."}` | ✅ |
| 16 | charge.failed store order | 200 | 1.31s | `{"status":"processed","event_id":"3k-evt-storefail","event_type":"charge.failed","message":"Store order marked payment_failed."}` | ✅ |
| 17 | charge.failed on successful | 200 | 1.90s | `{"status":"processed","event_id":"3k-evt-levelfail-late","event_type":"charge.failed"}` (no revert) | ✅ |
| 18 | DB failure | INS | — | Inspected: try/catch returns generic 500; not forced to avoid DB disruption | ⚠️ Inspected |
| 19 | No-apikey reachability + safe errors | 200 | 1.15s | `{"status":"processed","event_id":"3k-evt-noauth","event_type":"charge.success"}`; sensitive_leak=False | ✅ |
| 20 | Availability & latency | OK | ~1.35s avg | 3 sequential POSTs, all reachable | ✅ |

## Key Observations
- **Latencies** for fulfilment cases (1–3s) reflect multiple sequential PostgREST calls (dedup insert + handler reads/updates + mark-processed). Negative cases (signature/JSON) are sub-100ms (fail fast before DB). All well within the 30s request timeout.
- **No sensitive data** in any response: no secret material, no stack traces, no internal table state. Confirmed by automated `sensitive_leak` scan (test 19).
- **Idempotency confirmed at DB level:** exactly 1 payment, 1 receipt, 1 unlock, 1 txn-receipt after multiple replays/retries of the same references.
- **Fail-closed behavior:** cases with invalid/missing signature never reached the DB (no events recorded for those cases).

## Cleanup Confirmation
- 14 test webhook events deleted; `paystack_webhook_events` table empty.
- All synthetic fulfilment rows deleted (profile, advertiser, campaign, advertising_payment, 2 orders, payment_transaction, payments, receipts, unlocks, payment_receipts).
- 3 diagnostic probe functions deleted (verified 404 after deletion).

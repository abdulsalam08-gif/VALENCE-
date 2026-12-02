# PHASE 3K — HTTP-Boundary Test Matrix

**Project:** VALENCE — Phase 3K (STAGING ONLY — `bbalabtjwztafugjhmau`)
**Endpoint:** `https://bbalabtjwztafugjhmau.supabase.co/functions/v1/handle-paystack-webhook`
**Method:** Synthetic Paystack events only. Signatures computed against a known **test** secret set on staging for validation. No real customer payments.
**Harness:** `payment-hardening/3k_http_test_matrix.py` (secret via `PHASE3K_TEST_SECRET` env var — not committed).

## Test Matrix (20 cases)

| # | Case | Input | Expected | Result |
|---|---|---|---|---|
| 1 | Valid signature + charge.success → store order | ref `3kstore0001`, amount 500000 kobo, status success, valid HMAC | 200 processed; order→paid, payment+receipt | ✅ 200 processed |
| 2 | Invalid signature | valid body, wrong HMAC | 401 | ✅ 401 |
| 3 | Missing signature header | valid body, no `X-Paystack-Signature` | 401 | ✅ 401 |
| 4 | Malformed JSON (valid sig over non-JSON) | raw `this-is-not-json`, valid HMAC | 400 | ✅ 400 |
| 5 | Unknown event type | `charge.refunded`, valid HMAC | 200 recorded (no state change) | ✅ 200 recorded |
| 6 | Duplicate event_id | re-post case-1 event | 200 duplicate | ✅ 200 duplicate |
| 7 | Duplicate txn ref (already paid) | new event_id, ref `3kstore0001` (paid) | 200 "already paid; not re-granted" | ✅ 200 already-paid |
| 8 | Valid charge.success → advertising | ref `3kads0001`, amount 1000000 kobo | 200; campaign→active | ✅ 200; campaign active |
| 9 | Valid charge.success → level unlock | ref `3klevel0001`, amount 300000 kobo | 200; txn→successful, unlock+receipt | ✅ 200; unlock granted |
| 10 | Invalid amount | ref `3kstore0002`, amount 999999 (wrong) | 200, no entitlement | ✅ 200, no entitlement |
| 11 | Invalid currency | ref `3kstore0002`, amount ok, currency USD | 200, no entitlement | ✅ 200, no entitlement |
| 12 | Missing reference | valid sig, no `reference` | 400 | ✅ 400 |
| 13 | Replay processed event | re-post case-9 event | 200 duplicate | ✅ 200 duplicate |
| 14 | No matching transaction | ref `3k-nonexistent-ref` | 200, no entitlement | ✅ 200, no entitlement |
| 15 | Retry after success | re-post case-8 event | 200 duplicate | ✅ 200 duplicate |
| 16 | charge.failed → store order | ref `3kstore0002`, status failed | 200; order→payment_failed | ✅ 200; payment_failed |
| 17 | charge.failed on already-successful | ref `3klevel0001` (successful), failed | 200, no revert | ✅ 200, no revert |
| 18 | DB failure | (would require disrupting DB) | safe 500, no details | ⚠️ Inspected (not forced) |
| 19 | No-apikey reachability + safe errors | valid sig, **no Supabase apikey** | 200 reachable; no sensitive data | ✅ 200; sensitive_leak=False |
| 20 | Availability & latency | 3 valid POSTs | reachable < 30s | ✅ OK (avg ~1.3s) |

## Synthetic Test Data (created, used, then cleaned up)
- Profile `11111111-…`, advertiser `22222222-…`, campaign `33333333-…` (pending), advertising_payment `44444444-…` (ref `3kads0001`, 10000 NGN, pending).
- Order `55555555-…` (ref `3kstore0001`, 5000 NGN, pending), order `77777777-…` (ref `3kstore0002`, 5000 NGN, pending).
- payment_transaction `66666666-…` (ref `3klevel0001`, 3000 NGN, pending, payload `level_id=bbbb0000-…-0001`).
- All test rows and 14 webhook events deleted after validation. DB returned to prior clean state.

## Distinction
- **Actual HTTP tests:** cases 1–17, 19, 20 (real requests to the staging endpoint).
- **Inspected (not executed):** case 18 (DB failure) — forcing a real DB failure risks data integrity; the code path (try/catch → generic 500) was inspected instead.
- **Simulated:** all events are synthetic Paystack payloads; no real Paystack deliveries.

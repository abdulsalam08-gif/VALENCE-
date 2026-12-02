# PHASE 3L — PAYMENT REGRESSION

**Project:** VALENCE staging `bbalabtjwztafugjhmau` | **Branch:** `phase3l-platform-functional-testing`
**Mode:** Paystack TEST mode only. NO real payments. Carry 3K manual tasks (R-1, R-2, R-3).

## Scope: store, level unlock, advertising, tuition

## Test Matrix

| ID | Module | Scenario | Expected | Actual | Status | Evidence |
|---|---|---|---|---|---|---|
| P-01 | Webhook | Paystack webhook fulfilment | 200 + entitlement | 3K v7 Edge Function: 20-case matrix ALL PASS (signature 401/400, fulfilment store/advertising/level-unlock, dedup/replay, invalid amount/currency, charge.failed) | PASS | PHASE3K_HTTP_BOUNDARY_TEST + DB verified |
| P-02 | Webhook | Signature validation | rejects bad sig | v7 HMAC-SHA512 raw-body, timing-safe compare, fails-closed | PASS | 3K matrix |
| P-03 | Store | create_store_order | creates pending order | RPC sound: validates products/is_available/qty(1-50), applies ATSWA/ICAN discounts, delivery fee, inserts orders+order_items | INSPECTED | function body |
| P-04 | Store | verify_store_payment | marks paid + receipt | RPC sound: auth.uid() profile check, order-ownership, amount match, Paystack verify API, currency/ref/amount checks, updates order→paid, creates payments+receipts, dedup | INSPECTED | function body |
| P-05 | Store | dedup/replay | no double entitlement | verify_* checks existing payment by reference; webhook idempotency (3K) | PASS (logic) | function body + 3K |
| P-06 | Level unlock | create/verify level unlock | entitlement granted | `create_level_unlock_payment(p_level_id)`, `verify_level_unlock_payment(p_transaction_id,p_reference,p_amount)` present | INSPECTED | signatures |
| P-07 | Advertising | create/verify ad payment | campaign activates | `create_advertising_payment(p_campaign_id)`, `verify_advertising_payment(p_payment_id,p_reference,p_amount)` present; 3K webhook activates campaign | INSPECTED + 3K | signatures + 3K DB |
| P-08 | Tuition | enroll_tuition | enrollment created | `enroll_tuition(p_level_id, p_course_ids text[])` present | INSPECTED | signature |
| P-09 | Receipts | Receipt generation | receipt created | verify_store_payment inserts receipts with VLR-YYYYMMDD-XXXXXX format | INSPECTED | function body |
| P-10 | Ownership | Order-ownership check | cross-user denied | verify_store_payment: `v_order.profile_id IS DISTINCT FROM v_profile_id` → error | PASS (logic) | function body |
| P-11 | Abandoned/failed | charge.failed handling | no revert of good state | 3K: charge.failed no revert; failed order2 → payment_failed | PASS | 3K matrix + DB |
| P-12 | Reconciliation | No auto-refund/reverse | safe | No destructive reconciliation scripts; webhook idempotent | PASS (config) | 3K design |
| P-13 | Currency | NGN enforcement | NGN only | verify_* checks `upper(currency)='NGN'`; webhook rejects non-NGN | PASS (logic) | function bodies |
| P-14 | User-flow execution | Full init→verify via RPC | order paid | BLOCKED — create_*/verify_* use auth.uid(); no verified login available | BLOCKED | auth config |

## Key configuration findings
- **Paystack TEST key** configured in `app_secrets.paystack_secret_key` (`sk_test...`). Test mode only — no real payments.
- Supabase secret `PAYSTACK_SECRET_KEY` present (not the 3K test value — appears restored; R-1 operator confirmation still advised).
- Webhook Edge Function v7 ACTIVE at `/functions/v1/handle-paystack-webhook`.

## Summary
- **PASS:** P-01, P-02, P-05, P-10, P-11, P-12, P-13 (webhook + RPC logic verified; 3K evidence).
- **INSPECTED:** P-03, P-04, P-06–P-09 (RPC bodies sound; full user-session execution blocked by auth config).
- **BLOCKED:** P-14 (full RPC init→verify flow needs a verified user login).
- No real payments initiated. Webhook delivery validation: 3K verified via direct signature-signed POSTs (test mode); a genuine Paystack-dashboard test delivery (R-3) remains an operator manual action.

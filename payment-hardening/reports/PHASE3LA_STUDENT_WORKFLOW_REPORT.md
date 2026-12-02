# PHASE 3L-A — TASK C: STUDENT WORKFLOW TEST REPORT

**Project:** VALENCE · **Environment:** STAGING `bbalabtjwztafugjhmau` · **Branch:** `phase3l-a-staging-auth-recovery` · **Date:** 2026-11-27
**Status:** PASS (store checkout + payment-verification flow functional in Paystack TEST mode) — no real funds

## 1. Test Precondition

Authenticated session from TASK B (user `409d1b37-11af-4cb9-99cc-3ae41a74c5bb`, token in `/tmp/3la_token.txt`). **Paystack TEST mode only.** No real payments. Seed data fetched:

- Product: `cccc0000-0000-0000-0000-000000000001` — "ATSWA Past Question Pack", `price_ngn` 5000, `is_available` true
- Lagos delivery zone: `dddd0000-0000-0000-0000-000000000001` (fee_ngn 1000)
- Programme: `aaaa0000-0000-0000-0000-000000000001` (ATSWA)
- Exam level: `bbbb0000-0000-0000-0000-000000000001`

## 2. Student Workflow Test Matrix

| # | Test | Expected | Actual | Status |
|---|------|----------|--------|--------|
| C-01 | `create_store_order` (user token): 2 × ATSWA Pack + Lagos zone | 200, pending order | 200, order `36b5a234-7a24-4c65-8999-f663b59f3818`, total NGN 10,400 (subtotal 9,400 + delivery 1,000, discount 600) | PASS |
| C-02 | Discount logic on store order | discount applied | "ICAN Past Questions (6% off)" −600 NGN applied automatically | PASS |
| C-03 | `verify_store_payment` with **wrong amount** | reject | "The reported payment amount does not match the order total." | PASS |
| C-04 | `verify_store_payment` correct amount + fake reference | async Paystack verify | status "verifying" → async result "Paystack verification failed: Transaction reference not found." (fake ref, no real payment) | PASS |
| C-05 | Order ownership / status in DB | order bound to profile | order `pending`, `profile_id` = test user | PASS |

## 3. Key Result — Major Unlock

**`create_store_order` and `verify_store_payment` now execute with a real user access token.** In prior 3L these RPCs were not reachable through an authenticated session. With the working GoTrue session (TASK B), the full student purchase path is now functionally testable:

- Cart/order creation works with correct totals (subtotal + delivery fee − discount).
- Amount-mismatch protection works (C-03 rejects wrong amounts).
- Payment verification correctly calls Paystack in TEST mode and reports the result; a fake reference is correctly reported as "not found" (C-04). **No real transaction occurred.**

## 4. Not Tested / Limitations

- **Genuine Paystack TEST-mode payment completion** (a real test-mode charge + verified webhook) was **NOT** performed — requires a genuine test-mode transaction and webhook delivery (TASK H / 3K R-3). The verify path is proven to invoke Paystack and handle results, but a fully-confirmed paid order is not demonstrated here.
- Learning-platform content access, communities, and messaging are covered at the data/RLS level in 3L; deep content-rendering is out of scope for this config-recovery phase.

## 5. Conclusion

**PASS.** Student store checkout and payment-verification flows are functional with a real authenticated session in Paystack TEST mode. Amount validation and async Paystack verification work correctly. Genuine test-mode payment completion remains for TASK H / 3K carry-forward.

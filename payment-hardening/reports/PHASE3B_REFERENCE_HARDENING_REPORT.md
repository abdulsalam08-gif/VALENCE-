# PHASE 3B — REFERENCE HARDENING REPORT

**Project:** VALENCE payment architecture — Phase 3B (staging only)
**Staging project:** `bbalabtjwztafugjhmau`
**Live project:** `gdgeogzmrvxtwdqtlwbu` — **NOT touched, NOT modified**
**Date:** 2026-11-25
**Status:** UNIQUE constraints applied to staging; reference-reuse detection validated.

---

## 1. Objective

Determine whether UNIQUE constraints can safely be added on `paystack_reference` across `orders`, `advertising_payments`, `payment_transactions`, and `payments`, so the same reference cannot be improperly associated with multiple transactions/orders. Do NOT add constraints blindly.

## 2. Pre-Add Analysis (per table)

| Table | `paystack_reference` | Nullable | Existing index | Existing rows | Duplicates | NULLs | NULL-permitted |
|-------|------------------------|----------|----------------|---------------|------------|-------|----------------|
| `orders` | text | YES | `idx_orders_paystack_reference` (non-unique) | 0 | 0 | — | YES (pending orders before payment) |
| `advertising_payments` | text | NO | `advertising_payments_paystack_reference_key` (UNIQUE, pre-existing) | 0 | 0 | — | N/A (NOT NULL) |
| `payment_transactions` | text | YES | `idx_payment_transactions_reference` (non-unique, on `reference`) | 0 | 0 | — | YES |
| `payments` | text | YES | none | 0 | 0 | — | YES |

**NULL handling:** PostgreSQL UNIQUE allows multiple NULLs (NULL ≠ NULL). All three nullable tables permit NULLs by design (records are `pending` with NULL reference before Paystack verification). **Safe.**

**Cross-table same-reference intent:** A store order's reference legitimately appears in BOTH `orders.paystack_reference` AND `payments.paystack_reference` (the payment record mirrors the order). These are **different tables**, so a UNIQUE constraint on each independently is correct and does **not** conflict — the same reference across tables is intended.

## 3. Constraints Applied (staging)

Migration: `/home/user/valence/payment-hardening/migrations/18_reference_unique_constraints.sql`

| # | Constraint | Table | Applied | Verified |
|---|-----------|-------|---------|----------|
| 1 | `orders_paystack_reference_key` | `orders` | YES | `pg_indexes` confirms UNIQUE |
| 2 | `payment_transactions_paystack_reference_key` | `payment_transactions` | YES | `pg_indexes` confirms UNIQUE |
| 3 | `payments_paystack_reference_key` | `payments` | YES | `pg_indexes` confirms UNIQUE |
| 4 | `advertising_payments_paystack_reference_key` | `advertising_payments` | Pre-existing | Confirmed UNIQUE |
| 5 | `student_fee_unlocks_profile_level_key` | `student_fee_unlocks` | YES (added during E2E) | `pg_indexes` confirms UNIQUE |

**Constraint #5 detail:** Added during E2E testing. The `verify_level_unlock_payment` RPC uses `ON CONFLICT (profile_id, examination_level_id) DO NOTHING`, which requires a UNIQUE constraint. Without it, the INSERT failed (`42P10`). Existing rows: 0 duplicates. This prevents duplicate unlocks for the same level (entitlement idempotency boundary).

## 4. Reference-Reuse Detection (Application Layer)

`verify_store_payment` (v3, in `12_functions.sql`, applied staging) adds application-layer reference-reuse detection **before** verification: it checks whether the reference is already associated with a different order and returns `'This payment reference is already associated with another order.'`

## 5. Test: T-SEC-11 (Reference Reuse)

| Test ID | Scenario | Expected | Actual | Pass/Fail |
|---------|----------|----------|--------|-----------|
| T-SEC-11 | New order, verify with an already-paid reference (`P3B-ST-SUCCESS-01`) | Rejected with reference-reuse error | `{"error":"This payment reference is already associated with another order."}` | **PASS** |

## 6. Post-Add Integrity Verification

| Check | Result |
|-------|--------|
| Duplicate `paystack_reference` in `orders` | 0 |
| Duplicate `paystack_reference` in `payment_transactions` | 0 |
| Duplicate `paystack_reference` in `payments` | 0 |
| Duplicate `paystack_reference` in `advertising_payments` | 0 |
| Duplicate `(profile_id, examination_level_id)` in `student_fee_unlocks` | 0 |

## 7. Conclusion

- All four `paystack_reference` UNIQUE constraints are **safe and applied** to staging.
- NULL handling is compatible (Postgres UNIQUE permits multiple NULLs; nullable-by-design is preserved).
- Cross-table same-reference (order + payment) is intended and unaffected.
- Reference-reuse detection (application layer) plus DB-level UNIQUE constraints provide **defense-in-depth** against a reference being improperly associated with multiple transactions/orders.
- **NOT applied to production.** Production deployment requires separate explicit approval.

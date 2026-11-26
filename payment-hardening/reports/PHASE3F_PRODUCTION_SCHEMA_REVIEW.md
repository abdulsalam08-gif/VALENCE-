# PHASE 3F — PRODUCTION SCHEMA REVIEW

**VALENCE — Review of Phase 3C/3D/3E changes & production migration proposal**
**Project:** staging `bbalabtjwztafugjhmau` (validated). **Live `gdgeogzmrvxtwdqtlwbu`:** NEVER touched; **NO migration applied.**
**Date:** 2026-11-18 **Branch:** `phase3f-webhook-resolution-launch-readiness`
**Status:** REVIEW ONLY. **Production migration NOT applied.**

---

## 1. Summary

This review assesses the schema/RPC changes from Phases 3C/3D/3E against the **live schema snapshot** (`schema-recovery/live-schema-snapshot/`). The review identifies **critical production schema differences** — several staging-only schema additions are **required** for the payment RPCs to function on live, and several reference-uniqueness/index additions are **required** for idempotency and webhook dedup race-safety. **No migration was applied to production.**

## 2. Migration Inventory (Phase 3C/3D/3E)

| Migration | Phase | Content | Live status |
|---|---|---|---|
| `16_webhook_hardening.sql` | 3B | `paystack_webhook_events_event_id_key` UNIQUE + 3 lookup indexes | **NOT on live** |
| `17_store_order_completion.sql` | 3 | `orders.paystack_verify_job bigint` + `idx_orders_paystack_verify_job` | **NOT on live (CRITICAL)** |
| `18_reference_unique_constraints.sql` | 3B | UNIQUE indexes on orders/payments/payment_transactions paystack_reference + student_fee_unlocks (profile, level) | **NOT on live** |
| Phase 3D schema repair | 3D | `products.examination_level_id uuid` + FK | **NOT on live** |
| `12_functions.sql` RPCs | 3C | verify_* RPCs with `net.http_get` + completion logic; create_advertising_payment; enroll_tuition; handle_paystack_webhook | **NOT deployed to live** |
| `12b_payment_functions_supplement.sql` RPCs | 3D | create_store_order (el.level_name fix); create_level_unlock_payment; fetch_*; resolve_examination_level (level_name fix) | **NOT deployed to live** |

## 3. Staging-vs-Live Schema Differences (CRITICAL FINDINGS)

The following exist on **staging** but are **absent on live**. Each is required for the payment system to function correctly in production.

### 3.1 CRITICAL — `orders.paystack_verify_job` (Phase 3, migration 17)
- **Staging:** `orders.paystack_verify_job bigint` column + `idx_orders_paystack_verify_job` index.
- **Live:** **ABSENT.** The live `orders` table has no `paystack_verify_job` column.
- **Impact:** `verify_store_payment` references `v_order.paystack_verify_job`. **On live, the RPC would fail with `42703: column "paystack_verify_job" does not exist`.** The store verify RPC is **non-functional on live** without this migration.
- **Required action:** apply migration 17 (`ALTER TABLE orders ADD COLUMN paystack_verify_job bigint` + index) **before** deploying `verify_store_payment`.

### 3.2 CRITICAL — `products.examination_level_id` (Phase 3D)
- **Staging:** `products.examination_level_id uuid` + FK to `examination_levels(id)`.
- **Live:** **ABSENT.** Live `products` has 8 columns, no `examination_level_id`.
- **Impact:** `create_store_order` references `p.examination_level_id`. **On live, the RPC would fail with `42703`.** Store order creation is **non-functional on live** without this.
- **Required action:** apply `ALTER TABLE products ADD COLUMN examination_level_id uuid REFERENCES examination_levels(id)` **before** deploying `create_store_order`.

### 3.3 REQUIRED — Reference UNIQUE constraints (Phase 3B, migration 18)
- **Staging:** UNIQUE indexes `orders_paystack_reference_key`, `payments_paystack_reference_key`, `payment_transactions_paystack_reference_key`, `student_fee_unlocks_profile_level_key`.
- **Live:** **ABSENT.** Live only has `advertising_payments_paystack_reference_key`.
- **Impact:**
  - Without `student_fee_unlocks_profile_level_key`, `verify_level_unlock_payment`'s `ON CONFLICT (profile_id, examination_level_id) DO NOTHING` fails (`42P10`). **Level-unlock fulfilment non-functional on live.**
  - Without the paystack_reference UNIQUE indexes, reference reuse / duplicate payments are not DB-enforced (application-only). Defense-in-depth gap.
- **Required action:** apply migration 18.

### 3.4 REQUIRED — Webhook dedup uniqueness (Phase 3B, migration 16)
- **Staging:** `paystack_webhook_events_event_id_key UNIQUE (event_id)`.
- **Live:** **ABSENT.**
- **Impact:** Webhook dedup (SELECT-then-INSERT) is **race-unsafe** on live — concurrent duplicate events could both insert. The webhook's dedup guarantee requires this UNIQUE constraint.
- **Required action:** apply migration 16 (event_id UNIQUE).

### 3.5 REQUIRED — Lookup indexes (Phase 3B, migration 16)
- **Staging:** `idx_payment_transactions_reference`, `idx_orders_paystack_reference`, `idx_advertising_payments_paystack_reference`.
- **Live:** **ABSENT** (only `idx_ad_payments_campaign` exists on payment tables).
- **Impact:** webhook reference lookups (the hot path) would be unindexed on live → performance risk under load. Not a correctness blocker, but a production-readiness concern.
- **Required action:** apply migration 16 indexes.

## 4. Schema Compatibility Check

| Table | Staging vs Live | Compatible? |
|---|---|---|
| `orders` | Staging has `paystack_verify_job`; live does not | **INCOMPATIBLE** (RPC depends on it) |
| `products` | Staging has `examination_level_id`; live does not | **INCOMPATIBLE** (RPC depends on it) |
| `payment_transactions` | Both have `paystack_verify_job`, `paystack_reference` | Compatible |
| `advertising_payments` | Both have `paystack_verify_job`, `paystack_reference` (UNIQUE) | Compatible |
| `payments` | Same columns | Compatible |
| `receipts` | Same columns (store receipts, `order_id`) | Compatible |
| `payment_receipts` | Same columns (level-unlock receipts, `transaction_id`) | Compatible |
| `student_fee_unlocks` | Same columns; staging has extra UNIQUE index | Compatible (index addition) |
| `paystack_webhook_events` | Same columns; staging has extra `event_id` UNIQUE | Compatible (constraint addition) |

**Note:** Live `orders.status` default is `'unpaid'`; staging `create_store_order` inserts `'pending'` explicitly. Not a conflict (explicit insert), but the default differs.

## 5. RPC Dependencies

| RPC | Schema dependencies | Status on live |
|---|---|---|
| `verify_store_payment` | `orders.paystack_verify_job`, `orders.paystack_reference`, `payments`, `receipts` | **BLOCKED** (missing `orders.paystack_verify_job`) |
| `create_store_order` | `products.examination_level_id`, `examination_levels.level_name`, `orders`, `order_items`, `product_prices`, `delivery_zones` | **BLOCKED** (missing `products.examination_level_id`) |
| `verify_level_unlock_payment` | `payment_transactions.paystack_verify_job`, `student_fee_unlocks` UNIQUE (profile, level), `payment_receipts` | **BLOCKED** (missing UNIQUE index) |
| `verify_advertising_payment` | `advertising_payments.paystack_verify_job`, `advertising_campaigns` | Compatible (column exists on live) |
| `create_level_unlock_payment` | `payment_transactions`, `examination_levels`, `student_fee_unlocks` | Compatible |
| `enroll_tuition` | `tuition_enrolments`, `has_unlocked_level` | Compatible |
| `resolve_examination_level` | `examination_levels.level_name` | Compatible (after RPC fix) |
| `fetch_my_tuition_enrolments` | `examination_levels.level_name` | Compatible (after RPC fix) |

## 6. Existing Production Data

- **No data migration required.** All changes are **additive** (new columns are nullable; new indexes/constraints are non-destructive).
- **`products.examination_level_id`:** nullable → existing products get NULL (no migration). Existing products retain current behavior.
- **`orders.paystack_verify_job`:** nullable bigint → existing orders get NULL (no migration).
- **UNIQUE constraints/indexes:** must be verified to have **no existing duplicates** before creation (Phase 3B analysis confirmed 0 duplicates on staging; production must be checked before applying — see deployment plan).

## 7. Constraints & Indexes Summary

**Already on live (no action):**
- `advertising_payments_paystack_reference_key` UNIQUE (paystack_reference)
- `advertising_payments.paystack_verify_job` column
- `payment_transactions.paystack_verify_job` column
- PKs on all payment tables

**Must be added to live (from staging):**
- `orders.paystack_verify_job` column + `idx_orders_paystack_verify_job`
- `products.examination_level_id` column + FK
- `paystack_webhook_events_event_id_key` UNIQUE
- `orders_paystack_reference_key`, `payments_paystack_reference_key`, `payment_transactions_paystack_reference_key` UNIQUE
- `student_fee_unlocks_profile_level_key` UNIQUE
- `idx_payment_transactions_reference`, `idx_orders_paystack_reference`, `idx_advertising_payments_paystack_reference`

## 8. Migration Order (Required sequence)

To avoid breaking RPCs, migrations must be applied in this order:

1. **Schema additions first** (columns + indexes/constraints):
   - `products.examination_level_id` + FK
   - `orders.paystack_verify_job` + index
   - `paystack_webhook_events_event_id_key` UNIQUE + lookup indexes
   - reference UNIQUE indexes (orders/payments/payment_transactions/student_fee_unlocks)
2. **Verify no duplicates** exist before creating UNIQUE indexes (production data check).
3. **RPC deployments second** (after columns exist):
   - `12_functions.sql` (verify RPCs, create_advertising_payment, enroll_tuition, handle_paystack_webhook)
   - `12b_payment_functions_supplement.sql` (create_store_order, create_level_unlock_payment, fetch_*, resolve_examination_level)
4. **Edge Function** `handle-paystack-webhook` deployment (after webhook tables/constraints ready).

## 9. Backward Compatibility

- **Additive-only:** all schema changes add nullable columns or indexes/constraints. **No existing columns, data, or behavior are removed or altered.**
- **RPC changes are backward-compatible:** the fixes correct references to real column names; the verify RPCs add completion logic (the pre-fix RPCs were incomplete/non-functional).
- **Frontend compatibility:** RPC signatures are unchanged (`create_store_order(jsonb,uuid,text)`, `verify_store_payment(uuid,text,int)`, etc.). No frontend changes required for the RPC fixes.

## 10. Transaction Safety

- Schema changes (`ALTER TABLE ADD COLUMN`, `CREATE INDEX`) are **non-transactional-blocking** for existing reads/writes in Postgres (ADD COLUMN is fast; CREATE INDEX is non-blocking for reads but blocks writes only during creation — schedule in a low-traffic window).
- UNIQUE index creation on large tables can be slow and blocks writes during creation — **schedule during a maintenance window** and verify no duplicates first.
- RPC deployments (`CREATE OR REPLACE FUNCTION`) are atomic and take effect immediately for new calls.

## 11. Rollback Strategy

| Change | Rollback | Notes |
|---|---|---|
| `products.examination_level_id` | `ALTER TABLE products DROP COLUMN examination_level_id` | Breaks `create_store_order` again — only roll back if reverting the store feature |
| `orders.paystack_verify_job` | `ALTER TABLE orders DROP COLUMN paystack_verify_job` | Breaks `verify_store_payment` — only roll back with RPC revert |
| UNIQUE indexes/constraints | `DROP INDEX`/`ALTER TABLE DROP CONSTRAINT` | Non-destructive; re-adding is safe |
| RPCs | Re-deploy prior version | Prior versions were broken — retain fixes |

## 12. Environment Variables & Secrets

- **Edge Function env:** `PAYSTACK_SECRET_KEY`, `SUPABASE_URL`, `SUPABASE_SERVICE_ROLE_KEY` must be configured on the **live** Edge Function (the webhook reads `PAYSTACK_SECRET_KEY` from env; fail-closed 503 if absent).
- **DB secret:** `app_secrets.paystack_secret_key` must be populated on live (used by verify RPCs). Verify present before deployment.
- **No live Paystack credentials used in this phase.** Secrets must be set via the secure secret mechanism (not inlined).

## 13. Storage Dependencies

- Receipts use `receipt_url` (nullable, currently NULL). No storage bucket dependency for receipts in the current RPCs (URLs are null). No storage migration required.

## 14. Payment References, Entitlements, Receipts

- **Payment references:** UNIQUE constraints enforce one-reference-one-record (Phase 3B). The same reference appears in both `orders.paystack_reference` and `payments.paystack_reference` by design (different tables — correct).
- **Entitlements:** store (order_items), level-unlock (student_fee_unlocks, UNIQUE on profile+level), advertising (campaign activation), tuition (tuition_enrolments). All entitlement boundaries enforced.
- **Receipts:** store uses `receipts` (order_id); level-unlock uses `payment_receipts` (transaction_id). Both tables exist on live. Idempotent (existing-receipt check before insert).

## 15. Conclusion

The production schema **requires** the staging-only additions (Section 3) before the payment RPCs can function. The two **CRITICAL** blockers are `orders.paystack_verify_job` and `products.examination_level_id` — without them, `verify_store_payment` and `create_store_order` fail on live. The reference UNIQUE constraints and webhook event_id UNIQUE are **required** for idempotency and dedup race-safety. All changes are **additive and backward-compatible**. **No migration was applied to production.**

## 16. Test Classification

- **Code inspection:** RPC source vs live schema.
- **DB validation:** staging constraints/indexes vs live snapshot (pg_constraint, pg_indexes, information_schema).
- **NOT performed:** production migration application (prohibited without approval).

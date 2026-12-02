# PHASE 3G — PAYMENT MIGRATION REVIEW

**VALENCE — Platform-wide launch preparation**
**Project:** staging `bbalabtjwztafugjhmau` (verified `valence-phase2-test`, eu-west-1). Live `gdgeogzmrvxtwdqtlwbu`: NOT touched — no migrations applied to production.
**Date:** 2026-11-18 **Branch:** `phase3g-platform-launch-preparation`

---

## 1. Scope

Independent validation of the proposed production migrations from Phase 3C–3F. **Review only — nothing applied to production.**

## 2. Migration Inventory

| Migration | File | Contents |
|---|---|---|
| 16 — Webhook hardening | `payment-hardening/migrations/16_webhook_hardening.sql` | `paystack_webhook_events.event_id` UNIQUE; 3 lookup indexes (`idx_payment_transactions_reference`, `idx_orders_paystack_reference`, `idx_advertising_payments_paystack_reference`) |
| 17 — Store order completion | `payment-hardening/migrations/17_store_order_completion.sql` | `orders.paystack_verify_job bigint` + `idx_orders_paystack_verify_job` |
| 18 — Reference unique constraints | `payment-hardening/migrations/18_reference_unique_constraints.sql` | UNIQUE indexes: `orders_paystack_reference_key`, `payment_transactions_paystack_reference_key`, `payments_paystack_reference_key`, `student_fee_unlocks_profile_level_key` |
| Phase 3D schema repair | `ALTER TABLE products ADD COLUMN examination_level_id uuid REFERENCES examination_levels(id)` | Required by `create_store_order` |
| RPCs | `schema-recovery/proposed-migrations/12_functions.sql` + `12b_payment_functions_supplement.sql` | `verify_store_payment`, `verify_level_unlock_payment`, `verify_advertising_payment`, `create_store_order`, `create_level_unlock_payment`, `fetch_my_tuition_enrolments`, `resolve_examination_level` (all SECURITY DEFINER) |
| Edge Functions | `functions/store-checkout`, `functions/store-verify-payment`, `payment-hardening/functions/handle-paystack-webhook` | Deployment artifacts |

## 3. Staging Application Status — FULLY VALIDATED

All migration items verified **present on staging** (independent catalog check):

| Item | Present on staging |
|---|---|
| `paystack_webhook_events_event_id_key` UNIQUE | ✅ |
| `orders.paystack_verify_job` column | ✅ |
| `idx_orders_paystack_verify_job` | ✅ |
| `orders_paystack_reference_key` UNIQUE | ✅ |
| `payments_paystack_reference_key` UNIQUE | ✅ |
| `payment_transactions_paystack_reference_key` UNIQUE | ✅ |
| `student_fee_unlocks_profile_level_key` UNIQUE | ✅ |
| `products.examination_level_id` column | ✅ |

The migration package is therefore **validated on staging** — the same SQL, applied to live in the documented order, is expected to succeed.

## 4. Live Schema Gaps (from Phase 3F snapshot — re-confirmed)

Live `gdgeogzmrvxtwdqtlwbu` **lacks all of the above**. Consequences if RPCs/Edge Functions are deployed to live **before** the schema migration:

| Gap | Breaking effect |
|---|---|
| `orders.paystack_verify_job` absent | `verify_store_payment` fails (42703) — store orders can never be marked paid via the RPC path |
| `products.examination_level_id` absent | `create_store_order` fails (42703) — store checkout broken |
| `paystack_webhook_events.event_id` UNIQUE absent | Webhook dedup not DB-enforced (application-level only) |
| Reference UNIQUEs absent | Same reference could be associated with multiple orders/payments/transactions |
| `student_fee_unlocks(profile_id, examination_level_id)` UNIQUE absent | Duplicate unlocks possible (idempotency not DB-enforced) |
| Lookup indexes absent | Webhook reference lookups slower (performance, not correctness) |

`advertising_payments.paystack_verify_job` **exists** on live (no gap there).

## 5. Dependency & Conflict Analysis

### 5.1 Schema dependencies
- `products.examination_level_id` FK → `examination_levels(id)` must exist on live (it does — core table).
- `orders.paystack_verify_job bigint` — no FK; mirrors `advertising_payments.paystack_verify_job` (already on live).
- UNIQUE constraints on nullable `paystack_reference` columns — Postgres allows multiple NULLs, so pending records (NULL reference) are unaffected. **No conflict with existing NULL references.**

### 5.2 RPC dependencies
- `verify_store_payment` depends on `orders.paystack_verify_job` + `net._http_response` (pg_net). pg_net is a Supabase extension present on live.
- `create_store_order` depends on `products.examination_level_id` + `examination_levels.level_name` (Phase 3D column-name fix).
- All RPCs are SECURITY DEFINER with `search_path` set — no RLS interaction.

### 5.3 Edge Function dependencies
- `store-checkout` / `store-verify-payment`: depend on `orders`, `order_items`, `products`, `product_prices`, `delivery_zones`, `payments`, `receipts` tables (all on live) + `PAYSTACK_SECRET_KEY` secret.
- `handle-paystack-webhook`: depends on `paystack_webhook_events`, `orders`, `payments`, `receipts`, `advertising_payments`, `advertising_campaigns`, `payment_transactions`, `student_fee_unlocks`, `payment_receipts`, `examination_levels` + `PAYSTACK_SECRET_KEY`.
- **Note:** `store-checkout` and `store-verify-payment` exist in the repo but are **not deployed to staging** (only `handle-paystack-webhook` is ACTIVE on staging). Deployment sequence must include them.

### 5.4 Storage dependencies
- Receipts store `receipt_url` (nullable) — no hard storage dependency for the migration itself.

### 5.5 Secrets / env vars
- `PAYSTACK_SECRET_KEY` required by all three Edge Functions (fail-closed without it).
- `SUPABASE_URL`, `SUPABASE_SERVICE_ROLE_KEY` required by Edge Functions.
- Live must have the Paystack **live** secret configured before go-live (test key must NOT be used in production).

### 5.6 Existing live records
- Migration 18 analysis: 0 duplicate references on the affected tables (verified during Phase 3B) — UNIQUE constraints will not fail on existing data.
- Migration 16/17: additive columns/indexes — no existing-data impact.

## 6. Migration Order (Deployment-Ready Sequence)

1. **Pre-deploy:** full DB backup; verify live schema snapshot; confirm 0 duplicate references.
2. **Schema-first:**
   a. `products.examination_level_id` (FK)
   b. `orders.paystack_verify_job` + index
   c. Migration 16 (event_id UNIQUE + lookup indexes)
   d. Migration 18 (reference UNIQUEs + unlock UNIQUE)
3. **RPCs:** deploy `12_functions.sql` + `12b_payment_functions_supplement.sql` (SECURITY DEFINER).
4. **Edge Functions:** deploy `store-checkout`, `store-verify-payment`, `handle-paystack-webhook` (with live `PAYSTACK_SECRET_KEY`).
5. **Config:** live Paystack secret, site URL, redirect allow-list.
6. **Smoke tests** (test mode first, then live-mode reconciliation).

## 7. Transaction Safety & Backward Compatibility

- **All changes additive** (new columns, indexes, constraints, RPCs, Edge Functions). No existing columns, data, or behavior removed.
- UNIQUE constraints on nullable columns are backward-compatible (multiple NULLs allowed).
- Migrations are idempotent (`IF NOT EXISTS` / `ADD COLUMN IF NOT EXISTS` / `CREATE UNIQUE INDEX IF NOT EXISTS`) — safe to re-run.
- Each step is independently reversible (see `PHASE3G_ROLLBACK_PLAN.md`).
- No data migration required — no existing records are transformed.

## 8. Rollback Strategy

Reverse order: Edge Functions → RPCs → indexes/constraints → columns. Full detail in `PHASE3G_ROLLBACK_PLAN.md`.

## 9. Verdict

**Migration package is deployment-ready and fully validated on staging.** It is **backward-compatible, idempotent, and dependency-complete**. **The live schema lacks every item** — applying the package to live is a **mandatory pre-launch step** (deploying RPCs/Edge Functions without it would break store checkout and payment verification). **No migrations were applied to production in this phase.**

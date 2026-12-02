# PHASE 3D — SCHEMA DRIFT REPORT

**Project:** VALENCE staging (`bbalabtjwztafugjhmau`). **Live `gdgeogzmrvxtwdqtlwbu`:** NEVER touched.
**Date:** 2026-11-18 **Branch:** `phase3d-success-path-webhook-resolution`
**Scope:** Investigate `products.examination_level_id` + `create_store_order` RPC defect. Repair stays on staging, separately validated. No silent schema change.

---

## 1. Summary

`create_store_order` was **broken on staging** with `42703: column p.examination_level_id does not exist`. Investigation confirmed this is **not staging-only drift** — the **canonical/live `products` table never had `examination_level_id`**, and the RPC (from the `12b` supplement) **references columns that do not exist** on `products` and `examination_levels`. The defects are **RPC code bugs**, not a missing migration. A **safe, staging-only repair** was applied and validated.

## 2. Actual Staging `products` Structure (before repair)

8 columns: `id, name, description, product_type, price_ngn, is_available, created_at, updated_at`.
**No `examination_level_id`.**

## 3. Canonical / Live `products` Structure (`02_tables.sql:1113`)

Identical 8 columns — **no `examination_level_id`**. No `ALTER TABLE products` exists anywhere in the live snapshot or proposed migrations.

**Conclusion:** `examination_level_id` was **never part of the `products` schema**. The `create_store_order` RPC was written against an assumed column that does not exist.

## 4. RPC Dependency & Defects

`create_store_order` (in `12b_payment_functions_supplement.sql`) references:

| Line | Reference | Defect |
|---|---|---|
| 110 | `LEFT JOIN examination_levels el ON el.id = p.examination_level_id` | `products.examination_level_id` does not exist → `42703` |
| 107 | `el.name AS level_name` | `examination_levels` has `level_name`, not `name` → `42703: column el.name does not exist` |

Additionally, the same defect class affected other RPCs:
- `fetch_my_tuition_enrolments`: `lvl.name` → should be `lvl.level_name`.
- `resolve_examination_level`: `SELECT id, code, name, ...` → `examination_levels.name` does not exist.

**Cause:** The `12b` supplement was captured from the live DB but contains RPC code that references non-existent column names — a defect in the captured/deployed SQL, not a staging schema drift.

## 5. Impact

- **`create_store_order` completely broken** → store purchases via RPC returned `42703`, no order created. Store purchase flow non-functional on staging (and would be on live if deployed as-is).
- `fetch_my_tuition_enrolments` / `resolve_examination_level` similarly broken (would error at runtime).

## 6. Repair (STAGING-ONLY, separately validated)

### 6.1 Schema (staging)
```sql
ALTER TABLE public.products
  ADD COLUMN IF NOT EXISTS examination_level_id uuid
  REFERENCES public.examination_levels(id);
```
Added as **nullable** (existing products unaffected; FK optional).

### 6.2 RPC code fixes (in `12b_payment_functions_supplement.sql`)
- `el.name` → `el.level_name` (create_store_order)
- `lvl.name` → `lvl.level_name` (fetch_my_tuition_enrolments)
- `SELECT id, code, name, ...` → `SELECT id, code, level_name AS name, ...` (resolve_examination_level)

### 6.3 Deployment
Re-deployed the corrected `12b` functions to staging.

## 7. Validation (actual execution)

| RPC | Result |
|---|---|
| `create_store_order` | ✅ Order `2b386045-6a61-419d-8060-f40b658f0ba6` created (subtotal ₦10,000, 6% discount ₦600, total ₦9,400, pending) |
| `resolve_examination_level` | ✅ Returns FR / Foundation / ₦100,000 |
| `create_level_unlock_payment` | ✅ ref `LUN-9387192B0559`, ₦100,000 pending |

## 8. Scope & Constraints Honored

- **Staging-only** repair; **live project never touched**.
- Repair applied and **separately validated** before being documented.
- **No silent schema change** — documented here with cause, impact, and repair.
- The schema addition is **minimal and nullable**; the RPC code fixes correct references to the real column names.
- **Production deployment requires separate explicit approval** — this repair has NOT been applied to live.

## 9. Test Classification

- **Code inspection:** RPC source vs table schemas.
- **DB validation:** staging `products` columns; post-repair order creation.
- **Actual execution:** create_store_order, resolve_examination_level, create_level_unlock_payment.

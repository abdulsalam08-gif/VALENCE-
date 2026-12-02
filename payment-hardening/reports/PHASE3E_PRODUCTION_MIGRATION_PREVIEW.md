# PHASE 3E — PRODUCTION MIGRATION PREVIEW

**VALENCE — Production migration proposal for Phase 3C/3D schema & RPC changes**
**Project:** staging `bbalabtjwztafugjhmau` (validated). **Live `gdgeogzmrvxtwdqtlwbu`:** NEVER touched; **NOT applied**.
**Date:** 2026-11-18 **Branch:** `phase3e-blocker-resolution-success-completion`
**Status:** PROPOSAL ONLY — **requires separate explicit approval before any production application.**

---

## 1. Summary

This document proposes the production migration for the **schema + RPC changes** validated on staging in Phase 3D (and re-validated in Phase 3E). The changes fix a defect that broke `create_store_order` and related payment RPCs on staging. **These changes have NOT been applied to production.** This preview documents safety, dependencies, rollback, existing-record impact, and constraints.

## 2. Changes Proposed

### 2.1 Schema change (one table)

```sql
-- Add the nullable column the create_store_order RPC expects.
ALTER TABLE public.products
  ADD COLUMN IF NOT EXISTS examination_level_id uuid
  REFERENCES public.examination_levels(id);
```

- **Column:** `examination_level_id uuid`, **nullable**, FK → `examination_levels(id)`.
- **Why nullable:** existing products need not have a level; the RPC uses `LEFT JOIN`, so NULL is valid (product is treated as ICAN default category).

### 2.2 RPC code fixes (three functions in `12b_payment_functions_supplement.sql`)

| Function | Defect (before) | Fix |
|---|---|---|
| `create_store_order` | `el.name AS level_name` (column `examination_levels.name` does not exist) | `el.level_name AS level_name` |
| `fetch_my_tuition_enrolments` | `lvl.name` (column does not exist) | `lvl.level_name` |
| `resolve_examination_level` | `SELECT id, code, name, ...` (column does not exist) | `SELECT id, code, level_name AS name, ...` |

All three referenced `examination_levels.name`, but the real column is `level_name`. The fixes align the RPCs with the actual schema.

## 3. Dependencies

- **`examination_levels` table** must exist and be populated before applying (it does — it's a core table; the FK requires it).
- **`12b_payment_functions_supplement.sql`** functions must be redeployed **after** the column is added (the RPCs reference `p.examination_level_id` and `el.level_name`).
- The verify RPCs (`verify_store_payment`, `verify_level_unlock_payment`, `verify_advertising_payment`) in `12_functions.sql` use `net.http_get` (Phase 3C fix) — no change needed here, but they should be confirmed deployed.
- **Reference UNIQUE constraints** (Phase 3B, `18_reference_unique_constraints.sql`) must be present for idempotency guarantees.

## 4. Existing-Record Impact

- **`products` table:** adding a nullable column is a **non-breaking, backward-compatible** change. Existing products get `examination_level_id = NULL`. No data migration needed. Products without a level retain current behavior (ICAN default categorization in `create_store_order`).
- **No existing data is modified or deleted.** The change is additive.

## 5. Validation (performed on staging, Phase 3D + 3E)

| Check | Result |
|---|---|
| `ALTER TABLE products ADD COLUMN examination_level_id` | ✅ Applied (nullable, FK) |
| `create_store_order` | ✅ Order created (subtotal ₦10,000, 6% discount, total ₦9,400, pending) |
| `resolve_examination_level` | ✅ Returns FR / Foundation / ₦100,000 |
| `create_level_unlock_payment` | ✅ ref, ₦100,000 pending |
| Full store success E2E (Phase 3E) | ✅ Genuine Paystack test-mode success → paid → payment → receipt → entitlement |

## 6. Rollback Strategy

The changes are **safely reversible**:

### 6.1 RPC rollback
Re-deploy the **previous** (pre-fix) versions of the three RPCs from version control. However, the pre-fix RPCs were **broken** (referenced non-existent columns), so rollback would restore the broken state — rollback is only appropriate if a different defect is introduced. The fixes are correct and should be retained.

### 6.2 Schema rollback
```sql
ALTER TABLE public.products DROP COLUMN IF EXISTS examination_level_id;
```
- **Warning:** dropping the column will break `create_store_order` again (it references `p.examination_level_id`). Schema rollback must be paired with reverting the RPC to a version that does not reference the column, OR keeping the column.
- **Recommendation:** retain the column; it is additive and non-breaking. Drop only if a full revert of the store-order feature is required.

## 7. Constraints & Safety

- **Staging-only validation.** All changes validated on `bbalabtjwztafugjhmau`.
- **Live project never touched.** `gdgeogzmrvxtwdqtlwbu` untouched.
- **No production deployment** performed or authorized in Phase 3E.
- **No real payments, no live credentials.**
- The migration is **additive and non-breaking** (nullable column + column-name corrections to match the real schema).

## 8. Production Application Checklist (NOT executed)

Before applying to production, the following must be explicitly approved and executed in order:

1. ✅ Confirm production project identity (`gdgeogzmrvxtwdqtlwbu`) — **verify before every step**.
2. ⬜ Apply `ALTER TABLE products ADD COLUMN examination_level_id` (nullable FK).
3. ⬜ Re-deploy the three fixed RPCs (`create_store_order`, `fetch_my_tuition_enrolments`, `resolve_examination_level`).
4. ⬜ Confirm reference UNIQUE constraints (Phase 3B) are present.
5. ⬜ Validate on production with a test-mode transaction (browser checkout + verify) — **production deployment requires separate explicit approval.**

## 9. Test Classification

- **Code inspection:** defect root cause, fix correctness.
- **DB validation:** column addition, RPC execution on staging.
- **Actual execution:** create_store_order, resolve_examination_level, full store success E2E (genuine test-mode).
- **Not performed:** production application (prohibited without explicit approval).

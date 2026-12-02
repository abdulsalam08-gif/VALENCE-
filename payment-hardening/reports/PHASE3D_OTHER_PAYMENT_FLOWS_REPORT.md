# PHASE 3D — OTHER PAYMENT FLOWS REPORT

**Project:** VALENCE staging (`bbalabtjwztafugjhmau`). **Live `gdgeogzmrvxtwdqtlwbu`:** NEVER touched.
**Date:** 2026-11-18 **Branch:** `phase3d-success-path-webhook-resolution`
**Scope:** Advertising, examination-level unlocking, tuition flows — create + verify (test mode ONLY).

---

## 1. Summary

The **transaction-creation** RPCs for advertising, level-unlock, and tuition are **validated and working** on staging. The **payment-completion/verify-success** half is **blocked by the same external constraint** as the store flow (Paystack test-mode success requires browser test-card entry; `/transaction/simulate` returns 404). Failure-path verification (abandoned / not-found) was validated in Phase 3C and re-confirmed here. No success was mocked.

## 2. Examination-Level Unlock Flow

### 2.1 Resolve level — VALIDATED
`resolve_examination_level('dddddddd-0000-0000-0000-000000000001')`:
```
level_id: dddddddd-...0001  code: FR  name: Foundation  unlock_fee_ngn: 100000  programme_id: cccccccc-...0001
```
**Fixed** (was `42703` — referenced `examination_levels.name` which does not exist; column is `level_name`). See schema-drift report.

### 2.2 Create unlock payment — VALIDATED (actual DB execution)
`create_level_unlock_payment('dddddddd-...0001')`:
```
transaction_id: dd0d4b9c-3cb9-4a04-a01d-14c1967f0751
reference:       LUN-9387192B0559
amount_ngn:      100000
currency:        NGN
status:          pending
```
Creates a `payment_transactions` row (`level_unlock`, pending). **Never marks anything paid.**

### 2.3 Verify — failure path only
`verify_level_unlock_payment` (Phase 3C fix: `net.http_get`) against an abandoned transaction → correctly rejects ("Paystack transaction not successful: abandoned"). **Success-path verify blocked** (browser test-card required).

## 3. Advertising Flow

### 3.1 Create advertising payment — VALIDATED (actual DB execution)
Fixtures: `advertisers` (55550000-...0001), `advertising_packages` (66660000-...0001, ₦10,000), `advertising_campaigns` (44440000-...0001, status `pending_payment`, weeks=2, placement_count=1).

`create_advertising_payment('44440000-...0001')`:
```
status:     ok
payment_id: c73892ef-6d7c-4fd0-8213-b8d9764e6c94
campaign_id:44440000-...0001
reference:  304796A4934C
amount_ngn: 20000   (2 weeks × 1 placement × ₦10,000)
currency:   NGN
```
Creates an `advertising_payments` row (pending) and sets campaign `total_amount_ngn`. **Never marks paid.**

### 3.2 Verify — failure path only
`verify_advertising_payment` (Phase 3C fix: `net.http_get`) rejects abandoned transactions. **Success-path verify blocked** (browser test-card required).

## 4. Tuition Flow

- `enroll_tuition` exists (creates tuition enrolment; validated in Phase 3C for the unlock path).
- `fetch_my_tuition_enrolments` re-deployed with the `lvl.name` → `lvl.level_name` fix.
- Tuition payment completion also requires Paystack test-mode success → **blocked** (browser test-card).

## 5. Success vs Failure Scenarios

| Flow | Create (test-mode) | Verify failure path | Verify SUCCESS path |
|---|---|---|---|
| Store order | ✅ Validated | ✅ abandoned rejected | ❌ Blocked (browser checkout) |
| Level unlock | ✅ Validated | ✅ abandoned rejected | ❌ Blocked |
| Advertising | ✅ Validated | ✅ abandoned rejected | ❌ Blocked |
| Tuition | ✅ enroll validated | ✅ abandoned rejected | ❌ Blocked |

## 6. Test Classification

- **Actual Paystack test-mode transactions:** transaction initialize calls (HTTP 200); verify calls (HTTP 200 abandoned).
- **Code inspection:** all create/verify RPCs reviewed.
- **DB validation:** `payment_transactions`, `advertising_payments`, `orders`, enrolment rows confirmed.
- **Blocked (external):** all success-path completions (browser test-card required; `/transaction/simulate` 404).
- **Distinguished:** actual test-mode transactions vs simulated tests — no simulated success injected; failure paths are real Paystack responses.

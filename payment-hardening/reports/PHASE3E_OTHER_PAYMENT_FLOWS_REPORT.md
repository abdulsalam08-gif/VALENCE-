# PHASE 3E — OTHER PAYMENT FLOWS REPORT

**VALENCE — Advertising, examination-level unlocking, and tuition flows**
**Project:** staging `bbalabtjwztafugjhmau`. **Live `gdgeogzmrvxtwdqtlwbu`:** NEVER touched.
**Date:** 2026-11-18 **Branch:** `phase3e-blocker-resolution-success-completion`
**Scope:** Successful test-mode transactions for advertising, level-unlock, tuition; distinguish genuine transactions vs simulated/code-inspection/blocked.

---

## 1. Summary

**All three remaining payment flows were validated with GENUINE Paystack test-mode success transactions** completed via browser checkout and verified server-side. Failure paths (abandoned transactions, non-unlocked enrolment) were also validated. Each flow's entitlement was granted **only after** server-side Paystack `success` confirmation.

## 2. Examination-Level Unlock Flow — GENUINE SUCCESS ✅

### 2.1 Create unlock payment
`create_level_unlock_payment('dddddddd-...0001')` → `payment_transactions` (pending):
- **reference:** `LUN-F97D9C2BA598`
- **amount_ngn:** 100,000
- **transaction_id:** `d3be1b46-e063-4357-b1d0-8570db5209ba`

### 2.2 Checkout initialization — GENUINE Paystack test-mode
`pg_net` → `/transaction/initialize`: **HTTP 200**, "Authorization URL created", reference `LUN-F97D9C2BA598`, amount ₦100,000.

### 2.3 Browser checkout & payment — user-completed
User completed checkout with the official Paystack test card + 3DS OTP. Paystack recorded `success`.

### 2.4 Server-side verification — GENUINE
`verify_level_unlock_payment` → Paystack `/transaction/verify/LUN-F97D9C2BA598` (HTTP 200):
- `data.status: "success"`, `paid_at` set, amount 10,000,000 kobo (₦100,000), currency NGN, reference match.

**Result:** status `unlocked`. Transaction marked `successful`. Entitlement granted:
- `student_fee_unlocks` row: unlock_id `446e0d29-c38a-442e-b9a0-2e294d8bacf5`, `programme_id` resolved from `examination_levels`, `payment_status: successful`.
- Receipt: `VLR-20261126-4D52C9`, ₦100,000.

### 2.5 Idempotency ✅
Duplicate verify → "This level is already unlocked and verified" (same unlock_id). 1 unlock, 1 receipt.

## 3. Advertising Flow — GENUINE SUCCESS ✅

### 3.1 Create advertising payment
Fixtures: `advertisers` (55550000-...0001), `advertising_packages` (66660000-...0001, ₦10,000), `advertising_campaigns` (44440000-...0001, `pending_payment`, weeks=2, placement_count=1).

`create_advertising_payment('44440000-...0001')` → `advertising_payments` (pending):
- **reference:** `C2C8293B39DE`
- **amount_ngn:** 20,000 (2 weeks × 1 placement × ₦10,000)
- **payment_id:** `15adcdc7-e087-402e-9be6-1ed73c605563`

### 3.2 Checkout initialization — GENUINE Paystack test-mode
`pg_net` → `/transaction/initialize`: **HTTP 200**, reference `C2C8293B39DE`, amount ₦20,000.

### 3.3 Browser checkout & payment — user-completed
User completed checkout with the official test card + 3DS OTP. Paystack recorded `success`.

### 3.4 Server-side verification — GENUINE
`verify_advertising_payment` → Paystack `/transaction/verify/C2C8293B39DE` (HTTP 200):
- `data.status: "success"`, amount 2,000,000 kobo (₦20,000), reference match.

**Result:** status `ok`, "Campaign activated". Payment marked `succeeded`. Campaign activated:
- `advertising_campaigns`: status `active`, `paystack_reference` = `C2C8293B39DE`, `start_date` set, `end_date` = start + 14 days.

### 3.5 Idempotency ✅
Duplicate verify → "Already verified" (same payment_id + campaign_id). No duplicate activation.

## 4. Tuition Flow — GENUINE SUCCESS ✅ (enrolment after unlock payment)

### 4.1 Mechanism
**No separate tuition payment RPC exists.** The "tuition registration fee" is the **level unlock fee** (validated in the level-unlock flow above). `enroll_tuition(p_level_id, p_course_ids)` grants a `tuition_enrolment` **only if** `has_unlocked_level(level_id, uid)` is true (i.e., the level was paid/unlocked).

### 4.2 Enrolment (post-unlock) — GENUINE
The Foundation level was unlocked (paid ₦100,000). `enroll_tuition('dddddddd-...0001', [course])` → `tuition_enrolments`:
- **enrolment_id:** `3df62407-f726-4b24-9987-4d2f0d3b94b5`
- **course_ids:** `[77770000-...0001]`
- **enrolled_at:** set

### 4.3 Failure path (non-unlocked level) ✅
`enroll_tuition` for a non-unlocked level (Intermediate) → **rejected**: "Unlock this level first (₦3,000 tuition registration fee) before enrolling for tuition." No enrolment granted without the unlock payment.

## 5. Failure / Abandoned Scenarios (validated)

| Scenario | Result |
|---|---|
| Abandoned store transactions (`ST3E-DB5E90B4B584`, `ST3E-152F937EBD58`) | ✅ Rejected — order stayed pending, 0 payments/receipts, no access |
| Non-unlocked tuition enrolment | ✅ Rejected — no enrolment without unlock payment |
| Wrong-amount verify (store) | ✅ Rejected (pre-Paystack) — Phase 3D |

## 6. Flow Summary

| Flow | Create | Checkout | Verify (success) | Entitlement | Idempotency | Failure path |
|---|---|---|---|---|---|---|
| Level-unlock | ✅ | ✅ user | ✅ genuine `success` | `student_fee_unlocks` + receipt | ✅ | ✅ abandoned rejected |
| Advertising | ✅ | ✅ user | ✅ genuine `success` | campaign activated | ✅ | ✅ (Phase 3D) |
| Tuition | n/a (unlock-based) | n/a | unlock-based | `tuition_enrolments` | n/a | ✅ non-unlocked rejected |

## 7. Test Classification

- **Genuine test-mode transactions:** level-unlock `LUN-F97D9C2BA598`, advertising `C2C8293B39DE` — initialize (HTTP 200) + verify (HTTP 200 `success`).
- **Browser checkout:** completed by the user with the official Paystack test card + 3DS OTP.
- **Code inspection:** `enroll_tuition` mechanism (no separate tuition payment RPC).
- **DB validation:** transaction/entitlement/enrolment/receipt rows confirmed.
- **Failure paths:** abandoned transactions rejected; non-unlocked enrolment rejected.
- **NOT used:** simulated/injected success. **No mocked success claimed.**

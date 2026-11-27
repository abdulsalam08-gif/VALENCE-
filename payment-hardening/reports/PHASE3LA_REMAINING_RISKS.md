# PHASE 3L-A — REMAINING RISKS

**Project:** VALENCE · **Environment:** STAGING `bbalabtjwztafugjhmau` · **Branch:** `phase3l-a-staging-auth-recovery` · **Date:** 2026-11-27

## R-1 — Email verification non-functional (CRITICAL)

**Risk:** Without SMTP (OA-1), users cannot verify email addresses, so the normal signup→verify→login path is broken on staging. Authenticated testing was possible only via a GoTrue-signup + SQL-confirm workaround. **Impact:** Production-equivalent user onboarding cannot be validated. **Mitigation:** OA-1 (SMTP configuration). **Residual:** None once SMTP is set and DNS records are live.

## R-2 — Paystack payments/webhook non-functional with real events (CRITICAL)

**Risk:** The stored `PAYSTACK_SECRET_KEY` is invalid (OA-2), so genuine test-mode payment verification and webhook delivery cannot be exercised. The payment **logic** is proven (amount-mismatch rejection, async verify invokes Paystack), but a **confirmed paid order** has not been demonstrated with a real Paystack event. **Impact:** Payment completion + webhook idempotency not validated end-to-end with a real event. **Mitigation:** OA-2 (valid test key). **Residual:** None once key is swapped and a test transaction is triggered.

## R-3 — AI tutor non-operational (HIGH)

**Risk:** No AI credential (OA-3); AI tutor fails safely but is non-functional. **Impact:** AI tutor feature unusable. **Mitigation:** OA-3. **Residual:** None once key is set.

## R-4 — Admin workflows not functionally executed (LOW)

**Risk:** Admin functions are verified admin-gated (INSPECTED) but not executed (no legitimate admin account). **Impact:** Admin workflows not validated functionally in this phase. **Mitigation:** OA-4 (optional). **Residual:** Low — controls are intact and RLS-gated.

## R-5 — Stateless JWT post-logout window (LOW)

**Risk:** Access tokens valid up to 15 min after logout. **Impact:** Minor — mitigated by short expiry + refresh rotation. Standard GoTrue behavior. **Mitigation:** None required (awareness).

## R-6 — Optional hardening gaps (LOW)

**Risk:** Password min length 6, HIBP off, CAPTCHA off. **Impact:** Low baseline hardening. **Mitigation:** Backlog policy decisions. **Residual:** Low.

## R-7 — Duplicate-email signup creates extra unconfirmed users (MEDIUM)

**Risk:** Re-signing up with a registered (unconfirmed) email creates a second user. **Impact:** Minor data clutter; original still gated by confirmation. **Mitigation:** Backlog (pre-signup duplicate check). **Residual:** Low.

## Aggregate Risk Posture

- **CRITICAL risks (2):** both fully operator-actionable (OA-1, OA-2); no code change required.
- **HIGH (1):** operator-actionable (OA-3).
- **LOW/MEDIUM (4):** backlog or awareness.

**No risk was created or worsened by 3L-A.** All testing was non-destructive, staging-only, with no RLS weakening, auth bypass, or real payments.

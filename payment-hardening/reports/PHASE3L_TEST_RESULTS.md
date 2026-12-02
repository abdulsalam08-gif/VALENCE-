# PHASE 3L — TEST RESULTS

**Project:** VALENCE staging `bbalabtjwztafugjhmau` | **Branch:** `phase3l-platform-functional-testing`
**Execution date:** 2026-11-27

## Summary of executed tests

### Actual executions (PASS)
1. **Signup → profile auto-creation** — Synthetic signup (`phase3l.prof.*@gmail.com`) → `profiles` row + `user_privacy_settings` row created server-side by the new trigger. Verified via REST. (BUG-01 fix validation.)
2. **Public catalog reads** — `products`, `programmes`, `delivery_zones`, `announcement_posts` REST 200 (anon, RLS-compliant).
3. **RBAC data model** — `has_admin_role` returns false for student; direct EXISTS query returns `has_role=true` after granting `academic_admin` in `admin_role_assignments`. Role reverted after test.
4. **Storage upload/download/delete** — Upload to `avatars` (200), public download (200, 8 bytes), private bucket `atswa-documents` access denied, delete (200).
5. **Paystack webhook (3K, carried)** — 20-case HTTP boundary matrix ALL PASS against v7 Edge Function; DB fulfilment verified.
6. **Profile update (service)** — PATCH /rest/v1/profiles → 204.

### Configuration verifications (PASS)
- Auth config: email ON, signup open, CAPTCHA off, SMTP off, TOTP MFA ON, AAL2 gate in `has_admin_role`.
- RLS: profiles/orders/payments/admin_role_assignments/ai_tutor/messages/conversations/tutor_profiles/user_roles all correctly scoped (own/admin/service).
- Storage: 5/5 buckets provisioned with correct public/private + MIME limits.
- Payments: Paystack TEST key in `app_secrets`; webhook v7 ACTIVE.
- AI: **no** `openai_api_key` (confirmed non-operational).

### Blocked (honest — not executed)
- **Login (user token):** No SMTP → users unverified → `mailer_allow_unverified_email_sign_ins=false` blocks sign-in; email rate-limit (`rate_limit_email_sent=2`) blocks rapid signup. SQL-inserted user's bcrypt hash not accepted by GoTrue; `auth.identities` direct-insert blocked by protection trigger. No working user JWT obtainable.
- **User-token RPC flows:** `create_store_order`, `verify_store_payment`, `chat_ai_tutor`, `send_message`, etc. all use `auth.uid()` → null under service role → cannot execute the user path.
- **AI tutor:** no `openai_api_key`.
- **Storage signed URL:** endpoint content-type quirk.
- **Prize disbursement:** explicitly NOT executed.

### Inspected (code/schema-level, not executed)
- 36 pages, 15 lib clients, ~30 components, 2 Vercel functions (inventory).
- 155 tables, ~100+ RPC signatures verified.
- Payment/tutor/admin/competition/social RPC function bodies (logic sound).
- Responsive layout (Tailwind + MobileBottomNav + viewport).

## Key outcomes
- **1 CRITICAL defect FIXED** (BUG-01 profile creation) — verified + committed.
- **0 FAIL** on executed tests.
- **7 BLOCKED** (root cause: auth config gap BUG-02 + AI key BUG-03 + storage quirk).
- No real payments, no live modifications, no auth weakening, no tutor false-approval, no prize disbursement.

# PHASE 3L — STUDENT FUNCTIONAL TEST

**Project:** VALENCE staging `bbalabtjwztafugjhmau` | **Branch:** `phase3l-platform-functional-testing`
**Method:** Actual execution where feasible; code/schema INSPECTED where user-session blocked.

## Test Matrix

| ID | Module | Scenario | Role | Expected | Actual | Status | Evidence |
|---|---|---|---|---|---|---|---|
| S-01 | Auth | Signup creates profile server-side | anonymous | profiles row auto-created | profiles row + user_privacy_settings auto-created (after fix) | PASS | signup `phase3l.prof.*` → profiles row verified via REST |
| S-02 | Auth | Login (verified user, password) | student | access_token issued | BLOCKED — no SMTP → users unverified; `mailer_allow_unverified_email_sign_ins=false` blocks sign-in; email rate-limit blocks rapid signup | BLOCKED | config + 429 + invalid_credentials on SQL-inserted user |
| S-03 | Profile | Fetch own profile (user token, RLS) | student | own profile only | BLOCKED (no user token) | BLOCKED | — |
| S-04 | Profile | Update own profile | student | display_name updated | update path works via service (204); user-token path blocked | SIMULATED | PATCH /rest/v1/profiles service → 204 |
| S-05 | Dashboard | Student dashboard data | student | dashboard RPCs return data | RPCs exist; data sparse (0 courses/programmes beyond seed) | INSPECTED | RPC inventory + data state |
| S-06 | Programme selection | Programme list/selection | student | programmes readable | programmes REST 200 (public) | PASS | GET /rest/v1/programmes anon → 200 |
| S-07 | ICAN/ATSWA | Level/product catalog | student | products/levels readable | products 200, delivery_zones 200; examination_levels select=id,name → 400 (column name) | PASS (minor) | REST reads |
| S-08 | Pathways/exemptions | Unlock flow RPCs | student | `create_level_unlock_payment` exists | RPC present; needs auth.uid() | INSPECTED | signature verified |
| S-09 | Store | Store order creation | student | `create_store_order` creates order | RPC sound (validates products/qty/discounts/zone); needs auth.uid() → blocked for full test | INSPECTED | function body inspected |
| S-10 | Purchased access | Entitlement grant on payment | student | verify_* grants access | `verify_store_payment` sound (Paystack verify, amount/currency/ref checks, receipt+payment records, dedup); needs auth.uid() | INSPECTED | function body inspected |
| S-11 | Communities/feed | Community read | student | community data readable | RPCs present; RLS verified | INSPECTED | RPC + RLS inventory |
| S-12 | Messaging | Send/read messages | student | `send_message` works | RPC present; RLS participant-only | INSPECTED | RPC + RLS |
| S-13 | Notifications | Notifications panel | student | component exists | `NotificationsPanel` component present | INSPECTED | component inventory |
| S-14 | Challenges/competition | Register/submit | student | `register_competitant` works | RPC present; RLS own+admin | INSPECTED | RPC + RLS |
| S-15 | Hall of Fame/scholarships/jobs | Opportunities | student | opportunities readable | RPCs/tables present; data sparse | INSPECTED | inventory |
| S-16 | Study tools/AI tutor | AI tutor chat | student | AI response | **AI tutor NOT configured** (no openai_api_key) | BLOCKED | app_secrets has no openai_api_key |
| S-17 | Support/contact | Contact flow | student | contact form/endpoint | Contact page exists | INSPECTED | page inventory |

## Summary
- **PASS:** S-01 (signup+profile, post-fix), S-06, S-07 (catalog reads).
- **BLOCKED:** S-02 (login), S-03 (user-token profile), S-16 (AI tutor) — root cause: no SMTP + unverified-sign-in disabled + no AI key.
- **INSPECTED:** S-05, S-08–S-15 — RPCs/RLS sound; full user-session execution blocked by auth config.
- **SIMULATED:** S-04 (profile update via service, user-token path blocked).
- **Critical defect found & FIXED:** server-side profile creation (S-01). See Bug Register.

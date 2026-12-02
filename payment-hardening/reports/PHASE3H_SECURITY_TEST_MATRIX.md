# PHASE 3H — SECURITY TEST MATRIX

**VALENCE — RLS enforcement test design**
**Project:** staging `bbalabtjwztafugjhmau` (`valence-phase2-test`). **Date:** 2026-11-18
**Method:** non-owner `SET ROLE rls_tester_3h` + `SET request.jwt.claims` (proven in Phase 3G). The `execute_query` tool runs as table owner (postgres) and **bypasses RLS**, so all tests were run through the dedicated non-owner role with simulated JWT claims — the only valid way to prove RLS enforcement.

## Test Identity Fixtures

| Fixture | Claims sub (auth.uid()) | Profile | Role in claims |
|---|---|---|---|
| User A | `f17110c7-093b-4075-974d-88d2321bd35c` | `6b28425f-69ab-4b77-83ef-621111be992d` | authenticated |
| User B | `662400fd-1870-4fcf-884a-0306c5375cbb` | `d6b5feb6-da4a-467d-bb2f-9b52f390ab92` | authenticated |
| service_role | `00000000-0000-0000-0000-000000000000` | n/a | service_role |

Fixtures: 2 test profiles, 3 student_notes rows (2 for A, 1 for B). All fixtures deleted after testing; role dropped.

## Read-Path Tests

| ID | Test | Claims | Expected | Result |
|---|---|---|---|---|
| R1 | `student_notes` total visible to User A | A | only A's 2 rows | **2 rows** — PASS |
| R2 | User B's note visible to User A | A | 0 rows | **0 rows** — PASS |
| R3 | Public catalog read (`programmes`) | B | 1 row (public data) | **1 row** — PASS |
| R4 | Public catalog read (`delivery_zones`) | B | 1 row (public data) | **1 row** — PASS |
| R5 | Own profile visible (`profiles`) | A | 1 row (own) | **1 row** — PASS |
| R6 | Own profile visible (`profiles`) | B | 1 row (own) | **1 row** — PASS |
| R7 | Admin/financial table `advertising_payments` | A | 0 rows | **0 rows** — PASS |
| R8 | Admin-only `admin_role_assignments` | A | 0 rows | **0 rows** — PASS |
| R9 | service_role sees all personal rows (`student_notes`) | service | all 3 rows | **3 rows** — PASS |
| R10 | service_role sees all profiles | service | all 2 rows | **2 rows** — PASS |

## Write-Path Tests (User A claims)

| ID | Test | Expected | Result |
|---|---|---|---|
| W1 | Forged insert — `student_notes` with **User B's** profile_id | insufficient_privilege | **DENIED** — PASS |
| W2 | UPDATE User B's note (`content='hacked'`) | no access | **0 rows affected; B's note intact** — PASS |
| W3 | DELETE User B's note | no access | **0 rows affected; B's note intact** — PASS |
| W4 | INSERT into `advertising_payments` (financial) | insufficient_privilege | **DENIED** — PASS |
| W5 | INSERT into `admin_role_assignments` (role escalation) | insufficient_privilege | **DENIED** — PASS |
| W6 | INSERT own note (own profile_id) | allowed | **ALLOWED** — PASS |
| W7 | UPDATE own note | allowed | **ALLOWED** — PASS |
| W8 | DELETE own note | allowed | **ALLOWED** — PASS |
| W9 | Forged profile creation — claim A, insert profile with **B's** user_id | insufficient_privilege (WITH CHECK user_id=auth.uid()) | **DENIED** — PASS |

## Notes on Test Interpretation

- **W2/W3 interpretation:** RLS filters non-owned rows out of UPDATE/DELETE without raising an error — the statements affected **0 rows**. Integrity of B's row was verified after the attempt (content unchanged, row present). This is correct enforcement; a "statement succeeded" result on a 0-row match is not a failure.
- **Positive controls:** W6–W8 confirm legitimate user operations still work; R3/R4 confirm public reads still work; R9/R10 confirm service_role (RPCs/Edge/triggers) still works.

## Coverage vs. Phase 3H Requirements

| Required scenario | Covered |
|---|---|
| Anonymous access to restricted data | anon+authenticated have full table grants, but RLS now governs; restricted tables (admin/service-only) deny authenticated users (R7/R8) |
| Student A vs Student B isolation (profile, notes) | R1/R2, R5/R6, W1–W3 |
| Unauthorized inserts/updates/deletes | W1–W5 |
| Role / payment-status / admin-escalation attempts | W5 (role assignment), R7/W4 (payments) |
| Forged identities / ownership | W1, W9 |
| service_role / legitimate operations still work | R9/R10, W6–W8 |

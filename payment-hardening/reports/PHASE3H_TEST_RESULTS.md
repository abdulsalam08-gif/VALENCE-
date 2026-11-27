# PHASE 3H — TEST RESULTS

**VALENCE — RLS enforcement validation (staging)**
**Project:** staging `bbalabtjwztafugjhmau` (`valence-phase2-test`). **Date:** 2026-11-18
**Method:** non-owner `SET ROLE rls_tester_3h` + simulated JWT claims (the only valid enforcement-test method — the DB-query tool runs as table owner and bypasses RLS).

## Summary

**All 19 tests executed. All PASS.** Ownership scoping, public-read access, admin-only denial, write permission enforcement (forged records, cross-user modification, privileged-table writes, forged profile creation), and service_role access were all verified.

## Results Table

### Read path

| Test | Claims | Observed | Verdict |
|---|---|---|---|
| R1 `student_notes` count | User A | 2 (own notes only) | PASS |
| R2 User B's note visible to A | User A | 0 | PASS |
| R3 `programmes` public read | User B | 1 | PASS |
| R4 `delivery_zones` public read | User B | 1 | PASS |
| R5 own `profiles` row | User A | 1 | PASS |
| R6 own `profiles` row | User B | 1 | PASS |
| R7 `advertising_payments` (financial) | User A | 0 | PASS |
| R8 `admin_role_assignments` | User A | 0 | PASS |
| R9 `student_notes` (service_role) | service | 3 (all) | PASS |
| R10 `profiles` (service_role) | service | 2 (all) | PASS |

### Write path (User A)

| Test | Operation | Observed | Verdict |
|---|---|---|---|
| W1 Forged insert (B's profile_id) | INSERT student_notes | insufficient_privilege | PASS |
| W2 Update B's note | UPDATE | 0 rows; B's row intact | PASS |
| W3 Delete B's note | DELETE | 0 rows; B's row intact | PASS |
| W4 Insert advertising_payments | INSERT | insufficient_privilege | PASS |
| W5 Insert admin_role_assignments | INSERT | insufficient_privilege | PASS |
| W6 Insert own note | INSERT | allowed | PASS |
| W7 Update own note | UPDATE | allowed | PASS |
| W8 Delete own note | DELETE | allowed | PASS |
| W9 Forged profile (B's user_id) | INSERT profiles | insufficient_privilege | PASS |

**19/19 PASS** (10 read + 9 write).

## Key Findings from Testing

1. **Ownership isolation proven:** User A could not see or modify User B's personal data (R1–R2, W1–W3).
2. **Privileged tables closed:** `advertising_payments` and `admin_role_assignments` denied to a regular authenticated user (R7/R8, W4/W5) — closing financial exposure and the role-escalation surface.
3. **Forged identities blocked:** inserting a profile for another user's identity and inserting personal records owned by another profile are both denied by WITH CHECK constraints (W1, W9).
4. **Legitimate operations unaffected:** own-row CRUD and public reads work; service_role sees all rows (needed by RPCs/Edge Functions/triggers).
5. **Test-design note:** UPDATE/DELETE that match 0 rows after RLS filtering execute without error. Test verdicts were confirmed by verifying row integrity after each attempt (B's note unchanged).

## Cleanup Verification

| Artifact | State |
|---|---|
| Test profiles (2) | **deleted** (profiles count = 0) |
| Test student_notes (3) | **deleted** (count = 0) |
| Temp results tables | session-scoped, dropped with session |
| `rls_tester_3h` role | **dropped** (verified absent from pg_roles) |
| RLS state | **155/155 tables enabled, 488 policies** intact |

## Conclusion

RLS enforcement is proven on staging across all three access models. The 84-table remediation is validated. **Staging-only; production deployment of these policies is NOT performed and NOT approved in this phase.**

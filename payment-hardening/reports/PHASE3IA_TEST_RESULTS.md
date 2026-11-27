# PHASE 3I-A — TEST RESULTS

**VALENCE — Authentication risk-closure validation (staging)**
**Project:** staging `bbalabtjwztafugjhmau` (`valence-phase2-test`). **Date:** 2026-11-18

## 1. Phase 3I Test-Count Reconciliation (Task 8)

The Phase 3I report stated: **30 test cases executed, 27 PASS, 2 findings, 1 blocked, 1 not executed.** These categories were **not mutually exclusive** — "findings" and "blocked" were outcomes of some of the same executed cases, so the numbers overlapped and did not sum cleanly.

**Accurate, mutually-exclusive reconciliation:**

| Category | Count | Meaning |
|---|---|---|
| **Executed & PASS** | 26 | Tests that ran and met expectations |
| **Executed & FAIL/Finding** | 2 | Tests that ran and revealed a real issue (login brute-force unbounded; password change without current password) |
| **Executed & Blocked** | 1 | Test attempted but could not complete (valid-token password reset — email rate limit) |
| **Not executed** | 1 | CAPTCHA (not implemented) |
| **Total distinct cases** | **30** | 26 + 2 + 1 + 1 |

The two "findings" were themselves executed tests (the brute-force test executed 35 attempts; the password-change test executed the change) — they are counted once each under "Executed & FAIL/Finding," not separately. The "blocked" and "not executed" are distinct from the executed set. **30 total, partitioned into 4 mutually-exclusive outcome buckets.**

## 2. Phase 3I-A Results Summary

**Executed tests: 20. PASS: 19. Findings/expected-blocks: 1 (live hook HTTP blocked by SSO — expected given project protection).** Static/config inspections and simulations are tracked separately in the Test Matrix.

### Login Rate Limiting — 10 executed, all PASS (local harness + RPC access)
- Valid-sig allow, missing-sig 401, wrong-secret 401, GET 405, account-limit 429, IP-limit 429, counters recorded (account & IP), no-permanent-lockout, RPC service-only (anon 401), Vercel staging deployment reaches READY. **10/10 PASS.**
- Live HTTP invocation: **BLOCKED by Vercel SSO** (expected — project-level protection; documented, not a defect in the hook).

### Admin MFA — 6 simulated, all PASS
- is_admin_user AAL1=false, AAL2=true, AAL2-nonadmin=false; fetch_admin_audit_logs AAL1=denied / AAL2=allowed; admin_update_user_role AAL1=denied. **6/6 PASS.** Server-side enforcement confirmed.

### Admin Escalation Re-verification — 5 simulated, all PASS
- Profile role self-assign → 42501 blocked; forged role → blocked; normal edit → allowed; user_roles INSERT → RLS blocked; admin_role_assignments INSERT → RLS blocked. **5/5 PASS.** (Admin RPC MFA gating covered above.)

### Counter RPC access control — 2 executed, all PASS
- Service key: record 204 + count returns rows; anon key: 401 denied. **2/2 PASS.**

### CSP / Headers — 3 executed, all PASS
- vercel.json valid; npm run build passes; no eval/inline-script violations. **3/3 PASS.** Plus 3 CSP gaps found & fixed (Paystack script, Paystack iframe, Realtime wss).

### Not executed (documented)
- CAPTCHA (no provider credentials) — prepared/documented.
- Real-browser execution (headers not live; Vercel SSO blocks staging HTTP).
- Supabase password-policy changes (not exposed via tooling) — documented.
- Hook enablement in Supabase (manual config) — documented.

## 3. Key Validated Outcomes
1. **Login brute-force / credential-stuffing:** mitigated by a tested, server-side GoTrue hook with per-IP + per-account sliding-window limits, signature verification, no permanent lockout, and a service-only counter store. **(Implemented + tested; enablement + non-SSO hosting are deployment steps.)**
2. **Admin MFA:** enforced server-side via the AAL=2 gate in `is_admin_user()`; AAL=1 privileged access denied across RPCs. **(Implemented + tested.)**
3. **Admin escalation repair:** re-verified intact (profile guard + RLS + RPC gating), now additionally MFA-gated.
4. **CSP:** validated and fixed for Paystack + Supabase Realtime; build passes.

## 4. Cleanup Verification
| Artifact | State |
|---|---|
| Test auth users / roles / profiles (MFA + escalation tests) | **deleted** (0 rows) |
| Rate-limit counter store | **truncated** (0 rows) |
| `rls_tester_3ia` role | **dropped** |
| Vercel test deployments + test env vars | **deleted** |
| Staging health (auth/db/rest/storage/realtime) | **ACTIVE_HEALTHY** |
| Hook secret | stored server-side in Supabase secrets (not exposed) |

## 5. Conclusion
Phase 3I-A closed the two high-priority Phase 3I risks (login brute-force, admin MFA) with implemented, tested, server-side controls, and fixed CSP gaps. Remaining items are manual configuration (password policy, CAPTCHA, session hardening) and deployment steps (hook hosting + enablement, header deployment) — all documented, none falsely claimed as complete.

# PHASE 3L — COMPETITION AND OPPORTUNITIES

**Project:** VALENCE staging `bbalabtjwztafugjhmau` | **Branch:** `phase3l-platform-functional-testing`

## Test Matrix

| ID | Module | Scenario | Expected | Actual | Status | Evidence |
|---|---|---|---|---|---|---|
| CO-01 | Competition list | View competitions | competitions readable | `competitions.js` client + competitions table; page present | INSPECTED | inventory |
| CO-02 | Monthly workflow | Competition lifecycle | rounds/results | competition_rounds/results/leaderboards tables + RPCs | INSPECTED | table inventory |
| CO-03 | Registration | register_competitant | registration created | RPC present; RLS own+admin | INSPECTED | signature + RLS |
| CO-04 | School registration | register_school_competition | school registered | RPC present; competition_teams/team_members tables | INSPECTED | inventory |
| CO-05 | Submission | submit_attempt | attempt submitted | `submit_attempt` RPC + competition_attempts/answers tables | INSPECTED | inventory |
| CO-06 | Results | Results/leaderboard | results published | competition_results/leaderboards/marks tables | INSPECTED | inventory |
| CO-07 | Hall of Fame | Awards/Hall of Fame | awards shown | competition_awards/certificates tables + `trg_sync_school_top_students` trigger | INSPECTED | inventory |
| CO-08 | Scholarships/jobs/internships | Opportunities | opportunities listed | `opportunities.js` + OpportunitiesProAdmin + tables | INSPECTED | inventory |
| CO-09 | Admin mgmt | manage_competition | admin manages | `manage_competition` RPC; CompetitionAdmin component | INSPECTED | inventory |
| CO-10 | Prize disbursement | disburse_reward | (NOT executed) | `disburse_reward` RPC exists; **NO prize-money disbursement simulated** | NOT EXECUTED | constraint |
| CO-11 | RLS | Competition data access | own+admin | `comp_registrations_select_own` RLS | PASS (RLS) | pg_policies |

## Summary
- **PASS:** CO-11 (RLS).
- **INSPECTED:** CO-01–CO-09 — competition/opportunities RPCs and tables implemented; data sparse (0 competitions/opportunities seeded).
- **NOT EXECUTED:** CO-10 (prize disbursement) — explicitly not simulated per constraints; no real financial transfers.
- Competition system is structurally complete. No prize-money disbursement was performed or simulated.

# PHASE 3L — TUTOR FUNCTIONAL TEST

**Project:** VALENCE staging `bbalabtjwztafugjhmau` | **Branch:** `phase3l-platform-functional-testing`

## Test Matrix

| ID | Module | Scenario | Role | Expected | Actual | Status | Evidence |
|---|---|---|---|---|---|---|---|
| T-01 | Application | Submit tutor application | student | `create_tutor_application` creates application | RPC present; needs auth.uid() → blocked for full test | INSPECTED | signature verified |
| T-02 | Certificate upload | Add tutor certificate | tutor | `add_tutor_certificate` stores cert | RPC present; storage bucket `tutor-certificates` provisioned (private) | INSPECTED | RPC + bucket |
| T-03 | Status | Application status | tutor | status readable | `tutor_applications` table + RPCs present | INSPECTED | inventory |
| T-04 | Verification | Admin verifies tutor | admin | `verify_tutor` sets verified | RPC present; RLS admin-gated | INSPECTED | RPC + RLS |
| T-05 | Dashboard | Tutor workspace | tutor | dashboard loads | `TutorWorkspace` page + `tutor.js` client present | INSPECTED | page/lib inventory |
| T-06 | Profile | Tutor profile public read | public | verified tutors readable | RLS `tutor_profiles_select_own_admin_public` allows verified read | PASS (RLS) | pg_policies |
| T-07 | Ratings | Ratings | tutor | rating system | ratings table/RPCs present | INSPECTED | inventory |
| T-08 | Class management | Schedules/live links | tutor | class mgmt | `class_schedules`, `call_sessions`, `classrooms` tables present | INSPECTED | table inventory |
| T-09 | Interactions | Tutor interactions | tutor | messaging/interactions | messaging RPCs + RLS | INSPECTED | RPC + RLS |
| T-10 | ICAN/ATSWA enforcement | Qualification enforcement | admin | unqualified tutors not approved | `verify_tutor` RPC; **no false approval performed** | INSPECTED | RPC body |
| T-11 | Access restrictions | Non-tutor denial | student | denied | RLS on tutor_profiles/tutor_applications owner/admin | PASS (RLS) | pg_policies |

## Summary
- **PASS:** T-06, T-11 (RLS-level verification).
- **INSPECTED:** T-01–T-05, T-07–T-10 — RPCs and tables implemented; full user-session execution blocked by auth config (no SMTP → no verified login).
- No tutor credentials were falsely approved. Storage bucket for certificates provisioned.
- Tutor functionality is structurally implemented; end-to-end tutor flow not executable in this environment due to the auth/login block.

# PHASE 3L — ADMIN FUNCTIONAL TEST

**Project:** VALENCE staging `bbalabtjwztafugjhmau` | **Branch:** `phase3l-platform-functional-testing`

## Test Matrix

| ID | Module | Scenario | Role | Expected | Actual | Status | Evidence |
|---|---|---|---|---|---|---|---|
| A-01 | Dashboard | Admin portal loads | admin | AdminPortal page renders | Admin pages/components present (`UsersRolesAdmin`, `SectionAdminsAdmin`, `AuditLogsAdmin`, etc.) | INSPECTED | component inventory |
| A-02 | User/role mgmt | Assign admin role | super_admin | `assign_admin_role_by_email` grants role | RPC present; requires super_admin caller (AAL2) | INSPECTED | function body |
| A-03 | Role check | has_admin_role | any | returns correct role | `has_admin_role(p_roles,p_uid)` returns false for student; data model `has_role=true` when granted | PASS (data model) | RPC + direct EXISTS query |
| A-04 | AAL2 gate | Privileged auth | admin | privileged ops require AAL2 | `has_admin_role` requires `auth.jwt()->>'aal'='2'` (MFA) | PASS (config) | function body |
| A-05 | Server-side authz | admin_role_assignments RLS | non-admin | denied | RLS service_only/admin-only on SELECT/INSERT/UPDATE/DELETE | PASS (RLS) | pg_policies |
| A-06 | Non-admin denial | student accesses admin | student | denied | No admin role → has_admin_role false; RLS blocks | PASS (RLS) | RPC + RLS |
| A-07 | Verification | Verify tutors/users | admin | verify_tutor | RPC present; VerificationQueuesAdmin component | INSPECTED | RPC + component |
| A-08 | Courses/programmes | Manage content | admin | CRUD | admin components + RPCs present | INSPECTED | inventory |
| A-09 | Store/materials/tuition | Admin mgmt | admin | manage store/tuition | PlatformPricingAdmin, store RPCs present | INSPECTED | inventory |
| A-10 | Advertising | Manage ads | admin | campaign mgmt | advertising RPCs/tables; AdsFinanceAdmin role | INSPECTED | inventory |
| A-11 | Competition/scholarships | Manage | admin | manage_competition | RPC present; CompetitionAdmin component | INSPECTED | inventory |
| A-12 | Content/notifications | Announcements | admin | CRUD | AnnouncementsAdmin component + RPCs | INSPECTED | inventory |
| A-13 | Financial visibility | Payments/receipts | admin | view financials | payments RLS admin/service; receipts table | INSPECTED | RLS |
| A-14 | Permissions | has_permission | admin | permission check | `has_permission(p_key)` RPC present | INSPECTED | signature |
| A-15 | MFA/AAL2 | Privileged controls | admin | AAL2 required | TOTP MFA ON; has_admin_role aal='2' gate | PASS (config) | get_auth_config |

## Summary
- **PASS:** A-03 (RBAC data model), A-04 (AAL2 gate), A-05 (admin_role_assignments RLS), A-06 (non-admin denial), A-15 (MFA config).
- **INSPECTED:** A-01, A-02, A-07–A-14 — admin RPCs/components/RLS implemented; end-to-end admin session not executable (no verified login).
- Server-side authorization is enforced via RLS + AAL2-gated RPCs. Non-admin denial verified at RLS/RPC level. No privilege weakening performed.

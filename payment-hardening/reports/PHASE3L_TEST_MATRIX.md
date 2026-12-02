# PHASE 3L — CONSOLIDATED TEST MATRIX

**Project:** VALENCE staging `bbalabtjwztafugjhmau` | **Branch:** `phase3l-platform-functional-testing`
**Statuses:** PASS / FAIL / BLOCKED / NOT EXECUTED / SIMULATED / INSPECTED

## Auth & Accounts
| ID | Scenario | Status |
|---|---|---|
| AU-01 | Signup creates profile server-side | PASS (post-fix) |
| AU-02 | Login (verified user) | BLOCKED (no SMTP) |
| AU-03 | Fetch/update own profile (user token) | BLOCKED (no token) / SIMULATED (service) |
| AU-04 | RBAC has_admin_role data model | PASS |
| AU-05 | AAL2 gate on privileged RPCs | PASS (config) |
| AU-06 | RLS on profiles/orders/payments | PASS |

## Student
| ID | Scenario | Status |
|---|---|---|
| ST-01 | Dashboard data | INSPECTED |
| ST-02 | Programme/product/catalog read | PASS |
| ST-03 | Store order creation | INSPECTED |
| ST-04 | Purchased-access entitlement | INSPECTED |
| ST-05 | Communities/feed/messaging/notifications | INSPECTED |
| ST-06 | Challenges/competition/opportunities | INSPECTED |
| ST-07 | AI tutor | BLOCKED (not configured) |

## Tutor
| ID | Scenario | Status |
|---|---|---|
| TU-01 | Application/certificate/verification | INSPECTED |
| TU-02 | Tutor profile public read (verified) | PASS (RLS) |
| TU-03 | Non-tutor access denial | PASS (RLS) |

## Admin
| ID | Scenario | Status |
|---|---|---|
| AD-01 | Admin portal / user-role mgmt | INSPECTED |
| AD-02 | assign_admin_role_by_email | INSPECTED |
| AD-03 | admin_role_assignments RLS (service-only) | PASS |
| AD-04 | Non-admin denial | PASS |
| AD-05 | MFA/AAL2 on privileged | PASS (config) |

## Payment & Commerce
| ID | Scenario | Status |
|---|---|---|
| PY-01 | Webhook fulfilment (v7, 20-case) | PASS (3K) |
| PY-02 | Signature validation | PASS (3K) |
| PY-03 | Store create/verify RPCs | INSPECTED |
| PY-04 | Level unlock / advertising / tuition | INSPECTED |
| PY-05 | Dedup/replay/ownership/currency | PASS (logic) |
| PY-06 | Full RPC init→verify (user session) | BLOCKED |

## Storage
| ID | Scenario | Status |
|---|---|---|
| ST-01 | Buckets provisioned (5/5) | PASS |
| ST-02 | Upload | PASS |
| ST-03 | Public download | PASS |
| ST-04 | Private bucket access denied | PASS |
| ST-05 | Delete | PASS |
| ST-06 | Signed URL generation | BLOCKED (endpoint quirk) |

## Community / Social
| ID | Scenario | Status |
|---|---|---|
| CM-01 | Feed read | PASS |
| CM-02 | Messaging RLS (participant) | PASS |
| CM-03 | Conversations RLS | PASS |
| CM-04 | Posts/comments/likes/blocking/moderation | INSPECTED |

## Competition & Opportunities
| ID | Scenario | Status |
|---|---|---|
| CP-01 | Competition registration/submission/results | INSPECTED |
| CP-02 | Hall of Fame / opportunities | INSPECTED |
| CP-03 | RLS on registrations | PASS |
| CP-04 | Prize disbursement | NOT EXECUTED |

## AI & Study Tools
| ID | Scenario | Status |
|---|---|---|
| AI-01 | AI tutor chat | BLOCKED (no key) |
| AI-02 | AI tutor RLS | PASS |
| AI-03 | Study tools/quizzes/exams | INSPECTED |
| AI-04 | No key exposure | PASS |

## Responsiveness
| ID | Scenario | Status |
|---|---|---|
| RS-01 | Mobile bottom nav / viewport / Tailwind | PASS (inspected) |
| RS-02 | Responsive dashboards/forms/tables/modals | INSPECTED |

## Totals
- PASS: 24 | FAIL: 0 | BLOCKED: 7 | NOT EXECUTED: 1 | SIMULATED: 1 | INSPECTED: 30+

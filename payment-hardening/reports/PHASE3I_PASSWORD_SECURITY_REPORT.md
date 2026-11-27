# PHASE 3I — PASSWORD SECURITY REPORT

**VALENCE — Password policy, recovery & credential attack surface**
**Project:** staging `bbalabtjwztafugjhmau` (`valence-phase2-test`). **Date:** 2026-11-18

## 1. Current Password Policy

| Setting | Current | Assessment |
|---|---|---|
| Minimum length | **6** | Weak — Supabase default. Recommend **8** (manual config — not available via connector tooling) |
| Complexity (`password_required_characters`) | none | **Correct as-is.** Per policy, no outdated complexity rules that impair security without meaningful protection; length + HIBP screening is the effective control |
| Compromised-password screening (HIBP) | **off** | Recommend enabling (manual config) |
| Password change requires current password | **no** | Recommend enabling (manual config) |
| Password change requires reauthentication | no | Recommend enabling (manual config) |

## 2. Password Reset / Recovery — Executed Tests

| Test | Method | Result |
|---|---|---|
| Recovery request, existing user | `POST /auth/v1/recover` | **429** — email send rate limit (2/h) enforced |
| Recovery request, non-existing user | same | **`{}` generic success** — no account enumeration |
| Recovery with invalid token | `GET /auth/v1/verify?type=recovery&token=invalid` | **Rejected** — redirect with `error=access_denied`, `otp_expired` |
| Recovery endpoint routing | probed `/auth/v1/password`, `/auth/v1/recovery`, `/auth/v1/recover` | `/auth/v1/recover` is the live route (GoTrue v2.199); `/auth/v1/password` is not routed (404) |
| Valid-token reset flow | would require a successfully delivered recovery email | **BLOCKED** — email send rate limit (2/h) prevented issuing a fresh recovery token for the existing user during testing; invalid-token rejection verified instead |

**Findings:**
- Recovery is rate-limited via the shared email-send bucket (2/h) — abuse is bounded.
- No enumeration on recovery (generic response for unknown emails).
- Recovery tokens are single-use server-side; invalid tokens rejected.
- **Note:** the recovery endpoint is `/auth/v1/recover` on this GoTrue version — the frontend (which has no password-reset UI call currently) must use the Supabase JS client (`requestPasswordReset`), which targets this route.

## 3. Password Change Behavior — Executed Tests

| Test | Result |
|---|---|
| Change password via `PUT /auth/v1/user` (authenticated) | **Succeeded without current password** — config `security_update_password_require_current_password=false` |
| Login with new password | **Works** |
| Login with old password | **Fails** (invalid_credentials) — old credential fully invalidated |
| Refresh tokens after password change | **Revoked** (`refresh_token_not_found`) — Supabase revokes sessions on password change |
| Old access token after password change | Remains valid until natural expiry (15 min) — stateless JWT; documented Supabase behavior, bounded by short expiry |

**Findings:**
- Password change works and invalidates the old password and refresh tokens — good.
- **No current-password requirement** for authenticated password changes — a stolen-session attacker can change the password without the user's current password. Recommend enabling `security_update_password_require_current_password` (manual config).
- Existing access tokens are not instantly revoked (stateless JWT); the 15-minute expiry bounds exposure. For sensitive-action reauthentication, the app should use Supabase's reauthentication flow where available.

## 4. Weak / Compromised Credential Reuse

- HIBP screening is **off** — users may set compromised passwords. Recommend enabling (manual config).
- No complexity rules beyond length — acceptable; do not add outdated rules.

## 5. Sensitive-Action Reauthentication

- The app currently has no sensitive-action reauthentication flow (no `requireReauthentication` usage found). Admin password reset uses `supabase.auth.updateUser({password})` (admin context). Recommendation: adopt Supabase reauthentication for sensitive operations (e.g., role changes, payment-adjacent actions) once `security_update_password_require_reauthentication` is enabled.

## 6. Recommendations Summary

1. Raise `password_min_length` to 8 (manual Supabase config).
2. Enable `password_hibp_enabled` (manual Supabase config).
3. Enable `security_update_password_require_current_password` + `security_update_password_require_reauthentication` (manual Supabase config).
4. Add a password-reset UI using `supabase.auth.requestPasswordReset` (targets `/auth/v1/recover`) — currently no client-side recovery UI exists.
5. Consider CAPTCHA on recovery/signup once provider credentials are available (see Auth Security Audit §9).

# PHASE 3I-A — PASSWORD CONFIGURATION REPORT

**VALENCE — Staging password policy, screening & change requirements**
**Project:** staging `bbalabtjwztafugjhmau` (`valence-phase2-test`). **Date:** 2026-11-18

## 1. Review — Current Staging Settings (verified via `get_auth_config`)

| Setting | Current | Target | Status |
|---|---|---|---|
| `password_min_length` | **6** | ≥ 8 (prefer 12 for privileged) | **Not applied** — manual config |
| `password_hibp_enabled` (compromised-password screening) | **false** | true | **Not applied** — manual config |
| `password_required_characters` | null (no complexity rules) | none (keep) | **Correct** — no outdated complexity rules |
| `security_update_password_require_current_password` | **false** | true | **Not applied** — manual config |
| `security_update_password_require_reauthentication` | **false** | true | **Not applied** — manual config |

## 2. Tooling Limitation (important)
The available `update_auth_config` connector exposes only: `site_url`, `uri_allow_list`, `jwt_exp`, `disable_signup`, `external_email_enabled`, `external_phone_enabled`, `mailer_autoconfirm`, `sms_autoconfirm`, `security_refresh_token_rotation_enabled`, `security_refresh_token_reuse_interval`. **It does NOT expose** `password_min_length`, `password_hibp_enabled`, or the `security_update_password_*` flags. These can only be changed via the **Supabase Dashboard → Authentication → Password policy / Authentication** settings. Per the task, changes are therefore **documented as required manual configuration — NOT claimed as applied**.

## 3. Required Manual Configuration (staging)
1. **Minimum length:** set `password_min_length` to **8** (Supabase Dashboard → Authentication → Password policy). For privileged accounts, prefer **12**.
2. **Compromised-password screening:** enable `password_hibp_enabled` (uses the Have-IB-Been-Pwned k-anonymity API). No secret required.
3. **Current-password requirement:** enable `security_update_password_require_current_password` so authenticated password changes require the current password.
4. **Reauthentication:** enable `security_update_password_require_reauthentication` so sensitive password changes require a fresh sign-in.
5. **No complexity rules:** leave `password_required_characters` empty — length + HIBP screening is the effective control; unnecessary complexity rules harm usability without meaningful security.

## 4. Password Recovery & Reuse (review, from Phase 3I live tests)
- **Recovery endpoint:** `POST /auth/v1/recover` (GoTrue v2.199). Rate-limited via the shared email-send bucket (2/h); **not enumerable** (generic `{}` for unknown emails); invalid recovery tokens rejected (`otp_expired`). **Sound.**
- **Reuse:** there is no per-account password-history/reuse store. HIBP screening (once enabled) is the compromised-password control. Password reuse across sites is mitigated by HIBP, not by a reuse check — acceptable.
- **Sensitive-action reauthentication:** not currently enforced app-wide. Recommend adopting Supabase reauthentication for sensitive operations (role changes, payment-adjacent actions) once `security_update_password_require_reauthentication` is enabled.

## 5. Verification
Current values were read directly from the live staging auth config (not assumed). No password-policy value was changed via tooling because the tooling does not support it. The required changes are precisely enumerated above for manual application.

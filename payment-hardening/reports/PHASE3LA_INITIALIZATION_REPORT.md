# PHASE 3L-A — INITIALIZATION REPORT

**Project:** VALENCE | **Environment:** STAGING ONLY
**Staging:** `bbalabtjwztafugjhmau` = `valence-phase2-test` (ACTIVE_HEALTHY, eu-west-1, Postgres 17)
**Live (UNTOUCHED):** `gdgeogzmrvxtwdqtlwbu`
**Branch:** `phase3l-a-staging-auth-recovery`
**Phase 3L checkpoint:** `2f4a85e` (on top of `04eacd4` BUG-01 fix, on top of 3K `2bebeed`)

## 1. Pre-flight verification (recorded before any change)
| Check | Result |
|---|---|
| Repo / branch | `phase3l-a-staging-auth-recovery` created from `phase3l-platform-functional-testing` @ `2f4a85e` ✓ |
| Staging project ID | `bbalabtjwztafugjhmau` confirmed via `get_project` → `valence-phase2-test` ✓ |
| Staging status | ACTIVE_HEALTHY, eu-west-1, Postgres 17.12 ✓ |
| 3L checkpoint `04eacd4` | present in history ✓ |
| Live project targeted? | **NO** — all operations target `bbalabtjwztafugjhmau` only ✓ |
| Working tree | clean (only internal `_3L_WORKING_NOTES.md` untracked) ✓ |
| Recoverable checkpoint | 3L `2f4a85e` + 3K `2bebeed`; 3J WIP recoverable via `git stash` ✓ |

## 2. Prior-phase review
- **PHASE3L_REMAINING_RISKS.md** — SMTP gap (R-A1) blocks all authenticated flows; AI key absent; CAPTCHA/hook off; 3K webhook manual tasks R-1/R-2/R-3 pending.
- **PHASE3K webhook** — v7 Edge Function deployed & 20-case tested; manual tasks: restore real `PAYSTACK_SECRET_KEY`, update webhook URL to `/v1/`, confirm genuine test delivery.
- **PHASE3I-A password config** — `password_min_length=6`, HIBP off, current-password/reauth off; `update_auth_config` tool does NOT expose these (dashboard-only).
- **PHASE3I-B hook hosting** — GoTrue `password_verification_attempt` hook BLOCKED by Vercel team-level SSO/deployment protection (`all_except_custom_domains`); cannot be made reachable via available tooling.
- **PHASE3J storage** — 5 buckets provisioned; signed-URL generation unverified (3L endpoint quirk).

## 3. Current auth configuration (verified via `get_auth_config`)
- Email auth: ON. Signup: open. `mailer_autoconfirm=false`. `mailer_allow_unverified_email_sign_ins=false`.
- **SMTP: completely unconfigured** — `smtp_host`, `smtp_pass`, `smtp_user`, `smtp_port`, `smtp_admin_email`, `smtp_sender_name` all **null**.
- CAPTCHA: disabled (`security_captcha_enabled=false`, no secret). Password hook: disabled.
- Password policy: `password_min_length=6`, HIBP off. MFA (TOTP): ON. Refresh-token rotation: ON.

## 4. Tooling limitations identified (critical)
- **`update_auth_config`** exposes ONLY: `site_url`, `uri_allow_list`, `jwt_exp`, `disable_signup`, `external_email_enabled`, `external_phone_enabled`, `mailer_autoconfirm`, `sms_autoconfirm`, `security_refresh_token_rotation_enabled`, `security_refresh_token_reuse_interval`.
- **NOT exposed:** SMTP settings, password policy (`password_min_length`, `password_hibp_enabled`), CAPTCHA, hook config. These are **dashboard-only**.
- **No SMTP credentials** exist in project secrets (only Paystack + Supabase + GOTRUE_HOOK_SECRET). SMTP cannot be configured via available tooling.

## 5. Strategy for this phase
- **Task A (SMTP):** Cannot be completed without operator SMTP credentials + dashboard config. Will investigate fully, document the exact blocker, recommend a provider, and provide exact operator steps. Will NOT fabricate credentials or pretend completion.
- **Unlocking authenticated testing despite SMTP block:** Create a **verified synthetic user via SQL** (insert into `auth.users` with `email_confirmed_at=now()` + bcrypt password + identity row), simulating a post-confirmation user. This is a legitimate test fixture that lets me execute login/session/password-recovery and user-token RPC flows WITHOUT weakening auth or bypassing controls.
- **Tasks B–J:** Execute actual tests to the extent permitted; document BLOCKED items honestly.

## 6. Safety commitments
- Staging only; live untouched. No destructive migrations. No RLS/auth weakening. No secrets exposed/committed. No real payments. No fabricated credentials. No 3M/3N. No production deployment.

**Proceeding to Task A.**

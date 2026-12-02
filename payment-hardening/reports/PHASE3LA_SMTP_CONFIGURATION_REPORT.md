# PHASE 3L-A — SMTP CONFIGURATION REPORT

**Project:** VALENCE staging `bbalabtjwztafugjhmau` | **Branch:** `phase3l-a-staging-auth-recovery`
**Status:** **BLOCKED at configuration boundary — requires operator SMTP credentials.**

## 1. Investigation — current SMTP state
| Setting | Current | Meaning |
|---|---|---|
| `smtp_host` | **null** | No SMTP server configured |
| `smtp_port` | **null** | — |
| `smtp_user` | **null** | No SMTP auth credentials |
| `smtp_pass` | **null** | No SMTP password |
| `smtp_admin_email` | **null** | No sender/admin email |
| `smtp_sender_name` | **null** | No sender display name |
| `mailer_autoconfirm` | false | Signups require email confirmation |
| `mailer_allow_unverified_email_sign_ins` | false | Unverified users cannot sign in |

**Conclusion:** SMTP is **completely unconfigured**. No SMTP host, credentials, sender, or admin email are set. There are **no SMTP secrets** in the project (only `PAYSTACK_SECRET_KEY`, `SUPABASE_*`, `GOTRUE_HOOK_SECRET`).

## 2. Tooling boundary (why this cannot be completed by me)
- The `update_auth_config` connector exposes **only**: `site_url`, `uri_allow_list`, `jwt_exp`, `disable_signup`, `external_email_enabled`, `external_phone_enabled`, `mailer_autoconfirm`, `sms_autoconfirm`, `security_refresh_token_rotation_enabled`, `security_refresh_token_reuse_interval`.
- **SMTP settings are NOT exposed** by any available tool. They can only be set via the **Supabase Dashboard → Authentication → Email provider**.
- **No SMTP credentials** (host/user/pass) are available in the project or via any authorized channel. I will NOT fabricate credentials or assume access to external mail accounts.

## 3. Actual execution evidence of the block (not just inspection)
- **Signup test** (`phase3la-smtp-*@gmail.com`): user **created** (`c82e9276-...`); `confirmation_sent_at` was **set** → GoTrue **attempted** to send the confirmation email.
- **Delivery FAILED** silently — SMTP unconfigured, so the email never arrived.
- **DB verification:** `email_confirmed_at IS NULL` (unconfirmed=true), `confirmation_sent_at` set (sent_at_set=true).
- **Login attempt** returned: `{"code":400,"error_code":"email_not_confirmed","msg":"Email not confirmed"}` → user **cannot log in**.
- **BUG-01 regression:** profile row was correctly auto-created on signup (fix intact).

**This is the definitive blocker:** users can register but can never verify their email, and `mailer_allow_unverified_email_sign_ins=false` prevents them from signing in. All authenticated functionality is gated behind this.

## 4. Redirect / callback handling (verified — NOT the blocker)
- **site_url:** `https://5174-ipojwmqhc1hmp3c1yxevx.e2b.app` (staging preview) — configured.
- **uri_allow_list:** `https://5174-ipojwmqhc1hmp3c1yxevx.e2b.app/**,http://localhost:5174/**` — configured.
- **Callback handling:** `@supabase/supabase-js` initialized with `detectSessionInUrl: true` → automatically handles confirmation/recovery redirect tokens on load. Frontend handles the "Email not confirmed" error gracefully.
- **Verdict:** The verification redirect URL and callback handling are **correctly configured**. The **only** blocker is SMTP delivery.

## 5. SMTP provider recommendation
For a production-bound educational platform, recommend **Resend** (primary) with **Amazon SES** as a cost-effective alternative:
- **Resend** — modern API, excellent deliverability, generous free tier (3,000/day), simple SMTP relay (`smtp.resend.com:587`), easy domain verification. Best fit for an SPA + Supabase stack.
- **Amazon SES** — lowest cost at scale, production-grade, requires DNS verification (DKIM/SPF) and sandbox exit for production.
- **Brevo** — viable, generous free tier, slightly more setup.

**Recommendation: Resend** for simplicity and deliverability; SES if volume grows large.

## 6. Exact operator actions required (DO NOT fabricate)
The operator must provide SMTP credentials through a secure channel and configure them. Precise steps:

### Option A — Resend (recommended)
1. Create a Resend account; add a domain (e.g. `mail.valence.edu.ng`) and verify it (Resend gives DNS records: SPF, DKIM, DMARC — add them at the domain registrar; **do not guess values — copy exactly from Resend**).
2. Create an API key (`rkey_...`).
3. In **Supabase Dashboard → VALENCE staging → Authentication → Email provider**:
   - Provider: **Resend**
   - API Key: `<resend_api_key>`
   - (Supabase derives host/user/pass from the provider + key automatically)
4. Set **Sender email** (e.g. `noreply@mail.valence.edu.ng`) and **Sender name** (`VALENCE`).
5. Ensure the sender domain's DNS (SPF/DKIM/DMARC) is verified in Resend.

### Option B — Amazon SES
1. Create an SES identity (domain), verify DNS (SES provides the exact records).
2. Create IAM SMTP credentials (SMTP username/password).
3. In Supabase Dashboard → Email provider → **SES**; enter host `email-smtp.<region>.amazonaws.com`, port 587, user, pass, sender email.
4. Request sandbox exit for production sending.

### After SMTP is configured (operator)
1. Send a test email via Supabase dashboard ("Send test email") to confirm delivery.
2. Then signup → confirm → login can be validated (Task B tests will run).

## 7. What I will NOT do
- Will NOT fabricate SMTP credentials.
- Will NOT set fake SMTP values.
- Will NOT pretend SMTP is configured.
- Will NOT weaken `mailer_allow_unverified_email_sign_ins` to bypass the block (that would weaken auth — forbidden).
- Will NOT disable email confirmation to make a test pass.

## 8. Status
**BLOCKED.** SMTP configuration requires operator-provided credentials + dashboard configuration. The exact blocker and steps are documented above. Once the operator completes this, the remaining SMTP-dependent tests (Task B onward) can run end-to-end.

**Mitigation used for this phase:** A verified synthetic user is created via SQL (simulating a post-confirmation user) to execute authenticated tests (Task B) without weakening auth — see `PHASE3LA_AUTHENTICATION_TEST_REPORT.md`.

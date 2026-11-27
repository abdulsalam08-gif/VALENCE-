# PHASE 3I — SESSION SECURITY REPORT

**VALENCE — Session, token & logout security**
**Project:** staging `bbalabtjwztafugjhmau` (`valence-phase2-test`). **Date:** 2026-11-18

## 1. Session Model (as found)

- **Access tokens:** JWT, 15-minute expiry (`jwt_exp=900`). Stateless — validated by signature/expiry at the API gateway.
- **Refresh tokens:** rotating (rotation enabled, 10-second reuse window). Stored client-side by the Supabase JS client; rotated on every refresh.
- **Session persistence:** browser localStorage (Supabase JS default). No inactivity timeout, no single-session enforcement, no timeboxing (all 0/false — manual config options).
- **Logout:** `supabase.auth.signOut()` → server revokes the session's refresh token.

## 2. Executed Session/Token Tests

| # | Test | Method | Result |
|---|---|---|---|
| S1 | Login returns tokens | `POST /auth/v1/token` (password grant) | **PASS** — access + refresh tokens issued, `expires_in=900` |
| S2 | Invalid JWT to REST API | `Authorization: Bearer invalid.jwt.token` | **PASS** — 401 |
| S3 | Authenticated API with valid JWT | REST with real access token | **PASS** — requests accepted, RLS applied |
| S4 | Refresh token rotation | refresh → new tokens issued | **PASS** — rotation works |
| S5 | Reused refresh token within 10s window | reuse immediately after rotation | Allowed — **by design** (reuse interval for concurrent-request safety) |
| S6 | Reused refresh token after 12s | reuse old token post-window | **PASS** — rejected `refresh_token_not_found` (rotation invalidation enforced) |
| S7 | Logout | `POST /auth/v1/logout` | **PASS** — session terminated |
| S8 | Refresh after logout | refresh with pre-logout token | **PASS** — rejected `refresh_token_not_found` (revoked) |
| S9 | Access token after logout | REST with pre-logout access JWT | Returns 200 until natural expiry — **documented Supabase behavior** (stateless JWT; revocation applies to refresh tokens/session). Bounded by 15-min expiry |
| S10 | Password change session revocation | change password, then use pre-change refresh token | **PASS** — refresh token revoked; access JWT valid until expiry (see Password Security Report) |

## 3. Findings

1. **Refresh token rotation + reuse detection: working.** Rotated tokens are invalidated; reuse outside the 10s window is rejected. This is the primary session-abuse control and it is effective.
2. **Logout revokes the session (refresh token).** A logged-out client cannot obtain new access tokens. ✓
3. **Stateless access JWTs are not instantly revoked on logout/password-change.** This is inherent Supabase/JWT behavior; exposure is bounded by the 15-minute access-token expiry. Acceptable, but sensitive operations should not rely on immediate access-token revocation — use short expiry (already 15 min) and reauthentication for sensitive actions.
4. **No session hardening configured:** `sessions_inactivity_timeout=0`, `sessions_single_per_user=false`, `sessions_timebox=0`. Multiple concurrent sessions per user are allowed. Recommend configuring an inactivity timeout and, for privileged accounts, a single-session or timebox policy (manual Supabase config — not available via connector tooling).
5. **Token storage:** client-side (localStorage) via the Supabase JS client — standard for this stack. No tokens are logged in frontend code or reports. XSS remains the main token-theft vector; the new strict CSP (see below) reduces inline-script XSS risk.

## 4. Security Headers Hardening (executed)

Previously the app served only `X-Content-Type-Options`, `X-Frame-Options`, `Referrer-Policy`. **Hardened in `vercel.json`:**

- `Strict-Transport-Security: max-age=31536000; includeSubDomains` (HSTS)
- `Content-Security-Policy`: `default-src 'self'; script-src 'self'; style-src 'self' 'unsafe-inline'; img-src 'self' data: blob: https:; font-src 'self' https://fonts.gstatic.com; connect-src 'self' https://*.supabase.co; form-action 'self'; frame-ancestors 'self'; base-uri 'self'; object-src 'none'; upgrade-insecure-requests`
  - The one inline script in `index.html` (global error logger) was **externalized** to `public/error-logger.js` so `script-src` could drop `'unsafe-inline'`.
- `Permissions-Policy: camera=(), microphone=(), geolocation=(), payment=(), usb=()`

Build verified (`npm run build` passes). These headers apply to Vercel deployments; the local preview is unaffected.

## 5. Recommendations

1. Configure session inactivity timeout and (for admins) single-session policy via Supabase Auth settings (manual config).
2. For sensitive actions, implement Supabase reauthentication (reauthentication flow) rather than relying on access-token expiry.
3. Keep the CSP under review as the app evolves (add sources only as needed; never relax to `'unsafe-inline'` for scripts).

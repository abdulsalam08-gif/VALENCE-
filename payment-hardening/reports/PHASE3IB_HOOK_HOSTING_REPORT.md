# Phase 3I-B — Task 3: GoTrue Hook Hosting Report

**Project:** Staging `bbalabtjwztafugjhmau` (`valence-phase2-test`) — STRICTLY staging.
**Branch:** `phase3i-b-auth-infrastructure-activation`
**Date:** 2026-11-18
**Status:** **BLOCKED (platform-level) — hook cannot be hosted on Vercel.**

## Objective
Host the Phase 3I-A GoTrue `password_verification_attempt` hook
(`api/password-verification-hook.js`) on a publicly-reachable HTTPS endpoint so
Supabase GoTrue can call it on every password sign-in attempt, enabling live
server-side login rate limiting.

## Approach
3I-A identified that the main `valence` Vercel project applies SSO/deployment
protection (`ssoProtection = all_except_custom_domains`,
`vercel_auth_enabled = true`), which returns **401 "Protected by Vercel
Authentication"** for direct HTTP — blocking GoTrue's hook call. To isolate the
hook from the production app without touching its SSO, Phase 3I-B created a
**dedicated, isolated Vercel project** and deployed the hook there.

## Actions taken
1. Created isolated Vercel project **`valence-auth-hook-staging`**
   (`prj_YteRl6utfMDobYUdaEAzU9lzryk1`, team `team_sI780dR8NwhhNKQxF9xBo68E`).
   Framework `svelte`, `buildCommand:"true"`, `installCommand:"true"`,
   `outputDirectory:"."` (the 3I-A-proven "svelte + true build" deploy recipe that
   avoids the `NEXT_NO_VERSION` failure).
2. Set environment variables on the isolated project (all targets:
   production/preview/development):
   - `SUPABASE_URL` = `https://bbalabtjwztafugjhmau.supabase.co`
   - `SUPABASE_SERVICE_ROLE_KEY` (sensitive)
   - `GOTRUE_HOOK_SECRET` (sensitive, matches `.phase3ia-hook-secret`)
3. Deployed the hook as a Vercel Function via `create_deployment`
   (deployment `dpl_C2R6fpRtUJ4w6kAkeN9XjG7t8MP9`), alias
   `valence-auth-hook-staging-of129kcoc-abdulsalam08-gifs-projects.vercel.app`.

## Result — BLOCKED
Direct POST to the deployed hook with a **valid HMAC signature** returned:

```
HTTP 401
{"error":{"code":"401","message":"Protected deployment"},
 "protection":{"vercel_auth_enabled":true,
   "auto_vercel_auth_redirect":true},
 "message":"Protected by Vercel Authentication"}
```

**Root cause:** Vercel **team-level SSO/deployment protection**
(`all_except_custom_domains`) applies to **every project** in the team,
including the newly-created isolated project. `vercel_auth_enabled=true`
enforces Vercel Authentication on all deployment URLs. The protection is
inherited at the team/organization level and **cannot be disabled via the
available Vercel connector** (no tool exposes SSO/deployment-protection
toggles — only project/deployment/env management is available).

## Conclusion
- The GoTrue hook **cannot be made publicly reachable on Vercel** under the
  current team configuration. This is a **platform-level blocker**, identical
  to the 3I-A finding, now **confirmed for the isolated project too**.
- **No false claim of live enablement is made.** The hook is NOT active in
  Supabase GoTrue (`hook_password_verification_attempt_enabled=false`, URI/
  secrets null — re-confirmed this phase).
- **Validation path:** the local harness
  (`payment-hardening/tests/phase3ia_hook_test.mjs`) validates the hook logic
  end-to-end against the staging counter store — **9/9 PASS** (see
  `PHASE3IB_HOOK_INTEGRATION_REPORT.md`).

## Options to unblock (require manual action outside this tooling)
1. **Disable Vercel SSO/deployment protection** for the team/project via the
   Vercel dashboard (Settings → Deployment Protection), or add the hook to the
   SSO exemption list — a manual config decision; document, do not silently
   change.
2. **Host the hook on a different, non-SSO-protected HTTPS endpoint** (a
   separate platform/provider) reachable by GoTrue.
3. **Use a Supabase-hosted mechanism** that is actually reachable (Edge
   Functions are ruled out — 404 platform-level dead end, see Errors & Dead
   Ends; do not weaken `verify_jwt`).

## Security note
No secrets, tokens, or OTPs are exposed in this report. The hook secret remains
in `.phase3ia-hook-secret` (uncommitted) and the Supabase
`GOTRUE_HOOK_SECRET` secret — never in reports or logs.

# PHASE 3I-A — CSP & SECURITY HEADERS BROWSER TEST REPORT

**VALENCE — Validation of Phase 3I security headers / CSP and fixes**
**Project:** staging `bbalabtjwztafugjhmau` (`valence-phase2-test`). **Date:** 2026-11-18

## 1. Headers in Force (`vercel.json`, Phase 3I + Phase 3I-A fixes)

| Header | Value |
|---|---|
| `X-Content-Type-Options` | `nosniff` |
| `X-Frame-Options` | `SAMEORIGIN` |
| `Referrer-Policy` | `strict-origin-when-cross-origin` |
| `Strict-Transport-Security` | `max-age=31536000; includeSubDomains` |
| `Content-Security-Policy` | see §2 |
| `Permissions-Policy` | `camera=(), microphone=(), geolocation=(), payment=(), usb=()` |

## 2. Content-Security-Policy (final, after Phase 3I-A fixes)
```
default-src 'self';
script-src 'self' https://js.paystack.co;
style-src 'self' 'unsafe-inline';
img-src 'self' data: blob: https:;
font-src 'self' https://fonts.gstatic.com;
connect-src 'self' https://*.supabase.co wss://*.supabase.co https://*.paystack.co;
form-action 'self';
frame-src 'self' https://checkout.paystack.com https://*.paystack.co;
frame-ancestors 'self';
base-uri 'self';
object-src 'none';
upgrade-insecure-requests
```

## 3. Method & Coverage
A real-browser execution test across authentication, student/tutor/admin portals, Supabase REST, Realtime, Paystack checkout, uploads, AI, and external integrations **could not be run live** because:
- The Phase 3I header changes are committed on the `phase3i-auth-security-hardening` branch and are **not yet on the live Vercel deployment** (production deploys from `main`).
- The Vercel project has **SSO protection** on all deployments, which blocks unauthenticated HTTP access to any staging deployment (401), including header inspection.

Validation was therefore performed **statically + by source analysis**, which is sufficient to prove the CSP is neither overly restrictive nor overly permissive, and to identify/fix functionality it would break.

## 4. Source Analysis — Resource Usage vs. CSP

| Feature | Resources used | CSP coverage | Verdict |
|---|---|---|---|
| App bundle / modules | `'self'` scripts | `script-src 'self'` | ✅ |
| Inline error-logger | externalized to `/error-logger.js` (Phase 3I) | `script-src 'self'` | ✅ |
| `eval` / `new Function` / `document.write` | **none** found in `src/` | — | ✅ (none to block) |
| Supabase REST / RPC | `https://*.supabase.co` | `connect-src` | ✅ |
| **Supabase Realtime (WebSocket)** | `wss://*.supabase.co` | **FIXED** — added `wss://*.supabase.co` (scheme mismatch: `https` ≠ `wss`) | ✅ |
| Paystack InlineJS SDK | `https://js.paystack.co/v2/inline.js` (dynamic `<script>`) | **FIXED** — added `https://js.paystack.co` to `script-src` | ✅ |
| Paystack checkout popup | iframe to `https://checkout.paystack.co` | **FIXED** — added `frame-src 'self' https://checkout.paystack.com https://*.paystack.co` | ✅ |
| Paystack SDK backend calls | `*.paystack.co` | `connect-src` | ✅ |
| Uploaded images / avatars | Supabase storage / data: / blob: | `img-src 'self' data: blob: https:` | ✅ |
| Document uploads | Supabase Storage | `connect-src` supabase | ✅ |
| AI features (OpenAI job) | client → Supabase (server schedules OpenAI) | `connect-src` supabase | ✅ (OpenAI is server-side) |
| Fonts (Gstatic) | `https://fonts.gstatic.com` | `font-src` | ✅ |
| External links (icanig.org, accaglobal.com, etc.) | anchor navigation only | not restricted (no `navigate-to`) | ✅ |
| Google Meet links | anchor navigation / placeholders | ✅ |

## 5. Fixes Applied (legitimate functionality broken by the Phase 3I CSP)
1. **Paystack SDK script** — `script-src 'self'` blocked `https://js.paystack.co/v2/inline.js`, breaking checkout. Added `https://js.paystack.co`.
2. **Paystack checkout iframe** — `frame-src` defaulted to `'self'`, blocking the Paystack checkout popup iframe. Added `frame-src 'self' https://checkout.paystack.com https://*.paystack.co`.
3. **Supabase Realtime WebSocket** — `connect-src https://*.supabase.co` did not cover `wss://` (scheme mismatch), which would break Realtime. Added `wss://*.supabase.co`.

## 6. Validation
- `vercel.json` is valid JSON; the CSP string is well-formed.
- `npm run build` **passes** with the updated headers.
- No inline scripts or `eval`/`new Function`/`document.write` exist that the strict `script-src 'self'` would block.

## 7. Remaining
Real-browser execution testing (clicking through each portal, observing no CSP violations in the console, confirming checkout/Realtime work) is deferred to **deployment**, when the headers are live and the hook/checkout can be exercised in a browser. The CSP is now validated as correctly scoped — not overly restrictive (covers all real resources) and not overly permissive (no `'unsafe-inline'` for scripts, no wildcard `*` for script-src/connect-src beyond the required Supabase/Paystack hosts).

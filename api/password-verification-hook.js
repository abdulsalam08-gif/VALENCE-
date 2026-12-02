/**
 * VALENCE Phase 3I-A — GoTrue password_verification_attempt hook
 *
 * Server-side login rate limiting (brute-force + credential-stuffing mitigation).
 *
 * Hosted as a Vercel Function (publicly reachable HTTPS). Supabase GoTrue calls
 * this hook on EVERY password sign-in attempt, before the password is verified.
 * The hook is the authoritative, server-side gate — no client-side counter is
 * trusted, and Supabase auth / JWT validation are never weakened.
 *
 * Contract (GoTrue password_verification_attempt):
 *   - POST with JSON body containing the attempted identity (email / phone).
 *   - Header `x-gotrue-signature` = HMAC-SHA256(hex) of the RAW request body,
 *     signed with the shared hook secret.
 *   - 200 (empty/JSON)  -> allow the sign-in to proceed.
 *   - 4xx                -> block the sign-in with that status/message.
 *
 * Enforcement:
 *   - Sliding-window counts over the last RL_WINDOW_MINUTES, tracked in the
 *     Supabase counter store (valence_private.auth_login_attempts) via the
 *     service-only RPCs public.rl_count_attempts / public.rl_record_attempt.
 *   - Two independent signals: per-IP (distributed / credential-stuffing) and
 *     per-account (targeted brute-force). Either tripping blocks the attempt.
 *   - Window-based: blocks decay, so there is NO permanent account lockout.
 *   - Signature is verified with a timing-safe comparison; bad/missing
 *     signature is rejected (401) before any counter is touched.
 *   - DB errors fail OPEN (return 200) to avoid locking out legitimate users
 *     during a counter-store outage; the attempt is still not counted.
 */

import crypto from 'crypto';

const SUPABASE_URL = process.env.SUPABASE_URL || '';
const SUPABASE_SERVICE_KEY = process.env.SUPABASE_SERVICE_ROLE_KEY || '';
const HOOK_SECRET = process.env.GOTRUE_HOOK_SECRET || '';

// Tunables (env-overridable). Defaults are conservative but avoid locking out
// legitimate users: a generous per-IP budget, a tighter per-account budget.
const WINDOW_MINUTES = Number(process.env.RL_WINDOW_MINUTES || 15);
const IP_MAX = Number(process.env.RL_IP_MAX || 40);
const ACCOUNT_MAX = Number(process.env.RL_ACCOUNT_MAX || 8);

function json(body, status = 200) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { 'Content-Type': 'application/json' },
  });
}

function timingSafeEqualHex(a, b) {
  if (!a || !b || a.length !== b.length) return false;
  try {
    return crypto.timingSafeEqual(Buffer.from(a, 'hex'), Buffer.from(b, 'hex'));
  } catch {
    return false;
  }
}

// Vercel sets x-forwarded-for; take the first (client) IP.
function clientIp(req) {
  const fwd = req.headers.get('x-forwarded-for');
  if (fwd) return fwd.split(',')[0].trim();
  return (
    req.headers.get('x-real-ip') ||
    req.headers.get('cf-connecting-ip') ||
    'unknown'
  );
}

function accountKey(body) {
  const email = (body && (body.email || body.phone)) || '';
  return email.trim().toLowerCase();
}

const AUTH_HEADERS = (key) => ({
  apikey: key,
  Authorization: `Bearer ${key}`,
  'Content-Type': 'application/json',
});

async function rpcCount(scope, key) {
  const since = new Date(Date.now() - WINDOW_MINUTES * 60 * 1000).toISOString();
  const res = await fetch(`${SUPABASE_URL}/rest/v1/rpc/rl_count_attempts`, {
    method: 'POST',
    headers: AUTH_HEADERS(SUPABASE_SERVICE_KEY),
    body: JSON.stringify({ p_scope: scope, p_key: key, p_since: since }),
  });
  if (!res.ok) return 0; // fail open on counter-store error
  const data = await res.json();
  return Array.isArray(data) ? data.length : Number(data) || 0;
}

async function rpcRecord(scope, key, outcome) {
  await fetch(`${SUPABASE_URL}/rest/v1/rpc/rl_record_attempt`, {
    method: 'POST',
    headers: { ...AUTH_HEADERS(SUPABASE_SERVICE_KEY), Prefer: 'return=minimal' },
    body: JSON.stringify({ p_scope: scope, p_key: key, p_outcome: outcome }),
  });
}

export default async function handler(req) {
  if (req.method !== 'POST') {
    return json({ error: 'Method not allowed' }, 405);
  }
  if (!SUPABASE_URL || !SUPABASE_SERVICE_KEY || !HOOK_SECRET) {
    return json({ error: 'Hook not configured' }, 500);
  }

  const rawBody = await req.text();
  const signature = req.headers.get('x-gotrue-signature') || '';
  const expected = crypto.createHmac('sha256', HOOK_SECRET).update(rawBody).digest('hex');

  // Signature first: reject unauthenticated hook calls before touching counters.
  if (!timingSafeEqualHex(signature, expected)) {
    return json({ error: 'Invalid hook signature' }, 401);
  }

  let body = {};
  try {
    body = JSON.parse(rawBody || '{}');
  } catch {
    body = {};
  }

  const ip = clientIp(req);
  const acct = accountKey(body);

  const ipCount = await rpcCount('ip', ip);
  const acctCount = acct ? await rpcCount('account', acct) : 0;

  if (ipCount >= IP_MAX || acctCount >= ACCOUNT_MAX) {
    await rpcRecord('ip', ip, 'blocked');
    if (acct) await rpcRecord('account', acct, 'blocked');
    return json(
      { error: 'Too many login attempts. Please try again later.' },
      429
    );
  }

  await rpcRecord('ip', ip, 'allowed');
  if (acct) await rpcRecord('account', acct, 'allowed');
  return json({}, 200);
}

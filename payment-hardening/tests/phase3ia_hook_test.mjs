/**
 * Phase 3I-A local test harness for the GoTrue password_verification_attempt hook.
 * Wraps the Vercel Function handler in a local HTTP server and sends requests
 * using the exact GoTrue hook contract (HMAC-SHA256 of the raw body in
 * x-gotrue-signature). Verifies allow/block/signature/method behavior and that
 * the counter store is updated. Tests run against the STAGING counter store.
 */
import crypto from 'crypto';
import http from 'http';
import { pathToFileURL } from 'url';

const SUPABASE_URL = process.env.SUPABASE_URL || 'https://bbalabtjwztafugjhmau.supabase.co';
const SUPABASE_SERVICE_KEY =
  process.env.SUPABASE_SERVICE_KEY ||
  'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImJiYWxhYnRqd3p0YWZ1Z2pobWF1Iiwicm9sZSI6InNlcnZpY2Vfcm9sZSIsImlhdCI6MTc5NTIwNzU4MywiZXhwIjoyMTEwNzgzNTgzfQ.Wvmy_U84MjaIuRTUSX6PUJTeCdyDLzqLw-FTg01Z3dg';
const HOOK_SECRET = process.env.GOTRUE_HOOK_SECRET || 'phase3ia-test-hook-secret-9f3a1c';

process.env.SUPABASE_URL = SUPABASE_URL;
process.env.SUPABASE_SERVICE_ROLE_KEY = SUPABASE_SERVICE_KEY;
process.env.GOTRUE_HOOK_SECRET = HOOK_SECRET;

const mod = await import(pathToFileURL('/home/user/valence/api/password-verification-hook.js').href);
const handler = mod.default;

const server = http.createServer(async (req, res) => {
  const chunks = [];
  for await (const c of req) chunks.push(c);
  const raw = Buffer.concat(chunks).toString('utf8');
  const headers = {};
  for (const [k, v] of Object.entries(req.headers)) headers[k] = v;
  const response = await handler(new Request('http://localhost' + req.url, {
    method: req.method,
    headers,
    body: req.method === 'GET' || req.method === 'HEAD' ? undefined : raw,
  }));
  res.writeHead(response.status, Object.fromEntries(response.headers.entries()));
  res.end(await response.text());
});

await new Promise((r) => server.listen(0, '127.0.0.1', r));
const port = server.address().port;
const base = `http://127.0.0.1:${port}/`;

function sign(raw) {
  return crypto.createHmac('sha256', HOOK_SECRET).update(raw).digest('hex');
}

async function callHook(bodyObj, { signBody = true, ip = '203.0.113.7' } = {}) {
  const raw = JSON.stringify(bodyObj);
  const headers = { 'Content-Type': 'application/json' };
  if (signBody) headers['x-gotrue-signature'] = sign(raw);
  if (ip) headers['x-forwarded-for'] = ip;
  const res = await fetch(base, { method: 'POST', headers, body: raw });
  return { status: res.status, body: await res.json().catch(() => ({})) };
}

async function countViaRpc(scope, key) {
  const since = '2000-01-01T00:00:00Z';
  const res = await fetch(`${SUPABASE_URL}/rest/v1/rpc/rl_count_attempts`, {
    method: 'POST',
    headers: {
      apikey: SUPABASE_SERVICE_KEY,
      Authorization: `Bearer ${SUPABASE_SERVICE_KEY}`,
      'Content-Type': 'application/json',
    },
    body: JSON.stringify({ p_scope: scope, p_key: key, p_since: since }),
  });
  const data = await res.json();
  return Array.isArray(data) ? data.length : Number(data) || 0;
}

const results = [];
function check(name, cond, detail = '') {
  results.push({ name, pass: !!cond, detail });
  console.log(`${cond ? 'PASS' : 'FAIL'}  ${name}${detail ? '  :: ' + detail : ''}`);
}

// --- Tests ---
// 1. Valid signature + under limit -> 200 allow
let r = await callHook({ email: 'phase3ia.hooktest@gmail.com' });
check('valid signature, under limit -> 200 allow', r.status === 200, `status=${r.status}`);

// 2. Invalid signature -> 401
r = await callHook({ email: 'phase3ia.hooktest@gmail.com' }, { signBody: false });
check('missing signature -> 401', r.status === 401, `status=${r.status}`);

r = await callHook({ email: 'phase3ia.hooktest@gmail.com' }, {
  signBody: true,
  ip: '198.51.100.20',
});
// tamper: sign then alter body is not possible in one call; instead test wrong secret via a second server is overkill.
// Instead verify a bad signature by signing with wrong secret:
{
  const raw = JSON.stringify({ email: 'phase3ia.hooktest@gmail.com' });
  const badSig = crypto.createHmac('sha256', 'wrong-secret').update(raw).digest('hex');
  const res = await fetch(base, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json', 'x-gotrue-signature': badSig, 'x-forwarded-for': '198.51.100.21' },
    body: raw,
  });
  check('wrong-secret signature -> 401', res.status === 401, `status=${res.status}`);
}

// 3. Method not allowed -> 405
{
  const res = await fetch(base, { method: 'GET' });
  check('GET -> 405', res.status === 405, `status=${res.status}`);
}

// 4. Account limit: hammer one account (ACCOUNT_MAX=8) from distinct IPs
{
  const email = 'phase3ia.stuffing@gmail.com';
  let lastStatus = 0;
  for (let i = 0; i < 12; i++) {
    const rr = await callHook({ email }, { ip: `198.51.100.${30 + i}` });
    lastStatus = rr.status;
  }
  check('account limit trips -> 429', lastStatus === 429, `last status=${lastStatus}`);
  const acctCount = await countViaRpc('account', email);
  check('account counter recorded (>=ACCOUNT_MAX)', acctCount >= 8, `count=${acctCount}`);
}

// 5. IP limit: hammer one IP across many accounts (IP_MAX=40)
{
  const ip = '203.0.113.200';
  let lastStatus = 0;
  for (let i = 0; i < 45; i++) {
    const rr = await callHook({ email: `phase3ia.ip${i}@gmail.com` }, { ip });
    lastStatus = rr.status;
  }
  check('IP limit trips -> 429', lastStatus === 429, `last status=${lastStatus}`);
  const ipCount = await countViaRpc('ip', ip);
  check('IP counter recorded (>=IP_MAX)', ipCount >= 40, `count=${ipCount}`);
}

// 6. Legitimate user (different IP, fresh account) still allowed
{
  const rr = await callHook({ email: 'phase3ia.legit@gmail.com' }, { ip: '203.0.113.250' });
  check('fresh IP/account still allowed (no permanent lockout)', rr.status === 200, `status=${rr.status}`);
}

server.close();

const passed = results.filter((x) => x.pass).length;
console.log(`\n==== ${passed}/${results.length} passed ====`);
process.exit(passed === results.length ? 0 : 1);

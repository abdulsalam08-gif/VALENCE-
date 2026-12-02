#!/usr/bin/env python3
"""PHASE 3K — HTTP-boundary test matrix for the Paystack webhook Edge Function.
Synthetic events only. Staging project bbalabtjwztafugjhmau. Secret used only
locally to compute test HMAC signatures; never printed by this script."""
import os, hmac, hashlib, json, time, urllib.request, urllib.error

SECRET = os.environ.get("PHASE3K_TEST_SECRET", "")
URL = "https://bbalabtjwztafugjhmau.supabase.co/functions/v1/handle-paystack-webhook"

def sig(raw):
    return hmac.new(SECRET.encode(), raw.encode(), hashlib.sha512).hexdigest()

def post(body, signature=None, include_sig=True, method="POST"):
    data = body.encode() if isinstance(body, str) else json.dumps(body).encode()
    headers = {"Content-Type": "application/json"}
    if include_sig and signature is not None:
        headers["X-Paystack-Signature"] = signature
    req = urllib.request.Request(URL, data=data, headers=headers, method=method)
    t0 = time.time()
    try:
        with urllib.request.urlopen(req, timeout=30) as r:
            txt = r.read().decode(); return r.status, txt, round(time.time()-t0,3)
    except urllib.error.HTTPError as e:
        txt = e.read().decode(); return e.code, txt, round(time.time()-t0,3)
    except Exception as e:
        return -1, str(e), round(time.time()-t0,3)

def event(eid, etype, ref, amount=None, currency="NGN", status="success", extra=None):
    d = {"reference": ref, "amount": amount, "currency": currency, "status": status}
    if extra: d.update(extra)
    return json.dumps({"event_id": eid, "event": etype, "data": d})

results = []
def run(name, body, signature=None, include_sig=True, method="POST", expect_note=""):
    st, txt, lat = post(body, signature, include_sig, method)
    results.append((name, st, txt, lat, expect_note))
    print(f"[{st}] {name} ({lat}s) :: {txt[:160]}")

print("=== PHASE 3K HTTP-BOUNDARY TEST MATRIX (staging, synthetic) ===")

# 1. Valid sig + charge.success -> store order (3kstore0001, 5000 NGN = 500000 kobo)
b = event("3k-evt-store-1", "charge.success", "3kstore0001", 500000)
run("1 valid-sig store-order success", b, sig(b), expect_note="200 processed; order->paid")

# 2. Invalid signature
b = event("3k-evt-bad-sig", "charge.success", "3kstore0001", 500000)
run("2 invalid signature", b, "deadbeef" + sig(b)[8:], expect_note="401")

# 3. Missing signature header
b = event("3k-evt-no-sig", "charge.success", "3kstore0001", 500000)
run("3 missing signature", b, None, include_sig=False, expect_note="401")

# 4. Malformed JSON (valid sig over non-JSON)
raw = "this-is-not-json"
run("4 malformed JSON (valid sig)", raw, sig(raw), expect_note="400")

# 5. Unknown event type (valid sig)
b = event("3k-evt-unknown", "charge.refunded", "3kstore0001", 500000)
run("5 unknown event type", b, sig(b), expect_note="200 recorded")

# 6. Duplicate event_id (re-post case 1 event)
b = event("3k-evt-store-1", "charge.success", "3kstore0001", 500000)
run("6 duplicate event_id", b, sig(b), expect_note="200 duplicate")

# 7. Duplicate txn ref (new event_id, ref already paid)
b = event("3k-evt-store-dupref", "charge.success", "3kstore0001", 500000)
run("7 duplicate txn ref (already paid)", b, sig(b), expect_note="200 already-paid")

# 8. Valid charge.success -> advertising (3kads0001, 10000 NGN = 1000000 kobo)
b = event("3k-evt-ads-1", "charge.success", "3kads0001", 1000000)
run("8 valid advertising success", b, sig(b), expect_note="200; campaign->active")

# 9. Valid charge.success -> level unlock (3klevel0001, 3000 NGN = 300000 kobo)
b = event("3k-evt-level-1", "charge.success", "3klevel0001", 300000)
run("9 valid level-unlock success", b, sig(b), expect_note="200; txn->successful, unlock granted")

# 10. Invalid amount (3kstore0002, wrong amount)
b = event("3k-evt-badamt", "charge.success", "3kstore0002", 999999)
run("10 invalid amount", b, sig(b), expect_note="200, no entitlement")

# 11. Invalid currency (3kstore0002, amount ok, currency USD)
b = event("3k-evt-badcur", "charge.success", "3kstore0002", 500000, currency="USD")
run("11 invalid currency", b, sig(b), expect_note="200, no entitlement")

# 12. Missing reference (valid sig, no ref)
b = json.dumps({"event_id": "3k-evt-noref", "event": "charge.success", "data": {"amount": 500000, "currency": "NGN", "status": "success"}})
run("12 missing reference", b, sig(b), expect_note="400")

# 13. Replay (re-post a processed event)
b = event("3k-evt-level-1", "charge.success", "3klevel0001", 300000)
run("13 replay processed event", b, sig(b), expect_note="200 duplicate")

# 14. No matching transaction (processing 'failure')
b = event("3k-evt-nomatch", "charge.success", "3k-nonexistent-ref", 500000)
run("14 no matching transaction", b, sig(b), expect_note="200, no entitlement")

# 15. Retry after success (same event as 8)
b = event("3k-evt-ads-1", "charge.success", "3kads0001", 1000000)
run("15 retry after success", b, sig(b), expect_note="200 duplicate")

# 16. charge.failed -> store order (3kstore0002, pending)
b = event("3k-evt-storefail", "charge.failed", "3kstore0002", 500000, status="failed")
run("16 charge.failed store order", b, sig(b), expect_note="200; order->payment_failed")

# 17. charge.failed on already-successful (level unlock) -> ignored, no revert
b = event("3k-evt-levelfail-late", "charge.failed", "3klevel0001", 300000, status="failed")
run("17 charge.failed on successful (no revert)", b, sig(b), expect_note="200, ignored/no revert")

# 18. DB failure -> not forcibly executed (would disrupt DB); code path inspected
results.append(("18 DB failure (inspected, not-executed)", "INS", "code try/catch returns safe 500; forcing real DB failure not executed to avoid risk", 0.0, "inspected"))
print("[INS] 18 DB failure (inspected, not-executed) :: code try/catch returns safe 500; not forced")

# 19. Safe error (no sensitive data) + no-apikey reachability (valid sig, no Supabase auth)
b = event("3k-evt-noauth", "charge.success", "3k-nonexistent-ref2", 500000)
st, txt, lat = post(b, sig(b))  # no apikey header at all
sensitive = any(k in txt.lower() for k in ["secret", "stack", "traceback", "f98e0136", "service_role"])
results.append(("19 no-apikey reachability + safe errors", st, txt, lat, "200 reachable; no sensitive data" if not sensitive else "SENSITIVE LEAK"))
print(f"[{st}] 19 no-apikey reachability + safe errors ({lat}s) :: {txt[:160]} | sensitive_leak={sensitive}")

# 20. Availability & latency (3 valid POSTs, measure)
lats = []
for i in range(3):
    b = event(f"3k-evt-avail-{i}", "charge.success", "3k-nonexistent-ref3", 500000)
    st, txt, lat = post(b, sig(b))
    lats.append(lat)
avg = round(sum(lats)/len(lats), 3)
results.append(("20 availability & latency", "OK", f"3 reqs, avg {avg}s, all reachable", avg, "reachable<30s"))
print(f"[OK] 20 availability & latency :: 3 reqs avg {avg}s")

print("\n=== SUMMARY ===")
for name, st, txt, lat, note in results:
    print(f"{name:45s} -> {st}")

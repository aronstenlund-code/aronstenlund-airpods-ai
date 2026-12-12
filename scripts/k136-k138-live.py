"""K136, K137, K138 (Kevin moln 2026-12-12), live, 0 ElevenLabs, 0 model calls, no purchase. Run right after the deploy:
  K136 /contact: preflight and POST from https://earmind.vercel.app = 200; another Origin = 403; the honeypot = 200 but
       nothing stored; the row is in feedback-admin (type contact, source web, the e-mail) and is then marked processed
       (deleted within the hour). Reads feedback-admin with the service key (kevin-live passes it to this script only).
  K137 /purchase status: bundle_id se.earmind.app, bundle_ids also com.rsolutions.lumen (until TestFlight).
  K138 /drill quota: `x-earmind-test: <tag> credits` from Actions = 20 000 left; the same account without the word = its
       real monthly credits (at most 1 500).
Usage (kevin-live.yml): python -X utf8 scripts/k136-k138-live.py"""
import sys as _s, pathlib as _p, os, json, time, urllib.error, urllib.request
HERE = _p.Path(__file__).resolve().parent
_s.path.insert(0, str(HERE / "qa"))
import qa_testaccount as T  # noqa: E402
T.install()
_s.stdout.reconfigure(encoding="utf-8")
ORIGIN = "https://earmind.vercel.app"
SR = os.environ.get("SUPABASE_SERVICE_ROLE_KEY", "")
checks = []


def check(name, ok, info=""):
    checks.append((name, bool(ok)))
    print(("PASS " if ok else "FAIL ") + name + (f"  ({info})" if info else ""))


def req(method, path, body=None, headers=None):
    data = json.dumps(body).encode() if body is not None else None
    r = urllib.request.Request(T.URL + path, data=data, method=method, headers=headers or {})
    try:
        with urllib.request.urlopen(r, timeout=60) as x:
            return x.status, {k.lower(): v for k, v in x.headers.items()}, x.read()
    except urllib.error.HTTPError as e:
        return e.code, {k.lower(): v for k, v in e.headers.items()}, e.read()


# ---------- K136 ----------
stamp = time.strftime("%Y-%m-%d %H:%M", time.gmtime())
msg = f"K136 live-kontroll (Kevin) {stamp} UTC - markeras behandlad direkt"
web = {"content-type": "application/json", "origin": ORIGIN, "user-agent": "python-urllib/kevin-k136"}
s, h, _ = req("OPTIONS", "/functions/v1/contact", headers={**web, "access-control-request-method": "POST", "access-control-request-headers": "content-type"})
check("K136 preflight from earmind.vercel.app", s == 204 and h.get("access-control-allow-origin") == ORIGIN, f"{s} {h.get('access-control-allow-origin')}")
s, h, b = req("POST", "/functions/v1/contact", {"message": msg, "email": "k136-check@example.com", "lang": "sv", "website": "", "source": "web"}, web)
check("K136 POST from earmind.vercel.app = 200 ok", s == 200 and json.loads(b or b"{}").get("ok") is True, f"{s} {b[:120]!r}")
s, h, b = req("POST", "/functions/v1/contact", {"message": msg, "lang": "en"}, {**web, "origin": "https://evil.example"})
check("K136 another Origin = 403, no CORS header", s == 403 and "access-control-allow-origin" not in h, f"{s}")
s, h, b = req("POST", "/functions/v1/contact", {"message": "honeypot " + msg, "website": "http://spam.example"}, web)
check("K136 honeypot = 200 (pretend)", s == 200, f"{s}")
if SR:
    adm = {"apikey": SR, "authorization": "Bearer " + SR, "content-type": "application/json"}
    s, h, b = req("GET", "/functions/v1/feedback-admin?type=contact&limit=20", headers=adm)
    rows = (json.loads(b or b"{}").get("rows") or []) if s == 200 else []
    mine = [r for r in rows if r.get("comment") == msg]
    check("K136 the message is in feedback-admin (contact, web, e-mail)", len(mine) == 1 and mine[0].get("source") == "web" and mine[0].get("contact_email") == "k136-check@example.com", f"{s}, {len(mine)} row(s)")
    check("K136 the honeypot stored nothing", not any(str(r.get("comment", "")).startswith("honeypot ") for r in rows))
    for r in mine:
        s2, _, _ = req("POST", "/functions/v1/feedback-admin", {"id": r["id"], "status": "processed"}, adm)
        check("K136 test row marked processed", s2 == 200, f"{s2}")
else:
    check("K136 feedback-admin readable (needs SUPABASE_SERVICE_ROLE_KEY)", False)

# ---------- K137 ----------
tok = T.signup()[0]
s, h, b = req("POST", "/functions/v1/purchase", {"action": "status"}, T.headers(tok, True))
st = json.loads(b or b"{}")
print("purchase status:", json.dumps(st, ensure_ascii=False))
check("K137 bundle_id se.earmind.app", st.get("bundle_id") == "se.earmind.app")
check("K137 the old id still allowed", "com.rsolutions.lumen" in (st.get("bundle_ids") or []))

# ---------- K138 ----------
def left(header):
    s, h, b = req("POST", "/functions/v1/drill", {"action": "quota"}, T.headers(tok, True, {"x-earmind-test": header}))
    j = json.loads(b or b"{}")
    print(f"drill quota with '{header}':", s, json.dumps(j)[:240])
    return j.get("left") if s == 200 else None
check("K138 'credits' from Actions = 20 000 left", left("kevin-k138 credits") == 20000)
plain = left("kevin-k138")
check("K138 without the word = the real wallet (<= 1 500)", plain is not None and plain <= 1500, f"{plain}")

ok = sum(1 for _, v in checks if v)
print(f"=== K136-K138: {ok} av {len(checks)}")
_s.exit(0 if ok == len(checks) else 1)

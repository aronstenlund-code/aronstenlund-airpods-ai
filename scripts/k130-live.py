"""K130 (Kevin moln 2026-12-01), live, 0 ElevenLabs, 0 model calls, no purchase: POST /purchase {action: status} says
what is on (App Attest's app id, bundle id, the pinned purchase root), with a test account.
Before the Team ID: attest.configured false. After APPLE_TEAM_ID is set: true and app_id "<TEAMID>.se.earmind.app" (K137, D312; the old id is in app_ids until TestFlight).
Usage (kevin-live.yml): python -X utf8 scripts/k130-live.py [--expect-configured]"""
import sys as _s, pathlib as _p
HERE = _p.Path(__file__).resolve().parent
_s.path.insert(0, str(HERE / "qa"))
import qa_testaccount as T  # noqa: E402
T.install()
import json, urllib.request  # noqa: E402
_s.stdout.reconfigure(encoding="utf-8")
tok = T.signup()[0]
r = urllib.request.Request(T.URL + "/functions/v1/purchase", data=json.dumps({"action": "status"}).encode(), method="POST",
                           headers={**T.headers(tok, True), "content-type": "application/json"})
with urllib.request.urlopen(r, timeout=30) as x:
    j = json.loads(x.read())
print(json.dumps(j, ensure_ascii=False))
want = "--expect-configured" in _s.argv
a = j.get("attest") or {}
checks = [
    ("bundle id", j.get("bundle_id") == "se.earmind.app"),
    ("purchase root pinned", str(j.get("purchase_root", "")).startswith("Apple Root CA - G3")),
    ("App Attest " + ("on" if want else "off (no Team ID yet)"), bool(a.get("configured")) == want),
    ("app id form", (a.get("app_id") or "").endswith(".se.earmind.app") if want else a.get("app_id") is None),
]
for n, ok in checks:
    print(("PASS " if ok else "FAIL ") + n)
ok = sum(1 for _, v in checks if v)
print(f"=== K130: {ok} av {len(checks)}")
_s.exit(0 if ok == len(checks) else 1)

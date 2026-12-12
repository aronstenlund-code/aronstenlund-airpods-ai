"""D326 (2) (Kevin moln 2026-12-12), live, 0 model calls, 0 ElevenLabs. Run right after Deploy backend and BEFORE the
new Anthropic key is set: a test request (`x-earmind-test`) must get the fake model's answer, never Anthropic's.
  /help with x-earmind-test = 200 and the fake help answer ("Det här är ett testsvar från hjälpen.").
Works while ANTHROPIC_API_KEY is still the old (401) key: the fake answers before any request leaves the server.
Usage (kevin-live.yml): python -X utf8 scripts/d326-live.py"""
import sys as _s, pathlib as _p, json
HERE = _p.Path(__file__).resolve().parent
_s.path.insert(0, str(HERE / "qa"))
import qa_testaccount as T  # noqa: E402
T.install()
_s.stdout.reconfigure(encoding="utf-8")
FAKE_HELP = "Det här är ett testsvar från hjälpen."
checks = []


def check(name, ok, info=""):
    checks.append((name, bool(ok)))
    print(("PASS " if ok else "FAIL ") + name + (f"  ({info})" if info else ""))


import urllib.request, urllib.error  # noqa: E402
tok = T.signup()[0]
r = urllib.request.Request(T.URL + "/functions/v1/help", data=json.dumps({"question": "Hur delar jag ett prov med en kompis?"}).encode(),
                           method="POST", headers=T.headers(tok, True, {"x-earmind-test": "kevin-d326", "content-type": "application/json"}))
try:
    with urllib.request.urlopen(r, timeout=60) as x:
        s, b = x.status, x.read()
except urllib.error.HTTPError as e:
    s, b = e.code, e.read()
j = json.loads(b or b"{}") if b else {}
print("help:", s, json.dumps(j, ensure_ascii=False)[:240])
check("D326 /help with x-earmind-test = the fake model's answer (Anthropic not called)", s == 200 and j.get("answer") == FAKE_HELP, f"{s}")
ok = sum(1 for _, v in checks if v)
print(f"=== D326: {ok} av {len(checks)}")
_s.exit(0 if ok == len(checks) else 1)

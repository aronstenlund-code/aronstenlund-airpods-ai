"""D326 (2) + Oscar 18:38 fynd 1 (Kevin moln 2026-12-12), live, 0 model calls, 0 ElevenLabs. Run right after Deploy
backend and BEFORE the new Anthropic key is set: a test request (`x-earmind-test`) must get the fake model's answer,
never Anthropic's, in every function that calls the model through withModelTest:
  help           200, the fake help answer ("Det här är ett testsvar från hjälpen.")
  my-answers     200, suggest answer = "Det här är ett testsvar."
  study-cards    200, cards answered "Det här är ett testsvar."
  study-profile  200, 0 input tokens (only the fake model reports 0)
  memory         200, 0 input tokens
Works while ANTHROPIC_API_KEY is still the old (401) key: the fake answers before any request leaves the server (the
real model would give 503 provider_*).
Usage (kevin-live.yml): python -X utf8 scripts/d326-live.py"""
import sys as _s, pathlib as _p, json, urllib.request, urllib.error
HERE = _p.Path(__file__).resolve().parent
_s.path.insert(0, str(HERE / "qa"))
import qa_testaccount as T  # noqa: E402
T.install()
_s.stdout.reconfigure(encoding="utf-8")
FIXED = "Det här är ett testsvar."
FAKE_HELP = "Det här är ett testsvar från hjälpen."
checks = []


def check(name, ok, info=""):
    checks.append((name, bool(ok)))
    print(("PASS " if ok else "FAIL ") + name + (f"  ({info})" if info else ""))


def post(fn, body):
    r = urllib.request.Request(T.URL + "/functions/v1/" + fn, data=json.dumps(body).encode(), method="POST",
                               headers=T.headers(tok, True, {"x-earmind-test": "kevin-d326", "content-type": "application/json"}))
    try:
        with urllib.request.urlopen(r, timeout=60) as x:
            s, b = x.status, x.read()
    except urllib.error.HTTPError as e:
        s, b = e.code, e.read()
    try:
        j = json.loads(b or b"{}")
    except ValueError:
        j = {}
    print(f"{fn}:", s, json.dumps(j, ensure_ascii=False)[:240])
    return s, j


def no_tokens(j):
    return ((j.get("usage") or {}).get("input_tokens") or 0) == 0


tok = T.signup()[0]
s, j = post("help", {"question": "Hur delar jag ett prov med en kompis?"})
check("D326 help: the fake model's answer (Anthropic not called)", s == 200 and j.get("answer") == FAKE_HELP, f"{s}")
s, j = post("my-answers", {"action": "suggest", "q": "vad är fotosyntes"})
check("fynd 1 my-answers: the fake model's answer", s == 200 and j.get("answer") == FIXED, f"{s}")
s, j = post("study-cards", {"summary": "Vi gick igenom fotosyntesen i kloroplasterna.", "cards": 3})
check("fynd 1 study-cards: the fake model's cards", s == 200 and any(c.get("a") == FIXED for c in j.get("cards") or []), f"{s}")
s, j = post("study-profile", {"text": "jag går i åk 9 och ska ha prov i biologi på fredag"})
check("fynd 1 study-profile: 200 with 0 input tokens (fake model)", s == 200 and no_tokens(j), f"{s}")
s, j = post("memory", {"turn": {"q": "jag har kemiprov på fredag", "a": "Lycka till!"}, "memories": []})
check("fynd 1 memory: 200 with 0 input tokens (fake model)", s == 200 and no_tokens(j), f"{s}")
ok = sum(1 for _, v in checks if v)
print(f"=== D326: {ok} av {len(checks)}")
_s.exit(0 if ok == len(checks) else 1)

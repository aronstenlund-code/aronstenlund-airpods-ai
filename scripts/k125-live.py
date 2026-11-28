"""K125 (D276, Kevin moln 2026-11-28), live, 0 ElevenLabs, 0 model calls: POST /drill split_text splits notes into
parts in code, the same as testdata/notes/k125-split-cases.json (the app's A171 rules).
Usage (kevin-live.yml): python -X utf8 scripts/k125-live.py"""
import sys as _s, pathlib as _p
HERE = _p.Path(__file__).resolve().parent
_s.path.insert(0, str(HERE / "qa"))
import qa_testaccount as T  # noqa: E402
T.install()
import json, urllib.request  # noqa: E402
_s.stdout.reconfigure(encoding="utf-8")
cases = json.loads((HERE.parent / "testdata" / "notes" / "k125-split-cases.json").read_text(encoding="utf-8"))["cases"]
tok = T.signup()[0]
ok = 0
for c in cases:
    body = json.dumps({"action": "split_text", "text": c["text"]}).encode()
    r = urllib.request.Request(T.URL + "/functions/v1/drill", data=body, method="POST", headers={**T.headers(tok, True), "content-type": "application/json"})
    with urllib.request.urlopen(r, timeout=30) as x:
        j = json.loads(x.read())
    good = j.get("parts") == c["parts"]
    ok += good
    print(("PASS " if good else "FAIL ") + c["id"] + ": " + c["why"] + ("" if good else f"\n  got {j.get('parts')}"))
print(f"=== K125 split_text: {ok} av {len(cases)}")
_s.exit(0 if ok == len(cases) else 1)

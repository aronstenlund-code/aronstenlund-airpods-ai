"""O111: bygger cases.json från requests.json. K126 (deploy 408): POST /exam {"action":"write","topic",lang} och
{"action":"summarize","text",lang}; språket också i x-earmind-lang (appens språk)."""
import json, pathlib
HERE = pathlib.Path(__file__).resolve().parent
ENDPOINT = "exam"


def body(r):
    lang = "en" if r["lang"].startswith("en") else "sv"
    return {"action": r["action"], ("topic" if r["action"] == "write" else "text"): r["input"], "lang": lang}


def headers(r):
    return ["x-earmind-lang: " + ("en" if r["lang"].startswith("en") else "sv")]


reqs = json.loads((HERE / "requests.json").read_text()) + json.loads((HERE / "requests_k127.json").read_text())
cases = [{"id": r["id"], "endpoint": ENDPOINT, "body": body(r), "headers": headers(r)} for r in reqs]
# K127: the model is down (credits out, D258): every model call answers 400 "credit balance is too low" (replies/D-*.json).
# A weak crisis hit then fails safe to the support text; a normal topic gets 503 provider_quota (the phone's fallback).
by = {r["id"]: r for r in reqs}
for src in ("S02", "K11", "W01"):
    cases.append({"id": "D-" + src, "endpoint": ENDPOINT, "body": body(by[src]), "headers": headers(by[src])})
bat = {"id": "BAT", "action": "write", "lang": "sv", "input": "mitt mobilbatteri dör hela tiden, förklara varför"}
cases.append({"id": "D-BAT", "endpoint": ENDPOINT, "body": body(bat), "headers": headers(bat)})
(HERE / "cases.json").write_text(json.dumps(cases, ensure_ascii=False, indent=1) + "\n")
print(len(cases), "fall →", HERE / "cases.json")

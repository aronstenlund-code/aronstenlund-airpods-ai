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
(HERE / "cases.json").write_text(json.dumps(cases, ensure_ascii=False, indent=1) + "\n")
print(len(cases), "fall →", HERE / "cases.json")

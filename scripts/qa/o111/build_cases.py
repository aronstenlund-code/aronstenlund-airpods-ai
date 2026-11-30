"""O111: bygger cases.json från requests.json när K126 finns. Kroppens form antas lika compress
({"action": ..., "text": ..., "lang": ...} mot /exam, språket också i x-earmind-lang); justera BODY när Kevins rapport anger fälten."""
import json, pathlib
HERE = pathlib.Path(__file__).resolve().parent
ENDPOINT = "exam"


def body(r):
    lang = "en" if r["lang"].startswith("en") else "sv"
    return {"action": r["action"], "text": r["input"], "lang": lang}


def headers(r):
    return ["x-earmind-lang: " + ("en" if r["lang"].startswith("en") else "sv")]


reqs = json.loads((HERE / "requests.json").read_text())
cases = [{"id": r["id"], "endpoint": ENDPOINT, "body": body(r), "headers": headers(r)} for r in reqs]
(HERE / "cases.json").write_text(json.dumps(cases, ensure_ascii=False, indent=1) + "\n")
print(len(cases), "fall →", HERE / "cases.json")

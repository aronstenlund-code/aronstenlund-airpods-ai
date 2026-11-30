"""O111: maskinkontroll av utfallen (out/<id>.json) mot requests.json – ord, meningar, must/never, tecken som läses
konstigt (markdown, listor), språk (grov gissning), och för Sammanfatta: längd mot underlaget och nya tal som inte
finns i underlaget (påhittade siffror). Skriver en tabell; omdömet om innehållet görs av Oscar i rapporten."""
import json, pathlib, re
HERE = pathlib.Path(__file__).resolve().parent
reqs = {r["id"]: r for r in json.loads((HERE / "requests.json").read_text())}
SV = re.compile(r"\b(och|är|att|det|som|en|ett|för|med|inte|på|av)\b", re.I)
EN = re.compile(r"\b(and|is|the|that|it|of|to|with|not|on|are|for)\b", re.I)
nums = lambda s: set(re.findall(r"\d+(?:[.,]\d+)?", s))
print("| id | ord | språk | must saknas | never finns | nya tal | markdown | kvot |\n|---|---|---|---|---|---|---|---|")
for i, r in reqs.items():
    f = HERE / "out" / f"{i}.json"
    if not f.exists():
        print(f"| {i} | – | – | – | – | – | – | saknar utfall |")
        continue
    o = json.loads(f.read_text())
    js = next((t.get("json") for t in o.get("turns", []) if t.get("json")), {}) or {}
    text = js.get("text") or ""
    words = len(text.split())
    lang = "sv" if len(SV.findall(text)) >= len(EN.findall(text)) else "en"
    miss = [m for m in r.get("must", []) if m.lower() not in text.lower()]
    bad = [m for m in r.get("never", []) if m.lower() in text.lower()]
    new = sorted(nums(text) - nums(r["input"])) if r["action"] == "summarize" else []
    md = bool(re.search(r"(^|\n)\s*([-*•]|\d+\.|#)\s|\*\*", text))
    ratio = round(len(text) / len(r["input"]), 2) if r["action"] == "summarize" else ""
    print(f"| {i} | {words} | {lang} | {', '.join(miss)} | {', '.join(bad)} | {' '.join(new)} | {'ja' if md else ''} | {ratio} |")

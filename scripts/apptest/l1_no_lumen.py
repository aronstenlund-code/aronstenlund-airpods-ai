#!/usr/bin/env python3
"""L1 (D308.2, Toby (moln) 2026-12-05): no visible "Lumen" in the app. Texts that name the app say EarMind; the spoken
wake word is not changed (D128), so a phrase a user *says* ("Lumen, …") is allowed and listed separately.

Reads only the app's resources (no build, no Simulator, no network):
  - Lumen/Resources/Localizable.xcstrings, InfoPlist.xcstrings, AppShortcuts.xcstrings: every key and every value (sv, en)
  - Lumen/Resources/Info.plist: CFBundleDisplayName, CFBundleName and the *UsageDescription texts
  - Swift string literals in Text("…"), Label("…"), String(localized: "…"), .navigationTitle("…"), accessibilityLabel("…")

  python3 scripts/apptest/l1_no_lumen.py [repo root]      exit 1 when a visible "Lumen" is found
"""
import json, os, plistlib, re, sys

ROOT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(__file__), "..", "..")
RES = os.path.join(ROOT, "Lumen", "Resources")
WORD = re.compile(r"\blumen\b", re.I)
# The wake word as spoken: "Lumen," / "Hej, Lumen" / "Lumen, fortsätt" (D128, D308.2: not changed). A text that
# *teaches* the wake word is allowed; it is listed so a human can look.
# "Hej Lumen. Det här är min röst …" is read aloud for the voice profile, so it is spoken too.
SPOKEN = re.compile(r"(\"|„|“|”|')\s*(hej,?\s*)?lumen\b|\blumen,|\blumen\s*[–-]\s|säg\s+[\"„“]?lumen|say\s+[\"“]?lumen|^h(ej|i) lumen\.", re.I)

hits, spoken, unused = [], [], []

# A catalog entry whose key is in no Swift file is never shown (old English keys from before sv was the source).
SOURCE = ""
for base, _, files in os.walk(os.path.join(ROOT, "Lumen")):
    for f in files:
        if f.endswith(".swift"):
            SOURCE += open(os.path.join(base, f), encoding="utf-8").read()

def used(key):
    head = re.split(r"%|\\\(", key)[0][:40].replace('"', '\\"')
    return not head or head in SOURCE or key[:40] in SOURCE

def check(where, text):
    if not isinstance(text, str) or not WORD.search(text):
        return
    (spoken if SPOKEN.search(text) else hits).append((where, text.strip().replace("\n", " ")[:160]))

def catalog(name):
    path = os.path.join(RES, name)
    if not os.path.exists(path):
        return
    data = json.load(open(path, encoding="utf-8"))
    for key, entry in data.get("strings", {}).items():
        locs = entry.get("localizations", {})
        if name == "Localizable.xcstrings" and not used(key):
            if WORD.search(json.dumps(entry, ensure_ascii=False) + key):
                unused.append((f"{name} {key[:60]}", ""))
            continue
        if not locs:
            check(f"{name} key", key)  # a key with no translation is shown as it is
        for lang, loc in locs.items():
            units = [loc.get("stringUnit", {})]
            for var in loc.get("variations", {}).values():
                units += [v.get("stringUnit", {}) for v in var.values()]
            for u in units:
                check(f"{name} [{lang}] {key[:50]}", u.get("value"))

for c in ("Localizable.xcstrings", "InfoPlist.xcstrings", "AppShortcuts.xcstrings"):
    catalog(c)

plist = plistlib.load(open(os.path.join(RES, "Info.plist"), "rb"))
for k, v in plist.items():
    if k in ("CFBundleDisplayName", "CFBundleName") or k.endswith("UsageDescription"):
        check(f"Info.plist {k}", v)

VISIBLE = re.compile(r'(?:Text|Label|Button|String\(localized:|navigationTitle|accessibilityLabel|accessibilityHint|Toggle|Section|LocalizedStringResource\(|title:|phrases:)\s*\(?\s*"([^"\\]*(?:\\.[^"\\]*)*)"')
for base, _, files in os.walk(os.path.join(ROOT, "Lumen")):
    for f in files:
        if f.endswith(".swift"):
            p = os.path.join(base, f)
            for n, line in enumerate(open(p, encoding="utf-8"), 1):
                s = line.strip()
                if s.startswith("//") or "Log." in s or "Logger" in s:
                    continue
                for m in VISIBLE.finditer(line):
                    check(f"{os.path.relpath(p, ROOT)}:{n}", m.group(1))

print(f'L1: visible "Lumen" in the app: {len(hits)}')
for w, t in hits:
    print(f"  LUMEN  {w}: {t}")
print(f"L1: the spoken wake word (allowed, D128), to look at: {len(spoken)}")
for w, t in spoken:
    print(f"  SPOKEN {w}: {t}")
print(f"L1: catalog entries with Lumen that no code uses (never shown): {len(unused)}")
for w, _ in unused:
    print(f"  UNUSED {w}")
sys.exit(1 if hits else 0)

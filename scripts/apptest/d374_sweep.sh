#!/usr/bin/env bash
# D374 (Toby (moln)): every -LumenScreenshot scene of the Debug app, one look per run of this script:
#   VARIANT=sv-light|en-light|sv-dark|sv-largest|en-largest scripts/apptest/d374_sweep.sh
# Demo data, launched with simctl (no XCUITest). Output: apptest-out/d374/<variant>/<scene>.jpg and summary.md, which
# names the scenes where the app was no longer running when the picture was taken. -stt.useCloud NO, nothing is
# tapped: 0 ElevenLabs (D180), no model call (D323). Simulator only, never a device test.
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$ROOT"
VARIANT="${VARIANT:?set VARIANT}"
OUT="$ROOT/apptest-out/d374/$VARIANT"
DD="$ROOT/DerivedData-d374"
mkdir -p "$OUT"
case "$VARIANT" in en-*) LANGS="(en)"; LOCALE=en_US ;; *) LANGS="(sv)"; LOCALE=sv_SE ;; esac
case "$VARIANT" in *-dark) LOOK=dark ;; *) LOOK=light ;; esac
case "$VARIANT" in *-largest) SIZE=accessibility-extra-extra-extra-large ;; *) SIZE=large ;; esac

SCENES="$(python3 - <<'PY'
import re
def block(path, start):
    s = open(path).read(); i = s.index(start) + len(start); j, depth = i, 1
    while depth:
        depth += {'[': 1, ']': -1}.get(s[j], 0); j += 1
    return re.sub(r'//.*', '', s[i:j])
swift = 'Lumen/Features/Design/RepetitionScreenshots.swift'
# The set is `Set(appStoreScenes.keys).union([...])` since 1.1 nästa 72: the list, then the appStore names.
names = re.findall(r'"(\w+)"', block(swift, 'static let scenes: Set<String> = Set(appStoreScenes.keys).union(['))
names += re.findall(r'"(appStore\w+)"\s*:', open(swift).read())
old = re.search(r'ALL="([^"]+)"', open('.github/workflows/screenshots.yml').read()).group(1).split()
print(' '.join(dict.fromkeys(names + old)))
PY
)"
test -n "$SCENES" || { echo "::error::no scenes"; exit 1; }

xcodegen generate || exit 1
JSON="$(xcrun simctl list devices available -j)"
RUNTIME="$(echo "$JSON" | jq -r '.devices | keys[] | select(test("iOS-26"))' | sort -V | tail -n 1)"
UDID="$(echo "$JSON" | jq -r --arg rt "$RUNTIME" '.devices[$rt][] | select(.name == "iPhone 17 Pro") | .udid' | head -n 1)"
test -n "$UDID" || { echo "::error::no Simulator"; exit 1; }
xcrun simctl boot "$UDID" >/dev/null 2>&1 || true
xcrun simctl bootstatus "$UDID" -b >/dev/null
xcodebuild build -project Lumen.xcodeproj -scheme Lumen -configuration Debug -destination "id=$UDID" \
  -derivedDataPath "$DD" CODE_SIGNING_ALLOWED=NO > "$OUT/build.log" 2>&1 \
  || { grep -E "error:" "$OUT/build.log" | head -n 30; echo "::error::build failed"; exit 1; }
xcrun simctl install "$UDID" "$DD/Build/Products/Debug-iphonesimulator/Lumen.app" || exit 1
xcrun simctl status_bar "$UDID" override --time "9:41" --batteryState charged --batteryLevel 100 || true
xcrun simctl ui "$UDID" appearance "$LOOK"
xcrun simctl ui "$UDID" content_size "$SIZE"

N=0; DEAD=""
for s in $SCENES; do
  xcrun simctl launch --terminate-running-process "$UDID" se.earmind.app -LumenScreenshot "$s" \
    -AppleLanguages "$LANGS" -AppleLocale "$LOCALE" -stt.useCloud NO -consent.ai.answer yes >/dev/null 2>&1
  sleep 5
  # Not piped into grep -q: with pipefail it closes the pipe early and a running app counts as gone (52852906703).
  case "$(xcrun simctl spawn "$UDID" launchctl list 2>/dev/null)" in *se.earmind.app*) ;; *) DEAD="$DEAD $s" ;; esac
  xcrun simctl io "$UDID" screenshot --type=jpeg "$OUT/$s.jpg" >/dev/null 2>&1
  sips -Z 1000 "$OUT/$s.jpg" >/dev/null 2>&1 || true
  N=$((N + 1))
done
{ echo "$VARIANT: $N scenes"; echo "not running at picture time:${DEAD:- none}"; } | tee "$OUT/summary.md"
rm -f "$OUT/build.log"
[ -z "$DEAD" ]

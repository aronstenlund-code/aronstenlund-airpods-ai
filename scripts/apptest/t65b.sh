#!/bin/bash
# T65 part B (Toby): the band in Säg i AirPods (A174) – three clips that repeat, next/previous per clip,
# recordings and video sound never to the server, 'om 2 minuter' begins by itself (D280, D281, D283). /answer, /stt-token and /tts are closed (D180: 0 ElevenLabs).
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$ROOT"
OUT="$ROOT/apptest-out/t65b"
mkdir -p "$OUT/logs"

echo "::group::Generate project"
xcodegen generate || exit 1
echo "::endgroup::"

JSON="$(xcrun simctl list devices available -j)"
RUNTIME="$(echo "$JSON" | jq -r '.devices | keys[] | select(test("iOS-26"))' | sort -V | tail -n 1)"
UDID="$(echo "$JSON" | jq -r --arg rt "$RUNTIME" '.devices[$rt][] | select(.name | test("^iPhone 17 Pro$|^iPhone 17$")) | .udid' | head -n 1)"
test -n "$UDID" || { echo "::error::no iPhone 17 simulator"; exit 1; }
echo "Simulator: $UDID on $RUNTIME"
xcrun simctl boot "$UDID" >/dev/null 2>&1 || true
xcrun simctl bootstatus "$UDID" -b >/dev/null
xcrun simctl privacy "$UDID" grant microphone com.rsolutions.lumen || true

echo "::group::Band (T65 part B)"
# 46603543056 hung here for an hour without a line: the progress is shown as it comes, and a watchdog stops it.
( sleep 2100; echo "::warning::T65 part B: stopped after 35 min"; pkill -f "xcodebuild test" ) &
DOG=$!
TEST_RUNNER_LUMEN_E2E_BAND=1 \
TEST_RUNNER_LUMEN_E2E_OUT="$OUT" \
xcodebuild test \
  -project Lumen.xcodeproj \
  -scheme LumenE2E \
  -destination "platform=iOS Simulator,id=$UDID" \
  -derivedDataPath "$ROOT/DerivedData-t65b" \
  -resultBundlePath "$OUT/logs/t65b.xcresult" \
  -only-testing:"LumenE2ETests/BandE2ETests" \
  -testLanguage sv -testRegion SE \
  -parallel-testing-enabled NO \
  CODE_SIGNING_ALLOWED=NO \
  2>&1 | tee "$OUT/logs/t65b-test.log" | grep --line-buffered -E "◇|✔|✘|error:|Test run|BUILD|band-" | cut -c1-300
STATUS=${PIPESTATUS[0]}
kill "$DOG" 2>/dev/null
grep -E "error:|✘|✔|Test run|T65 " "$OUT/logs/t65b-test.log" | cut -c1-500 | tail -n 60
echo "::endgroup::"

{
  echo "### T65 part B – the band: three clips, repeat, next/previous, no server for recordings, om 2 minuter (Simulator)"
  echo
  if [ -f "$OUT/band.jsonl" ]; then
    jq -r '"- **\(.id)**: \(.verdict)", (.notes[] | "  - " + .), (.steps[] | "  - " + .), (.requests[] | "  - request: " + .)' "$OUT/band.jsonl"
  else
    echo "(no band.jsonl)"
  fi
} > "$OUT/summary.md"
cat "$OUT/summary.md"
[ -f "$OUT/band.jsonl" ] && jq -r '"--- \(.id)", (.notes[] | "  " + .)' "$OUT/band.jsonl" | head -n 120
exit $STATUS

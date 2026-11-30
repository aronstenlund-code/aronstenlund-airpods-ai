#!/bin/bash
# T64 part B (Toby): notes – the pretend page, three parts, 503 tts_quota → the phone's voice, fake remote commands,
# the place after a restart (A171, A172). /answer, /stt-token and /tts are closed (D180: 0 ElevenLabs).
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$ROOT"
OUT="$ROOT/apptest-out/t64b"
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

echo "::group::Notes (T64 part B)"
TEST_RUNNER_LUMEN_E2E_NOTES=1 \
TEST_RUNNER_LUMEN_E2E_OUT="$OUT" \
xcodebuild test \
  -project Lumen.xcodeproj \
  -scheme LumenE2E \
  -destination "platform=iOS Simulator,id=$UDID" \
  -derivedDataPath "$ROOT/DerivedData-t64b" \
  -resultBundlePath "$OUT/logs/t64b.xcresult" \
  -only-testing:"LumenE2ETests/NotesE2ETests" \
  -testLanguage sv -testRegion SE \
  -parallel-testing-enabled NO \
  CODE_SIGNING_ALLOWED=NO \
  > "$OUT/logs/t64b-test.log" 2>&1
STATUS=$?
grep -E "error:|✘|✔|Test run|T64 " "$OUT/logs/t64b-test.log" | cut -c1-500 | tail -n 60
echo "::endgroup::"

{
  echo "### T64 part B – notes: phone voice on tts_quota, next/previous, resume after restart (Simulator)"
  echo
  if [ -f "$OUT/notes.jsonl" ]; then
    jq -r '"- **\(.id)**: \(.verdict)", (.notes[] | "  - " + .), (.steps[] | "  - " + .), (.requests[] | "  - request: " + .)' "$OUT/notes.jsonl"
  else
    echo "(no notes.jsonl)"
  fi
} > "$OUT/summary.md"
cat "$OUT/summary.md"
[ -f "$OUT/notes.jsonl" ] && jq -r '"--- \(.id)", (.notes[] | "  " + .)' "$OUT/notes.jsonl" | head -n 120
exit $STATUS

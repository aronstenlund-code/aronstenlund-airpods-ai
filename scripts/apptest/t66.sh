#!/usr/bin/env bash
# T66 (Toby (moln), D287; A176 core, A177 views): "När som helst och hur länge som helst" through the views. On a band
# of two pretend recordings (-FakeOwnRecorder): Nu and En gång chosen from the start, Välj tid… (a passed time is
# tomorrow; a few minutes ahead the band waits with "Startar HH:MM" and begins by itself), Tills jag stoppar (at least
# three laps, then Stoppa) and Välj längd… (1 tim 30 min). Fake audio from the test server (LUMEN_TEST_HEADER,
# D180: 0 ElevenLabs). Simulator only, never a device test.
#
#   scripts/apptest/t66.sh
#
# Output: apptest-out/t66/t66-log.txt, screens/, logs/, summary.md.
set -uo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$ROOT"
OUT="$ROOT/apptest-out/t66"
DD="$ROOT/DerivedData-e2e"
mkdir -p "$OUT/logs" "$OUT/screens"
LOGPID=""
trap '[ -n "$LOGPID" ] && kill "$LOGPID" 2>/dev/null' EXIT

echo "::group::Generate and build"
cp AppTests/E2E/project-e2e.yml ./project-e2e.yml
xcodegen generate --spec project-e2e.yml || exit 1
xcodebuild build-for-testing -project LumenE2E.xcodeproj -scheme LumenScreenTour -configuration Debug \
  -destination 'generic/platform=iOS Simulator' -derivedDataPath "$DD" CODE_SIGNING_ALLOWED=NO \
  > "$OUT/logs/build-for-testing.log" 2>&1
BUILD=$?
tail -n 20 "$OUT/logs/build-for-testing.log"
echo "::endgroup::"
if [ $BUILD -ne 0 ]; then
  grep -E "error:" "$OUT/logs/build-for-testing.log" | head -n 40
  echo "::error::build-for-testing failed"
  exit 1
fi

JSON="$(xcrun simctl list devices available -j)"
RUNTIME="$(echo "$JSON" | jq -r '.devices | keys[] | select(test("iOS-26"))' | sort -V | tail -n 1)"
UDID="$(echo "$JSON" | jq -r --arg rt "$RUNTIME" '.devices[$rt][] | select(.name == "iPhone 17 Pro") | .udid' | head -n 1)"
test -n "$UDID" || { echo "::error::no Simulator"; exit 1; }
defaults write com.apple.iphonesimulator ConnectHardwareKeyboard -bool false || true

run_test() {
  TEST_RUNNER_LUMEN_T65_OUT="$OUT" \
  xcodebuild test-without-building -project LumenE2E.xcodeproj -scheme LumenScreenTour \
    -destination "platform=iOS Simulator,id=$UDID" -derivedDataPath "$DD" -resultBundlePath "$RESULT" \
    -only-testing:"LumenScreenTour/SayEasyFlowTests/testAnyTime" CODE_SIGNING_ALLOWED=NO \
    > "$OUT/logs/t66-test.log" 2>&1
}

echo "::group::T66 När som helst och hur länge som helst"
xcrun simctl shutdown "$UDID" >/dev/null 2>&1 || true
xcrun simctl erase "$UDID"
xcrun simctl boot "$UDID"
xcrun simctl bootstatus "$UDID" -b >/dev/null
xcrun simctl ui "$UDID" appearance light
xcrun simctl spawn "$UDID" log stream --style compact --level info \
  --predicate 'subsystem == "se.earmind.app"' > "$OUT/logs/app.log" 2>&1 &
LOGPID=$!
RESULT="$OUT/logs/t66.xcresult"
rm -rf "$RESULT"
date "+simulator clock at the start: %H:%M:%S %Z"
run_test
STATUS=$?
# Like T62/T63/T65: the first launch in a just-erased Simulator can time out before the test does anything.
if [ $STATUS -ne 0 ] && grep -qE "Timed out while launching application|Timed out while acquiring background assertion|Timed out while requesting launch progress" "$OUT/logs/t66-test.log"; then
  echo "note: the app did not launch the first time; the test runs once more"
  mv "$OUT/logs/t66-test.log" "$OUT/logs/t66-test-first.log"
  rm -rf "$RESULT"
  run_test
  STATUS=$?
fi
sleep 2
grep -E "error:|failed|passed|skipped" "$OUT/logs/t66-test.log" | tail -n 15
kill "$LOGPID" 2>/dev/null; LOGPID=""
xcrun xcresulttool export attachments --path "$RESULT" --output-path "$OUT/screens" || echo "::warning::attachment export failed"
echo "::endgroup::"
python3 -I "$ROOT/scripts/apptest/screens_index.py" rename "$OUT/screens" || true

{
  echo "## T66 När som helst och hur länge som helst (simulator, inte enhet): $([ "$STATUS" = 0 ] && echo grön || echo röd)"
  echo
  echo '```'
  cut -c1-600 "$OUT/t66-log.txt" 2>/dev/null || echo "no log"
  echo '```'
  echo
  echo "Appens rader om Säg, väntan och varven:"
  echo '```'
  grep -hE "Say|say|Band|band|Wait|wait|lap|Lap|untilStopped|stopp" "$OUT"/logs/app.log 2>/dev/null | cut -c1-220 | tail -n 60
  echo '```'
} > "$OUT/summary.md"
cat "$OUT/summary.md"
exit $STATUS

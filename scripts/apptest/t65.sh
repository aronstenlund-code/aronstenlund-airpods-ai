#!/usr/bin/env bash
# T65 part A (Toby (moln), D280/D281): "Säg i AirPods" made simple through the views (A173 on A174's core). One
# question and three choices, Skriv → Spela nu in at most three taps (Nu and En gång chosen), the "Skriv åt mig" sheet
# (not pressed: no model), Spela in → a band of three clips that repeats "I en kvart", "Om 2 minuter (test)" and
# Avbryt, and the video choice. Pretend recorder and video (-FakeOwnRecorder, -FakeVideoSound), fake audio from the
# test server (LUMEN_TEST_HEADER, D180: 0 ElevenLabs).
#
#   scripts/apptest/t65.sh
#
# Output: apptest-out/t65/t65-log.txt, screens/, logs/, summary.md. Simulator only, never a device test.
set -uo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$ROOT"
OUT="$ROOT/apptest-out/t65"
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

echo "::group::T65 Säg enkelt"
xcrun simctl shutdown "$UDID" >/dev/null 2>&1 || true
xcrun simctl erase "$UDID"
xcrun simctl boot "$UDID"
xcrun simctl bootstatus "$UDID" -b >/dev/null
xcrun simctl ui "$UDID" appearance light
xcrun simctl status_bar "$UDID" override --time "9:41" --batteryState charged --batteryLevel 100 --cellularBars 4 --wifiBars 3 || true
xcrun simctl spawn "$UDID" log stream --style compact --level info \
  --predicate 'subsystem == "se.earmind.app"' > "$OUT/logs/app.log" 2>&1 &
LOGPID=$!
RESULT="$OUT/logs/t65.xcresult"
rm -rf "$RESULT"
TEST_RUNNER_LUMEN_T65_OUT="$OUT" \
xcodebuild test-without-building -project LumenE2E.xcodeproj -scheme LumenScreenTour \
  -destination "platform=iOS Simulator,id=$UDID" -derivedDataPath "$DD" -resultBundlePath "$RESULT" \
  -only-testing:"LumenScreenTour/SayEasyFlowTests/testSayEasy" CODE_SIGNING_ALLOWED=NO \
  > "$OUT/logs/t65-test.log" 2>&1
STATUS=$?
# Like T62/T63: the first launch in a just-erased Simulator can time out before the test does anything.
if [ $STATUS -ne 0 ] && grep -qE "Timed out while launching application|Timed out while acquiring background assertion|Timed out while requesting launch progress" "$OUT/logs/t65-test.log"; then
  echo "note: the app did not launch the first time; the test runs once more"
  mv "$OUT/logs/t65-test.log" "$OUT/logs/t65-test-first.log"
  rm -rf "$RESULT"
  TEST_RUNNER_LUMEN_T65_OUT="$OUT" \
  xcodebuild test-without-building -project LumenE2E.xcodeproj -scheme LumenScreenTour \
    -destination "platform=iOS Simulator,id=$UDID" -derivedDataPath "$DD" -resultBundlePath "$RESULT" \
    -only-testing:"LumenScreenTour/SayEasyFlowTests/testSayEasy" CODE_SIGNING_ALLOWED=NO \
    > "$OUT/logs/t65-test.log" 2>&1
  STATUS=$?
fi
sleep 2
grep -E "error:|failed|passed|skipped" "$OUT/logs/t65-test.log" | tail -n 15
kill "$LOGPID" 2>/dev/null; LOGPID=""
# D281: one's own recordings never go to /tts. The test server's /tts calls are in the app's log as "tts:".
xcrun xcresulttool export attachments --path "$RESULT" --output-path "$OUT/screens" || echo "::warning::attachment export failed"
echo "::endgroup::"
# T67 (Arons fynd 09:31, A178): spela in → ta bort → spela in igen, on a just-erased Simulator of its own. Reported,
# A178 is on main (2026-12-01 10:53): a red T67 makes T65 red (T67_REQUIRED=0 to only report it).
echo "::group::T67 Ta bort och spela in igen"
xcrun simctl shutdown "$UDID" >/dev/null 2>&1 || true
xcrun simctl erase "$UDID"
xcrun simctl boot "$UDID"
xcrun simctl bootstatus "$UDID" -b >/dev/null
xcrun simctl spawn "$UDID" log stream --style compact --level info \
  --predicate 'subsystem == "se.earmind.app"' > "$OUT/logs/app-t67.log" 2>&1 &
LOGPID=$!
rm -rf "$OUT/logs/t67.xcresult"
TEST_RUNNER_LUMEN_T65_OUT="$OUT" \
xcodebuild test-without-building -project LumenE2E.xcodeproj -scheme LumenScreenTour \
  -destination "platform=iOS Simulator,id=$UDID" -derivedDataPath "$DD" -resultBundlePath "$OUT/logs/t67.xcresult" \
  -only-testing:"LumenScreenTour/SayEasyFlowTests/testRecordDeleteRecordAgain" CODE_SIGNING_ALLOWED=NO \
  > "$OUT/logs/t67-test.log" 2>&1
T67=$?
sleep 2
kill "$LOGPID" 2>/dev/null; LOGPID=""
grep -E "error:|failed|passed" "$OUT/logs/t67-test.log" | tail -n 8
xcrun xcresulttool export attachments --path "$OUT/logs/t67.xcresult" --output-path "$OUT/screens" || true
echo "::endgroup::"
if [ "${T67_REQUIRED:-1}" = 1 ] && [ $T67 -ne 0 ] && [ $STATUS -eq 0 ]; then STATUS=$T67; fi
python3 -I "$ROOT/scripts/apptest/screens_index.py" rename "$OUT/screens" || true

{
  echo "## T65 Säg i AirPods enkelt genom vyerna (simulator, inte enhet): $([ "$STATUS" = 0 ] && echo grön || echo röd)"
  echo
  echo '```'
  cut -c1-500 "$OUT/t65-log.txt" 2>/dev/null || echo "no log"
  echo '```'
  echo
  echo "### T67 Ta bort och spela in igen: $([ "$T67" = 0 ] && echo grön || echo röd)$([ "${T67_REQUIRED:-1}" = 1 ] || echo ' (bara rapport)')"
  echo '```'
  cut -c1-700 "$OUT/t67-log.txt" 2>/dev/null || echo "no log"
  echo '```'
  echo
  echo "Appens rader om Säg, bandet och ljudet:"
  echo '```'
  grep -hE "Say|say|Band|band|Drill audio|tts|Wait|wait|record|Record" "$OUT"/logs/app.log "$OUT"/logs/app-t67.log 2>/dev/null | cut -c1-220 | tail -n 50
  echo '```'
} > "$OUT/summary.md"
cat "$OUT/summary.md"
exit $STATUS

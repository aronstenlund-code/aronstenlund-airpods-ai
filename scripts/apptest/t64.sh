#!/usr/bin/env bash
# T64 part A (Toby (moln), D276): notes into Säg i AirPods through the views (A171). A printed page of notes
# (AppTests/E2E/Notes/t64-page.png) goes into the Simulator's photo library (no camera there); the test picks it under
# "Fota anteckningar", checks and corrects the text, and plays from part 2. Three passes: Apple's text recognition on the
# picture, the pretend page (-NoteScanMock 1), and the pretend page with the server's `unavailable` mode (the
# phone's voice reads, K124). Fake audio only (LUMEN_TEST_HEADER, D180: 0 ElevenLabs).
#
#   scripts/apptest/t64.sh
#
# Output: apptest-out/t64/*-log.txt, screens/, logs/, summary.md. Simulator only, never a device test.
set -uo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$ROOT"
OUT="$ROOT/apptest-out/t64"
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

FINAL=0
for PASS in vision lats reserv lopp; do
  echo "::group::T64 $PASS"
  xcrun simctl shutdown "$UDID" >/dev/null 2>&1 || true
  xcrun simctl erase "$UDID"
  xcrun simctl boot "$UDID"
  xcrun simctl bootstatus "$UDID" -b >/dev/null
  xcrun simctl ui "$UDID" appearance light
  xcrun simctl status_bar "$UDID" override --time "9:41" --batteryState charged --batteryLevel 100 --cellularBars 4 --wifiBars 3 || true
  # The page is the newest photo in the library (last in the picker's grid).
  sleep 5
  xcrun simctl addmedia "$UDID" "$ROOT/AppTests/E2E/Notes/t64-page.png" || echo "::warning::addmedia failed"
  xcrun simctl spawn "$UDID" log stream --style compact --level info \
    --predicate 'subsystem == "com.rsolutions.lumen"' > "$OUT/logs/app-$PASS.log" 2>&1 &
  LOGPID=$!
  RESULT="$OUT/logs/t64-$PASS.xcresult"
  rm -rf "$RESULT"
  TEST_RUNNER_LUMEN_T64_OUT="$OUT" TEST_RUNNER_LUMEN_T64_PASS="$PASS" \
  xcodebuild test-without-building -project LumenE2E.xcodeproj -scheme LumenScreenTour \
    -destination "platform=iOS Simulator,id=$UDID" -derivedDataPath "$DD" -resultBundlePath "$RESULT" \
    -only-testing:"LumenScreenTour/NotesFlowTests" CODE_SIGNING_ALLOWED=NO \
    > "$OUT/logs/t64-$PASS-test.log" 2>&1
  STATUS=$?
  sleep 2
  # Toby's finding 2026-12-01 00:40 (46528273680): with a slow server, Spela gave up ("Ljudet kunde inte hämtas.")
  # before the phone's voice took over (K124). Named here so a fix by Angela Schrute shows as the line going away.
  if [ "$PASS" = reserv ] || [ "$PASS" = lopp ]; then
    GAVE="$(grep -m1 "Say: gave up (on the card" "$OUT/logs/app-$PASS.log" 2>/dev/null | cut -c1-23)"
    PHONE="$(grep -m1 "the phone's own voice reads (K124)" "$OUT/logs/app-$PASS.log" 2>/dev/null | cut -c1-23)"
    if [ -n "$GAVE" ] && [ -n "$PHONE" ] && [[ "$GAVE" < "$PHONE" ]]; then
      echo "FINDING A135/K124: Spela gave up at $GAVE, the phone's voice came at $PHONE (Toby 2026-12-01 00:40)" | tee -a "$OUT/t64-$PASS-log.txt"
      [ $STATUS -eq 0 ] && STATUS=4
    elif [ -n "$PHONE" ]; then
      echo "A135/K124: the phone's voice at $PHONE, no give-up before it" | tee -a "$OUT/t64-$PASS-log.txt"
    fi
  fi
  # K124 in the reserv pass: the phone's own voice must read (the app's log), whatever the card says.
  if { [ "$PASS" = reserv ] || [ "$PASS" = lopp ]; } && [ $STATUS -eq 0 ] && ! grep -q "the phone's own voice reads (K124)" "$OUT/logs/app-$PASS.log" 2>/dev/null; then
    echo "$PASS: the app's log has no 'the phone's own voice reads (K124)'" | tee -a "$OUT/t64-$PASS-log.txt"
    STATUS=3
  fi
  # vision (Apple's reading of the real page in the Simulator) is reported but never makes the run red: 46205264970
  # found no text on the grid's first cell, and the picker's tree does not show which photo that was.
  if [ "$PASS" = vision ]; then
    [ $STATUS -ne 0 ] && echo "::warning::T64 vision (informational): $STATUS"
  else
    [ $STATUS -ne 0 ] && FINAL=1
  fi
  echo "$PASS: $STATUS" >> "$OUT/logs/status.txt"
  grep -E "error:|failed|passed|skipped" "$OUT/logs/t64-$PASS-test.log" | tail -n 15
  kill "$LOGPID" 2>/dev/null; LOGPID=""
  xcrun xcresulttool export attachments --path "$RESULT" --output-path "$OUT/screens" || echo "::warning::attachment export failed"
  echo "::endgroup::"
done
python3 -I "$ROOT/scripts/apptest/screens_index.py" rename "$OUT/screens" || true

{
  echo "## T64 anteckningar genom vyerna (simulator, inte enhet): $([ "$FINAL" = 0 ] && echo grön || echo röd)"
  echo
  echo '```'
  cat "$OUT/logs/status.txt" 2>/dev/null
  echo '```'
  for PASS in vision lats reserv lopp; do
    echo
    echo "### $PASS"
    echo '```'
    cut -c1-400 "$OUT/t64-$PASS-log.txt" 2>/dev/null || echo "no log"
    echo '```'
  done
  echo
  echo "Appens rader om text, drill och ljud:"
  echo '```'
  grep -hE "Note|note|drill|Drill|tts|quota|say|Say" "$OUT"/logs/app-*.log 2>/dev/null | cut -c1-220 | tail -n 40
  echo '```'
} > "$OUT/summary.md"
cat "$OUT/summary.md"
exit $FINAL
